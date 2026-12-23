shader_type canvas_item;
// Zeigt den Ausschnitt der Gebietskarte, gedreht wie die Spielkamera, mit verdecktem Unerkundetem.
uniform sampler2D karte : filter_linear, repeat_disable;
uniform sampler2D nebel : filter_linear, repeat_disable;
uniform sampler2D grund : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 ursprung; uniform vec2 masse; uniform vec2 mitte; uniform vec2 groesse; uniform float je_meter; uniform float rund; uniform bool da;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float rausch(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - 0.5) * groesse; vec2 m = p / je_meter; vec2 w = mitte + vec2(0.70711, -0.70711) * m.x + vec2(0.70711, 0.70711) * m.y; vec2 k = (w - ursprung) / masse;
	vec3 leer = texture(grund, (w * 9.0) / 512.0).rgb * 0.75;
	vec2 n = w + (vec2(rausch(w * 0.9), rausch(w * 0.9 + 17.0)) - 0.5) * 1.8; float frei = smoothstep(0.30, 0.72, texture(nebel, (n - ursprung) / masse).r);
	vec2 e = min(k, 1.0 - k) * masse; frei *= smoothstep(0.0, 2.0, min(e.x, e.y));
	vec3 c = leer; if (da) c = mix(leer, texture(karte, k).rgb, frei);
	float kante = frei * (1.0 - frei) * 4.0; c *= 1.0 - 0.35 * kante;
	float a = rund > 0.0 ? 1.0 - smoothstep(rund - 1.0, rund, length(p)) : 1.0; COLOR = vec4(c, a);
}
