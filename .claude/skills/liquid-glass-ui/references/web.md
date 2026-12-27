# Liquid Glass on the web

Apply the design rules in [../SKILL.md](../SKILL.md); this file is how, in
HTML and CSS. Two layers:

1. **Base material** (all browsers with `backdrop-filter`): blur, saturation,
   tint, specular rim, shadow. This is the fallback and must look right alone.
2. **Refraction** (Chromium only): an SVG displacement filter in
   `backdrop-filter: url(#…)`. Firefox and Safari ignore it and keep layer 1.

## Tokens

```css
:root {
  color-scheme: light dark;
  --accent: #007aff;
  --label: rgb(0 0 0 / 0.85);
  --secondary-label: rgb(0 0 0 / 0.5);
  --separator: rgb(0 0 0 / 0.1);
  --window: #ffffff;
  --grouped: #f2f2f7;
  --card: #ffffff;
  --glass-tint: rgb(255 255 255 / 0.28);
  --glass-dense: rgb(246 246 248 / 0.72);
  --glass-rim: rgb(255 255 255 / 0.7);
  --glass-shadow: 0 8px 28px rgb(0 0 0 / 0.14), 0 1px 3px rgb(0 0 0 / 0.08);
  --font: "SF Pro Text", "SF Pro", -apple-system, "Inter", "Inter Variable", system-ui, sans-serif;
}
@media (prefers-color-scheme: dark) {
  :root {
    --accent: #0a84ff;
    --label: rgb(255 255 255 / 0.9);
    --secondary-label: rgb(255 255 255 / 0.55);
    --separator: rgb(255 255 255 / 0.12);
    --window: #1e1e1e;
    --grouped: #000000;
    --card: #1c1c1e;
    --glass-tint: rgb(30 30 32 / 0.36);
    --glass-dense: rgb(36 36 38 / 0.78);
    --glass-rim: rgb(255 255 255 / 0.28);
    --glass-shadow: 0 8px 28px rgb(0 0 0 / 0.4), 0 1px 3px rgb(0 0 0 / 0.3);
  }
}
```

## Base material

```css
.glass {
  position: relative;
  border-radius: 999px;                        /* capsule; panels: 18px */
  background: var(--glass-tint);
  -webkit-backdrop-filter: blur(8px) saturate(1.8) brightness(1.04);
  backdrop-filter: blur(8px) saturate(1.8) brightness(1.04);
  box-shadow:
    inset 0 1px 0.5px var(--glass-rim),        /* specular top edge */
    inset 0 -1px 1px rgb(255 255 255 / 0.12),  /* bottom rim */
    inset 0 0 0 0.5px rgb(255 255 255 / 0.25), /* edge stroke */
    var(--glass-shadow);
}
.glass.clear  { background: rgb(0 0 0 / 0.12); backdrop-filter: blur(1px) saturate(1.4); }
.glass.dense  { background: var(--glass-dense); backdrop-filter: blur(24px) saturate(1.8); }
.glass.prominent { background: var(--accent); color: #fff; }

@media (prefers-reduced-transparency: reduce) {
  .glass, .glass.clear, .glass.dense { background: var(--card); backdrop-filter: none; }
}
@media (prefers-contrast: more) {
  .glass { background: var(--card); box-shadow: inset 0 0 0 1px var(--label); }
}
```

- The glass element must sit above the content it blurs (positioned,
  `position: fixed` or `sticky` bars); content scrolls underneath. A parent
  with `overflow: hidden`, `filter`, `opacity < 1` or its own
  `backdrop-filter` limits what the child glass can see: keep glass out of
  such containers.
- Scroll-edge fade under a top bar: a fixed gradient strip behind the bar,
  `background: linear-gradient(var(--window), transparent)`, about 60 px.
- Press feedback: `transition: transform 0.35s cubic-bezier(0.34, 1.56, 0.64, 1)`
  and `:active { transform: scale(1.05) }`; disable under
  `prefers-reduced-motion: reduce`.
- Labels on glass use `--label`; the base material can't adapt to the pixels
  behind it, so keep the tint strong enough for the brightest content that
  passes under it.

## Refraction (Chromium)

A displacement map moves backdrop pixels along the edge normal inside a
bezel band, strongest at the rim. Build it per element size:

