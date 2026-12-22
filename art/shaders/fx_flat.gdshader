shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Bodenringe, Schwungboegen, Zonen. mode 0 Ring, 1 Bogen, 2 gefuellte Zone
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.32);
uniform int mode = 0;
uniform float progress : hint_range(0, 1) = 0.0;
uniform float arc = 2.0;
uniform float strength = 1.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), ang = atan(p.x, p.y);
	float n = texture(noise_tex, vec2(ang * 0.4, r * 0.7 - TIME * 0.15)).r, a = 0.0;
	if (mode == 0) { a = smoothstep(0.10, 0.0, abs(r - mix(0.2, 0.95, progress))) * (1.0 - progress); }
	else if (mode == 1) {
		// Schmale Sichel: aussen scharf, nach innen und zu den Enden auslaufend
		float t = clamp((ang + arc * 0.5) / arc, 0.0, 1.0), head = progress * 1.7;
		float body = sin(t * 3.14159);
		float inner = mix(0.95, 0.74, body);
		float blade = pow(smoothstep(inner, 0.965, r), 2.2) * smoothstep(1.0, 0.97, r);
		float sweep = smoothstep(head - 0.9, head, t) * smoothstep(head + 0.02, head - 0.04, t);
		a = blade * sweep * smoothstep(0.0, 0.35, body) * (0.45 + n * 0.9) * (1.0 - smoothstep(0.55, 1.0, progress));
	} else { a = (smoothstep(0.92, 0.97, r) * smoothstep(1.0, 0.985, r) + (1.0 - smoothstep(0.9, 1.0, r)) * 0.30 * n) * (1.0 - progress); }
	ALBEDO = color * strength; ALPHA = clamp(a, 0.0, 1.0);
}
