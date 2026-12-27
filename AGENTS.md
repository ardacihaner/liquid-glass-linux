# Agent notes: liquid-glass-linux

Liquid Glass (macOS 26 / iOS 26) for Qt on Linux: a GPU glass material for Qt
Quick, a Qt Quick Controls style, a Qt Widgets style, KDE colour schemes, Apple
typography, and the `liquid-glass` tool that applies them to existing
applications. See README.md for the user documentation.

**Building an application with it**, or any Liquid Glass UI (Qt, web, other
toolkits; here or in another project): follow
[.claude/skills/liquid-glass-ui/SKILL.md](.claude/skills/liquid-glass-ui/SKILL.md).

## Layout

| Path | What |
|---|---|
| `src/LiquidGlass/` | QML module `LiquidGlass` (glass items, `Typography`), `liquidglass` library (`LiquidGlass::setup()`), shaders |
| `src/LiquidGlass/Controls/` | Qt Quick Controls style `LiquidGlass.Controls` and its `Theme` |
| `src/style/` | Qt Widgets style plugin `liquidglass` (QProxyStyle over Fusion) |
| `src/inject/` | Generic Qt plugin loaded by `liquid-glass run`: fonts, widget style, colour scheme |
| `tools/liquid-glass.in` | The `liquid-glass` tool (POSIX sh) |
| `config/` | KDE colour schemes, fontconfig rules |
| `templates/app/` | `liquid-glass new-app` template |
| `examples/catalog/` | HIG component catalog; the reference for every pattern |
| `examples/controls/`, `examples/gallery/` | Controls style and glass demos |
| `research/`, `docs/` | Compositor-side research (glass over other windows) |

## Build and check

```sh
cmake -S . -B build -G Ninja && cmake --build build
scripts/screenshot.sh shot.png build/bin/liquidglass-catalog --page buttons --appearance dark
```

- Every visual change needs a screenshot, light and dark, read before
  reporting. `QT_QPA_PLATFORM=offscreen` draws no glass; `screenshot.sh` runs
  a headless `kwin_wayland --virtual`.
- `liquidglass-catalog` options: `--page materials|glass|buttons|toggles|sliders|text|menus|lists|alerts|typography|color`,
  `--appearance auto|light|dark`, `--open alert|sheet|popover|menu`,
  `--grab FILE`, `--delay MS`.
- Widget style and injection: `build/bin/liquid-glass run dolphin` (or
  `kcalc`, `systemsettings`). For screenshots of such applications, run them
  in a nested KWin with their own D-Bus (`dbus-run-session`); Dolphin is
  single-instance per session.
- README screenshots: `scripts/readme-screenshots.sh` regenerates
  `docs/screenshots` (all in headless KWin sessions).
- Test install: `cmake --install build --prefix <scratch dir>`, then
  `<prefix>/bin/liquid-glass new-app x <dir>` and build it.

## Rules

- Don't change the user's system or home configuration (`liquid-glass add`,
  `enable`, `scripts/install-fonts.sh`, installing to `/usr` or `~/.local`)
  without asking.
- UI text: conventional, concise wording (see the skill's "UI text"). Put this
  rule into the prompt of any agent that may write UI text.
- Qt 6.5 is the minimum; Qt 6.12 is what it's developed on.
- Keep shader changes in `src/LiquidGlass/shaders/` derivative-safe: compute
  `dFdx`/`dFdy` before any early return and sample with `textureGrad`.
  Colour uniforms arrive premultiplied.
- `QT_STYLE_OVERRIDE` breaks KDE Kirigami applications (they take it as their
  Qt Quick Controls style); select the widget style through the injector
  (`LIQUID_GLASS_WIDGET_STYLE`).
