#version 440
// qsb --qt6 -o liquid.frag.qsb liquid.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 paneSize;
    vec2 screenSize;
    vec2 origin;
    vec2 light;
    float curve;
    float depth;
    float gloss;
    float dispersion;
    float saturation;
    float density;
    vec4 tone;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    // All distances use logical pixels. The sampled wallpaper stays stationary
    // while the window moves, including on fractional-scale displays.
    vec2 local = qt_TexCoord0 * paneSize;
    vec2 p = local - paneSize * .5;
    float r = clamp(curve, 1., min(paneSize.x, paneSize.y) * .5);
    vec2 q = abs(p) - paneSize * .5 + r;
    vec2 corner = max(q, vec2(0.));
    float d = r - length(corner) - min(max(q.x, q.y), 0.);
    // Blend the side normals inside the bevel to avoid diagonal seams.
    vec2 gradient = max(q + vec2(48.), vec2(0.));
    vec2 n = sign(p) * gradient / max(length(gradient), .001);
    float edge = 1. - smoothstep(0., 18. + depth * 44., d);
    float bend = depth * (5. + 19. * edge) * edge;
    vec2 uv = (origin + local - n * bend - p * depth * .026) / screenSize;
    vec3 rgb = texture(source, uv).rgb;
    if (dispersion > 0. && edge > 0.) {
        vec2 shift = n * edge * dispersion * 5. / screenSize;
        rgb.r = texture(source, uv + shift).r;
        rgb.b = texture(source, uv - shift).b;
    }
    float luma = dot(rgb, vec3(.2126,.7152,.0722));
    rgb = mix(vec3(luma), rgb, saturation);
    vec2 direction = normalize(light - local + vec2(.01));
    float fresnel = pow(abs(dot(direction, n)), 3.);
    float rim = 1. - smoothstep(.3, 1.8, d);
    float reflection = gloss * (.15 + fresnel) * (rim * .72 + edge * edge * .28);
    float alpha = smoothstep(0., max(fwidth(d), .5), d) * qt_Opacity;
    fragColor = vec4(clamp(mix(tone.rgb, rgb, density) + vec3(reflection), 0., 1.) * alpha, alpha);
}
