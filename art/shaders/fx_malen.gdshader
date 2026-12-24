shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Gemalte Teilchen: Flammen, Rauch, Tropfen, Splitter, Glut. Die Form entsteht aus Rauschen, die Farbe aus einer kleinen Palette in Stufen wie Pinselstriche
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D farben : source_color, filter_linear, repeat_disable;   // links kalter Rand, rechts heisser Kern
uniform int form = 0;          // 0 Flamme, 1 Rauch und Gischt, 2 Funke oder Tropfen, 3 Splitter, 4 ruhige Lichtkugel, 5 stehende Flammenzunge
uniform float hell = 1.0;
uniform float deckt = 1.0;     // 1 deckende Farbe, 0 reines Leuchten
varying float alter; varying float saat; varying vec4 ton;
void vertex() {
	alter = form == 4 ? 0.0 : INSTANCE_CUSTOM.y; saat = fract(float(INSTANCE_ID) * 0.61803 + 0.13); ton = COLOR;
	vec3 gr = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); vec3 mitte = MODEL_MATRIX[3].xyz; vec3 hin = INV_VIEW_MATRIX[2].xyz; vec3 y = INV_VIEW_MATRIX[1].xyz; vec3 x = INV_VIEW_MATRIX[0].xyz;
	if (form == 2 || form == 3) { vec3 u = MODEL_MATRIX[1].xyz / max(gr.y, 0.0001); vec3 q = cross(u, hin); if (length(q) > 0.05) { x = normalize(q); y = u; } }
	else if (form == 5) { mitte += y * gr.y * 0.32; float w = (saat - 0.5) * 0.45; vec3 a = x * cos(w) + y * sin(w); y = (y * cos(w) - x * sin(w)) * 1.55; x = a * 0.85; }
	else if (form < 2) { float w = (saat - 0.5) * (form == 0 ? 0.9 : 6.28); vec3 a = x * cos(w) + y * sin(w); y = y * cos(w) - x * sin(w); x = a; }
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * gr.x, 0.0), vec4(y * gr.y, 0.0), vec4(hin * gr.x, 0.0), vec4(mitte, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = 0.0, k = 0.0;
	if (form == 5) {
		// Unten breit und hell, nach oben zuengelnd und rot
		float o = 0.5 - p.y * 0.5, s = saat * 9.0; float w1 = texture(noise_tex, vec2(p.x * 0.18 + s, p.y * 0.30 + alter * 0.55)).r - 0.5, w2 = texture(noise_tex, vec2(p.x * 0.55 - s, p.y * 0.70 + alter * 1.1)).r - 0.5;
		float x = p.x + w1 * 1.7 * o + w2 * 0.5 * o; float breit = 0.62 * pow(max(1.0 - o, 0.0), 0.75) * smoothstep(-0.02, 0.22, o) * smoothstep(0.0, 0.18, alter) * (1.0 - alter * alter * 0.9); float leib = breit - abs(x) + w2 * 0.35 * o;
		a = smoothstep(0.0, 0.05, leib) * smoothstep(1.0, 0.85, abs(p.x)); k = 0.30 + leib * 1.55 - o * 0.30 - alter * 0.25;
	} else if (form < 2) {
		vec2 o = vec2(saat * 7.3, saat * 3.1); float n = texture(noise_tex, UV * 0.42 + o + vec2(0.0, alter * 0.35)).r, f = texture(noise_tex, UV * 1.25 - o + vec2(0.0, alter * 0.5)).r; float r = n * 0.68 + f * 0.32;
		if (form == 0) {
			vec2 q = vec2(p.x * (1.15 - p.y * 0.45), p.y * 0.86 + 0.06); float leib = 1.0 - length(q) + (r - 0.5) * 1.5 - alter * alter * 0.95; a = smoothstep(0.10, 0.22, leib); k = leib * 0.95 + 0.16 - alter * 0.42 - p.y * -0.10;
		} else { float leib = 1.0 - length(p) + (r - 0.5) * 1.25 - alter * 0.55; a = smoothstep(0.08, 0.42, leib) * smoothstep(1.0, 0.45, alter) * smoothstep(0.0, 0.08, alter); k = clamp(0.34 - p.y * 0.34 - p.x * 0.10 + (f - 0.5) * 0.9, 0.05, 0.92); }
		a *= smoothstep(1.0, 0.80, length(p));
	} else if (form == 2) { float d = abs(p.x) / max(0.10 + 0.55 * smoothstep(1.0, -0.6, p.y) * smoothstep(-1.0, -0.72, p.y), 0.02); a = smoothstep(1.0, 0.55, d) * smoothstep(1.0, 0.7, alter); k = 1.0 - d * 0.7 - alter * 0.45; }
	else if (form == 3) { float d = abs(p.x) * 1.9 + abs(p.y); a = smoothstep(1.0, 0.86, d) * smoothstep(1.0, 0.75, alter); k = 0.45 + 0.45 * step(p.x, 0.12 * sin(saat * 9.0)); }
	else { float d = length(p); a = smoothstep(0.36, 0.30, d); float hof = pow(max(1.0 - d, 0.0), 2.6); vec3 c = ton.rgb * hof * 1.1 * hell + mix(ton.rgb * 1.25, vec3(1.15, 1.05, 0.88), smoothstep(0.24, 0.02, d)) * a * hell; ALBEDO = c; ALPHA = clamp(a * 0.85 + hof * 0.10, 0.0, 1.0); }
	if (form != 4) {
		k = clamp(k, 0.02, 0.98); k = mix(k, (floor(k * 6.0) + 0.5) / 6.0, 0.55);
		a *= ton.a; ALBEDO = texture(farben, vec2(k, 0.5)).rgb * ton.rgb * hell * a; ALPHA = a * deckt;
	}
}
