shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(0.20, 0.36, 0.38);
uniform float density = 0.4;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, wpos.xz * 0.028 + TIME * vec2(0.006, 0.003)).r * texture(noise_tex, wpos.xz * 0.061 - TIME * vec2(0.004, 0.007)).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) * 0.8, 0.0, 1.0);
	float rim = 1.0 - smoothstep(0.3, 0.5, distance(UV, vec2(0.5)));
	ALBEDO = color; ALPHA = smoothstep(0.12, 0.55, n) * density * soft * rim;
}
