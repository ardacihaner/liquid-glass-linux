#version 440

// Adaptive content on glass (labels, symbolic icons). Grey pixels take the
// light or the dark content colour, whichever contrasts with the glass. The
// decision is one per glass: the luminance of the backdrop averaged over the
// shapes, tinted the way glass.frag tints it. Coloured pixels (accents) are
// kept.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 boundsUv;      // the glass shapes, in backdrop texture coordinates
    vec4 tint;
    vec4 darkTint;
    float brightness;
    vec4 lightContent;  // on dark glass
    vec4 darkContent;   // on light glass
    vec4 backdropColor; // behind the backdrop, premultiplied
};

layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D backdrop;

const vec3 kLuma = vec3(0.2126, 0.7152, 0.0722);

void main()
{
    vec4 c = texture(source, qt_TexCoord0);
    // Coverage as one value: Qt draws text with subpixel antialiasing, whose
    // per-channel coverage would leave colour fringes after recolouring.
    float cov = min(max(c.a, (c.r + c.g + c.b) / 3.0), 1.0);
    if (cov <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    // Average over the shapes from a coarse mip level.
    vec2 ctr = boundsUv.xy + boundsUv.zw * 0.5;
    vec2 q = boundsUv.zw * 0.25;
    vec2 ts = vec2(textureSize(backdrop, 0));
    float lod = log2(max(max(q.x * ts.x, q.y * ts.y), 1.0));
    vec4 s = textureLod(backdrop, ctr, lod)
           + textureLod(backdrop, ctr + vec2(-q.x, -q.y), lod)
           + textureLod(backdrop, ctr + vec2( q.x, -q.y), lod)
           + textureLod(backdrop, ctr + vec2(-q.x,  q.y), lod)
           + textureLod(backdrop, ctr + vec2( q.x,  q.y), lod);
    s *= 0.2;
    s += backdropColor * (1.0 - s.a);
    float lum = dot(s.rgb, kLuma);

    // Luminance of the glass itself, after the tint (see glass.frag).
    vec4 t = mix(darkTint, tint, smoothstep(0.3, 0.55, lum));
    // Qt passes colours premultiplied.
    float glassLum = mix(lum * brightness, dot(t.rgb / max(t.a, 1e-4), kLuma), t.a);
    // A hard switch: content is either light or dark, never grey (any smooth
    // band can be hit exactly). At the switch both have about 4.5:1 contrast
    // with the glass. The value is one average per glass, so this makes no
    // edges inside it.
    float k = step(0.475, glassLum);
    vec4 target = mix(lightContent, darkContent, k);

    // Accents are coloured pixels; everything else is grey content and takes
    // the target colour. Edges of accents keep their colour too, except for
    // subpixel-antialiased text (Qt's distance-field text), where a channel
    // above alpha shows that the colour is coverage, not paint.
    vec3 rgb = c.rgb / max(c.a, 1e-4);
    float chroma = max(rgb.r, max(rgb.g, rgb.b)) - min(rgb.r, min(rgb.g, rgb.b));
    float accent = smoothstep(0.08, 0.25, chroma) * smoothstep(0.1, 0.3, c.a);
    accent *= step(max(c.r, max(c.g, c.b)), c.a + 0.01);

    vec4 grey = target * cov; // premultiplied already
    fragColor = mix(grey, c, accent) * qt_Opacity;
}
