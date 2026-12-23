shader_type spatial;
// Die Flutwand: Wasser steigt an der Vorderseite hoch, am Kamm bricht es zu Schaum.
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos; varying float hoch;
void vertex() { hoch = UV.y; wpos = VERTEX; }
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float streif = texture(noise_tex, vec2(wpos.z * 0.16, wpos.y * 0.05 - TIME * 0.32)).r;
	float fein = texture(noise_tex, vec2(wpos.z * 0.45 + wpos.x * 0.2, wpos.y * 0.22 - TIME * 0.55)).r;
	float ruecken = smoothstep(0.78, 0.95, hoch);
	float flaeche = texture(noise_tex, wpos.xz * 0.21 + TIME * vec2(-0.05, 0.02)).r;
	float kamm = smoothstep(0.42, 0.74, hoch) * (1.0 - ruecken);
	float schaum = smoothstep(0.40, 0.18, streif) * 0.30 + kamm * smoothstep(0.52, 0.24, fein) + ruecken * smoothstep(0.36, 0.16, flaeche) * mix(0.9, 0.35, smoothstep(1.0, 1.2, hoch)) + smoothstep(0.16, 0.0, hoch) * 0.5;
	schaum = clamp(schaum, 0.0, 1.0);
	vec3 w = mix(vec3(0.010, 0.060, 0.072), vec3(0.02, 0.10, 0.10), smoothstep(0.0, 0.7, hoch) * (1.0 - ruecken * 0.75));
	ALBEDO = mix(w, vec3(0.27, 0.35, 0.34), schaum);
	EMISSION = w * 0.25 * (1.0 - ruecken) + vec3(0.04, 0.06, 0.06) * schaum;
	ROUGHNESS = mix(0.14, 0.85, schaum); SPECULAR = 0.5;
}
