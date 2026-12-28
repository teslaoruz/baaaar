#version 440
// The sky outside: `day` 0 night .. 1 noon, clouds, rain, snow, fog and lightning.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float time; float day; float dusk; float cloud; float rain; float snow; float fog; float storm; float radius; float px;
    vec2 size;
};
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + 17.0; a *= 0.5; } return v; }
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r; }
void main() {
    vec2 uv = qt_TexCoord0, p = uv * size, q = vec2(p.x / size.y, uv.y);
    float wide = size.x / size.y;
    vec3 top = mix(vec3(0.025, 0.035, 0.10), vec3(0.09, 0.32, 0.66), day), low = mix(vec3(0.09, 0.11, 0.25), vec3(0.42, 0.66, 0.90), day);
    top = mix(top, vec3(0.16, 0.12, 0.34), dusk * 0.8); low = mix(low, vec3(0.95, 0.48, 0.30), dusk * 0.85);
    vec3 c = mix(top, low, smoothstep(0.0, 1.05, uv.y));
    float clear = 1.0 - cloud;
    vec2 g = floor(p / 3.0); float star = step(0.9965, hash(g)) * (0.55 + 0.45 * sin(time * 1.7 + hash(g + 3.0) * 40.0));
    c += star * (1.0 - day) * (1.0 - dusk) * clear * (1.0 - uv.y * 0.7);
    vec2 orb = vec2(wide * 0.78, mix(0.34, 0.62, dusk)); float r = length(q - orb);
    vec3 warm = mix(vec3(0.80, 0.86, 1.0), mix(vec3(1.0, 0.93, 0.72), vec3(1.0, 0.70, 0.42), dusk), max(day, dusk));
    c += warm * (0.42 * exp(-r * 4.2) + 0.9 * smoothstep(0.125, 0.115, r)) * (1.0 - cloud * 0.93);
    if (day < 0.3) c = mix(c, mix(top, low, uv.y), 0.8 * smoothstep(0.115, 0.10, length(q - orb - vec2(0.05, -0.035))) * (1.0 - dusk) * clear);
    float n = fbm(vec2(q.x * 1.5 - time * 0.018, q.y * 2.6 + 3.0)), m = fbm(vec2(q.x * 3.1 - time * 0.034, q.y * 4.4 + 11.0));
    float puff = smoothstep(0.66 - cloud * 0.44, 0.94 - cloud * 0.30, n * 0.68 + m * 0.42);
    vec3 white = mix(vec3(0.17, 0.19, 0.29), vec3(0.90, 0.93, 0.98), day); white = mix(white, vec3(0.92, 0.60, 0.50), dusk * 0.6);
    white *= 1.0 - (rain + storm) * 0.42;
    c = mix(c, white * 0.66, cloud * cloud * 0.9);
    c = mix(c, white * (0.70 + 0.42 * m), puff * min(1.0, cloud * 1.25 + 0.12) * 0.92);
    c = mix(c, white * 0.92, fog * (0.42 + 0.35 * fbm(vec2(q.x * 1.2 + time * 0.03, q.y * 5.0))));
    if (rain > 0.0) for (int i = 0; i < 3; i++) {
        float k = 1.0 + float(i) * 0.6; vec2 w = vec2(q.x * 34.0 * k + q.y * 5.0, q.y * 3.2 * k - time * (3.1 + float(i)));
        float h = hash(floor(w)); vec2 f = fract(w);
        c += rain * 0.12 / k * step(0.72, h) * smoothstep(0.10, 0.0, abs(f.x - 0.5)) * smoothstep(0.0, 0.9, f.y) * vec3(0.8, 0.9, 1.0);
    }
    if (snow > 0.0) for (int i = 0; i < 3; i++) {
        float k = 7.0 + float(i) * 5.0; vec2 w = vec2(q.x * k + sin(time * 0.6 + q.y * 5.0 + float(i)) * 0.35, q.y * k - time * (1.1 + float(i) * 0.4));
        float h = hash(floor(w)); vec2 f = fract(w) - 0.5 - (vec2(h, fract(h * 7.0)) - 0.5) * 0.5;
        c += snow * 0.7 * step(0.74, h) * smoothstep(0.13, 0.05, length(f));
    }
    if (storm > 0.0) c += storm * 0.55 * step(0.985, hash(vec2(floor(time * 9.0), 2.0))) * vec3(0.8, 0.85, 1.0);
    c *= 1.0 - 0.52 * smoothstep(0.25, 1.0, uv.y);      // words stand at the bottom
    c += (hash(p + fract(time)) - 0.5) * 0.018;
    float a = clamp(0.5 - box(p - size * 0.5, size * 0.5, radius) / px, 0.0, 1.0);
    fragColor = vec4(clamp(c, 0.0, 1.0), 1.0) * a * qt_Opacity;
}
