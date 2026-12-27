<img src="assets/icon.svg" width="64" height="64" alt="">

# liquid-glass-linux

GPU-rendered liquid glass for Qt Quick on Linux: refraction along a curved rim, frost, vibrancy,
an adaptive tint, specular light and shapes that melt into each other. Content on the glass
(labels, symbolic icons) switches between light and dark with the backdrop.

This covers glass **over the application's own content** (toolbars, tab bars, panels and buttons
floating over a scrolling view). Glass over the desktop and other windows needs the compositor;
see [docs/research.md](docs/research.md) and
[research/ext-background-effect/](research/ext-background-effect/README.md).

<p align="center">
  <img src="docs/screenshots/gallery.png" width="880"
       alt="Photo gallery with a glass tab bar, a glass search button, glass toolbar buttons and a glass lens over the photos">
</p>

## Screenshots

`liquidglass-catalog`, the component catalog laid out as in macOS 26:

<table>
  <tr>
    <td><img src="docs/screenshots/catalog-glass.png" alt="Glass Controls page: glass and prominent buttons, a glass tab bar and search button over a picture, next to a floating glass sidebar"></td>
    <td><img src="docs/screenshots/catalog-materials-dark.png" alt="Materials page in dark mode: a regular and a clear glass lens refracting text and a picture"></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/catalog-sheet.png" alt="Sheet with a form: text field, pop-up buttons, switch and Cancel and Add buttons"></td>
    <td><img src="docs/screenshots/catalog-lists-dark.png" alt="Lists page in dark mode: grouped list with icons and switches, and a selectable list"></td>
  </tr>
</table>

All screenshots come from `scripts/readme-screenshots.sh`.

## Build and run

Needs Qt 6.5 or later (Quick, QuickControls2, Widgets) and its `qsb` tool. On Fedora that means
`qt6-qtdeclarative-devel`, `qt6-qtbase-devel` and `qt6-qtshadertools`.

```sh
cmake -S . -B build -G Ninja
cmake --build build
build/bin/liquidglass-gallery              # images from /usr/share/wallpapers
build/bin/liquidglass-gallery --images ~/Pictures --animate
build/bin/liquidglass-controls             # the Qt Quick Controls style
build/bin/liquidglass-controls --dark --open menu      # or combo, dialog
build/bin/liquidglass-catalog              # Apple HIG components, page by page
```

`liquidglass-catalog` is a test application laid out as in macOS 26, with a floating glass
sidebar and glass toolbar controls over content that scrolls beneath them. Its pages cover the
glass material (every `GlassMaterial` parameter on a slider, regular and clear lenses), glass
buttons, tab bars and merging toolbars, buttons, toggles, sliders and progress, text fields,
menus, lists and tables, alerts, sheets and popovers, typography and colour. For tests:
`--page NAME` (`materials`, `glass`, `buttons`, `toggles`, `sliders`, `text`, `menus`, `lists`,
`alerts`, `typography`, `color`), `--appearance light|dark`, `--open alert|sheet|popover|menu`,
`--grab FILE`. Ctrl+F searches the pages, Ctrl+Up and Ctrl+Down switch them.

`--grab FILE [--delay MS]` saves a screenshot and quits. `--scroll PX` and `--gap PX` set the
initial scroll position and the gap between the tab bar and the search button. The glass needs a
GPU scene graph backend (OpenGL, Vulkan): `QT_QPA_PLATFORM=offscreen` falls back to the software
renderer, which draws no shader effects. For screenshots without a display, run it in a headless
`kwin_wayland --virtual`.

### Install

```sh
cmake -S . -B build -G Ninja -DCMAKE_INSTALL_PREFIX=$HOME/.local   # or /usr
cmake --build build
cmake --install build
```

