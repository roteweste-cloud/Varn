shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Ein Shader fuer alles Feste in Varn: gleiche Naesse, Salzkruste, Kantenlicht und Farbstimmung.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D detail_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D emissive_tex : source_color, filter_linear_mipmap, hint_default_black;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float ao_strength = 0.0;
uniform float metal_strength = 0.0;
uniform float vertex_tint = 0.0;
uniform float detail_strength = 0.0;
uniform float wetness : hint_range(0, 1) = 0.35;
uniform float salt : hint_range(0, 1) = 0.0;
uniform float rim_strength = 0.0;
uniform vec3 rim_color : source_color = vec3(0.35, 0.62, 0.66);
uniform vec3 glow_color : source_color = vec3(0.3, 0.95, 0.85);
uniform float glow_strength = 0.0;
uniform float cutout = 0.0;
uniform float saturation = 0.82;
uniform float local_noise = 0.0; // 1 = Figuren: Muster haftet an der Haut statt an der Welt
instance uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform float dissolve = 0.0;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec4 a = texture(albedo_tex, UV);
	if (a.a < cutout) discard;
	vec3 col = a.rgb * tint * mix(vec3(1.0), COLOR.rgb, vertex_tint);
	vec3 orm = texture(orm_tex, UV).rgb;
	float n1 = texture(noise_tex, mix(wpos.xz * 0.11 + wpos.y * 0.05, UV * 1.3, local_noise)).r;
	float n2 = texture(noise_tex, mix(wpos.xz * 0.9 + wpos.yy * 0.4, UV * 4.0, local_noise)).r;
	if (detail_strength > 0.0) {
		vec3 w = pow(abs(wnrm), vec3(4.0)); w /= w.x + w.y + w.z;
		vec3 d = texture(detail_tex, wpos.zy * 0.45).rgb * w.x + texture(detail_tex, wpos.xz * 0.45).rgb * w.y + texture(detail_tex, wpos.xy * 0.45).rgb * w.z;
		float l = dot(d, vec3(0.33)) * 2.4;
		col *= mix(1.0, clamp(l, 0.35, 1.5), detail_strength);
	}
	float up = clamp(wnrm.y, 0.0, 1.0);
	float crust = salt * smoothstep(0.52, 0.78, n2 * 0.55 + n1 * 0.35 + up * 0.28);
	col = mix(col, vec3(0.70, 0.72, 0.68), crust * 0.75);
	float wet = wetness * smoothstep(0.25, 0.75, n1 + up * 0.25) * (1.0 - crust);
	col *= mix(1.0, 0.62, wet);
	float g = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(g), col, saturation);
	col = mix(col * vec3(0.86, 0.98, 1.04), col, smoothstep(0.0, 0.45, g));
	float edge = 0.0;
	if (dissolve > 0.0) {
		float dn = texture(noise_tex, UV * 2.0).r;
		if (dn < dissolve) discard;
		edge = 1.0 - smoothstep(0.0, 0.07, dn - dissolve);
	}
	ALBEDO = mix(col, flash.rgb, flash.a * 0.25);
	ROUGHNESS = clamp(mix(orm.g, 0.16, wet * 0.8) + crust * 0.4, 0.08, 1.0);
	METALLIC = orm.b * metal_strength;
	AO = mix(1.0, orm.r, ao_strength);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.45, wet);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_strength;
	EMISSION = rim * rim_color + texture(emissive_tex, UV).rgb * glow_color * glow_strength + flash.rgb * flash.a * 0.22 + edge * glow_color * 3.0;
}
