#version 440

// Liquid glass material.
//
// The item covers the glass shapes plus a padding (for the drop shadow and
// for refraction that samples beyond the edge). `sharpSource` and
// `blurSource` hold the backdrop under exactly this item, so texture
// coordinates map 1:1 to the item.
//
// Pipeline, per pixel:
//   1. Signed distance to the union of up to four rounded rects (smooth union
//      so that nearby shapes melt into each other).
//   2. Refraction: inside a bezel band along the edge the backdrop is sampled
//      with an offset along the outward normal, strongest at the rim. R and B
//      use slightly different offsets (dispersion).
//   3. Frost: mix of the sharp and the blurred backdrop.
//   4. Colour: saturation, brightness, tint (light or dark, chosen from the
//      backdrop luminance when adaptive).
//   5. Light: specular rim lit from `lightDir`, a constant edge stroke and an
//      inner shadow.
//   6. Drop shadow outside the shape.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;

    vec2 itemSize;
    vec4 boundsUv;      // union of the shapes, texture coordinates
    vec4 shape0;        // x, y, w, h in item pixels
    vec4 shape1;
    vec4 shape2;
    vec4 shape3;
    vec4 radii;         // corner radius per shape
    float shapeCount;
    float blend;        // smooth-union distance in pixels

    float refraction;   // max displacement in pixels, negative inverts
    float bezel;        // width of the curved rim in pixels
    float dispersion;   // 0..1, chromatic spread of the displacement
    float frost;        // 0 = sharp backdrop, 1 = blurred backdrop

    float saturation;
    float brightness;
    vec4 tint;          // used over light backdrops (and always if not adaptive)
    vec4 darkTint;      // used over dark backdrops
    float adaptive;     // 0 or 1

    float specular;
    vec2 lightDir;
    float edgeLight;
    float innerShadow;

    vec4 shadowColor;
    float shadowRadius;
    float shadowOffset;

    vec4 backdropColor; // behind the backdrop, premultiplied (usually the window colour)
};

layout(binding = 1) uniform sampler2D sharpSource;
layout(binding = 2) uniform sampler2D blurSource;

const vec3 kLuma = vec3(0.2126, 0.7152, 0.0722);

