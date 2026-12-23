shader_type canvas_item;
// Macht aus der Aufnahme von oben eine kolorierte Tuschezeichnung. weg = begehbare Flaeche in Weiss.
uniform sampler2D foto : filter_linear, repeat_disable;
uniform sampler2D weg : filter_linear, repeat_disable;
uniform vec2 punkt;            // ein Pixel in UV
uniform float je_meter = 14.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float rausch(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float hell(vec2 p) { return dot(texture(foto, p).rgb, vec3(0.3, 0.55, 0.15)); }
float flaeche(vec2 uv, float r) { float s = 0.0; for (int i = 0; i < 12; i++) { float a = float(i) * 0.5236; s += texture(weg, uv + vec2(cos(a), sin(a)) * punkt * r).r; } return s / 12.0; }
void fragment() {
	vec2 q = UV + (vec2(rausch(UV / punkt * 0.09), rausch(UV / punkt * 0.09 + 31.0)) - 0.5) * punkt * 3.0;
	float w = flaeche(q, je_meter * 0.42); float geht = smoothstep(0.10, 0.42, w); float rand = smoothstep(0.02, 0.20, w) * (1.0 - smoothstep(0.24, 0.52, w));
	float gx = hell(q + vec2(punkt.x, 0) * 1.4) - hell(q - vec2(punkt.x, 0) * 1.4); float gy = hell(q + vec2(0, punkt.y) * 1.4) - hell(q - vec2(0, punkt.y) * 1.4);
	float strich = smoothstep(0.05, 0.26, length(vec2(gx, gy)));
	vec3 c = texture(foto, q).rgb; c = pow(c, vec3(0.80)) * 1.25; float g = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 innen = mix(vec3(g), c, 0.62) * vec3(1.10, 0.99, 0.82) + vec3(0.115, 0.090, 0.050);
	vec3 aussen = mix(vec3(g), c, 0.28) * vec3(0.40, 0.48, 0.52) + vec3(0.010, 0.022, 0.028);
	c = mix(aussen, innen, geht); c *= 1.0 - strich * mix(0.30, 0.52, geht); c = mix(c, vec3(0.055, 0.042, 0.032), rand * 0.85);
	c *= 0.93 + 0.14 * rausch(UV / punkt * 0.5);
	COLOR = vec4(c, 1.0);
}
