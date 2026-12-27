// glassdemo: how far ext-background-effect-v1 plus client-drawn layers get towards
// "Liquid Glass" for surfaces that sit over the desktop.
//
// Modes:
//   glassdemo wallpaper FILE.png     background layer surface showing FILE (cover fit)
//   glassdemo pattern                bottom layer surface with test content (stands in
//                                    for "another window")
//   glassdemo panel [opts]           xdg_toplevel glass popup + two blob buttons that
//                                    merge with it (one surface, one blur region)
//   glassdemo dock  [opts]           top layer surface, glass dock at the bottom edge
//
// Options:
//   --refract FILE.png   dock only: refract and blur the known wallpaper in the client
//                        instead of asking the compositor for blur
//   --capture-behind     dock only, KWin only: read the pixels behind the dock through
//                        org.kde.KWin.ScreenShot2 (own windows hidden) and refract them
//   --dark               dark tint
//   --no-blur            don't set a blur region
//   --no-layers          only the blur region, no client-drawn tint/rim/shadow
//   --band N             build the blur region from N-pixel row bands (default 1)
//   --output-height N    logical output height, if wl_output can't tell
//   --no-geometry        panel only: don't call xdg_surface.set_window_geometry
//
// Everything drawn here is computed once per configure/scale change on the CPU, so a
// static glass surface costs nothing per frame on the client side.

#define _GNU_SOURCE
#include <cairo.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include <systemd/sd-bus.h>
#include <time.h>
#include <wayland-client.h>

#include "ext-background-effect-v1-client-protocol.h"
#include "wlr-layer-shell-unstable-v1-client-protocol.h"
#include "xdg-shell-client-protocol.h"

// ---------------------------------------------------------------- globals

static struct wl_display *display;
static struct wl_compositor *compositor;
static struct wl_shm *shm;
static struct xdg_wm_base *wm_base;
static struct zwlr_layer_shell_v1 *layer_shell;
static struct ext_background_effect_manager_v1 *effect_mgr;
static struct wl_output *output;
static uint32_t effect_caps;
static int output_mode_w, output_mode_h, output_scale = 1;

enum mode { MODE_WALLPAPER, MODE_PATTERN, MODE_PANEL, MODE_DOCK };

static struct {
    enum mode mode;
    const char *image;   // wallpaper mode
    const char *refract; // dock --refract
    bool capture_behind; // dock --capture-behind
    bool dark, no_blur, no_layers, no_geometry;
    int band;
    int output_height;
} opt = {.band = 1};

static struct {
    struct wl_surface *surface;
    struct xdg_surface *xdg_surface;
    struct xdg_toplevel *toplevel;
    struct zwlr_layer_surface_v1 *layer;
    struct ext_background_effect_surface_v1 *effect;
    int width, height, scale;
    bool configured, running;
} win = {.scale = 1, .running = true};

// ---------------------------------------------------------------- SDF scene

typedef struct {
    double cx, cy, hw, hh, r;
} RRect;

#define MAX_SHAPES 8
static RRect shapes[MAX_SHAPES];
static int nshapes;
static double blend_k; // smooth-min radius, 0 = hard union

static double sd_rrect(double px, double py, const RRect *s)
{
    double qx = fabs(px - s->cx) - s->hw + s->r;
    double qy = fabs(py - s->cy) - s->hh + s->r;
    return hypot(fmax(qx, 0), fmax(qy, 0)) + fmin(fmax(qx, qy), 0) - s->r;
}

static double smin(double a, double b, double k)
{
    if (k <= 0)
        return fmin(a, b);
    double h = fmax(k - fabs(a - b), 0) / k;
    return fmin(a, b) - h * h * k * 0.25;
}

static double scene_sdf(double x, double y)
{
    double d = 1e9;
    for (int i = 0; i < nshapes; i++)
        d = smin(d, sd_rrect(x, y, &shapes[i]), blend_k);
    return d;
}

static void scene_normal(double x, double y, double *nx, double *ny)
{
    const double e = 0.5;
    double gx = scene_sdf(x + e, y) - scene_sdf(x - e, y);
    double gy = scene_sdf(x, y + e) - scene_sdf(x, y - e);
    double l = hypot(gx, gy);
    if (l < 1e-9) {
        *nx = 0, *ny = -1;
        return;
    }
    *nx = gx / l, *ny = gy / l;
}

// ---------------------------------------------------------------- blur region

// The protocol only takes a wl_region, i.e. a union of integer rectangles in logical
// (surface-local) coordinates. Rounded shapes become stair steps: per row band, take the
// spans whose pixel centre is inside the SDF, then merge identical consecutive bands.
static int build_blur_region(struct wl_region *region, int w, int h, int band)
{
    enum { MAXSPAN = 16 };
    int prev_n = 0, prev_x0[MAXSPAN], prev_x1[MAXSPAN], prev_y = 0;
    int rects = 0;

    for (int y = 0; y <= h; y += band) {
        int n = 0, x0[MAXSPAN], x1[MAXSPAN];
        if (y < h) {
            double yc = y + fmin(band, h - y) * 0.5;
            bool in = false;
            for (int x = 0; x < w; x++) {
                bool inside = scene_sdf(x + 0.5, yc) < 0;
                if (inside && !in && n < MAXSPAN)
                    x0[n] = x, in = true;
                else if (!inside && in)
                    x1[n++] = x, in = false;
            }
            if (in)
                x1[n++] = w;
        }
        bool same = n == prev_n;
        for (int i = 0; same && i < n; i++)
            same = x0[i] == prev_x0[i] && x1[i] == prev_x1[i];
        if (!same) {
            for (int i = 0; i < prev_n; i++) {
                if (region)
                    wl_region_add(region, prev_x0[i], prev_y, prev_x1[i] - prev_x0[i], y - prev_y);
                if (getenv("GLASSDEMO_DUMP_REGION"))
                    fprintf(stderr, "%d,%d %dx%d\n", prev_x0[i], prev_y, prev_x1[i] - prev_x0[i],
                            y - prev_y);
                rects++;
            }
            prev_n = n, prev_y = y;
            memcpy(prev_x0, x0, sizeof(int) * n);
            memcpy(prev_x1, x1, sizeof(int) * n);
        }
    }
    return rects;
}

