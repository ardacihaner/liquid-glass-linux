# Liquid Glass on Linux: research notes

Status as of December 2026. Machine checked: Fedora 45, KWin 6.8.4, niri, Qt 6.12.1, GTK 4.24 /
libadwaita 1.10, Intel Arc 130T/140T (iGPU, so power use matters).

## 1. What the effect actually is

Apple has never published the shader. The reimplementations people have built (Prismal, kube.io,
Kyant's Android library) all arrive at roughly the same pipeline, done per pixel for each glass
shape:

| Stage | What it does | Cost |
|---|---|---|
| Shape (SDF) | Signed distance to a rounded rect or capsule. Gives the mask, and when smoothed, a height field. Two shapes that sit close together blend (smooth-min), which is how buttons "melt" into each other. | trivial |
| Refraction (lensing) | A convex bezel profile and Snell's law give a UV offset that depends **only on distance from the edge**, so the profile can be computed once as a 1D LUT. The centre stays undistorted and the rim bends the backdrop inward. | 1 extra texture fetch |
| Blur | A light frosted blur of the backdrop. Much weaker than the old "vibrancy" blur. | **the main cost** (dual-Kawase, downsampled) |
| Vibrancy / tint | Saturation boost (~1.5x), plus a tint that switches light/dark depending on the luminance underneath. | trivial |
| Specular rim | A Fresnel-like highlight along the edge, lit from a light direction (on iOS it follows device tilt). Inner shadow and drop shadow. | trivial |
| Chromatic aberration | Optional: R/G/B sampled at slightly different refraction offsets near the rim. | 2 extra fetches |

The key point is that **refraction is cheap and blur is expensive**. A good implementation keeps
the blur small and downsampled, repaints only damaged regions, and caches the result while the
backdrop doesn't change. The GNOME extension that dropped a laptop battery from 59% to 38% shows
what happens when this isn't done.

## 2. The real problem on Linux: who can see the pixels behind

On macOS the window server renders the glass (backdrop layers), so an app never reads other
apps' pixels. Wayland works the same way by design: **a client cannot sample what is behind its
own window.** That splits the work into two layers:

1. **Glass over the app's own content**: toolbars, sidebars, tab bars and floating buttons over a
   scrolling list. Most of the macOS 26 look is this kind, and **the toolkit can do it alone.**
2. **Glass over the desktop or other windows**: the dock, panel, menus, popups and translucent
   windows. **Only the compositor can do this.** The client can only *ask* for it, through a
   protocol.

So a new toolkit doesn't remove the hard part. Layer 2 needs compositor work whatever the
toolkit is.

## 3. What exists today

### Compositor side

| Project | Notes |
|---|---|
| [Better Blur DX](https://github.com/xarblu/kwin-effects-better-blur-dx) (KWin) | Blur fork with refraction (bulge and concave-lens modes), edge size, corner radius, chromatic aberration. Supports Plasma 6.5/6.6, must be rebuilt for every KWin version, and **6.8 is not listed**. |
| [kwin-effects-glass](https://github.com/4v3ngR/kwin-effects-glass) (KWin) | Plasma 6 blur fork with a refraction shader, X11 + Wayland, packaged for Fedora/Arch/openSUSE. |
| [kwin-effects-forceblur](https://github.com/taj-ny/kwin-effects-forceblur) (KWin) | Blur on any window. Refraction was added by a PR. |
| [hyprglass](https://github.com/hyprnux), hyprliquid (Hyprland) | Blur + lens + refraction on transparent windows. The plugin API can't reach layer surfaces (bars, panels). |
| [GNOME Shell Liquid Glass ext.](https://www.omgubuntu.co.uk/2026/09/liquid-glass-gnome-shell) | Per-pixel refraction on GNOME 50, heavy on power, written largely by AI. |
| [Blur my Shell](https://github.com/aunetx/blur-my-shell) | Is adding a refraction "pipeline" effect (Snell-style edge profile). |
| niri 26.04 | Now has blur and `ext-background-effect-v1`. No refraction yet, but it is Rust/smithay. |

There is **no upstream refraction** in KWin, Mutter or any wlroots compositor yet.

### Protocol

[`ext-background-effect-v1`](https://wayland.app/protocols/ext-background-effect-v1) (staging,
wayland-protocols 1.45) is the successor to `org_kde_kwin_blur`. KDE (Plasma 6.7), GNOME 51
(Mutter) and niri support it. Its limits for glass:

- The only capability is **blur**. There are no refraction or material parameters.
- The region is a `wl_region`, which is a union of **rectangles**, so rounded corners and capsule
  shapes can't be described. Compositors guess the corner radius.
- There is no way to describe several shapes that should blend into each other.

No glass or material protocol has been proposed so far.

### Toolkit side

| Toolkit | In-app glass (layer 1) | Notes |
|---|---|---|
| **Qt Quick (QML)** | **Yes, best option.** `ShaderEffect` + `ShaderEffectSource`/`layer.effect` over RHI (Vulkan/GL), shaders precompiled to `.qsb`, `MultiEffect` for blur. | A [FluentUI QML `LiquidGlass`](https://zhuzichu520.github.io/qml-fluentui-controls-liquidglass.html) type already exists. Qt says it is ["looking into how to best enable the liquid glass effect"](https://www.qt.io/blog/qt-on-macos-26-tahoe) but hasn't shipped it. Qt 6.11 added **StyleKit** (tech preview) for styling Controls. |
| Qt Widgets | Poor | QPainter raster. Only possible by hosting a `QRhiWidget` or QML island. |
| KDE Union | n/a | The new CSS-based style engine (preview in 6.7, QtWidgets support aimed at 6.8). It could eventually carry a "glass" material, but has none now. |
| GTK 4 | **Effectively closed** | `GskGLShader` is deprecated (4.16+) and the new renderers ignore it. It would need a new upstream GSK node. |
| Flutter | Linux unsupported | `liquid_glass_renderer` needs Impeller, which is not available on Linux. |
| egui, Makepad, rust-glass | Experiments | `egui_glass` renders the backdrop offscreen and refracts it. Useful as reference only. |

## 4. Options

**A. KWin theme kit (fastest, Plasma only).** Use Better Blur DX or kwin-effects-glass, add a
floating dock panel, Klassy/Aurorae decorations, the global menu and a Kvantum/Union theme. Gives
a convincing look in a weekend. The downsides: plugins break on every Plasma release, the shapes
are guessed, and it's a theme, not a platform.

**B. Qt Quick glass module (in-app, works everywhere Qt runs).** A `LiquidGlass {}` QML item:
SDF rounded rect/capsule, a 1D bezel LUT, a downsampled blur of a `ShaderEffectSource` of the
sibling content, tint, rim highlight and smooth-min merging inside a `GlassGroup`. Then a QQC2
style (or StyleKit) that uses it for toolbars, tab bars and buttons. No compositor needed for
layer 1.

**C. Shared shader + compositor + protocol (the real platform answer).**
- One GLSL core (`glass.glsl`) compiled for Qt (`.qsb`) **and** for compositors (GLES), so in-app
  and desktop glass look identical.
- A small protocol, prototyped as `xx-glass-v1`: per surface, a list of rounded rects or capsules
  (with radius) plus material parameters (refraction strength, blur, tint mode), and group ids
  for blending. Later proposed upstream as an extension of `ext-background-effect` (a `refraction`
  capability and a rounded-rect shape).
- Compositor implementations: a KWin effect (C++) for Plasma, and niri or another
  smithay-based compositor (Rust).
- The Qt module from B sends the protocol for windows, panels and popups, and renders in-app
  glass itself.

**D. A brand-new toolkit.** Not recommended. It doesn't solve layer 2, and it costs years of work
on text, accessibility, IME and widgets. Qt Quick already gives a GPU scene graph with custom
shaders.

## 5. Recommendation

**B first, designed so that C follows.**

1. Write the glass shader as a standalone core and a QML `LiquidGlass` item, with a demo app
   (a scrolling photo grid under a floating toolbar and tab bar). Measure GPU time and power on the
   Arc iGPU.
2. Port the same core to a KWin effect that reads shapes from an `xx-glass-v1` protocol (with a
   fallback to `ext-background-effect` regions + a fixed radius). Use it for a Plasma dock and
   panel.
3. Add the same protocol to niri (Rust), then write it up as a wayland-protocols proposal with two
   compositors and one toolkit implementing it.

Open questions:
- Target Plasma only, or Plasma + niri from the start?
- Look: as close to Apple's look as possible, or an original glass material built with the
  same technique?
- Qt Widgets applications: ignore them, or only give them compositor glass (layer 2)?

## Sources

- Apple, [Meet Liquid Glass (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/219/)
- [Prismal TECHNICAL.md](https://raw.githubusercontent.com/styropyr0/Prismal/master/TECHNICAL.md): SDF / height field / Fresnel pipeline
- [kube.io: Liquid Glass in the browser](https://kube.io/blog/liquid-glass-css-svg): bezel profile + Snell displacement map
- [Kyant backdrop docs](https://kyant.gitbook.io/backdrop/api/backdrop-effects): lens and vibrancy parameters
- [OSnews: KWin gets Liquid Glass effects](https://www.osnews.com/story/143046/kwin-gets-liquid-glass-effects-only-apple-can-make/)
- [Better Blur DX refraction](https://www.mintlify.com/xarblu/kwin-effects-better-blur-dx/features/refraction)
- [hyprglass issue on layer surfaces](https://github.com/hyprnux/hyprglass/issues/6)
- [Blur my Shell refraction (UbuntuHandbook)](https://ubuntuhandbook.org/index.php/2026/07/blur-my-shell-menus-osd-popups/)
- [GNOME lands ext-background-effect (Phoronix)](https://phoronix.com/news/GNOME-Mutter-Background-Blur)
- [niri 26.04 blur (Neowin)](https://www.neowin.net/news/niri-2604-lands-with-long-awaited-blur-support/)
- [Wayland Protocols 1.45 (Phoronix)](https://phoronix.com/news/Wayland-Protocols-1.45)
- [Qt ShaderEffect docs](https://doc.qt.io/qt-6/qml-qtquick-shadereffect.html), [What's new in Qt 6.11](https://doc.qt.io/qt-6/whatsnew611.html)
- [Union summer 2026 update](https://planet.kde.org/arjen-hiemstra-2026-08-05-union-summer-2026-update/), [Union QtWidgets (Phoronix)](https://www.phoronix.com/news/KDE-Union-QtWidgets)
- [GTK GL shader nodes](https://blogs.gnome.org/mclasen/?p=1725), [Flutter liquid_glass_renderer](https://pub.dev/documentation/liquid_glass_renderer/latest/)
- [egui_glass](https://docs.rs/egui_glass)
