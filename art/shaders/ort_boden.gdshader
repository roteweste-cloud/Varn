shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Boden der Kampagne: Farbe und Struktur aus dem Thema. COLOR.r = Weg, .g = Rand (0 innen, 1 weit draussen), .b = Zufall
uniform sampler2D boden_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D boden_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weg_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weg_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fels_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fels_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 boden_a : source_color = vec3(0.4);
uniform vec3 boden_b : source_color = vec3(0.3);
uniform vec3 weg_f : source_color = vec3(0.5);
uniform vec3 fels_f : source_color = vec3(0.4);
uniform vec3 ader_f : source_color = vec3(0.0);
uniform float ader = 0.0;
uniform float nass = 0.3;
uniform float mass = 0.32;
uniform float muster = 0.6;      // wie stark die Struktur gegen die Farbe steht
uniform float wellen = 0.0;      // Rippeln wie im Sand
uniform float tiefe = -0.4;      // unter dieser Hoehe wird es dunkel
varying vec3 wpos; varying vec3 wnrm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
vec3 drei(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }
void fragment() {
	vec2 p = wpos.xz; vec3 q = wpos * mass;
	float gross = texture(noise_tex, p * 0.017).r, mittel = texture(noise_tex, p * 0.071 + 0.3).r, fein = texture(noise_tex, p * 0.43).r;
	float steil = smoothstep(0.80, 0.62, wnrm.y);
	vec3 bt = mix(texture(boden_tex, p * mass).rgb, texture(boden_tex, p * mass * 0.41 + 0.37).rgb, 0.4);
	vec3 wt = texture(weg_tex, p * mass * 1.25).rgb;
	vec3 w = pow(abs(wnrm), vec3(4.0)); w /= (w.x + w.y + w.z);
	vec3 ft = drei(fels_tex, wpos * 0.21, w);
	vec3 farbe = mix(boden_a, boden_b, smoothstep(0.35, 0.65, gross * 0.6 + mittel * 0.4));
	vec3 col = farbe * mix(vec3(1.0), bt / max(dot(textureLod(boden_tex, vec2(0.5), 9.0).rgb, vec3(0.333)), 0.05), muster) * (0.82 + 0.36 * fein);
	float s = sin(dot(p, vec2(2.3, 3.1)) + gross * 26.0 + mittel * 6.0) * 0.5 + 0.5; col *= 1.0 - wellen * 0.35 * s;
	float weg = smoothstep(0.35, 0.65, COLOR.r + (mittel - 0.5) * 0.7);
	col = mix(col, weg_f * mix(vec3(1.0), wt / max(dot(textureLod(weg_tex, vec2(0.5), 9.0).rgb, vec3(0.333)), 0.05), 0.75), weg);
	vec3 fc = fels_f * (ft / max(dot(textureLod(fels_tex, vec2(0.5), 9.0).rgb, vec3(0.333)), 0.05)) * (0.75 + 0.5 * mittel);
	fc *= 0.72 + 0.28 * smoothstep(-0.4, 0.4, sin(wpos.y * 3.6 + mittel * 9.0));
	col = mix(col, fc, max(steil, smoothstep(0.55, 0.9, COLOR.g) * 0.7));
	float pf = smoothstep(0.62, 0.70, mittel * 0.6 + gross * 0.4 + nass * 0.25 - 0.1) * (1.0 - steil) * step(0.01, nass);
	col = mix(col, col * 0.35, pf);
	col *= mix(1.0, 0.25, smoothstep(tiefe, tiefe - 1.6, wpos.y));
	float ad = pow(1.0 - abs(texture(noise_tex, p * 0.045 + wpos.y * 0.03).r * 2.0 - 1.0), 14.0) * ader;
	ALBEDO = col; EMISSION = ader_f * ad * (0.6 + 0.4 * sin(TIME * 0.9 + gross * 12.0));
	vec3 n = mix(mix(texture(boden_nrm, p * mass).rgb, texture(weg_nrm, p * mass * 1.25).rgb, weg), drei(fels_nrm, wpos * 0.21, w), steil);
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), pf); NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(mix(0.92, 0.55, nass), 0.12, pf); SPECULAR = 0.45;
}