// ---------------------------------------------------------------- image helpers

static inline double clamp01(double v) { return v < 0 ? 0 : v > 1 ? 1 : v; }
static inline double smoothstep(double a, double b, double x)
{
    double t = clamp01((x - a) / (b - a));
    return t * t * (3 - 2 * t);
}

// Separable box blur, 3 passes ~ gaussian. Works on ARGB32 in place.
static void box_blur(uint32_t *px, int w, int h, int stride_px, int r)
{
    if (r < 1)
        return;
    uint32_t *tmp = malloc(sizeof(uint32_t) * (w > h ? w : h));
    for (int pass = 0; pass < 3; pass++) {
        for (int dir = 0; dir < 2; dir++) {
            int len = dir ? h : w, lines = dir ? w : h;
            for (int l = 0; l < lines; l++) {
                int acc[4] = {0};
#define AT(i) px[dir ? (size_t)(i) * stride_px + l : (size_t)l * stride_px + (i)]
                for (int i = -r; i <= r; i++) {
                    uint32_t c = AT(i < 0 ? 0 : i >= len ? len - 1 : i);
                    for (int k = 0; k < 4; k++)
                        acc[k] += (c >> (8 * k)) & 0xff;
                }
                for (int i = 0; i < len; i++) {
                    uint32_t c = 0;
                    for (int k = 0; k < 4; k++)
                        c |= (uint32_t)(acc[k] / (2 * r + 1)) << (8 * k);
                    tmp[i] = c;
                    int ia = i - r, ib = i + r + 1;
                    uint32_t ca = AT(ia < 0 ? 0 : ia), cb = AT(ib >= len ? len - 1 : ib);
                    for (int k = 0; k < 4; k++)
                        acc[k] += (int)((cb >> (8 * k)) & 0xff) - (int)((ca >> (8 * k)) & 0xff);
                }
                for (int i = 0; i < len; i++)
                    AT(i) = tmp[i];
#undef AT
            }
        }
    }
    free(tmp);
}

static void saturate(uint32_t *px, size_t n, double s)
{
    for (size_t i = 0; i < n; i++) {
        double r = (px[i] >> 16) & 0xff, g = (px[i] >> 8) & 0xff, b = px[i] & 0xff;
        double y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        r = y + (r - y) * s, g = y + (g - y) * s, b = y + (b - y) * s;
        r = r < 0 ? 0 : r > 255 ? 255 : r;
        g = g < 0 ? 0 : g > 255 ? 255 : g;
        b = b < 0 ? 0 : b > 255 ? 255 : b;
        px[i] = 0xff000000u | (uint32_t)r << 16 | (uint32_t)g << 8 | (uint32_t)b;
    }
}

static void sample_bilinear(const uint32_t *px, int w, int h, int stride, double x, double y,
                            double out[3])
{
    x = fmin(fmax(x - 0.5, 0), w - 1.001);
    y = fmin(fmax(y - 0.5, 0), h - 1.001);
    int x0 = (int)x, y0 = (int)y;
    double fx = x - x0, fy = y - y0;
    for (int k = 0; k < 3; k++) {
        int sh = 16 - 8 * k;
        double a = (px[y0 * stride + x0] >> sh) & 0xff, b = (px[y0 * stride + x0 + 1] >> sh) & 0xff;
        double c = (px[(y0 + 1) * stride + x0] >> sh) & 0xff,
               d = (px[(y0 + 1) * stride + x0 + 1] >> sh) & 0xff;
        out[k] = ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy) / 255.0;
    }
}

// Draw `img` scaled to cover a w x h area whose top-left is at (-ox, -oy) of `cr`.
static void paint_cover(cairo_t *cr, cairo_surface_t *img, double w, double h, double ox,
                        double oy)
{
    double iw = cairo_image_surface_get_width(img), ih = cairo_image_surface_get_height(img);
    double s = fmax(w / iw, h / ih);
    cairo_save(cr);
    cairo_translate(cr, -ox + (w - iw * s) / 2, -oy + (h - ih * s) / 2);
    cairo_scale(cr, s, s);
    cairo_set_source_surface(cr, img, 0, 0);
    cairo_pattern_set_filter(cairo_get_source(cr), CAIRO_FILTER_GOOD);
    cairo_paint(cr);
    cairo_restore(cr);
}

// ---------------------------------------------------------------- glass layers

// Refraction of a convex bezel (after kube.io): height h(t) of a squircle bezel, slope gives
// the surface normal, Snell's law gives the refracted ray, and the lateral shift at the
// backdrop plane is the displacement. Depends only on the distance from the edge.
static double bezel_displacement(double dist, double bezel)
{
    if (dist >= bezel)
        return 0;
    const double n_glass = 1.5, thickness = bezel * 1.2;
    double t = dist / bezel, e = 1e-3;
    double h = pow(1 - pow(1 - t, 4), 0.25);
    double h2 = pow(1 - pow(1 - fmin(t + e, 1), 4), 0.25);
    double slope = (h2 - h) / e * (thickness / bezel);
    double theta = atan(slope);
    double theta_r = asin(sin(theta) / n_glass);
    return (h * thickness) * tan(theta - theta_r);
}

typedef struct {
    const uint32_t *px; // blurred backdrop, buffer pixels, same origin as the surface
    int w, h, stride;
} Backdrop;

