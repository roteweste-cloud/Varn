shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float vein = texture(noise_tex, vec2(atan(lp.x, lp.z) * 0.35, lp.y * 0.6)).r;
	float veil = texture(noise_tex, lp.xy * 1.7 + lp.z).r;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float low = 1.0 - smoothstep(-0.1, 0.9, lp.y);
	ALBEDO = mix(vec3(0.16, 0.24, 0.24), vec3(0.62, 0.66, 0.62), smoothstep(0.35, 0.75, veil));
	ROUGHNESS = mix(0.10, 0.55, smoothstep(0.4, 0.7, veil)); SPECULAR = 0.8;
	EMISSION = vec3(0.10, 0.52, 0.48) * (low * 0.85 + smoothstep(0.55, 0.75, vein) * 0.5) + vec3(0.25, 0.62, 0.60) * fres * 0.35;
}
