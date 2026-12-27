#version 440

// One direction of a separable Gaussian blur: 9 taps, `delta` apart (in
// texture coordinates). Run horizontally, then vertically.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 delta;
};

layout(binding = 1) uniform sampler2D src;

void main()
{
    const float w0 = 0.2270270270;
    const float w1 = 0.1945945946;
    const float w2 = 0.1216216216;
    const float w3 = 0.0540540541;
    const float w4 = 0.0162162162;
    vec2 uv = qt_TexCoord0;
    vec4 c = texture(src, uv) * w0;
    c += (texture(src, uv + delta) + texture(src, uv - delta)) * w1;
    c += (texture(src, uv + 2.0 * delta) + texture(src, uv - 2.0 * delta)) * w2;
    c += (texture(src, uv + 3.0 * delta) + texture(src, uv - 3.0 * delta)) * w3;
    c += (texture(src, uv + 4.0 * delta) + texture(src, uv - 4.0 * delta)) * w4;
    fragColor = c * qt_Opacity;
}