static void draw_glass(uint32_t *dst, int bw, int bh, int stride_px, int scale,
                       const Backdrop *backdrop)
{
    const double lx = -0.6, ly = -0.8; // light from the top left
    const double bezel = 18;           // logical px
    // tint: light = white, dark = near-black. With a known backdrop (refraction mode)
    // the base pixel is opaque, so the tint is weaker.
    double tr = opt.dark ? 0.08 : 1, tg = opt.dark ? 0.08 : 1, tb = opt.dark ? 0.1 : 1;
    double ta = backdrop ? (opt.dark ? 0.22 : 0.10) : (opt.dark ? 0.30 : 0.16);

    for (int by = 0; by < bh; by++) {
        for (int bx = 0; bx < bw; bx++) {
            double x = (bx + 0.5) / scale, y = (by + 0.5) / scale;
            double d = scene_sdf(x, y);
            double cov = clamp01(0.5 - d * scale);
            double r = 0, g = 0, b = 0, a = 0; // premultiplied result

            // drop shadow (outside only; inside the glass it would just darken it)
            if (cov < 1) {
                double ds = scene_sdf(x, y - 6);
                double sa = 0.28 * (1 - smoothstep(-4, 22, ds)) * (1 - cov);
                a = sa; // black
            }

            if (cov > 0) {
                double nx, ny;
                scene_normal(x, y, &nx, &ny);
                double in = -d; // distance inside
                double gr, gg, gb, ga;

                if (backdrop) {
                    // refracted, blurred, saturated known backdrop (opaque)
                    double disp = bezel_displacement(fmax(in, 0), bezel);
                    double sx = (x - nx * disp) * scale, sy = (y - ny * disp) * scale;
                    double c[3];
                    sample_bilinear(backdrop->px, backdrop->w, backdrop->h, backdrop->stride, sx,
                                    sy, c);
                    gr = c[0], gg = c[1], gb = c[2], ga = 1;
                    gr = gr * (1 - ta) + tr * ta;
                    gg = gg * (1 - ta) + tg * ta;
                    gb = gb * (1 - ta) + tb * ta;
                } else {
                    // translucent tint over compositor blur
                    gr = tr * ta, gg = tg * ta, gb = tb * ta, ga = ta;
                }

                if (!opt.no_layers || backdrop) {
                    // inner glow: brighter towards the rim (glass thickness)
                    double glow = 0.10 * (1 - smoothstep(0, 10, in));
                    // inner shadow on the side away from the light
                    double away = clamp01(nx * -lx + ny * -ly);
                    double ishadow = 0.12 * away * (1 - smoothstep(0, 7, in));
                    // specular rim, Fresnel-ish, strongest facing the light and opposite
                    double facing = fabs(nx * lx + ny * ly);
                    double rim = (0.25 + 0.6 * facing * facing) * (1 - smoothstep(0.4, 1.8, in));
                    // compose premultiplied: glow (white), shadow (black), rim (white)
                    gr = gr * (1 - glow) + glow, gg = gg * (1 - glow) + glow,
                    gb = gb * (1 - glow) + glow, ga = ga * (1 - glow) + glow;
                    gr *= 1 - ishadow, gg *= 1 - ishadow, gb *= 1 - ishadow;
                    ga = ga * (1 - ishadow) + ishadow;
                    gr = gr * (1 - rim) + rim, gg = gg * (1 - rim) + rim,
                    gb = gb * (1 - rim) + rim, ga = ga * (1 - rim) + rim;
                } else if (opt.no_layers) {
                    gr = gg = gb = ga = 0; // blur only
                }

                // glass over shadow, weighted by coverage
                gr *= cov, gg *= cov, gb *= cov, ga *= cov;
                r = gr + r * (1 - ga), g = gg + g * (1 - ga), b = gb + b * (1 - ga);
                a = ga + a * (1 - ga);
            }
            dst[(size_t)by * stride_px + bx] = (uint32_t)(clamp01(a) * 255 + 0.5) << 24 |
                                               (uint32_t)(clamp01(r) * 255 + 0.5) << 16 |
                                               (uint32_t)(clamp01(g) * 255 + 0.5) << 8 |
                                               (uint32_t)(clamp01(b) * 255 + 0.5);
        }
    }
}

// ---------------------------------------------------------------- content

static void rounded_rect_path(cairo_t *cr, double x, double y, double w, double h, double r)
{
    cairo_new_sub_path(cr);
    cairo_arc(cr, x + w - r, y + r, r, -M_PI / 2, 0);
    cairo_arc(cr, x + w - r, y + h - r, r, 0, M_PI / 2);
    cairo_arc(cr, x + r, y + h - r, r, M_PI / 2, M_PI);
    cairo_arc(cr, x + r, y + r, r, M_PI, 3 * M_PI / 2);
    cairo_close_path(cr);
}

static void text(cairo_t *cr, double x, double y, double size, bool bold, const char *s)
{
    cairo_select_font_face(cr, "sans-serif", CAIRO_FONT_SLANT_NORMAL,
                           bold ? CAIRO_FONT_WEIGHT_BOLD : CAIRO_FONT_WEIGHT_NORMAL);
    cairo_set_font_size(cr, size);
    cairo_move_to(cr, x, y);
    cairo_show_text(cr, s);
}

static void draw_pattern(cairo_t *cr, int w, int h)
{
    cairo_save(cr);
    rounded_rect_path(cr, 0, 0, w, h, 12);
    cairo_clip(cr);
    cairo_set_source_rgb(cr, 0.97, 0.97, 0.96);
    cairo_paint(cr);
    // diagonal colour stripes
    static const double col[][3] = {{0.93, 0.26, 0.21}, {0.98, 0.74, 0.02}, {0.20, 0.66, 0.33},
                                    {0.10, 0.45, 0.91}, {0.60, 0.25, 0.80}};
    for (int i = -h / 40; i < (w + h) / 40 + 1; i++) {
        cairo_set_source_rgb(cr, col[(i + 100) % 5][0], col[(i + 100) % 5][1],
                             col[(i + 100) % 5][2]);
        cairo_move_to(cr, i * 40, 0);
        cairo_line_to(cr, i * 40 + 18, 0);
        cairo_line_to(cr, i * 40 + 18 - h, h);
        cairo_line_to(cr, i * 40 - h, h);
        cairo_fill(cr);
    }
    // a text column over a white card
    cairo_set_source_rgb(cr, 1, 1, 1);
    rounded_rect_path(cr, 24, 24, w - 48, 250, 10);
    cairo_fill(cr);
    cairo_set_source_rgb(cr, 0.1, 0.1, 0.12);
    text(cr, 44, 74, 34, true, "Liquid Glass test");
    static const char *lines[] = {"The quick brown fox jumps over", "the lazy dog. 0123456789",
                                  "Sphinx of black quartz, judge", "my vow. ABCDEFGHIJKLM",
                                  "nopqrstuvwxyz ()[]{}<>"};
    for (int i = 0; i < 5; i++)
        text(cr, 44, 116 + i * 34, 24, false, lines[i]);
    // grid
    cairo_set_source_rgba(cr, 0, 0, 0, 0.8);
    cairo_set_line_width(cr, 2);
    for (int x = 24; x < w; x += 32) {
        cairo_move_to(cr, x, 300);
        cairo_line_to(cr, x, h);
    }
    cairo_stroke(cr);
    cairo_restore(cr);
}

