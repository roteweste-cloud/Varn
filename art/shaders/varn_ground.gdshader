shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Marktboden: Pflaster, Schlick in den Fugen, Pfuetzen in Senken, feiner Salzrand.
uniform sampler2D stone_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_arm : filter_linear_mipmap, repeat_enable;
uniform float schlick = 0.0; // negativ = trockener, positiv = mehr Schlamm
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz; float wy = clamp(wpos.y, -0.30, 0.12);   // hoch gelegene Boeden sind genauso nass wie der Markt
	vec3 st = texture(stone_tex, UV).rgb; vec3 st2 = texture(stone_tex, UV * 0.37 + 0.31).rgb;
	vec3 arm = texture(stone_arm, UV).rgb;
	float big = texture(noise_tex, p * 0.021).r, mid = texture(noise_tex, p * 0.083 + 0.4).r, fine = texture(noise_tex, p * 0.55).r;
	float lum = dot(st, vec3(0.333));
	vec3 col = st * mix(vec3(0.72), st2 * 2.2, 0.35) * vec3(0.50, 0.52, 0.52);
	// Schlick: fuellt zuerst die dunklen Fugen
	float cover = clamp(smoothstep(0.40, 0.72, big * 0.65 + mid * 0.35 - wy * 0.9) + schlick, 0.0, 1.0);
	float silt = smoothstep(0.0, 0.16, cover * 0.62 - lum * 0.95 + 0.06);
	vec3 mud = mix(vec3(0.050, 0.052, 0.044), vec3(0.095, 0.088, 0.068), fine);
	col = mix(col, mud, silt * 0.92);
	float puddle = smoothstep(0.50, 0.60, cover * 0.55 + mid * 0.45 - wy * 1.2 - lum * 0.25);
	col = mix(col, vec3(0.012, 0.022, 0.024), puddle * 0.8);
	// Salzrand entlang der Pfuetzen
	float ring = smoothstep(0.42, 0.49, cover * 0.55 + mid * 0.45 - wy * 1.2 - lum * 0.25) * (1.0 - puddle);
	float crust = ring * smoothstep(0.50, 0.70, fine) * 0.55;
	col = mix(col, vec3(0.50, 0.53, 0.50), crust);
	ALBEDO = col;
	NORMAL_MAP = mix(mix(texture(stone_nrm, UV).rgb, vec3(0.5, 0.5, 1.0), silt * 0.55), vec3(0.5, 0.5, 1.0), puddle);
	NORMAL_MAP_DEPTH = 1.25;
	ROUGHNESS = mix(mix(arm.g * 0.62, 0.34, silt), 0.13, puddle) + crust * 0.5;
	SPECULAR = mix(0.5, 0.75, puddle);
	AO = mix(arm.r, 1.0, silt);
}