| Installed | Where (prefix-relative) |
|---|---|
| QML module `LiquidGlass` | `lib64/qt6/qml/LiquidGlass` (Qt's own QML directory when the prefix is Qt's) |
| Qt Quick Controls style `LiquidGlass.Controls` | `lib64/qt6/qml/LiquidGlass/Controls` |
| Library and header (`LiquidGlass::setup()`) | `lib64/libliquidglass.so`, `include/LiquidGlass/liquidglass.h` |
| CMake package | `lib64/cmake/LiquidGlass` |
| `liquid-glass` tool | `bin/liquid-glass` |
| Injection plugin, Qt Widgets style | `lib64/liquid-glass/plugins/generic`, `.../plugins/styles` |
| Fonts, KDE colour schemes, app template | `share/liquid-glass` |

`-DLIQUIDGLASS_BUILD_EXAMPLES=OFF` skips the examples, `-DLIQUIDGLASS_BUILD_INJECT=OFF` the
plugins and with them the Qt Widgets dependency. The build tree has a working `build/bin/liquid-glass` too, using the fonts and the
template from the sources.

## Building applications

```sh
liquid-glass new-app my-notes          # CMake project: main.cpp, Main.qml
cmake -S my-notes -B my-notes/build    # add -DCMAKE_PREFIX_PATH=PREFIX outside /usr
cmake --build my-notes/build
my-notes/build/my-notes
```

The template has a scrolling grid of cards, a glass toolbar whose shapes melt together, and a glass
search field, all with the `LiquidGlass.Controls` style. In an existing project:

```cmake
find_package(LiquidGlass REQUIRED)
target_link_libraries(app PRIVATE LiquidGlass::LiquidGlass)
```

```cpp
#include <LiquidGlass/liquidglass.h>

QGuiApplication app(argc, argv);       // or QApplication
QQmlApplicationEngine engine;
LiquidGlass::setup(&engine);           // before loading QML
```

`setup()` makes the application font SF Pro or the bundled Inter, turns off hinting and subpixel
antialiasing, switches Qt Quick to native text rendering, selects the `LiquidGlass.Controls` style
(unless `QT_QUICK_CONTROLS_STYLE` or `-style` picks another), and adds the module's import path
when it is installed outside Qt's QML directory. With a `QApplication`, Qt Widgets get the font
too. `LiquidGlass::SetupOptions` turns parts off (`font`, `appleRendering`, `nativeTextRendering`,
`controlsStyle`) or sets `pointSize`.

Applications ship the module like any other: put `LiquidGlass` next to the executable's QML
modules, or depend on a `liquid-glass` package. The fonts are compiled into the library, so
nothing on the system changes.

### Screenshots and coding agents

`scripts/screenshot.sh OUT.png APP [ARGUMENTS]` saves a screenshot of an application that takes
`--grab FILE` (the examples and new-app projects do) from a headless KWin, without a display.
Coding agents find their instructions in [AGENTS.md](AGENTS.md) (this repository) and in the
skill [.claude/skills/liquid-glass-ui](.claude/skills/liquid-glass-ui/SKILL.md): Liquid Glass and
HIG design rules for any toolkit, with references for this Qt toolkit and for the web.

## Usage

```qml
import LiquidGlass

Flickable { id: page; anchors.fill: parent; /* content */ }

GlassMaterial { id: glass }            // shared by everything below

LiquidGlass {                          // one rounded rectangle; a capsule by default
    source: page                       // what is behind; must not contain the glass
    material: glass
    width: 320; height: 52
    Label { anchors.centerIn: parent; text: "Library"; color: "white" }
}

GlassContainer {                       // up to four shapes drawn as one piece of glass
    source: page
    material: glass
    spacing: 20                        // shapes closer than this melt together
    width: 500; height: 64
    GlassShape { width: 420; height: 64 }
    GlassShape { x: 432; width: 64; height: 64 }
}
```

