#version 440
// A sheet of glass: lit from above, with an edge that catches the light and a trace of grain.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float radius; float border; float sheen; float grain; float px;
    vec2 size; vec4 fill; vec4 rim; vec4 warmth;
};
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void main() {
    vec2 p = qt_TexCoord0 * size;
    float d = box(p - size * 0.5, size * 0.5, radius);
    float cover = clamp(0.5 - d / px, 0.0, 1.0);
    vec4 c = vec4(fill.rgb * fill.a, fill.a);
    float light = sheen * (0.10 * exp(-p.y / 16.0) + 0.045 * exp(-p.y / 70.0));
    c = c * (1.0 - light) + vec4(light);
    float under = warmth.a * exp(-(size.y - p.y) / 26.0);
    c = c * (1.0 - under) + vec4(warmth.rgb * under, under);
    c.rgb = clamp(c.rgb + (hash(floor(p / px)) - 0.5) * grain * 0.05 * c.a, 0.0, c.a);
    if (border > 0.0) {
        float edge = clamp(0.5 + (d + border) / px, 0.0, 1.0);
        float up = 1.0 - smoothstep(0.0, min(size.y, 90.0), p.y);
        float a = rim.a * mix(1.0, mix(0.45, 1.75, up), sheen) * edge;
        c = c * (1.0 - min(a, 1.0)) + vec4(rim.rgb, 1.0) * min(a, 1.0);
    }
    fragColor = c * cover * qt_Opacity;
}