// panel: a quick-settings style popup, plus two round buttons that melt into it
#define PANEL_M 40
#define PANEL_W 360
#define PANEL_H 200
static void setup_panel_scene(void)
{
    nshapes = 0;
    shapes[nshapes++] = (RRect){PANEL_M + PANEL_W / 2.0, PANEL_M + PANEL_H / 2.0, PANEL_W / 2.0,
                                PANEL_H / 2.0, 28};
    double by = PANEL_M + PANEL_H + 12 + 28;
    shapes[nshapes++] = (RRect){PANEL_M + PANEL_W - 28, by, 28, 28, 28};
    shapes[nshapes++] = (RRect){PANEL_M + PANEL_W - 28 - 66, by, 28, 28, 28};
    blend_k = 22;
}

static void draw_panel_content(cairo_t *cr)
{
    double x = PANEL_M + 28, y = PANEL_M + 24;
    double fg = opt.dark ? 0.95 : 0.08;
    cairo_set_source_rgba(cr, fg, fg, fg, 0.9);
    text(cr, x, y + 22, 18, true, "Display");
    text(cr, x, y + 66, 14, false, "Brightness");
    // slider: track + fill + knob
    cairo_set_source_rgba(cr, fg, fg, fg, 0.18);
    rounded_rect_path(cr, x, y + 78, PANEL_W - 56, 8, 4);
    cairo_fill(cr);
    cairo_set_source_rgba(cr, 0.2, 0.5, 1.0, 0.95);
    rounded_rect_path(cr, x, y + 78, (PANEL_W - 56) * 0.65, 8, 4);
    cairo_fill(cr);
    cairo_set_source_rgb(cr, 1, 1, 1);
    cairo_arc(cr, x + (PANEL_W - 56) * 0.65, y + 82, 10, 0, 2 * M_PI);
    cairo_fill(cr);
    cairo_set_source_rgba(cr, fg, fg, fg, 0.9);
    text(cr, x, y + 130, 14, false, "Night Light");
    // toggle
    cairo_set_source_rgba(cr, 0.2, 0.5, 1.0, 0.95);
    rounded_rect_path(cr, PANEL_M + PANEL_W - 28 - 44, y + 114, 44, 24, 12);
    cairo_fill(cr);
    cairo_set_source_rgb(cr, 1, 1, 1);
    cairo_arc(cr, PANEL_M + PANEL_W - 28 - 12, y + 126, 9, 0, 2 * M_PI);
    cairo_fill(cr);
    // button glyphs (symbolic: a sun and a moon-ish circle)
    double by = PANEL_M + PANEL_H + 12 + 28;
    cairo_set_line_width(cr, 2.2);
    cairo_set_source_rgba(cr, fg, fg, fg, 0.85);
    cairo_arc(cr, PANEL_M + PANEL_W - 28, by, 7, 0, 2 * M_PI);
    cairo_stroke(cr);
    for (int i = 0; i < 8; i++) {
        double a = i * M_PI / 4;
        cairo_move_to(cr, PANEL_M + PANEL_W - 28 + cos(a) * 10, by + sin(a) * 10);
        cairo_line_to(cr, PANEL_M + PANEL_W - 28 + cos(a) * 13, by + sin(a) * 13);
    }
    cairo_stroke(cr);
    cairo_arc(cr, PANEL_M + PANEL_W - 28 - 66, by, 9, M_PI * 0.3, M_PI * 1.7);
    cairo_stroke(cr);
}

// dock: rounded-rect bar with app tiles
#define DOCK_H 120
#define DOCK_W 640
#define DOCK_BAR_H 84
static void setup_dock_scene(int surface_w)
{
    nshapes = 0;
    double cx = surface_w / 2.0, cy = DOCK_H - 14 - DOCK_BAR_H / 2.0;
    shapes[nshapes++] = (RRect){cx, cy, DOCK_W / 2.0, DOCK_BAR_H / 2.0, 30};
    blend_k = 0;
}

static void draw_dock_content(cairo_t *cr, int surface_w)
{
    static const double col[][3] = {{0.16, 0.50, 0.96}, {0.95, 0.35, 0.25}, {0.25, 0.75, 0.40},
                                    {0.98, 0.70, 0.10}, {0.55, 0.35, 0.90}, {0.20, 0.75, 0.85},
                                    {0.40, 0.40, 0.45}, {0.90, 0.30, 0.60}};
    int n = 8;
    double tile = 58, gap = 16, total = n * tile + (n - 1) * gap;
    double x = surface_w / 2.0 - total / 2, y = DOCK_H - 14 - DOCK_BAR_H / 2.0 - tile / 2;
    for (int i = 0; i < n; i++, x += tile + gap) {
        cairo_pattern_t *p = cairo_pattern_create_linear(0, y, 0, y + tile);
        cairo_pattern_add_color_stop_rgb(p, 0, fmin(col[i][0] + 0.2, 1), fmin(col[i][1] + 0.2, 1),
                                         fmin(col[i][2] + 0.2, 1));
        cairo_pattern_add_color_stop_rgb(p, 1, col[i][0] * 0.8, col[i][1] * 0.8, col[i][2] * 0.8);
        cairo_set_source(cr, p);
        rounded_rect_path(cr, x, y, tile, tile, 14);
        cairo_fill(cr);
        cairo_pattern_destroy(p);
    }
}