| Type | Purpose |
|---|---|
| `LiquidGlass` | One rounded rectangle (`radius`, a capsule by default). Children are drawn on the glass. |
| `GlassContainer`, `GlassShape` | Up to four shapes rendered as one glass, merging below `spacing`. Animate the shapes' geometry or `scale` to morph. |
| `GlassMaterial` | The look, shared between items: `refraction`, `bezel`, `dispersion`, `blur`, `frost`, `saturation`, `brightness`, `tint`, `darkTint`, `adaptive`, `lightContent`, `darkContent`, `specular`, `lightAngle`, `edgeLight`, `innerShadow`, `shadowColor`, `shadowRadius`, `shadowOffset`. |
| `GlassRegion` | (C++) The rectangle of an item in another item's coordinates, following moves of every ancestor. Used internally. |

`adaptiveContent` (default on, needs `material.adaptive`) recolours grey content (white or black
labels and symbolic icons) to the light or the dark content colour. Coloured pixels, such as an
accent-coloured selected tab, are kept.

Use native text rendering (`LiquidGlass::setup()` turns it on, or `renderType:
Text.NativeRendering` per item). Qt Quick's default distance-field text looks soft at UI sizes and
is drawn with subpixel antialiasing, which loses its fringes to greyscale when recoloured.
`backdropColor` (default: the window colour) is what shows where `source` is transparent.

## Typography

`Typography` (a singleton) has Apple's text styles: `largeTitle`, `title1`–`title3`, `headline`,
`body`, `callout`, `subheadline`, `footnote`, `caption1` and `caption2`, with Apple's sizes and
weights. `font(style, weight, features)` and `custom(px, weight, italic, features)` give
variants; `scale` switches to macOS sizes (about 0.77).

```qml
Text { font: Typography.largeTitle; text: "Library" }
Text { font: Typography.font(Typography.Footnote, Font.Normal, { "tnum": 1 }); text: "26 px" }
```

