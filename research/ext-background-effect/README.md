# Liquid Glass over the desktop with `ext-background-effect-v1` only

Can a Wayland client get the Liquid Glass look for surfaces that sit over the desktop or
other windows (docks, panels, popups, menus, translucent windows) using only
`ext-background-effect-v1` plus what it draws itself?

Tested on Fedora 45 with KWin 6.8.4 and niri 26.04 (both nested, Intel Arc iGPU), using the
proof of concept in [`poc/`](poc/). December 2026.

## Verdict

**Feasible, but only as frosted glass. Through the protocol alone it gets about half of the
look (~51/100 in section 5), and none of the refraction, which is the part that makes it
look like Liquid Glass.**

- The compositor gives a blurred and saturated backdrop inside a union of integer
  rectangles. Everything that doesn't need the backdrop pixels can be drawn by the client
  and looks right: tint, specular rim, inner glow and inner shadow, drop shadow, the shape's
  anti-aliased edge, and shapes melting together within one surface.
- What is missing is everything that needs the pixels behind: **refraction**, **adaptive
  light/dark tint**, a **chosen blur strength** (both compositors default to a heavy blur;
  Liquid Glass uses a light one), and **anti-aliased rounded blur edges** (the region is
  stair-stepped at 1 logical px).
- Workarounds for refraction:
  - **Wallpaper as a known backdrop** works well for docks and panels and costs nothing
    per frame. It is wrong whenever a window is behind the glass. That is exactly niri's
    default "xray" behaviour anyway.
  - **Capture what's behind** works on KWin 6.8 through `org.kde.KWin.ScreenShot2`
    (3–6 ms per capture). It's a privacy hole, lags one frame or more, costs power, and
    shouldn't ship.
  - Everything else needs compositor code.
- A compositor-side shader driven by a small protocol extension (shapes, refraction, a
  blur-strength hint) would get to about 95%. A draft is in
  [`proposal/ext-background-effect-v2-draft.xml`](proposal/ext-background-effect-v2-draft.xml).

| Approach | Looks like Liquid Glass | Correct over windows | Cost per frame | Ship it? |
|---|---|---|---|---|
| Blur region + client layers | ~55% (no lensing) | yes | compositor blur only | yes, as the fallback |
| + wallpaper refraction (docks/panels) | ~89% over wallpaper | **no** (shows wallpaper) | none on the client | yes, for docks/panels |
| + KWin ScreenShot2 capture-behind | ~85% (static / laggy) | yes, one frame or more late | extra composite pass + readback + D-Bus per update | no |
| Compositor shader + protocol extension | ~95% | yes | one refraction fetch on top of blur | the real answer |

## 1. What the protocol provides