// ---------------------------------------------------------------- shm buffers

static void buffer_release(void *data, struct wl_buffer *buf) { wl_buffer_destroy(buf); }
static const struct wl_buffer_listener buffer_listener = {.release = buffer_release};

static struct wl_buffer *create_buffer(int w, int h, uint32_t **data_out)
{
    int stride = w * 4, size = stride * h;
    int fd = memfd_create("glassdemo", MFD_CLOEXEC);
    if (fd < 0 || ftruncate(fd, size) < 0) {
        perror("Failed to allocate buffer");
        exit(1);
    }
    void *data = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    struct wl_shm_pool *pool = wl_shm_create_pool(shm, fd, size);
    struct wl_buffer *buf =
        wl_shm_pool_create_buffer(pool, 0, w, h, stride, WL_SHM_FORMAT_ARGB8888);
    wl_shm_pool_destroy(pool);
    close(fd);
    wl_buffer_add_listener(buf, &buffer_listener, NULL);
    *data_out = data;
    return buf;
}

// ---------------------------------------------------------------- render

static cairo_surface_t *load_png(const char *path)
{
    cairo_surface_t *img = cairo_image_surface_create_from_png(path);
    if (cairo_surface_status(img) != CAIRO_STATUS_SUCCESS) {
        fprintf(stderr, "Failed to load image: %s\n", path);
        exit(1);
    }
    return img;
}

static int output_logical_height(void)
{
    if (opt.output_height)
        return opt.output_height;
    if (output_mode_h)
        return output_mode_h / output_scale;
    return 0;
}


// ---------------------------------------------------------------- capture behind (KWin)

// KWin 6.8 lets any unsandboxed process call org.kde.KWin.ScreenShot2, and CaptureArea
// hides the caller's own windows by default. So a glass client can read the pixels
// behind itself. Returns an ARGB32 image (native resolution) or NULL.
static cairo_surface_t *captured;

static cairo_surface_t *capture_behind(int x, int y, int w, int h, double *ms)
{
    sd_bus *bus = NULL;
    sd_bus_message *m = NULL, *reply = NULL;
    sd_bus_error err = SD_BUS_ERROR_NULL;
    cairo_surface_t *img = NULL;
    int fds[2] = {-1, -1};
    uint32_t iw = 0, ih = 0, stride = 0, fmt = 0;
    struct timespec t0, t1;
    clock_gettime(CLOCK_MONOTONIC, &t0);

    if (sd_bus_open_user(&bus) < 0 || pipe2(fds, O_CLOEXEC) < 0)
        goto out;
    if (sd_bus_message_new_method_call(bus, &m, "org.kde.KWin.ScreenShot2",
                                       "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2",
                                       "CaptureArea") < 0 ||
        sd_bus_message_append(m, "iiuu", x, y, (uint32_t)w, (uint32_t)h) < 0 ||
        sd_bus_message_append(m, "a{sv}", 2, "native-resolution", "b", 1, "hide-caller-windows",
                              "b", 1) < 0 ||
        sd_bus_message_append(m, "h", fds[1]) < 0)
        goto out;
    if (sd_bus_call(bus, m, 5 * 1000000, &err, &reply) < 0) {
        fprintf(stderr, "Failed to capture area: %s\n", err.message ? err.message : "unknown error");
        goto out;
    }
    close(fds[1]);
    fds[1] = -1;

    sd_bus_message_enter_container(reply, 'a', "{sv}");
    while (sd_bus_message_enter_container(reply, 'e', "sv") > 0) {
        const char *key, *contents;
        char type;
        sd_bus_message_read(reply, "s", &key);
        sd_bus_message_peek_type(reply, &type, &contents);
        sd_bus_message_enter_container(reply, 'v', contents);
        if (contents[0] == 'u') {
            uint32_t v;
            sd_bus_message_read_basic(reply, 'u', &v);
            if (!strcmp(key, "width"))
                iw = v;
            else if (!strcmp(key, "height"))
                ih = v;
            else if (!strcmp(key, "stride"))
                stride = v;
            else if (!strcmp(key, "format"))
                fmt = v;
        } else {
            sd_bus_message_skip(reply, contents);
        }
        sd_bus_message_exit_container(reply);
        sd_bus_message_exit_container(reply);
    }

    size_t size = (size_t)stride * ih, got = 0;
    uint8_t *raw = malloc(size);
    while (got < size) {
        ssize_t n = read(fds[0], raw + got, size - got);
        if (n <= 0)
            break;
        got += n;
    }
    if (got == size && iw && ih) {
        img = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, iw, ih);
        uint32_t *dst = (uint32_t *)cairo_image_surface_get_data(img);
        int dstride = cairo_image_surface_get_stride(img) / 4;
        for (uint32_t yy = 0; yy < ih; yy++) {
            for (uint32_t xx = 0; xx < iw; xx++) {
                uint8_t *p = raw + (size_t)yy * stride + xx * 4;
                uint32_t v;
                if (fmt >= 16) // QImage RGBX8888 / RGBA8888: bytes R G B A
                    v = 0xff000000u | p[0] << 16 | p[1] << 8 | p[2];
                else // QImage RGB32 / ARGB32: 0xAARRGGBB in native order
                    v = 0xff000000u | (*(uint32_t *)p & 0xffffff);
                dst[(size_t)yy * dstride + xx] = v;
            }
        }
        cairo_surface_mark_dirty(img);
    } else {
        fprintf(stderr, "Failed to read capture: %zu of %zu bytes\n", got, size);
    }
    free(raw);

out:
    if (fds[0] >= 0)
        close(fds[0]);
    if (fds[1] >= 0)
        close(fds[1]);
    sd_bus_message_unref(m);
    sd_bus_message_unref(reply);
    sd_bus_error_free(&err);
    sd_bus_unref(bus);
    clock_gettime(CLOCK_MONOTONIC, &t1);
    if (ms)
        *ms = (t1.tv_sec - t0.tv_sec) * 1e3 + (t1.tv_nsec - t0.tv_nsec) / 1e6;
    return img;
}

