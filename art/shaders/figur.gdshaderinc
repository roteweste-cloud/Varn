// Figuren vor gemalter Kulisse. Licht kommt aus der Lichtkarte des Orts (Farbe am Standort) und von der Sonne des Bildes,
// die Uebergaenge sind weich wie gemalt, ohne Plastikglanz und ohne Leuchtrand.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D emissive_tex : source_color, filter_linear_mipmap, hint_default_black;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float ao_strength = 0.0;
uniform float metal_strength = 0.0;
uniform float vertex_tint = 0.0;
uniform vec3 glow_color : source_color = vec3(0.3, 0.95, 0.85);
uniform float glow_strength = 0.0;
uniform float cutout = 0.0;
uniform float saturation = 0.82;
uniform float gewebe = 0.0;     // gewebter Stoff: Faden, ausgeblichene Kanten
uniform float straehnig = 0.0;  // Haar: Laengsstriche, Spitzen laufen aus
uniform float maschen = 0.0;    // Fischernetz: nur die Schnuere bleiben stehen
global uniform sampler2D kul_grund : filter_linear, repeat_disable;
global uniform vec4 kul_feld;   // x0, z0, 1/Breite, 1/Tiefe
global uniform float kul_sonne; // so hell ist ein voll besonnter Boden
global uniform vec3 kul_schalter;
instance uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float dissolve = 0.0;
varying vec3 wpos;
varying vec3 fuss;
varying vec3 wnrm;
varying float _sonne;
varying float _glatt;
varying float _metall;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; fuss = MODEL_MATRIX[3].xyz; wnrm = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec4 a = texture(albedo_tex, UV); if (a.a < cutout) discard;
	vec3 col = a.rgb * tint * mix(vec3(1.0), COLOR.rgb, vertex_tint); vec3 orm = texture(orm_tex, UV).rgb;
	float n1 = texture(noise_tex, UV * 1.3).r, n2 = texture(noise_tex, UV * 5.0).r;
	col *= 0.80 + 0.40 * smoothstep(0.25, 0.75, n1 * 0.6 + n2 * 0.4);   // gemalte Flecken statt glatter Flaeche
	if (maschen > 0.0) {
		vec2 q = vec2(UV.x + UV.y, UV.x - UV.y) * maschen; vec2 r = abs(fract(q) - 0.5); vec2 br = fwidth(q); float s = max(smoothstep(0.34, 0.40, r.x), smoothstep(0.34, 0.40, r.y)); if (s < 0.5) discard;
		col *= 0.7 + 0.5 * smoothstep(0.38, 0.5, max(r.x, r.y));
	}
	if (gewebe > 0.0) {
		vec2 q = UV * 90.0; float fa = sin(q.x * 6.283) * sin(q.y * 6.283); float w = clamp(1.5 - max(fwidth(q.x), fwidth(q.y)) * 2.5, 0.0, 1.0);
		col *= 1.0 + fa * 0.10 * gewebe * w; col = mix(col, col * vec3(0.72, 0.70, 0.62) + vec3(0.02, 0.018, 0.012), gewebe * smoothstep(0.52, 0.74, n2 * 0.5 + UV.y * 0.36));   // Schmutz am Saum
		col = mix(col, col * 1.35 + 0.012, gewebe * 0.6 * smoothstep(0.55, 0.8, n1));
	}
	if (straehnig > 0.0) { float s = texture(noise_tex, vec2(UV.x * 9.0, UV.y * 0.25)).r; if (s < smoothstep(0.45, 1.05, UV.y) * 0.62) discard; col *= 0.55 + 1.1 * smoothstep(0.35, 0.75, s); }
	float g = dot(col, vec3(0.299, 0.587, 0.114)); col = mix(vec3(g), col, min(saturation * 1.12, 1.05));
	float edge = 0.0;
	if (dissolve > 0.0) { float dn = texture(noise_tex, UV * 2.0).r; if (dn < dissolve) discard; edge = 1.0 - smoothstep(0.0, 0.07, dn - dissolve); }
	// Wie von Hand gemalt: unten satter und dunkler, zu Schultern und Kopf hin heller
	float hoch = wpos.y - fuss.y; col *= mix(0.70, 1.10, smoothstep(0.0, 1.35, hoch));
	ALBEDO = col; ROUGHNESS = max(orm.g, 0.4); METALLIC = 0.0; SPECULAR = 0.0;
	_metall = orm.b * metal_strength; _glatt = 1.0 - ROUGHNESS;
	vec3 nm = texture(normal_tex, UV).rgb; float d1 = texture(noise_tex, UV * vec2(3.1, 1.7)).r, d2 = texture(noise_tex, UV * vec2(3.1, 1.7) + vec2(0.018, 0.0)).r, d3 = texture(noise_tex, UV * vec2(3.1, 1.7) + vec2(0.0, 0.018)).r;
	nm.xy += (vec2(d1 - d2, d1 - d3)) * mix(0.6, 0.22, gewebe); NORMAL_MAP = nm;   // Knitter und Dellen
	vec4 l = texture(kul_grund, (wpos.xz - kul_feld.xy) * kul_feld.zw); l = l * l * 4.0;
	_sonne = smoothstep(0.12, 0.62, l.a / max(kul_sonne, 0.01)) * kul_schalter.r;
	// Himmel von oben, zurueckgeworfenes Licht vom Boden
	float ao = mix(1.0, orm.r, ao_strength); float oben = wnrm.y * 0.5 + 0.5; vec3 zurueck = vec3(0.42, 0.36, 0.30) * (l.rgb + _sonne * kul_sonne * vec3(0.9, 0.7, 0.5) * 0.35);
	vec3 rund = mix(zurueck, l.rgb * 1.40, oben) * ao; float rand = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.5);
	EMISSION = ALBEDO * rund + rund * rand * 0.16 * oben + texture(emissive_tex, UV).rgb * glow_color * glow_strength + flash.rgb * vec3(1.0, 0.72, 0.48) * flash.a * 0.34 * pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.5) + edge * vec3(1.6, 1.35, 1.05);
}
void light() {
	float d = dot(NORMAL, LIGHT); float weich = smoothstep(-0.22, 0.95, d); weich *= weich * 0.35 + 0.65; float s = LIGHT_IS_DIRECTIONAL ? _sonne : 1.0;
	vec3 h = normalize(LIGHT + VIEW); float gl = pow(max(dot(NORMAL, h), 0.0), mix(8.0, 48.0, _glatt)) * mix(0.05 + 0.25 * _glatt, 1.1, _metall);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * s * weich; SPECULAR_LIGHT += LIGHT_COLOR / PI * ATTENUATION * s * gl * mix(vec3(1.0), ALBEDO * 2.0, _metall) * step(0.0, d);
}