float sdRoundRect(vec2 p, vec4 r, float radius)
{
    vec2 h = r.zw * 0.5;
    vec2 c = r.xy + h;
    radius = min(radius, min(h.x, h.y));
    vec2 q = abs(p - c) - h + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float smin(float a, float b, float k)
{
    if (k <= 0.0)
        return min(a, b);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

float sceneSdf(vec2 p)
{
    float d = sdRoundRect(p, shape0, radii.x);
    if (shapeCount > 1.5)
        d = smin(d, sdRoundRect(p, shape1, radii.y), blend);
    if (shapeCount > 2.5)
        d = smin(d, sdRoundRect(p, shape2, radii.z), blend);
    if (shapeCount > 3.5)
        d = smin(d, sdRoundRect(p, shape3, radii.w), blend);
    return d;
}

vec2 sceneNormal(vec2 p)
{
    const float e = 0.75;
    vec2 g = vec2(sceneSdf(p + vec2(e, 0.0)) - sceneSdf(p - vec2(e, 0.0)),
                  sceneSdf(p + vec2(0.0, e)) - sceneSdf(p - vec2(0.0, e)));
    float l = length(g);
    return l > 1e-5 ? g / l : vec2(0.0);
}

// Displacement across the rim, 0..1. The rim is a quarter circle in cross
// section (x = 0 at the edge, 1 where the flat top starts). A vertical ray
// hits the surface at angle theta with sin(theta) = 1 - x, refracts by
// Snell's law (n = 1.5) and travels through glass of height h, so it lands
// h * tan(theta - theta_t) away. The peak is about 0.23; normalise to 1.
float lensProfile(float x)
{
    float u = clamp(1.0 - x, 0.0, 0.999);
    float h = sqrt(1.0 - u * u);
    float theta = asin(u);
    float thetaT = asin(u / 1.5);
    return h * tan(theta - thetaT) / 0.23;
}

vec4 overBackground(vec4 c)
{
    return c + backdropColor * (1.0 - c.a);
}

// The sources have mipmaps (for backdropLuminance()). Sample with the
// gradients of the unrefracted coordinate, taken in uniform control flow:
// texture() would derive the mip level from the refracted coordinate, which
// changes steeply near the rim, and from undefined derivatives in edge quads
// (main() returns early outside the shape). Both show as a dotted rim.
vec4 sampleRefracted(sampler2D tex, vec2 uv, vec2 gx, vec2 gy)
{
    return overBackground(textureGrad(tex, uv, gx, gy));
}

vec4 sampleDispersed(sampler2D tex, vec2 uv, vec2 duv, vec2 gx, vec2 gy)
{
    vec4 g = sampleRefracted(tex, uv + duv, gx, gy);
    if (dispersion <= 0.0)
        return g;
    float r = sampleRefracted(tex, uv + duv * (1.0 + dispersion), gx, gy).r;
    float b = sampleRefracted(tex, uv + duv * (1.0 - dispersion), gx, gy).b;
    return vec4(r, g.g, b, g.a);
}

float backdropLuminance()
{
    // Average over the shapes from a coarse mip level: one value for the
    // whole glass, so it has one appearance, light or dark. content.frag
    // makes the same decision for the content.
    vec2 ctr = boundsUv.xy + boundsUv.zw * 0.5;
    vec2 q = boundsUv.zw * 0.25;
    vec2 ts = vec2(textureSize(blurSource, 0));
    float lod = log2(max(max(q.x * ts.x, q.y * ts.y), 1.0));
    vec4 s = textureLod(blurSource, ctr, lod)
           + textureLod(blurSource, ctr + vec2(-q.x, -q.y), lod)
           + textureLod(blurSource, ctr + vec2( q.x, -q.y), lod)
           + textureLod(blurSource, ctr + vec2(-q.x,  q.y), lod)
           + textureLod(blurSource, ctr + vec2( q.x,  q.y), lod);
    return dot(overBackground(s * 0.2).rgb, kLuma);
}

void main()
{
    vec2 p = qt_TexCoord0 * itemSize;
    float d = sceneSdf(p);

    // Drop shadow, below everything.
    vec4 result = vec4(0.0);
    if (shadowColor.a > 0.0 && shadowRadius > 0.0) {
        float ds = sceneSdf(p - vec2(0.0, shadowOffset));
        float s = 1.0 - smoothstep(-shadowRadius * 0.35, shadowRadius, ds);
        float a = shadowColor.a * s * s;
        result = vec4(shadowColor.rgb * a, a);
    }

    // Derivatives before the early return: in a pixel quad on the edge, the
    // pixels that returned leave them undefined.
    float aa = max(fwidth(d), 1e-3);
    vec2 gx = dFdx(qt_TexCoord0);
    vec2 gy = dFdy(qt_TexCoord0);
    float coverage = clamp(0.5 - d / aa, 0.0, 1.0);
    if (coverage <= 0.0) {
        fragColor = result * qt_Opacity;
        return;
    }

    vec2 n = sceneNormal(p);
    float inset = max(-d, 0.0);
    float x = clamp(inset / max(bezel, 1.0), 0.0, 1.0);
    float rim = 1.0 - x;                // 1 at the edge, 0 past the bezel

    vec2 disp = n * refraction * lensProfile(x);
    vec2 duv = disp / itemSize;

    vec4 sharp = sampleDispersed(sharpSource, qt_TexCoord0, duv, gx, gy);
    vec4 blurred = sampleDispersed(blurSource, qt_TexCoord0, duv, gx, gy);
    vec4 c = mix(sharp, blurred, frost);

    float a = c.a;
    vec3 col = a > 1e-4 ? c.rgb / a : vec3(0.0);

    // Colour.
    float l = dot(col, kLuma);
    col = mix(vec3(l), col, saturation) * brightness;

    vec4 t = tint;
    if (adaptive > 0.5) {
        float k = smoothstep(0.3, 0.55, backdropLuminance());
        t = mix(darkTint, tint, k);
    }
    // Qt passes colours premultiplied; mix with the straight colour.
    col = mix(col, t.rgb / max(t.a, 1e-4), t.a);

    // Light.
    float edge = 1.0 - smoothstep(0.0, 1.5, inset);
    float glow = rim * rim;
    float facing = abs(dot(n, normalize(lightDir)));
    float spec = specular * pow(facing, 3.0) * (edge * 0.85 + glow * 0.3);
    col *= 1.0 - innerShadow * glow * (1.0 - facing * 0.5);
    col += vec3(spec + edgeLight * edge);

    a = max(a, t.a);
    vec4 glass = vec4(clamp(col, 0.0, 1.0) * a, a) * coverage;
    result = glass + result * (1.0 - glass.a);

    fragColor = result * qt_Opacity;
}