static int cmp_double(const void *a, const void *b)
{
    double x = *(const double *)a, y = *(const double *)b;
    return x < y ? -1 : x > y;
}

static void render(void)
{
    int s = win.scale, w = win.width, h = win.height, bw = w * s, bh = h * s;
    uint32_t *px;
    struct wl_buffer *buf = create_buffer(bw, bh, &px);
    memset(px, 0, (size_t)bw * bh * 4);
    cairo_surface_t *cs =
        cairo_image_surface_create_for_data((unsigned char *)px, CAIRO_FORMAT_ARGB32, bw, bh, bw * 4);
    cairo_t *cr = cairo_create(cs);
    cairo_scale(cr, s, s);
    bool glass = false;

    switch (opt.mode) {
    case MODE_WALLPAPER: {
        cairo_surface_t *img = load_png(opt.image);
        paint_cover(cr, img, w, h, 0, 0);
        cairo_surface_destroy(img);
        break;
    }
    case MODE_PATTERN:
        draw_pattern(cr, w, h);
        break;
    case MODE_PANEL:
        setup_panel_scene();
        glass = true;
        break;
    case MODE_DOCK:
        setup_dock_scene(w);
        glass = true;
        break;
    }

    if (glass) {
        cairo_surface_flush(cs);
        Backdrop bd, *bdp = NULL;
        uint32_t *bpx = NULL;
        if (opt.refract || captured) {
            cairo_surface_t *strip = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, bw, bh);
            cairo_t *c2 = cairo_create(strip);
            if (captured) {
                // pixels behind the dock, captured from KWin with our own windows hidden
                double sx = (double)bw / cairo_image_surface_get_width(captured);
                double sy = (double)bh / cairo_image_surface_get_height(captured);
                cairo_scale(c2, sx, sy);
                cairo_set_source_surface(c2, captured, 0, 0);
                cairo_paint(c2);
            } else {
                // The dock knows what is behind it: the wallpaper, cover-fit to the output,
                // and its own position (anchored to the bottom edge).
                int oh = output_logical_height();
                if (!oh) {
                    fprintf(stderr, "Failed to get output size: use --output-height\n");
                    exit(1);
                }
                cairo_surface_t *img = load_png(opt.refract);
                cairo_scale(c2, s, s);
                paint_cover(c2, img, w, oh, 0, oh - h);
                cairo_surface_destroy(img);
            }
            cairo_destroy(c2);
            cairo_surface_flush(strip);
            bpx = (uint32_t *)cairo_image_surface_get_data(strip);
            int stride = cairo_image_surface_get_stride(strip) / 4;
            box_blur(bpx, bw, bh, stride, 4 * s);
            saturate(bpx, (size_t)stride * bh, 1.5);
            bd = (Backdrop){bpx, bw, bh, stride};
            bdp = &bd;
            draw_glass(px, bw, bh, bw, s, bdp);
            cairo_surface_destroy(strip);
        } else {
            draw_glass(px, bw, bh, bw, s, NULL);
        }
        cairo_surface_mark_dirty(cs);
        if (opt.mode == MODE_PANEL)
            draw_panel_content(cr);
        else
            draw_dock_content(cr, w);
    }

    cairo_destroy(cr);
    cairo_surface_flush(cs);
    cairo_surface_destroy(cs);

    // background effect
    if (glass && win.effect) {
        if (opt.no_blur || opt.refract || captured) {
            ext_background_effect_surface_v1_set_blur_region(win.effect, NULL);
        } else {
            struct wl_region *region = wl_compositor_create_region(compositor);
            int n = build_blur_region(region, w, h, opt.band);
            ext_background_effect_surface_v1_set_blur_region(win.effect, region);
            wl_region_destroy(region);
            printf("Blur region: %d rectangles (band %d px, scale %d)\n", n, opt.band, s);
        }
    }
    // input region = glass shapes only, so clicks in the shadow go through
    if (glass && opt.mode == MODE_PANEL) {
        struct wl_region *in = wl_compositor_create_region(compositor);
        build_blur_region(in, w, h, 1);
        wl_surface_set_input_region(win.surface, in);
        wl_region_destroy(in);
    }

    wl_surface_set_buffer_scale(win.surface, s);
    wl_surface_attach(win.surface, buf, 0, 0);
    wl_surface_damage_buffer(win.surface, 0, 0, bw, bh);
    wl_surface_commit(win.surface);
    munmap(px, (size_t)bw * bh * 4);
    fflush(stdout);
}

// ---------------------------------------------------------------- listeners

static void effect_caps_ev(void *d, struct ext_background_effect_manager_v1 *m, uint32_t flags)
{
    effect_caps = flags;
}
static const struct ext_background_effect_manager_v1_listener effect_listener = {
    .capabilities = effect_caps_ev};

static void wm_ping(void *d, struct xdg_wm_base *b, uint32_t serial) { xdg_wm_base_pong(b, serial); }
static const struct xdg_wm_base_listener wm_listener = {.ping = wm_ping};

static void out_geometry(void *d, struct wl_output *o, int32_t x, int32_t y, int32_t pw, int32_t ph,
                         int32_t sp, const char *mk, const char *md, int32_t tr) {}
static void out_mode(void *d, struct wl_output *o, uint32_t flags, int32_t w, int32_t h, int32_t r)
{
    if (flags & WL_OUTPUT_MODE_CURRENT)
        output_mode_w = w, output_mode_h = h;
}
static void out_done(void *d, struct wl_output *o) {}
static void out_scale(void *d, struct wl_output *o, int32_t f) { output_scale = f; }
static void out_name(void *d, struct wl_output *o, const char *n) {}
static void out_desc(void *d, struct wl_output *o, const char *n) {}
static const struct wl_output_listener output_listener = {out_geometry, out_mode, out_done,
                                                          out_scale,    out_name, out_desc};

