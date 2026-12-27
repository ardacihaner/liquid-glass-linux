# Liquid Glass in Qt (Linux)

With the liquid-glass-linux toolkit (`<repo>` = this skill's repository).
Apply the design rules in [../SKILL.md](../SKILL.md); this file is how.

## Choose the path

| Task | Use |
|---|---|
| New application | `liquid-glass new-app NAME [DIR]`, then edit `Main.qml` |
| Existing Qt Quick application | `find_package(LiquidGlass)`, `LiquidGlass::setup(&engine)` |
| Existing Qt Widgets or KDE application, no code changes | `liquid-glass run APP` (one launch), `liquid-glass add DESKTOP-ID` (always) |
| Only Apple typography | `liquid-glass run --fonts-only APP`, or `Typography` in QML |

`liquid-glass` and the CMake package come from an installation of the
repository (`cmake --install`). If `command -v liquid-glass` fails, use the
build tree (`<repo>/build/bin/liquid-glass`, `-DCMAKE_PREFIX_PATH=<prefix>`)
or ask the user before installing anything. `liquid-glass add` and `enable`
change the user's configuration: ask first.

## Application setup

```cmake
find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2)
find_package(LiquidGlass REQUIRED)
target_link_libraries(app PRIVATE Qt6::Quick Qt6::QuickControls2 LiquidGlass::LiquidGlass)
```

```cpp
QGuiApplication app(argc, argv);
QQmlApplicationEngine engine;
LiquidGlass::setup(&engine);   // before loading QML
```

`setup()` selects the `LiquidGlass.Controls` style, the font (SF Pro when
installed, otherwise the bundled Inter), no hinting and native text
rendering. Don't also call `QQuickStyle::setStyle()`.

## QML building blocks

```qml
import LiquidGlass            // LiquidGlass, GlassContainer, GlassShape, GlassMaterial, Typography
import LiquidGlass.Controls   // Theme; the controls themselves come from QtQuick.Controls
```

- **Glass over content:** everything the glass shows goes into one item (the
  backdrop). The glass is a sibling above it, never inside it:
  ```qml
  Item { id: backdrop; anchors.fill: parent; Flickable { ... } }
  LiquidGlass { source: backdrop; material: GlassMaterial { }; width: 200; height: 44 }
  ```
- **`LiquidGlass`**: one rounded rectangle, a capsule by default (`radius`).
  Children are drawn on the glass.
- **`GlassContainer` + `GlassShape`**: up to four shapes rendered as one glass;
  shapes closer than `spacing` melt together. Animate `x`, `width` or `scale`
  of the shapes to morph.
- **`GlassMaterial`**: `refraction`, `bezel`, `dispersion`, `blur`, `frost`,
  `saturation`, `tint`, `darkTint`, `adaptive`, `specular`, shadow settings.
  Regular glass: the defaults. Clear glass: `blur: 0; frost: 0; adaptive:
  false; tint: Qt.rgba(0, 0, 0, 0.12)`. Dense panels: `blur: 22`,
  `adaptive: false`, an opaque-ish tint per appearance, as
  `Theme.popupMaterial` and the catalog's sidebar.
- **Content on adaptive glass:** draw labels and symbolic icons white (any
  grey); the glass recolours grey pixels dark over bright backdrops. Coloured
  pixels (accent) are kept.
- **`Theme`** (from `LiquidGlass.Controls`): `accent`, `label`,
  `secondaryLabel`, `tertiaryLabel`, `fill` … `quaternaryFill`, `separator`,
  `windowBackground`, `groupBackground`, `red`, `green`; fonts `body`,
  `emphasized`, `small`, `headline`, `title`; `controlHeight`,
  `animation`; `colorScheme` (`"auto"`, `"light"`, `"dark"`) and `dark`.
- **`Typography`**: Apple text styles (`largeTitle`, `title1`–`title3`,
  `headline`, `body`, `callout`, `subheadline`, `footnote`, `caption1`,
  `caption2`), `custom(px, weight, italic, features)`, `{ "tnum": 1 }` for
  tabular figures, `scale` (1 = iOS sizes, 0.77 = macOS).
- **Controls:** plain `QtQuick.Controls` types (`Button { highlighted: true }`
  is the prominent button, `TabBar` is a segmented control, `Menu`,
  `ComboBox`, `Dialog` with `DialogButtonBox` are glass in an
  `ApplicationWindow`). Use `ApplicationWindow`, or pop-ups are opaque.

Copy from `<repo>/examples/catalog` instead of rewriting: `GlassButton.qml`
(glass and prominent glass buttons), `FormRow.qml` + `CatalogSection.qml`
(System Settings forms), `IconTile.qml`, `Main.qml` (floating glass sidebar,
glass toolbar, scroll edge effect, search), `pages/*.qml` (one page per HIG
area). Symbolic icons come from the icon theme (`breeze`); fall back to it
when the theme is unset, as the template does.

## Pitfalls

- `source` must not contain the glass item (it can't capture itself).
- At most four shapes per `GlassContainer`.
- A property named `onSomething` is parsed as a signal handler.
- Don't name an id the same as a property it binds
  (`GlassMaterial { refraction: refraction.value }` is a binding loop).
- `QT_QPA_PLATFORM=offscreen` renders without shaders: no glass. Screenshot
  in a headless KWin instead (below).
- QML debug output is hidden on Fedora: use `console.warn` and
  `QT_FORCE_STDERR_LOGGING=1`.
- Shader colour uniforms arrive premultiplied; un-premultiply in shaders.
- `QT_STYLE_OVERRIDE` breaks Kirigami applications; `liquid-glass run`
  selects the widget style through its injector instead.

## Verify

```sh
<repo>/scripts/screenshot.sh [-s 1200x820] OUT.png ./build/app [ARGUMENTS]
```

It runs the application in `kwin_wayland --virtual` and passes `--grab
OUT.png` (template projects and the examples support `--grab` and
`--delay MS`). Read the PNG; check light and dark (`Theme.colorScheme`, or the
catalog's `--appearance dark`).
