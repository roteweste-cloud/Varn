shader_type spatial;
// Vorab gerechnetes Landschaftsbild. Die Flaeche ist nur ein Traeger: Tiefe, Lage und Oberflaeche jedes Bildpunkts kommen aus der Kachel,
// dadurch verdecken Mauern die Figuren, Figuren werfen Schatten hinein und Zauber beleuchten es.
render_mode cull_disabled, ambient_light_disabled, fog_disabled, depth_draw_always;
uniform sampler2D farbe : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D licht : filter_linear_mipmap, repeat_disable;
uniform sampler2D normale : filter_linear_mipmap, repeat_disable;
uniform sampler2D albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D hoehe : filter_nearest, repeat_disable;
uniform vec4 feld;            // sx0, sy1, Breite, Hoehe dieser Kachel in Metern
uniform vec2 innen;           // Rand und Anteil der Nutzflaeche in der Kachel
uniform float h0 = -10.0;
uniform float h1 = 50.0;
uniform float weiss = 4.0;
uniform float wasser = -999.0;   // Hoehe des gemalten Wassers, dort liegt bewegter Schimmer
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
const float LUFT = 0.14;         // so weit rueckt das Bild nach hinten, damit Fuesse nicht in Pflastersteinen versinken
global uniform vec3 kul_schalter;   // Hauptlicht, Flackern, Schaltlicht
global uniform vec3 kul_schatten;   // Farbe, die im Schatten einer Figur bleibt
const float S = 0.766044443;
const float C = 0.642787610;
const float Q = 0.707106781;
varying vec2 schirm;
varying vec3 _haupt;
void vertex() { schirm = vec2(feld.x + UV.x * feld.z, feld.y - UV.y * feld.w); }
vec3 zurueck(vec3 y) { y = min(y, vec3(0.9999)); vec3 a = 1.0 - y; float w = weiss * weiss; return w * 0.5 * (sqrt(a * a + 4.0 * y / w) - a); }
void fragment() {
	vec2 uv = innen.x + UV * innen.y;
	vec3 ho = texture(hoehe, uv).rgb; float h = h0 + (h1 - h0) * (ho.r * 65280.0 + ho.g * 255.0) / 65535.0;
	float t = (C * schirm.y - h) / S;
	vec3 p = vec3(Q * schirm.x - S * Q * schirm.y - C * Q * t, h, -Q * schirm.x - S * Q * schirm.y - C * Q * t);
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	LIGHT_VERTEX = v;
	vec4 k = PROJECTION_MATRIX * vec4(v.xy, v.z - LUFT, 1.0); DEPTH = clamp(k.z / k.w, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(texture(normale, uv).rgb * 2.0 - 1.0, 0.0)).xyz);
	vec3 bild = zurueck(texture(farbe, uv).rgb); vec3 a = texture(licht, uv).rgb;
	vec3 al = max(texture(albedo, uv).rgb, vec3(0.03)); ALBEDO = al; ROUGHNESS = 1.0; SPECULAR = 0.0;
	bild *= max(1.0 - a.g * (1.0 - kul_schalter.g) - a.b * (1.0 - kul_schalter.b), 0.0);
	_haupt = bild * min(a.r * 1.25, 0.88) * (1.0 - kul_schatten);   // Figurenschatten etwas kraeftiger als gerechnet, damit sie am Boden haften
	EMISSION = bild - _haupt;
	if (abs(h - wasser) < 0.03) {
		float n = textureLod(noise_tex, p.xz * vec2(0.16, 0.30) + TIME * vec2(0.010, 0.016), 0.0).r + textureLod(noise_tex, p.xz * vec2(0.37, 0.61) - TIME * vec2(0.014, 0.009), 0.0).r;
		EMISSION += vec3(1.0, 0.479, 0.171) * 0.5 * (smoothstep(0.02, 0.0, abs(n - 1.0)) * 0.7 + smoothstep(1.18, 1.38, n) * 0.35);
	}
	 _haupt *= kul_schalter.r / al;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) { DIFFUSE_LIGHT += _haupt * ATTENUATION; }
	else { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * clamp(dot(NORMAL, LIGHT), 0.0, 1.0) / PI; }
}