- **Typeface:** SF Pro when it is installed, otherwise [Inter](https://rsms.me/inter/) 4.1, which
  ships with the module (SIL OFL 1.1, `src/LiquidGlass/fonts`). SF Pro's license only covers Apple
  platforms, so it isn't bundled.
- **Optical size:** Inter's `opsz` axis follows the size, Text cuts below 20 px and Display cuts
  above, as SF Pro Text and SF Pro Display do.
- **Tracking:** depends on the size: Apple's table for SF Pro, Inter's dynamic metrics otherwise.
- **Rendering:** no hinting and greyscale antialiasing, as on macOS. Use native text rendering
  (above).

## Qt Quick Controls style

`LiquidGlass.Controls` is a complete Qt Quick Controls style in the look of macOS 26: capsule
buttons (the default button of a dialog in the accent colour), switches and sliders whose knobs
turn into glass while pressed, segmented tab bars, overlay scroll bars, and menus, combo box
lists, tool tips and dialogs on frosted glass over the window's content. It follows the system's
light or dark setting.

<table>
  <tr>
    <td><img src="docs/screenshots/controls.png" alt="Qt Quick Controls style in light mode: buttons, check boxes, switches, sliders, text fields and a list"></td>
    <td><img src="docs/screenshots/controls-dark-menu.png" alt="Qt Quick Controls style in dark mode with an open glass menu"></td>
  </tr>
</table>

```cpp
LiquidGlass::setup(&engine);                       // selects it
QQuickStyle::setStyle("LiquidGlass.Controls");     // or by hand
```

```sh
QT_QUICK_CONTROLS_STYLE=LiquidGlass.Controls app   # without code changes
```

The `Theme` singleton (`import LiquidGlass.Controls`) has the colours (`accent`, `label`,
`secondaryLabel`, `fill`, `separator`, `windowBackground`, ...), fonts (`body`, `headline`,
`title`, ...), metrics and the glass materials of the style. `Theme.colorScheme` forces `"light"`
or `"dark"`. Controls not in the style (such as `SpinBox`, `Dial`, `Tumbler`) come from Basic,
with the style's palette. Popups are glass when the window is an `ApplicationWindow`; otherwise
they are opaque.

## Other applications

`liquid-glass` gives existing Qt applications (KDE applications included) the typography, the
colours and a matching widget style, without changing them or the system's settings:

```sh
liquid-glass run dolphin              # one launch
liquid-glass add org.kde.dolphin      # every launch from the menu (desktop file ID)
liquid-glass remove org.kde.dolphin
liquid-glass list
liquid-glass enable                   # all Qt applications, from the next login
liquid-glass enable --all             # fonts also in GTK and other applications
liquid-glass disable
liquid-glass status
```

`--fonts-only` (`run`, `add`, `enable`) changes only the fonts.

<table>
  <tr>
    <td><img src="docs/screenshots/kcalc.png" alt="KCalc with the Liquid Glass widget style"></td>
    <td><img src="docs/screenshots/kcalc-dark.png" alt="KCalc with the Liquid Glass widget style in dark mode"></td>
  </tr>
</table>

- **Widget style:** `liquidglass`, a Qt Widgets style over Fusion with Apple's colours: capsule
  buttons, raised capsules for toolbar buttons, rounded fields, combo boxes and spin boxes, Apple
  check boxes, radio buttons and sliders, rounded selections in item views, thin scroll bars
  without arrows, rounded menus with accent-coloured items, and the macOS button order in dialogs.
  Item views in dock widgets (sidebars such as Places) take the window colour. In Dolphin the
  selection is tinted so that blue folder icons stay visible. `QT_STYLE_OVERRIDE=liquidglass`
  selects it in applications without the plugin.
- **Colours:** KDE colour schemes with Apple's system colours
  ([config/color-schemes](config/color-schemes)), light or dark following the system's. KDE
  applications and Kirigami read them instead of the system scheme; the widget style also puts
  them over colour schemes that applications set themselves.
- **Kirigami applications:** `run` sets `QT_QUICK_CONTROLS_STYLE=org.kde.desktop` (unless set),
  so that controls are drawn by the widget style. Plasma 6.8 uses the Union style otherwise,
  which doesn't use widget styles. Applications built with `LiquidGlass::setup()` keep
  `LiquidGlass.Controls`.

- **Plugin:** `run` loads a generic Qt plugin (`QT_QPA_GENERIC_PLUGINS=liquidglass`) into the
  application. It selects the widget style (`LIQUID_GLASS_WIDGET_STYLE`; not
  `QT_STYLE_OVERRIDE`, which KDE applications also take as their Qt Quick Controls style), sets
  the colour scheme (`LIQUID_GLASS_COLOR_SCHEMES`), and sets the application font, the per-class fonts of Qt Widgets (menus, menu bars)
  and, through them, the fonts of Qt Quick Controls, the KDE style and Kirigami. It keeps the
  platform's point size (`LIQUID_GLASS_FONT_SIZE` overrides it), turns off hinting and subpixel
  antialiasing, and turns on native text rendering in applications linked to Qt Quick. It
  re-applies the font when the system font changes.
- **Fontconfig:** `run` also points `FONTCONFIG_FILE` at a generated configuration
  (`$XDG_RUNTIME_DIR/liquid-glass/fonts.conf`): it adds the fonts, hides the KDE UI fonts (from
  kdeglobals, `Noto Sans` by default) so requests for them fall back to Inter, maps `sans-serif`,
  `system-ui` and the Apple names (`-apple-system`, `BlinkMacSystemFont`, `SF Pro`,
  `Helvetica Neue`) to SF Pro or Inter, and turns off hinting. Its rules come before the system's,
  so `system-ui` works too. `liquid-glass fontconfig FILE` writes it on its own.
- **`add`** copies the application's desktop file to `~/.local/share/applications`, marked as
  managed by `liquid-glass`, with every `Exec` line running through `liquid-glass run` and D-Bus
  activation off. It refuses customized desktop files and Flatpak applications.
- **`enable`** writes `~/.config/environment.d/60-liquid-glass.conf`, which systemd applies to the
  user session at login (Plasma, GNOME and other systemd sessions). Without `--all` only the
  plugin is set, so only Qt applications change. `--all` adds the fontconfig file, which applies
  to every application.

Limitations: Flatpak applications don't see host plugins or the configuration. Window title bars
are drawn by the compositor (Breeze in Plasma), with the font named in the KDE settings, so they
change only with `enable --all` (untested). Applications that load Qt Quick later (through a QML
import, such as the `qml` tool) keep their text rendering. Applications that draw parts
themselves (Dolphin's location bar, KCalc's display) keep those parts. Icons stay the system's
icon theme; Breeze folder icons take the accent colour.

### Installing the fonts for the user

[scripts/install-fonts.sh](scripts/install-fonts.sh) is the permanent alternative: it installs the
fonts and [config/fontconfig/60-liquid-glass.conf](config/fontconfig/60-liquid-glass.conf) for the
current user. `--kde` also sets the fonts in kdeglobals, `--gtk` sets them in gsettings, and
`--remove` undoes all of it. With these user rules, `system-ui` stays with Cantarell: Fedora's
rule for it runs before user configuration.

## How it works

Per glass item, every frame the backdrop changes:

1. `ShaderEffectSource` copies the backdrop under the item (plus a padding) into a texture with
   mipmaps.
2. Two Gaussian passes at reduced resolution blur it. The downsample is a power of two chosen
   so that the taps stay 1–2 texels apart.
3. `shaders/glass.frag` evaluates, per pixel:
   - the signed distance to the shapes (a smooth union for merging);
   - refraction from a quarter-circle rim and Snell's law (n = 1.5), sampled along the outward
     normal, with R and B offset differently;
   - saturation and brightness;
   - a light or dark tint, chosen once per glass from a coarse-mip average of the backdrop;
   - a specular rim lit from `lightAngle`, inner shadow, anti-aliased edge and drop shadow.
4. With adaptive content, the content is rendered into a layer, and `shaders/content.frag` gives
   grey pixels the light or the dark content colour from the same luminance decision. The
   decision is a hard switch at the point where both colours have about 4.5:1 contrast.

The gallery runs at a steady 60 fps (vsync) with six glass items and the merge animation
(OpenGL and Vulkan on an Intel Arc iGPU). CPU render time per frame stays under 1 ms. Each glass
item costs one copy of its region, two blur passes on a smaller texture and one full-screen-quad
shader over its area.

## Limitations

- `source` must not contain the glass (a `ShaderEffectSource` can't capture itself). Put the glass
  in a sibling layer above the content.
- At most four shapes per `GlassContainer`.
- No refraction of other windows or the desktop (compositor work; see the research notes).
- Press and hover feedback (glow under the pointer, stretch) is not part of the material yet.

## License

MIT, see [LICENSE](LICENSE). Third-party parts keep their own licences:

- Inter fonts in `src/LiquidGlass/fonts`: SIL Open Font License 1.1
  ([Inter-LICENSE.txt](src/LiquidGlass/fonts/Inter-LICENSE.txt)).
- Wayland protocol files in `research/ext-background-effect/poc/protocols`: the licences in
  their headers (MIT and HPND).
- Pictures in the screenshots: KDE wallpapers from
  [plasma-workspace-wallpapers](https://invent.kde.org/plasma/plasma-workspace-wallpapers)
  (LGPL-3.0): Cascade, Canopée, Opal and Kokkini by Ken Vermette; Colorful Cups by Dmitri Popov.

## Trademarks

Not affiliated with, endorsed or sponsored by Apple Inc. Apple, macOS, iOS, SF Pro and Liquid
Glass are trademarks of Apple Inc. This project reimplements the look in the style of macOS 26;
it contains no Apple code, fonts or artwork.