Source: [`ext-background-effect-v1.xml`](poc/protocols/ext-background-effect-v1.xml),
staging, version 1 (unchanged in wayland-protocols 1.50,
[wayland.app](https://wayland.app/protocols/ext-background-effect-v1),
[gitlab](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/tree/main/staging/ext-background-effect)).

- **Capabilities**: one bitfield event, `capabilities`, sent on bind and on change. The
  only bit is `blur = 1`. When a capability goes away, the effect stops even if it was set.
  KWin delays the removal by 100 ms so that reloading effects doesn't flicker
  ([`backgroundeffect_v1.cpp`](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/wayland/backgroundeffect_v1.cpp)).
- **One object per `wl_surface`** (`get_background_effect`; a second one is a protocol error).
- **`set_blur_region(wl_region)`**: surface-local coordinates, clipped to the surface size,
  copy semantics, double-buffered on `wl_surface.commit`. A NULL region removes the effect.
  The initial region is empty.
- **Region semantics**: a `wl_region` is a union of rectangles in **integer logical
  coordinates**. There are no curves, no anti-aliasing and no sub-pixel positions. At scale 2
  a step is 2 device pixels, and at fractional scales the steps don't line up with
  device pixels.
- **Blur strength, noise, saturation**: not in the protocol ("The blur algorithm is subject
  to compositor policies"). The client can't pick anything.

### What KWin 6.8.4 renders

Source: [`plugins/blur/blur.cpp`](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/blur/blur.cpp).

- **Algorithm**: dual-Kawase (downsample/upsample) blur, then a colour matrix, then additive
  noise. The global settings
  ([`blur.kcfg`](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/blur/blur.kcfg)):
  - `BlurStrength`: 1–15, default **15**, which is 4 downsample iterations (1/16) with
    offset 8, the heaviest setting.
  - `NoiseStrength`: default 5 (random 0–5/255).
  - `Saturation`: default **150%**. This is a built-in vibrancy boost, the same 1.5× that
    Liquid Glass uses.
- **Strength**: global only. No per-window strength.
- **Corner rounding**: only from `Window::borderRadius()`, which is set **only for
  server-side-decorated windows**, from the decoration's radius
  ([`window.cpp:2726`](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/window.cpp#L2726),
  [`blur.cpp:802`](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/blur/blur.cpp#L802)).
  It is an SDF rounded box over the whole frame geometry, with AA (`onscreen_rounded.frag`).
  CSD windows, layer surfaces (docks, panels) and popups get the **exact rectangles, not
  anti-aliased**.
- **Clipping**: the region is intersected with the window's contents rect (its window
  geometry), so blur never goes outside the window geometry
  ([`blur.cpp:468`](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/blur/blur.cpp#L468)).
- **Coordinate bug (found here)**: KWin reads the region relative to the **window
  geometry**, not the `wl_surface` origin as the protocol requires. Lines 468 and 574
  translate by the frame position, not the buffer position. A CSD toplevel that calls
  `xdg_surface.set_window_geometry(40, 40, …)` to leave room for a client-drawn shadow gets
  its blur shifted by +40,+40 and clipped:
  - Shifted: [kwin-blur-and-layers.jpg](screenshots/kwin-blur-and-layers.jpg).
  - Without window geometry the blur lines up:
    [kwin-panel-no-window-geometry.jpg](screenshots/kwin-panel-no-window-geometry.jpg).
  - Layer surfaces aren't affected.
  - niri does this correctly.
  - VLC already compensates for this KWin behaviour
    ([videolan/vlc@366474b5](https://code.videolan.org/videolan/vlc/-/commit/366474b5675b8864df1b3bf4e9b064ce6a2b2686)).
  - Worth filing upstream.
- **Subsurfaces**: regions on subsurfaces are accepted and ignored. Only `w->surface()`, the
  main surface, is read (blur.cpp:298).
- **Legacy protocols are gone**: `org_kde_kwin_blur`
  ([7f9e0aa1](https://invent.kde.org/plasma/kwin/-/commit/7f9e0aa1cd2c2ab4fea1097800893b6f780089eb))
  and `org_kde_kwin_contrast`
  ([21f9e7d8](https://invent.kde.org/plasma/kwin/-/commit/21f9e7d89d8431b1bdbdde155f361d2353a9d283))
  were removed in Plasma 6.7 (first in v6.6.90). `ext-background-effect` is the only client-facing blur API
  left, and the contrast/tint parameters that the contrast protocol had are gone with it.

### What niri 26.04 renders

Sources:
- [`render_helpers/background_effect.rs`](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/src/render_helpers/background_effect.rs)
- [`handlers/background_effect.rs`](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/src/handlers/background_effect.rs)
- [wiki: Window Effects](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/docs/wiki/Window-Effects.md)

What it does:
- **Algorithm and settings**: Kawase-style blur. The global `blur {}` defaults are passes 3,
  offset 3, noise 0.02 and **saturation 1.5**. Window and layer rules can override noise,
  saturation, blur on/off and xray, but not the strength.
- **Xray is the default**. When a surface has any background effect, niri blurs **only the
  wallpaper (background layer)** and ignores windows and bottom-layer surfaces in between,
  because that blur is computed once and reused. Popups default to non-xray. Non-xray is
  marked experimental: it disappears during open/close animations.
  - [niri-xray-on.jpg](screenshots/niri-xray-on.jpg): the glass over the test window shows
    the wallpaper.
  - [niri-xray-off.jpg](screenshots/niri-xray-off.jpg): the test window is blurred.
- **Shape**: the blur follows the region **exactly** (converted to non-overlapping rects).
  `geometry-corner-radius` rounding applies only to rule-enabled blur, or with
  `clip-to-geometry`. So client regions get stair-steps and no AA, same as on KWin
  ([corners-niri-1x.png](screenshots/corners-niri-1x.png)).
- **Coordinates**: surface-local, correctly offset by the window geometry.
- **Surfaces**: toplevels, layer surfaces and popups. **Subsurfaces are not supported**
  (wiki).
- niri 26.04 offers `wlr-screencopy` to any client that isn't in a security context. It has
  no `ext-image-copy-capture`.

GNOME/Mutter 51 also implements the protocol
([Phoronix](https://phoronix.com/news/GNOME-Mutter-Background-Blur)). It was not tested here.

## 2. What the client can add on top of compositor blur

The PoC draws all layers per pixel from one SDF (rounded rects, smooth-min union). They are
computed once per configure or scale change, so a static glass surface costs the client
nothing per frame. See `draw_glass()` in [`poc/glassdemo.c`](poc/glassdemo.c).

| Element | Client-drawable? | Notes |
|---|---|---|
| Tint (light/dark) | **yes** | Translucent fill. Static per theme: it can't adapt to the backdrop's luminance without seeing it. |
| Vibrancy (saturation) | **compositor gives it** | KWin 150%, niri 1.5 by default. Global, not per surface, can't be requested. The client can't change saturation of pixels it doesn't see. |
| Specular rim | **yes** | Fresnel-like edge highlight from a light direction, anti-aliased by the client. Also hides the region's stair-steps. |
| Inner glow / inner shadow | **yes** | Bands along the inside of the edge, from the SDF distance. |
| Drop shadow | **yes**, with a caveat | Drawn in a margin outside the shape. On KWin the margin must not be outside the window geometry of a CSD toplevel (see the coordinate bug), or the region must be pre-shifted. Layer surfaces are fine. |
| Rounded corners | **approximated** | Stair-stepped rects. See below. |
| Shapes blending together | **yes, within one surface** | The region is built from the smooth-min SDF, so blobs melt together, and the blur follows (e.g. the two buttons under the panel in [kwin-panel-no-window-geometry.jpg](screenshots/kwin-panel-no-window-geometry.jpg)). Shapes on different surfaces can't blend. |
| Blur strength | **no** | Fixed by the compositor. Both defaults are much heavier than Liquid Glass. |
| Refraction, chromatic aberration | **no** | Needs the backdrop. See section 3. |
| Adaptive tint | **no** | Needs the backdrop luminance. |

**Stair-stepped corners.** The PoC builds the region per logical row: it takes the spans
whose pixel centres are inside the SDF, then merges identical consecutive rows
(`build_blur_region()`). Rectangle counts:

| Shape | Rectangles |
|---|---|
| Dock bar, 640×84, r = 30 | 35 |
| Panel 360×200 r = 28 + two round buttons with smooth union | 134 |
| Dock with 8 px row bands | 7 |
| Panel with 8 px row bands | 18 |

A rounded rect needs about 1.2 × r rectangles: one per distinct span. Rectangle count isn't
a cost problem; both compositors handle hundreds.

How it looks:
- 1x ([corners-kwin-1x.png](screenshots/corners-kwin-1x.png)):
  - Blur + layers (left): the steps are invisible because the client's 1.5 px anti-aliased
    rim covers them.
  - Blur only (middle): small steps, acceptable.
  - 8 px bands (right): visible notches where unblurred background shows through, and blur
    sticking out past the curve. Not acceptable.
- 2x ([corners-kwin-2x.png](screenshots/corners-kwin-2x.png)):
  - Steps are 2 device px. Visible as jaggies with blur only, mostly hidden by the rim.
  - Same issue as [KDE bug 453229](https://bugs.kde.org/show_bug.cgi?id=453229).
  - At fractional scales it gets worse, since steps fall between device pixels.

**Verdict for corners**: use 1 px rows plus a client-drawn anti-aliased rim and it's fine.
The remaining error is up to half a logical pixel of blur along the curve.

**Several glass shapes.** Subsurfaces with their own regions **don't work**: KWin ignores
them, and niri doesn't support them. Put all shapes into one surface's region instead.
`wl_region` handles disjoint rects, and the PoC panel does exactly that.

## 3. Refraction workarounds

Refraction needs the pixels behind the glass, and Wayland deliberately doesn't give them to
clients.

### 3a. Wallpaper as a known backdrop: recommended for docks and panels

The dock loads the wallpaper itself, cover-fits it to the output, crops its own rectangle
(it knows its position from its layer-shell anchors), then does the rest on the CPU:
- a light blur (3× box, 4 px per scale),
- 1.5× saturation,
- per-pixel refraction with a convex squircle bezel and Snell's law (n = 1.5, 18 px bezel,
  after [kube.io](https://kube.io/blog/liquid-glass-css-svg)),
- then the same tint, rim and shadow layers.

It requests no compositor blur, because its pixels are opaque. Screenshots:
[kwin-dock-wallpaper-refraction.jpg](screenshots/kwin-dock-wallpaper-refraction.jpg) and
row 2 of [dock-comparison.png](screenshots/dock-comparison.png).

- **Look**: real lensing at the rim (the cup edges bend into the dock), a light blur,
  colours that stay saturated. This is the closest to Liquid Glass of all variants.
- **Correctness**: wrong whenever a window is behind the glass. The left half of the dock
  shows wallpaper where the test window is. That's acceptable for docks and panels with an
  exclusive zone. It's not acceptable for popups or translucent windows. It is exactly
  niri's default xray behaviour (compare rows 2 and 4 of
  [dock-comparison.png](screenshots/dock-comparison.png)).
- **Knowing the wallpaper**: there is no protocol for it.
  - Plasma: the path is in `plasma-org.kde.plasma.desktop-appletsrc`, but slideshows, fill
    modes and per-screen settings have to be tracked.
  - niri: the wallpaper comes from any tool (swaybg, swww, …).
  - Works best when the **same process draws both wallpaper and panels**, like plasmashell
    does.
- **Power and latency**: zero per frame. The work is redone only when the wallpaper, size
  or scale changes. CPU time in the PoC (naïve per-pixel C with numerical SDF normals over
  the whole dock surface): 13 ms at 1x, 64 ms at 2x, once. A GPU pass would take under a
  millisecond.
- **Security**: none. It only reads a file the user chose.

### 3b. Capture the area behind: works on KWin 6.8, don't ship it

- **KWin**: no `wlr-screencopy` or `ext-image-copy-capture` (checked with `wayland-info`).
  But `org.kde.KWin.ScreenShot2` on the session bus:
  - Is callable by any unsandboxed process since the `X-KDE-DBUS-Restricted-Interfaces`
    check was dropped
    ([0ea31ae7](https://invent.kde.org/plasma/kwin/-/commit/0ea31ae72eb052cb9c9cc508318fc3f0f329ed53),
    first in v6.7.90, i.e. Plasma 6.8).
  - `CaptureArea` hides the **caller's own windows** by default (`hide-caller-windows`,
    matched by PID).
  - So a dock can read exactly what is behind itself, without a feedback loop. `dock
    --capture-behind` does this with sd-bus and then refracts the result.
  - Result: [kwin-dock-capture-behind.jpg](screenshots/kwin-dock-capture-behind.jpg) and
    row 3 of [dock-comparison.png](screenshots/dock-comparison.png). It shows true
    refraction of the window behind the dock.
  - **Latency**: `CaptureArea` of the dock surface takes **3.4 ms median at 1x
    (1280×120)** and **5.6 ms at 2x (2560×240)**, measured from the client over 30 calls.
- **niri**: `wlr-screencopy` (`grim -g`) took about 11 ms per capture including process
  start. It captures the client itself too, so the glass would refract its own previous
  frame (feedback loop) unless it hides itself first, which flickers.
- **Portal** (`org.freedesktop.portal.ScreenCast` / `Screenshot`): needs a user dialog,
  gives a PipeWire stream, and has no "exclude me". Not usable for a dock.
- **Judgement**:
  - Security: it reads other applications' pixels (password fields, private chats) for
    cosmetics.
  - Robustness: it depends on a KDE policy that may tighten again. Flatpak apps can't
    reach it.
  - Latency: always at least one frame behind and not synchronised with the compositor's
    repaint, so dragging a window under the glass lags.
  - Power: each update is an extra offscreen composite of that area, a GPU→CPU readback, a
    D-Bus round trip, a client-side blur and a buffer upload. At 60 Hz that is the opposite
    of what an iGPU needs.
  - Fine as a demo, wrong as a design.

### 3c. KWin-specific hooks

- **KWin scripts (JS/QML)**: can move and resize windows and read properties, but they
  can't add shaders that sample the backdrop.
- **C++ effects** can do anything (Better Blur DX and kwin-effects-glass already refract),
  but that is compositor code, and it must be rebuilt for every KWin release.
- The only question is how a client tells such an effect its shapes and material without a
  protocol. Options, all hacks:
  - window-rule-style matching by app id (what Better Blur DX does),
  - a D-Bus interface exported by the effect, keyed by window UUID or PID,
  - abusing `xdg-toplevel-tag-v1` tags.
- **`org_kde_kwin_blur` / `org_kde_kwin_contrast`**: removed in Plasma 6.7. Even when they
  existed, they had only a region, plus contrast, intensity, saturation and frost colour. No
  shapes, no refraction.

### 3d. Other options considered

- **Make the glass surface itself the backdrop owner.** A shell that draws the wallpaper
  layer and the dock in one process (plasmashell, a custom layer-shell shell) is 3a done
  properly: it always knows the wallpaper.
- **Fake refraction from the client's own content.** Bending the dock's own icons near the
  rim is possible but isn't refraction of the backdrop. It's the in-app case (layer 1), which
  the Qt Quick item already covers.
- **Bigger buffer than the glass, drawn with `wp_viewporter`.** Doesn't help: the client
  still can't see behind itself.

## 4. Proof of concept

[`poc/`](poc/) is plain `wayland-client` + cairo + sd-bus, with no toolkit. It is a single
binary with four modes: `wallpaper`, `pattern` (stands in for another window), `panel`
(xdg_toplevel quick-settings popup plus two merging round buttons) and `dock` (layer-shell).

```sh
cd poc && make
./run_kwin.sh WALLPAPER.png OUT 1     # nested KWin, scale 1 (also 2)
./run_niri.sh WALLPAPER.png OUT true  # nested niri inside headless KWin; xray on (or false)
./build/glassdemo region 640 84 30    # rectangles for a 640x84 r=30 rounded rect
```

- `run_kwin.sh` starts `kwin_wayland --virtual` with its own D-Bus session and config (no
  changes to the user's setup). The scale is set with `kscreen-doctor`, because
  `--virtual` ignores `--scale`. Screenshots come from `kwin_capture.py` (ScreenShot2).
- `run_niri.sh` runs niri's winit backend inside a headless KWin and captures with `grim`.
  The config is [`poc/niri-test.kdl`](poc/niri-test.kdl).
- Options: `--dark`, `--no-layers` (blur only), `--no-blur`, `--band N`, `--no-geometry`,
  `--refract FILE.png`, `--capture-behind` (KWin).
- The wallpaper in the screenshots is "Colorful Cups" by Dmitri Popov, from KDE's
  [plasma-workspace-wallpapers](https://invent.kde.org/plasma/plasma-workspace-wallpapers)
  (LGPL-3.0; `/usr/share/wallpapers/ColorfulCups`). The image file isn't included in the
  repository.

Screenshots, all 1280×800 unless noted:

| File | Shows |
|---|---|
| [kwin-blur-and-layers.jpg](screenshots/kwin-blur-and-layers.jpg) | KWin blur + client layers. Panel blur shifted by the window-geometry bug, dock correct. |
| [kwin-blur-only.jpg](screenshots/kwin-blur-only.jpg) | What the protocol gives without client layers. |
| [kwin-dark.jpg](screenshots/kwin-dark.jpg) | Dark tint. |
| [kwin-panel-no-window-geometry.jpg](screenshots/kwin-panel-no-window-geometry.jpg) | Panel without `set_window_geometry`: blur aligned, blobs merged. |
| [kwin-dock-wallpaper-refraction.jpg](screenshots/kwin-dock-wallpaper-refraction.jpg) | Dock refracting the known wallpaper. |
| [kwin-dock-capture-behind.jpg](screenshots/kwin-dock-capture-behind.jpg) | Dock refracting pixels captured through ScreenShot2. |
| [niri-xray-on.jpg](screenshots/niri-xray-on.jpg), [niri-xray-off.jpg](screenshots/niri-xray-off.jpg) | niri default (wallpaper only) vs real backdrop blur. |
| [corners-kwin-1x.png](screenshots/corners-kwin-1x.png), [corners-kwin-2x.png](screenshots/corners-kwin-2x.png), [corners-niri-1x.png](screenshots/corners-niri-1x.png) | Dock corner zoomed. Left to right: blur + layers, blur only, 8 px bands (niri: first two). |
| [dock-comparison.png](screenshots/dock-comparison.png) | Top to bottom: KWin blur + layers, wallpaper refraction, capture-behind (KWin 2x crops), niri xray. |

## 5. How close it gets, and what a protocol would need

Rough scoring against the pipeline in [docs/research.md](../../docs/research.md). Weights
are a judgement of how much each element contributes to the look.

| Element | Weight | Protocol + client layers | + wallpaper refraction (over wallpaper) | Compositor shader + extension |
|---|---|---|---|---|
| Refraction at the rim | 30 | 0 | 25 | 28 |
| Light blur | 15 | 7 (too heavy, not choosable) | 14 | 14 |
| Shape, AA edge | 10 | 8 | 9 | 10 |
| Saturation / vibrancy | 10 | 8 (global 1.5×) | 10 | 10 |
| Adaptive tint | 5 | 1 | 4 | 4 |
| Rim, inner glow and shadow | 15 | 15 | 15 | 15 |
| Drop shadow | 5 | 5 | 5 | 5 |
| Shape blending | 10 | 7 (one surface only) | 7 | 9 |
| **Total** | 100 | **~51** | **~89 (wrong over windows)** | **~95** |

The protocol + client approach is a good **fallback**. With it, glass surfaces over the
desktop are recognisably frosted glass with the right edge treatment. A dock or panel over
the wallpaper can get most of the way with client-side wallpaper refraction. Popups, menus
and translucent windows can't: they need the compositor.

### Minimal protocol extension

The sketch is in
[`proposal/ext-background-effect-v2-draft.xml`](proposal/ext-background-effect-v2-draft.xml).
It is a backward-compatible version 2 of the same protocol, so clients keep the v1 region as
a fallback. Each addition maps to a gap found above:

1. **Shapes**: `set_shapes(blend_radius)` + `add_rounded_rect(x, y, w, h, 4 radii)`.
   - Coordinates are `wl_fixed`, so sub-pixel and fractional scales work.
   - Gives anti-aliased edges and capsules (radius = h/2), and replaces the 35–134
     rectangle regions.
   - `blend_radius` is the smooth-min union, so shapes melt together inside the compositor.
2. **Refraction capability**: `set_refraction(bezel_width, strength)`. The profile depends
   only on the distance from the edge, so the compositor can use a 1D LUT and one extra
   texture fetch. The exact profile, chromatic aberration and clamping are compositor
   policy, which keeps the protocol small and lets each desktop keep its own look.
3. **Blur strength hint**: an enum (`default` / `light` / `strong`), not a radius, so it
   stays a policy hint, in the spirit of the v1 wording.
4. **Clarifications**:
   - coordinates are surface-local, not window-geometry-relative (fixes the KWin
     divergence);
   - subsurfaces are allowed (both compositors skip them today).

Deliberately left out:
- **Tint, rim, glow and shadows**: the client draws them correctly already.
- **Adaptive tint**: it would leak backdrop luminance, or would need a tint colour pair
  the compositor chooses between. That's a candidate for a later version once two
  compositors want it.
- **Smooth blending across surfaces**: needs a group id across surfaces. That's a later
  version too.

To propose it upstream, it needs implementations in two compositors (KWin effect, niri)
and one toolkit (the Qt Quick module in this repo). This matches plan C in
`docs/research.md`.

## Sources

- Protocol:
  [ext-background-effect-v1 (wayland.app)](https://wayland.app/protocols/ext-background-effect-v1),
  [wayland-protocols staging](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/tree/main/staging/ext-background-effect)
- KWin v6.8.4:
  [blur.cpp](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/blur/blur.cpp),
  [onscreen_rounded.frag](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/blur/shaders/onscreen_rounded.frag),
  [blur.kcfg](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/blur/blur.kcfg),
  [backgroundeffect_v1.cpp](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/wayland/backgroundeffect_v1.cpp),
  [screenshotdbusinterface2.cpp](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/screenshot/screenshotdbusinterface2.cpp),
  [org.kde.KWin.ScreenShot2.xml](https://invent.kde.org/plasma/kwin/-/blob/v6.8.4/src/plugins/screenshot/org.kde.KWin.ScreenShot2.xml)
- KWin commits:
  [remove kde blur protocol](https://invent.kde.org/plasma/kwin/-/commit/7f9e0aa1cd2c2ab4fea1097800893b6f780089eb),
  [drop contrast protocol](https://invent.kde.org/plasma/kwin/-/commit/21f9e7d89d8431b1bdbdde155f361d2353a9d283),
  [ScreenShot2: drop X-KDE-DBUS-Restricted-Interfaces](https://invent.kde.org/plasma/kwin/-/commit/0ea31ae72eb052cb9c9cc508318fc3f0f329ed53),
  [support ext-background-effect-v1](https://invent.kde.org/plasma/kwin/-/commit/cd944f184ace3a07daf3b83d324c151e57b88fbd)
- niri 26.04 (8ed0da44):
  [background_effect.rs](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/src/render_helpers/background_effect.rs),
  [handlers/background_effect.rs](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/src/handlers/background_effect.rs),
  [Window-Effects wiki](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/docs/wiki/Window-Effects.md),
  [Layer rules wiki](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/docs/wiki/Configuration:-Layer-Rules.md),
  [blur defaults](https://github.com/niri-wm/niri/blob/8ed0da44d974c32c6877d2f4630c314da0717ecb/niri-config/src/appearance.rs)
- Bugs and related:
  [KDE 453229 blocky blur corners on HiDPI](https://bugs.kde.org/show_bug.cgi?id=453229),
  [KDE 482294 blur region offset by titlebar](https://bugs.kde.org/show_bug.cgi?id=482294),
  [KDE 422202 blur bigger than GTK3 window](https://bugs.kde.org/show_bug.cgi?id=422202),
  [VLC: consider CSD shadows when requesting blur](https://code.videolan.org/videolan/vlc/-/commit/366474b5675b8864df1b3bf4e9b064ce6a2b2686)
- Refraction model: [kube.io, Liquid Glass in the browser](https://kube.io/blog/liquid-glass-css-svg)
- [GNOME lands ext-background-effect (Phoronix)](https://phoronix.com/news/GNOME-Mutter-Background-Blur)
