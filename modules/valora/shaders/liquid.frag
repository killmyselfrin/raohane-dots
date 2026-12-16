#version 440
// qsb --qt6 -o liquid.frag.qsb liquid.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float aspect;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 scale = vec2(aspect, 1.);
    vec2 p = (uv - .5) * scale;
    // Signed distance to a rounded pane and its inward refraction.
    float radius = .045;
    vec2 q = abs(p) - scale * .5 + radius;
    float d = radius - length(max(q, 0.)) - min(max(q.x, q.y), 0.);
    vec2 normal = sign(p) * normalize(max(q, 0.) + vec2(.00001));
    float edge = 1. - smoothstep(0., radius, d);
    vec2 lens = (uv - .5) * .96 + .5 - normal * .038 * edge * edge / scale;
    vec2 tap = .005 / scale;
    vec4 base = texture(source, lens) * .36;
    base += (texture(source, lens + tap) + texture(source, lens - tap)
          + texture(source, lens + vec2(tap.x,-tap.y))
          + texture(source, lens + vec2(-tap.x,tap.y))) * .16;
    base.rgb += base.a * edge * (.13 - .12 * dot(normal, vec2(.6,.8)));
    fragColor = base * qt_Opacity * smoothstep(0., .003, d);
}