static void reg_global(void *d, struct wl_registry *reg, uint32_t name, const char *iface,
                       uint32_t ver)
{
    if (!strcmp(iface, wl_compositor_interface.name))
        compositor = wl_registry_bind(reg, name, &wl_compositor_interface, ver < 6 ? ver : 6);
    else if (!strcmp(iface, wl_shm_interface.name))
        shm = wl_registry_bind(reg, name, &wl_shm_interface, 1);
    else if (!strcmp(iface, xdg_wm_base_interface.name)) {
        wm_base = wl_registry_bind(reg, name, &xdg_wm_base_interface, 1);
        xdg_wm_base_add_listener(wm_base, &wm_listener, NULL);
    } else if (!strcmp(iface, zwlr_layer_shell_v1_interface.name))
        layer_shell = wl_registry_bind(reg, name, &zwlr_layer_shell_v1_interface, ver < 4 ? ver : 4);
    else if (!strcmp(iface, ext_background_effect_manager_v1_interface.name)) {
        effect_mgr = wl_registry_bind(reg, name, &ext_background_effect_manager_v1_interface, 1);
        ext_background_effect_manager_v1_add_listener(effect_mgr, &effect_listener, NULL);
    } else if (!strcmp(iface, wl_output_interface.name) && !output) {
        output = wl_registry_bind(reg, name, &wl_output_interface, ver < 4 ? ver : 4);
        wl_output_add_listener(output, &output_listener, NULL);
    }
}
static void reg_remove(void *d, struct wl_registry *r, uint32_t name) {}
static const struct wl_registry_listener reg_listener = {reg_global, reg_remove};

static void surf_enter(void *d, struct wl_surface *s, struct wl_output *o) {}
static void surf_leave(void *d, struct wl_surface *s, struct wl_output *o) {}
static void surf_pref_scale(void *d, struct wl_surface *s, int32_t f)
{
    if (f != win.scale) {
        win.scale = f;
        if (win.configured)
            render();
    }
}
static void surf_pref_transform(void *d, struct wl_surface *s, uint32_t t) {}
static const struct wl_surface_listener surface_listener = {surf_enter, surf_leave, surf_pref_scale,
                                                            surf_pref_transform};

static void xdg_surf_configure(void *d, struct xdg_surface *xs, uint32_t serial)
{
    xdg_surface_ack_configure(xs, serial);
    win.configured = true;
    render();
}
static const struct xdg_surface_listener xdg_surface_listener = {xdg_surf_configure};

static void top_configure(void *d, struct xdg_toplevel *t, int32_t w, int32_t h, struct wl_array *s) {}
static void top_close(void *d, struct xdg_toplevel *t) { win.running = false; }
static void top_bounds(void *d, struct xdg_toplevel *t, int32_t w, int32_t h) {}
static void top_caps(void *d, struct xdg_toplevel *t, struct wl_array *c) {}
static const struct xdg_toplevel_listener toplevel_listener = {top_configure, top_close, top_bounds,
                                                               top_caps};

static void layer_configure(void *d, struct zwlr_layer_surface_v1 *l, uint32_t serial, uint32_t w,
                            uint32_t h)
{
    zwlr_layer_surface_v1_ack_configure(l, serial);
    if (w)
        win.width = w;
    if (h)
        win.height = h;
    win.configured = true;
    render();
}
static void layer_closed(void *d, struct zwlr_layer_surface_v1 *l) { win.running = false; }
static const struct zwlr_layer_surface_v1_listener layer_listener = {layer_configure, layer_closed};

// ---------------------------------------------------------------- main

static void usage(void)
{
    fprintf(stderr,
            "Usage: glassdemo wallpaper FILE.png\n"
            "       glassdemo pattern\n"
            "       glassdemo panel [--dark] [--no-blur] [--no-layers] [--band N] [--no-geometry]\n"
            "       glassdemo dock  [--refract FILE.png | --capture-behind] [--dark] [--no-blur]\n"
            "                       [--no-layers]"
            " [--band N] [--output-height N]\n");
    exit(2);
}

