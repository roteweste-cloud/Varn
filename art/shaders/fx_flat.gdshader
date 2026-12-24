shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Gezeichnetes am Boden und in der Luft. mode 0 Welle, 1 Schwung einer Klinge, 2 Kreis, 3 Bahn, 4 Warnung, 5 Rest am Boden, 6 Strudel, 7 Netz, 8 Warnbahn, 9 Stich
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D farben : source_color, filter_linear, repeat_disable;
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.32);
uniform int mode = 0;
uniform int stil = 0;          // Welle: 0 Staub, 1 Glut, 2 Wasser, 3 Klang
uniform float progress : hint_range(0, 1) = 0.0;
uniform float arc = 2.0;
uniform float strength = 1.0;
uniform float hell = 1.0;
uniform float gross = 1.0;     // Radius in Metern, damit Striche ueberall gleich dick sind
uniform vec2 mass = vec2(1.0); // Laenge und Breite einer Bahn
vec3 f(float k) { return texture(farben, vec2(clamp(k, 0.02, 0.98), 0.5)).rgb; }
// Pinselstrich um den Radius m: Breite in Metern, mit rauem Rand und Luecken
float strich(float r, float m, float b, float n) { float w = b * (0.55 + 0.9 * n) / gross; float e = fwidth(r) * 1.2; return smoothstep(w + e, w * 0.45, abs(r - m)) * smoothstep(0.20, 0.42, n); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), ang = atan(p.x, p.y); vec3 c = color; float a = 0.0, h = hell;
	float n = texture(noise_tex, p * 0.42 * min(gross, 4.0) * 0.5 + 0.37).r, fein = texture(noise_tex, p * gross * 0.55).r;
	if (mode == 0) {
		float s = 1.0 - pow(1.0 - progress, 2.6), m = mix(0.12, 0.90, s), weg = 1.0 - smoothstep(0.45, 1.0, progress);
		if (stil == 3) {
			// Klang: Wellenkaemme, aussen scharf, nach innen auslaufend und immer wieder abreissend
			float zieh = texture(noise_tex, p * 0.9 / max(r, 0.15) * 0.8 + 0.2).r;
			for (int i = 0; i < 3; i++) { float mi = (m - float(i) * 0.17 * (0.35 + s)) + (n - 0.5) * 0.05; float d = mi - r; float q = smoothstep(0.0, 0.012, d) * smoothstep(0.13 - float(i) * 0.03, 0.0, d) * step(0.05, mi); a = max(a, q * smoothstep(0.24, 0.58, zieh + q * 0.28 - float(i) * 0.05) * (1.0 - float(i) * 0.25)); }
			a *= weg * 0.85; c = f(0.30 + a * 0.62 + (fein - 0.5) * 0.3);
		}
		else {
			float d = (m + (n - 0.5) * 0.13 - r); float front = smoothstep(0.0, 0.035, d); float spur = stil == 2 ? 0.30 : 0.42; float zug = front * smoothstep(spur, 0.0, d);
			float faser = texture(noise_tex, vec2(p.x * 0.9 / max(r, 0.12), p.y * 0.9 / max(r, 0.12)) * 1.1 + r * 0.25).r; a = zug * smoothstep(0.30, 0.62, faser * 0.65 + zug * 0.42) * weg;
			float k = stil == 2 ? 0.30 + 0.62 * smoothstep(0.10, 0.0, d) + (fein - 0.5) * 0.5 : 0.18 + zug * 0.75 * (1.0 - progress * 0.7) + (fein - 0.5) * 0.4; c = f(k); a *= stil == 0 ? 0.38 : 0.85;
		}
	} else if (mode == 1) {
		// Ein breiter Pinselzug, aussen scharf, innen in Borsten auslaufend. Der Kopf laeuft voraus, der Schweif folgt
		float t = clamp((ang + arc * 0.5) / arc, 0.0, 1.0), kopf = min(progress * 2.6, 1.0), hint = max(progress * 1.5 - 0.62, 0.0); float da = step(abs(ang), arc * 0.5);
		float faden = texture(noise_tex, vec2(r * 5.0, 0.31)).r, rau = texture(noise_tex, vec2(r * 2.6, ang * 0.35)).r;   // Borsten: jede laeuft auf ihrem Kreis und reisst woanders ab
		float laenge = clamp((t - hint) / max(kopf - hint, 0.05), 0.0, 1.0) * step(t, kopf) * step(hint, t); float dick = 0.52 * pow(laenge, 0.7) * smoothstep(1.0, 0.86, laenge) + 0.012;
		float v = (0.975 - r) / dick; float voll = smoothstep(0.0, 0.04, v) * smoothstep(1.0, 0.0, v); float zug = smoothstep(0.38, 0.62, faden * 0.75 + laenge * 0.42 - v * 0.42 + (rau - 0.5) * 0.35);
		a = da * voll * zug * step(0.02, laenge) * (1.0 - smoothstep(0.55, 1.0, progress)); float grat = smoothstep(0.16, 0.03, v) * step(0.0, v) * da * smoothstep(0.1, 0.5, laenge) * (1.0 - smoothstep(0.4, 0.9, progress)); a = max(a * 0.82, grat * 0.95);
		float k = 0.40 + grat * 0.55 + (faden - 0.5) * 0.7 + laenge * 0.12; c = f(k) * color; a *= strength;
	} else if (mode == 2) {
		float an = smoothstep(0.0, 0.05, progress) * (1.0 - smoothstep(0.88, 1.0, progress)); float zwoelf = abs(fract(ang / 6.28318 * 24.0) - 0.5); float marke = smoothstep(0.10, 0.05, abs(zwoelf - 0.5) * r * gross * 0.28) * step(1.0 - 0.42 / gross, r) * step(r, 1.0 - 0.16 / gross);
		float l = max(strich(r, 1.0 - 0.09 / gross, 0.040, n + 0.12), strich(r, 1.0 - 0.46 / gross, 0.018, fein + 0.18) * 0.75); l = max(l, marke * 0.6 * smoothstep(0.3, 0.5, fein + 0.1));
		float fl = (1.0 - smoothstep(0.90, 0.98, r)) * (0.03 + 0.07 * smoothstep(0.45, 0.75, n)); a = (l * 0.80 + fl) * an * strength; c = color * (0.75 + 0.5 * fein);
	} else if (mode == 4) {
		float an = smoothstep(0.0, 0.12, progress); float l = strich(r, 1.0 - 0.09 / gross, 0.060, n + 0.2); float voll = smoothstep(progress + 0.02, progress - 0.03, r + (fein - 0.5) * 0.10); float saum = smoothstep(0.10, 0.0, abs(r - progress)) * step(r, 0.97);
		a = (l * 0.92 + voll * (0.20 + 0.12 * n) + saum * 0.30 * fein) * an * step(r, 1.0) * (1.0 - smoothstep(0.97, 1.0, progress)); c = color * (0.70 + 0.5 * fein);
	} else if (mode == 3) {
		// Bahn von unten (y = 1) nach oben: geworfenes Feuer, Wasserwoge, Lichtstrahl
		float q = p.x, l = 1.0 - UV.y; float rn = texture(noise_tex, vec2(UV.x * mass.y * 0.22, l * mass.x * 0.10 - progress * 0.55)).r, rf = texture(noise_tex, vec2(UV.x * mass.y * 0.8, l * mass.x * 0.30 - progress * 1.3)).r;
		float kopf = smoothstep(0.0, 0.06, min(progress * 3.2, 1.05) - l), leib = 1.0 - abs(q) * (1.0 + 0.4 * (1.0 - l)) + (rn - 0.5) * 1.3 + (rf - 0.5) * 0.5 - pow(progress, 1.6) * 1.5; a = smoothstep(0.12, 0.30, leib) * kopf * smoothstep(0.0, 0.05, l) * smoothstep(1.0, 0.93, l); float k = leib * 0.72 + 0.10; c = f(mix(k, (floor(k * 6.0) + 0.5) / 6.0, 0.5));
		if (stil != 1) {
			// Woge: Schaum am Rand, Kaemme quer zur Bahn, dazwischen durchsichtig
			float bug = l * mass.x * 0.55 + q * q * 0.9 - progress * 2.4 + (rn - 0.5) * 1.6; float kamm = pow(abs(sin(bug * 3.14159)), 7.0) * smoothstep(0.30, 0.60, rf + 0.12); float saum = smoothstep(0.42, 0.12, leib); float schaum = clamp(max(kamm, saum * 0.8), 0.0, 1.0);
			c = f(0.22 + schaum * 0.70 + (rf - 0.5) * 0.25); a *= 0.50 + 0.45 * schaum;
		}
	} else if (mode == 5) {
		float leib = 1.0 - r + (n - 0.5) * 0.9 + (fein - 0.5) * 0.35; a = smoothstep(0.15, 0.55, leib) * strength * (1.0 - smoothstep(0.35, 1.0, progress)) * smoothstep(0.0, 0.03, progress); c = color; if (stil == 1) { float ri = texture(noise_tex, p * gross * 1.3 + 0.7).r; float gl = smoothstep(0.022, 0.004, abs(ri - 0.5)) * smoothstep(0.40, 0.60, fein) * smoothstep(0.75, 0.1, progress) * smoothstep(0.15, 0.6, leib) * (0.7 + 0.3 * sin(TIME * 3.0 + n * 20.0)); c = mix(c, vec3(2.4, 0.55, 0.08), gl); a = max(a, gl * 0.95); }
	} else if (mode == 6) {
		float dreh = ang + 2.2 / max(r + 0.18, 0.18) + TIME * 2.6; float s = texture(noise_tex, vec2(cos(dreh), sin(dreh)) * 0.32 + r * 0.35).r; float schaum = smoothstep(0.54, 0.66, s); float an = smoothstep(0.0, 0.08, progress) * (1.0 - smoothstep(0.85, 1.0, progress)); a = (0.34 + 0.5 * schaum) * smoothstep(1.0, 0.72, r + (n - 0.5) * 0.25) * an; c = f(0.20 + 0.65 * schaum + 0.15 * r - 0.25 * smoothstep(0.35, 0.0, r));
	} else if (mode == 7) {
		float auf = smoothstep(0.0, 0.10, progress); vec2 q = p / max(auf, 0.05); float qr = length(q); float zug = 1.0 + 0.10 * (n - 0.5); vec2 g = vec2(q.x + q.y, q.x - q.y) * gross * 1.15 * zug + (fein - 0.5) * 0.22; vec2 lin = abs(fract(g) - 0.5); vec2 br = fwidth(g) * 1.2; vec2 seil = smoothstep(vec2(0.41) - br, vec2(0.46), lin); float s = max(seil.x, seil.y); s = max(s, strich(qr, 0.95, 0.05, n + 0.3));
		a = s * step(qr, 0.98) * (1.0 - smoothstep(0.80, 1.0, progress)); c = f(0.22 + 0.45 * fein + 0.30 * smoothstep(0.42, 0.5, max(lin.x, lin.y)));
	} else if (mode == 8) {
		float l = 1.0 - UV.y; float rand = smoothstep(0.86 , 0.93, abs(p.x)) * smoothstep(1.0, 0.97, abs(p.x)); float rn = texture(noise_tex, UV * mass * 0.30).r; a = (rand * smoothstep(0.2, 0.4, rn + 0.15) * 0.9 + step(l, progress) * (0.18 + 0.16 * rn)) * smoothstep(0.0, 0.1, progress) * (1.0 - smoothstep(0.97, 1.0, progress)); c = color * (0.7 + 0.5 * rn);
	} else if (mode == 9) {
		float l = 1.0 - UV.y; float kopf = min(progress * 3.5, 1.0), hint = max(progress * 1.6 - 0.6, 0.0); float t = clamp((l - hint) / max(kopf - hint, 0.05), 0.0, 1.0) * step(l, kopf); float br = 0.75 * pow(t, 0.8) * smoothstep(1.0, 0.72, t) + 0.02; float faden = texture(noise_tex, vec2(UV.x * 0.8, l * 0.12)).r;
		a = smoothstep(br, br * 0.35, abs(p.x)) * smoothstep(0.25, 0.55, faden + t * 0.35) * step(0.01, t) * (1.0 - smoothstep(0.5, 1.0, progress)) * 0.9; c = f(0.95 - abs(p.x) * 0.8);
	}
	a = clamp(a, 0.0, 1.0); ALBEDO = c * h * a; ALPHA = a;
}