```js
// Liquid Glass refraction for `el` (Chromium). Re-run on resize.
function refract(el, { bezel = 14, strength = 28 } = {}) {
  const { width: w, height: h } = el.getBoundingClientRect();
  const r = Math.min(parseFloat(getComputedStyle(el).borderRadius) || 0, h / 2, w / 2);
  const c = document.createElement("canvas");
  c.width = Math.ceil(w); c.height = Math.ceil(h);
  const ctx = c.getContext("2d"), img = ctx.createImageData(c.width, c.height);
  for (let y = 0; y < c.height; y++) for (let x = 0; x < c.width; x++) {
    // signed distance to the rounded rectangle and its outward normal
    const px = x + 0.5 - w / 2, py = y + 0.5 - h / 2;
    const qx = Math.abs(px) - (w / 2 - r), qy = Math.abs(py) - (h / 2 - r);
    const ox = Math.max(qx, 0), oy = Math.max(qy, 0), len = Math.hypot(ox, oy);
    const d = len + Math.min(Math.max(qx, qy), 0) - r;      // < 0 inside
    let nx = 0, ny = 0;
    if (len > 0) { nx = ox / len; ny = oy / len; } else if (qx > qy) nx = 1; else ny = 1;
    nx *= Math.sign(px) || 1; ny *= Math.sign(py) || 1;
    const t = Math.max(0, 1 - -d / bezel), m = t * t;        // 0 inside, 1 at the rim
    const i = (y * c.width + x) * 4;
    img.data[i] = 128 + nx * m * 127; img.data[i + 1] = 128 + ny * m * 127;
    img.data[i + 2] = 128; img.data[i + 3] = 255;
  }
  ctx.putImageData(img, 0, 0);
  const id = "lg-" + Math.random().toString(36).slice(2);
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="0" height="0" style="position:absolute">
    <filter id="${id}" x="0" y="0" width="${w}" height="${h}" filterUnits="userSpaceOnUse"
            color-interpolation-filters="sRGB">
      <feImage href="${c.toDataURL()}" width="${w}" height="${h}" result="map"/>
      <feDisplacementMap in="SourceGraphic" in2="map" scale="${-strength}"
                         xChannelSelector="R" yChannelSelector="G" result="bent"/>
      <feGaussianBlur in="bent" stdDeviation="2"/>
    </filter></svg>`;
  document.body.insertAdjacentHTML("beforeend", svg);
  el.style.backdropFilter = `url(#${id}) saturate(1.8) brightness(1.04)`;
}
if (/Chrome\//.test(navigator.userAgent) && !matchMedia("(prefers-reduced-transparency: reduce)").matches)
  document.querySelectorAll(".glass:not(.dense):not(.prominent)").forEach(el => refract(el));
```

A negative `scale` pulls the backdrop in from outside the rim (a convex lens);
a positive one pushes it out. Keep `strength` at 20–40 px for controls.
For merging shapes, render one element whose map covers both shapes (smooth
union of the distances), rather than two overlapping glass elements.

## Type

```css
body { font: 400 13px/1.38 var(--font); letter-spacing: -0.08px; color: var(--label);
       -webkit-font-smoothing: antialiased; }
.large-title { font: 700 26px/1.2 var(--font); letter-spacing: 0.2px; }
.headline    { font-weight: 600; }
.numbers     { font-variant-numeric: tabular-nums; }
```

These are macOS sizes (body 13 px); for iOS-sized layouts use the table in
SKILL.md. Inter is free (SIL OFL); serve `InterVariable.woff2` with
`font-display: swap` when SF Pro isn't available; the repository ships
`<repo>/src/LiquidGlass/fonts/InterVariable.ttf`.

## Verify

Screenshot in a headless browser, light and dark, over a bright and a busy
backdrop:

```sh
firefox --headless --no-remote --profile "$(mktemp -d)" \
  --window-size=1200,800 --screenshot out.png file:///path/page.html     # base material
chromium --headless --screenshot=out.png --window-size=1200,800 page.html  # refraction
```

Dark mode: Chromium `--force-dark-mode`; in Firefox set
`ui.systemUsesDarkTheme` = 1 in the profile's `user.js`. Read every string as
a user would.
