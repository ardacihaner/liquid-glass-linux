---
name: liquid-glass-ui
description: Design and build user interfaces in Apple's Liquid Glass design language (macOS 26 / iOS 26) and the Apple Human Interface Guidelines, in any toolkit — Qt/QML and KDE on Linux (with the liquid-glass-linux toolkit), web (HTML/CSS), SwiftUI/AppKit/UIKit, or others. Use when asked to make an app, page, screen, component or control look like macOS 26 / iOS 26, "liquid glass", "glass", "glassmorphism", "Apple-like" or HIG-conformant, to review a UI against those, or to give existing Qt/KDE applications that look.
---

# Liquid Glass UI

Liquid Glass is a design language first and a material second. Apply the
design rules below in every toolkit, then build with the implementation for
the stack.

The liquid-glass-linux repository is the directory three levels above this
file, with symbolic links resolved: `realpath <this skill's directory>/../../..`.
Its `examples/catalog` application is a working reference for every pattern
here (one page per HIG area), whatever the stack.

| Stack | Read |
|---|---|
| Qt Quick / QML, Qt Widgets, KDE applications (Linux) | [references/qt.md](references/qt.md) |
| Web (HTML, CSS, React, …) | [references/web.md](references/web.md) |
| SwiftUI, AppKit, UIKit (Apple platforms) | "Apple platforms" below: the system material, never an emulation |
| Anything else (Flutter, game engines, custom renderers) | "The material" below, then port `<repo>/src/LiquidGlass/shaders/glass.frag` |

## Design rules

**Where glass goes**

- Glass is the control and navigation layer floating above content: toolbars,
  sidebars, tab bars, buttons, menus, popovers, sheets, alerts. Content
  (lists, documents, photos, forms) is never glass.
- No glass on glass. A control on a glass bar is drawn on that glass (or the
  bar is several glass shapes in one group), not a second glass layer.
- Content runs underneath the glass layer, edge to edge. A soft scroll-edge
  fade under bars replaces hard dividers.
- Group related controls into one glass shape or one group of shapes; shapes
  closer than the group spacing merge, and they morph when they change.

**Variants**

- Regular glass: blurred, adaptive (light or dark from what is behind). The
  default for controls and bars.
- Clear glass: barely blurred, for controls over photos and video; needs a
  dimming tint so that content on it stays legible.
- Dense panels (sidebars, menus, popovers, sheets): heavier blur and an
  almost opaque tint per appearance.
- Tint glass only for the primary action (the accent colour); everything else
  stays neutral.

**Shape and layout**

- Capsules for buttons, toolbar items and search fields; rounded rectangles
  for panels. Corners are concentric: inner radius = outer radius − padding.
- macOS 26 window: a floating glass sidebar inset 8 px (radius 18), toolbar
  items as separate glass capsules (40 px tall) over the scrolling content.
  Content may extend under the sidebar.
- Grouped forms: rounded cards (radius 12) on the grouped background, rows
  ≥ 44 px, label left and control right, inset hairlines between rows.
- One prominent (accent) button per view; on macOS the default action is on
  the right (Cancel left of OK).
- Spacing on a 4 px grid; page margins 28 px (macOS) or 16–20 px (iOS);
  sections 24–26 px apart. Touch targets ≥ 44 px.

**Content on glass**

- Labels and symbolic icons are monochrome and adapt: dark over bright
  backdrops, white over dark ones. Coloured content (accent, status) keeps its
  colour.
- Honour reduced transparency (fall back to a frosted, nearly opaque fill)
  and increased contrast (stronger edge, opaque fill). Check legibility over
  the brightest and the busiest content the glass can pass over.

**Colour and type**

- Use semantic colours, never literals in components: label,
  secondary/tertiary label, fills, separator, window and grouped background,
  accent. Every screen works in light and dark.
- System accent `#007AFF` light, `#0A84FF` dark; red `#FF3B30`/`#FF453A`;
  green `#34C759`/`#30D158`.
- Typeface: SF Pro where licensed (Apple platforms), otherwise Inter, the
  closest free match. Apple text styles (iOS px; macOS ≈ × 0.77, body 13):
  large title 34 bold, title 1 28 bold, title 2 22 bold, title 3 20
  semibold, headline 17 semibold, body 17, callout 16, subheadline 15,
  footnote 13, caption 1 12, caption 2 11. Tight tracking in the middle
  sizes, looser for captions; tabular figures for numbers that change.

**Motion**

- Springs, not linear easing: pressed controls scale up slightly (≈ 1.05)
  and settle; glass shapes morph between states instead of cross-fading.
  Respect reduced motion.

## The material

What a convincing glass shape does, per pixel (reference implementation:
`<repo>/src/LiquidGlass/shaders/glass.frag`, with `blur.frag`):

1. Signed distance to the shape (rounded rectangle; a smooth union of several
   shapes for merging).
2. Refraction in a bezel band along the edge: sample the backdrop offset along
   the outward normal, strongest at the rim (lensing). Slightly different R
   and B offsets give dispersion.
3. Frost: mix of the sharp and the blurred backdrop.
4. Colour: raise saturation, adjust brightness, apply a light or dark tint
   chosen from the backdrop luminance (adaptive).
5. Light: a specular rim from a light direction, a thin edge stroke, a faint
   inner shadow.
6. A soft drop shadow outside the shape.

A blur with highlights and no refraction reads as "glassmorphism", not Liquid
Glass: the refracting rim and the specular edge are what make it. Ship that
approximation as the fallback, not the target.

## Apple platforms

Use the system material: SwiftUI `.glassEffect()` (`.regular`, `.clear`,
`.tint(_:)`, `.interactive()`, in a shape such as `.capsule`),
`GlassEffectContainer(spacing:)` to merge and morph, `.glassEffectID(_:in:)`
for transitions, `.buttonStyle(.glass)` and `.glassProminent`; AppKit
`NSGlassEffectView`, UIKit `UIGlassEffect`. Standard bars, sidebars, sheets and
menus adopt glass when built with the iOS 26 / macOS 26 SDK; don't put custom
backgrounds behind them.

## UI text

Every string a user sees uses conventional, concise wording, as in macOS or
KDE: check boxes are verb phrases ("Show hidden files"); labels are 1–3 words
and a colon ("Sort by:"); group titles are nouns ("Appearance"); values are
bare with their unit ("4500 K"); errors read "Failed to <do>: <reason>". No
sentences that explain a control, no chatty words; "applications", not
"programs". Title case for buttons, menus and window titles, as on macOS.

## Verify

Don't report a screen as done unseen. Render it, look at it in light and
dark, over a bright and a busy backdrop, and read every string as a user
would. The stack references say how to take screenshots
(`<repo>/scripts/screenshot.sh` for Qt, a headless browser for web).