int main(int argc, char **argv)
{
    if (argc < 2)
        usage();
    if (!strcmp(argv[1], "region") && argc >= 5) {
        // offline: rectangles needed for one W x H rounded rect of radius R
        int w = atoi(argv[2]), h = atoi(argv[3]), r = atoi(argv[4]);
        int band = argc > 5 ? atoi(argv[5]) : 1;
        nshapes = 1;
        shapes[0] = (RRect){w / 2.0, h / 2.0, w / 2.0, h / 2.0, r};
        printf("%d\n", build_blur_region(NULL, w, h, band > 0 ? band : 1));
        return 0;
    }
    if (!strcmp(argv[1], "wallpaper") && argc >= 3)
        opt.mode = MODE_WALLPAPER, opt.image = argv[2];
    else if (!strcmp(argv[1], "pattern"))
        opt.mode = MODE_PATTERN;
    else if (!strcmp(argv[1], "panel"))
        opt.mode = MODE_PANEL;
    else if (!strcmp(argv[1], "dock"))
        opt.mode = MODE_DOCK;
    else
        usage();
    for (int i = 2; i < argc; i++) {
        if (!strcmp(argv[i], "--refract") && i + 1 < argc)
            opt.refract = argv[++i];
        else if (!strcmp(argv[i], "--capture-behind"))
            opt.capture_behind = true;
        else if (!strcmp(argv[i], "--dark"))
            opt.dark = true;
        else if (!strcmp(argv[i], "--no-blur"))
            opt.no_blur = true;
        else if (!strcmp(argv[i], "--no-layers"))
            opt.no_layers = true;
        else if (!strcmp(argv[i], "--no-geometry"))
            opt.no_geometry = true;
        else if (!strcmp(argv[i], "--band") && i + 1 < argc)
            opt.band = atoi(argv[++i]) > 0 ? atoi(argv[i]) : 1;
        else if (!strcmp(argv[i], "--output-height") && i + 1 < argc)
            opt.output_height = atoi(argv[++i]);
        else if (opt.mode == MODE_WALLPAPER && i == 2)
            ;
        else
            usage();
    }

    display = wl_display_connect(NULL);
    if (!display) {
        fprintf(stderr, "Failed to connect to Wayland display\n");
        return 1;
    }
    struct wl_registry *reg = wl_display_get_registry(display);
    wl_registry_add_listener(reg, &reg_listener, NULL);
    wl_display_roundtrip(display);
    wl_display_roundtrip(display);
    if (!compositor || !shm) {
        fprintf(stderr, "Failed to find wl_compositor or wl_shm\n");
        return 1;
    }
    bool want_glass = opt.mode == MODE_PANEL || opt.mode == MODE_DOCK;
    if (want_glass) {
        if (!effect_mgr)
            printf("ext_background_effect_manager_v1: not supported\n");
        else
            printf("ext_background_effect_manager_v1: capabilities 0x%x (blur %s)\n", effect_caps,
                   effect_caps & EXT_BACKGROUND_EFFECT_MANAGER_V1_CAPABILITY_BLUR ? "yes" : "no");
    }

    win.surface = wl_compositor_create_surface(compositor);
    wl_surface_add_listener(win.surface, &surface_listener, NULL);
    if (want_glass && effect_mgr)
        win.effect = ext_background_effect_manager_v1_get_background_effect(effect_mgr, win.surface);

    if (opt.mode == MODE_PANEL) {
        if (!wm_base) {
            fprintf(stderr, "Failed to find xdg_wm_base\n");
            return 1;
        }
        win.width = PANEL_W + 2 * PANEL_M;
        win.height = PANEL_H + 12 + 56 + 2 * PANEL_M;
        win.xdg_surface = xdg_wm_base_get_xdg_surface(wm_base, win.surface);
        xdg_surface_add_listener(win.xdg_surface, &xdg_surface_listener, NULL);
        win.toplevel = xdg_surface_get_toplevel(win.xdg_surface);
        xdg_toplevel_add_listener(win.toplevel, &toplevel_listener, NULL);
        xdg_toplevel_set_title(win.toplevel, "Glass Panel");
        xdg_toplevel_set_app_id(win.toplevel, "glassdemo.panel");
        // the shadow margin is outside the window geometry
        if (!opt.no_geometry)
            xdg_surface_set_window_geometry(win.xdg_surface, PANEL_M, PANEL_M, PANEL_W,
                                            PANEL_H + 12 + 56);
        xdg_toplevel_set_min_size(win.toplevel, PANEL_W, PANEL_H + 68);
        xdg_toplevel_set_max_size(win.toplevel, PANEL_W, PANEL_H + 68);
    } else {
        if (!layer_shell) {
            fprintf(stderr, "Failed to find zwlr_layer_shell_v1\n");
            return 1;
        }
        uint32_t layer = opt.mode == MODE_WALLPAPER ? ZWLR_LAYER_SHELL_V1_LAYER_BACKGROUND
                         : opt.mode == MODE_PATTERN ? ZWLR_LAYER_SHELL_V1_LAYER_BOTTOM
                                                    : ZWLR_LAYER_SHELL_V1_LAYER_TOP;
        const char *ns = opt.mode == MODE_WALLPAPER ? "wallpaper"
                         : opt.mode == MODE_PATTERN ? "pattern"
                                                    : "dock";
        win.layer = zwlr_layer_shell_v1_get_layer_surface(layer_shell, win.surface, output, layer, ns);
        zwlr_layer_surface_v1_add_listener(win.layer, &layer_listener, NULL);
        enum zwlr_layer_surface_v1_anchor A_T = ZWLR_LAYER_SURFACE_V1_ANCHOR_TOP,
                                          A_B = ZWLR_LAYER_SURFACE_V1_ANCHOR_BOTTOM,
                                          A_L = ZWLR_LAYER_SURFACE_V1_ANCHOR_LEFT,
                                          A_R = ZWLR_LAYER_SURFACE_V1_ANCHOR_RIGHT;
        if (opt.mode == MODE_WALLPAPER) {
            zwlr_layer_surface_v1_set_anchor(win.layer, A_T | A_B | A_L | A_R);
            zwlr_layer_surface_v1_set_exclusive_zone(win.layer, -1);
        } else if (opt.mode == MODE_PATTERN) {
            zwlr_layer_surface_v1_set_anchor(win.layer, A_T | A_B | A_L);
            zwlr_layer_surface_v1_set_margin(win.layer, 60, 0, 0, 80);
            zwlr_layer_surface_v1_set_size(win.layer, 560, 0);
            zwlr_layer_surface_v1_set_exclusive_zone(win.layer, -1);
        } else {
            zwlr_layer_surface_v1_set_anchor(win.layer, A_B | A_L | A_R);
            zwlr_layer_surface_v1_set_size(win.layer, 0, DOCK_H);
            zwlr_layer_surface_v1_set_exclusive_zone(win.layer, 0);
        }
    }
    wl_surface_commit(win.surface);

    if (opt.capture_behind && opt.mode == MODE_DOCK) {
        while (!win.configured && wl_display_dispatch(display) != -1)
            ;
        wl_display_roundtrip(display);
        int oh = output_logical_height();
        int y = oh ? oh - win.height : 0;
        enum { N = 30 };
        double t[N];
        for (int i = 0; i < N; i++) {
            if (captured)
                cairo_surface_destroy(captured);
            captured = capture_behind(0, y, win.width, win.height, &t[i]);
            if (!captured)
                break;
        }
        if (captured) {
            qsort(t, N, sizeof(double), cmp_double);
            printf("CaptureArea %dx%d: median %.1f ms, min %.1f ms, max %.1f ms\n",
                   cairo_image_surface_get_width(captured), cairo_image_surface_get_height(captured),
                   t[N / 2], t[0], t[N - 1]);
            struct timespec a, b;
            clock_gettime(CLOCK_MONOTONIC, &a);
            render();
            clock_gettime(CLOCK_MONOTONIC, &b);
            printf("Client refraction pass (CPU): %.1f ms\n",
                   (b.tv_sec - a.tv_sec) * 1e3 + (b.tv_nsec - a.tv_nsec) / 1e6);
            fflush(stdout);
        }
    }

    while (win.running && wl_display_dispatch(display) != -1)
        ;
    return 0;
}
