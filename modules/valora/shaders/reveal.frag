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

float hexagon(vec2 v) {
    vec2 cell = vec2(1.0, 1.73205);
    vec2 a = mod(v, cell) - cell * 0.5;
    vec2 b = mod(v + cell * 0.5, cell) - cell * 0.5;
    vec2 h = abs(dot(a,a) < dot(b,b) ? a : b);
    return 2.0 * max(h.x, dot(h, vec2(0.5, 0.866025)));
}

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
    } else if (variant < 2.5) {
        // Staggered glass slats.
        float x = uv.x * (8.0 + 16.0 * strength);
        float edge = t * 1.1 - 0.05 - mix(fract(x), uv.y, 0.27);
        mask = smoothstep(-0.045, 0.045, edge);
        uv.x += (fract(x) - 0.5) * pulse * 0.055;
    } else {
        float r = length(p) / length(vec2(aspect, 1.0) * 0.5);
        float angle = atan(p.y, p.x + 0.000001) / 6.2831853;
        float field = uv.x;
        if (variant < 3.5) field = (uv.x + uv.y) * 0.5; // swipe
        else if (variant < 4.5) field = uv.x + pulse * (0.047*sin(uv.y*47.) + 0.024*sin(uv.y*127.)); // paint
        else if (variant < 5.5) field = fract(angle + 0.25); // clock
        else if (variant < 6.5) field = 0.68*r + 0.32*hexagon(p*12.); // hex
        else if (variant < 7.5) field = r + 0.13*pulse*sin(p.x*21.+sin(p.y*18.))*cos(p.y*24.); // ink
        else if (variant < 8.5) field = fract(angle + r*1.7); // spiral
        else if (variant < 9.5) field = abs(uv.x*2.-1.); // curtain
        else if (variant < 10.5) field = abs(uv.x-.5)+abs(uv.y-.5); // diamond
        else if (variant < 11.5) field = 1.-uv.y + pulse*.06*sin(uv.x*21.+t*7.); // tide
        else if (variant < 12.5) field = r*(0.78+0.22*cos(angle*37.699)); // petals
        else if (variant < 13.5) field = mix(uv.x,abs(fract((uv.x+uv.y)*7.)*2.-1.),.38); // prism
        else if (variant < 14.5) field = r + pulse*.08*sin(41.*r-12.*t); // ripple
        else if (variant < 15.5) field = fract(angle*8.+r*.24); // shutter
        else if (variant < 16.5) field = uv.y*.6 + .4*fract(sin(floor(uv.x*82.)*37.72)*147.1); // rain
        float feather = 0.014 + 0.07 * strength;
        float edge = mix(-feather, 1.0 + feather, t) - field;
        mask = smoothstep(-feather, feather, edge);
        uv += (uv - 0.5) * 0.06 * pulse * exp(-16.0 * abs(edge));
    }
    fragColor = texture(source, clamp(uv, 0.0, 1.0)) * (qt_Opacity * mask);
}
