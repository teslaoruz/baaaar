#version 440
// A round gauge: `sweep` 1 is a full ring, less leaves a gap at the bottom.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float value; float sweep; float thick; float px; float side;
    vec4 from; vec4 to; vec4 rail;
};
const float TAU = 6.28318530718;
float line(vec2 p, float a, float r) {              // distance to an arc of `a` radians from the start
    float t = atan(p.x, -p.y); t = t < 0.0 ? t + TAU : t;
    if (t <= a) return abs(length(p) - r) - thick * 0.5;
    vec2 e = r * vec2(sin(a), -cos(a));
    return min(length(p - vec2(0.0, -r)), length(p - e)) - thick * 0.5;
}
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * side;
    float start = sweep >= 1.0 ? 0.0 : TAU * (0.5 + (1.0 - sweep) * 0.5), s = sin(-start), c = cos(-start);
    p = mat2(c, s, -s, c) * p;
    float r = (side - thick) * 0.5 - px * 0.5, full = sweep * TAU, a = full * clamp(value, 0.0, 1.0);
    float back = clamp(0.5 - line(p, min(full, TAU - 0.0001), r) / px, 0.0, 1.0);
    vec4 o = vec4(rail.rgb, 1.0) * rail.a * back;
    if (value > 0.004) {
        float t = atan(p.x, -p.y); t = t < 0.0 ? t + TAU : t;
        vec4 k = mix(from, to, clamp(t / max(a, 0.001), 0.0, 1.0));
        float on = clamp(0.5 - line(p, a, r) / px, 0.0, 1.0) * k.a;
        o = o * (1.0 - on) + vec4(k.rgb, 1.0) * on;
    }
    fragColor = o * qt_Opacity;
}
