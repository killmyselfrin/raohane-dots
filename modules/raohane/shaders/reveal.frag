#version 440
// Bake with Qt 6: qsb --qt6 -o reveal.frag.qsb reveal.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float phase;
    float variant;
    float strength;
    float aspect;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
    float t = clamp(phase, 0.0, 1.0);
    float pulse = 4.0 * t * (1.0 - t) * strength;
    float mask;
    if (variant < 0.5) {
        // Travelling silk wave with a refractive leading edge.
        float wave = sin(uv.y * 8.0 - t * 5.0) + 0.42 * sin(uv.y * 15.0 + t * 4.0);
        float edge = t * 1.22 - 0.11 - uv.x + 0.09 * wave * pulse;
        mask = smoothstep(-0.09, 0.09, edge);
        uv.x += 0.035 * pulse * exp(-24.0 * abs(edge));
    } else if (variant < 1.5) {
        // Radial lens. Normalize against the actual corner distance.
        float r = length(p) / length(vec2(aspect, 1.0) * 0.5);
        float edge = t * 1.26 - 0.13 - r;
        mask = smoothstep(-0.12, 0.12, edge);
        uv += (uv - 0.5) * 0.16 * pulse * sin(edge * 20.0) * exp(-10.0 * abs(edge));
    } else {
        // Staggered glass slats.
        float x = uv.x * (8.0 + 16.0 * strength);
        float edge = t * 1.1 - 0.05 - mix(fract(x), uv.y, 0.27);
        mask = smoothstep(-0.045, 0.045, edge);
        uv.x += (fract(x) - 0.5) * pulse * 0.055;
    }
    fragColor = texture(source, clamp(uv, 0.0, 1.0)) * (qt_Opacity * mask);
}
