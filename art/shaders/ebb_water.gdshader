shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.10, 0.27, 0.28);
uniform vec3 deep : source_color = vec3(0.012, 0.045, 0.06);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return texture(noise_tex, p * 0.09 + TIME * vec2(0.012, 0.008)).r + 0.6 * texture(noise_tex, p * 0.23 - TIME * vec2(0.017, 0.011)).r; }
void fragment() {
	float e = 0.12, c = h(wpos.xz);
	vec3 n = normalize(vec3((c - h(wpos.xz + vec2(e, 0.0))) * 1.6, 1.0, (c - h(wpos.xz + vec2(0.0, e))) * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float d = clamp(VERTEX.z - v.z / v.w, 0.0, 8.0);
	float foam = (1.0 - smoothstep(0.0, 0.22, d)) * smoothstep(0.75, 1.0, c);
	ALBEDO = mix(mix(shallow, deep, 1.0 - exp(-d * 2.2)), vec3(0.6, 0.68, 0.66), foam * 0.6);
	ALPHA = clamp(0.35 + d * 1.6, 0.0, 0.94) * smoothstep(0.0, 0.05, d);
	ROUGHNESS = 0.07 + foam * 0.5; METALLIC = 0.0; SPECULAR = 0.6;
}
