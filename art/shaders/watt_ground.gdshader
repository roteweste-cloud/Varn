shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Wattboden: Schlick mit Rippelmarken, stehendes Wasser in den Senken, Muschelbruch und Salz.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D fein_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float rippel(vec2 p) {
	float w = texture(noise_tex, p * 0.017).r * 9.0 + texture(noise_tex, p * 0.09).r * 2.2;
	float s = sin(dot(p, vec2(2.6, 3.7)) + w * 2.4);
	return (0.5 + 0.5 * s) * smoothstep(0.30, 0.62, texture(noise_tex, p * 0.031 + 0.7).r);
}
void fragment() {
	vec2 p = wpos.xz; float e = 0.05;
	float big = texture(noise_tex, p * 0.019).r, mid = texture(noise_tex, p * 0.075 + 0.3).r, fine = texture(noise_tex, p * 0.6).r;
	float r = rippel(p);
	float tief = big * 0.6 + mid * 0.4 - wpos.y * 1.5 - r * 0.10;
	float nass = smoothstep(0.54, 0.63, tief), feucht = smoothstep(0.32, 0.55, tief);
	vec3 korn = texture(fein_tex, p * 0.35).rgb; float lum = dot(korn, vec3(0.333));
	vec3 sand = mix(vec3(0.115, 0.108, 0.088), vec3(0.205, 0.192, 0.158), mid) * (0.65 + lum * 0.9);
	vec3 col = mix(sand, sand * 0.50, feucht) * (0.72 + 0.42 * r);
	col = mix(col, vec3(0.012, 0.026, 0.030), nass * 0.86);
	float muschel = smoothstep(0.80, 0.86, texture(noise_tex, p * 1.9).r) * smoothstep(0.5, 0.65, mid) * (1.0 - nass);
	col = mix(col, vec3(0.50, 0.49, 0.44), muschel * 0.7);
	float salz = smoothstep(0.42, 0.50, tief) * (1.0 - nass) * smoothstep(0.52, 0.7, fine);
	col = mix(col, vec3(0.34, 0.37, 0.35), salz * 0.26);
	vec3 n = normalize(vec3((r - rippel(p + vec2(e, 0.0))) * 0.55, 1.0, (r - rippel(p + vec2(0.0, e))) * 0.55));
	vec3 g = normalize(NORMAL); vec3 wn = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	NORMAL = normalize(mix(normalize(g + wn - normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)), g, nass));
	ALBEDO = col; ROUGHNESS = mix(mix(0.80, 0.42, feucht), 0.10, nass) + salz * 0.3; SPECULAR = mix(0.42, 0.72, nass);
}
