shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, depth_test_inverted, cull_back, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1;
// Umriss einer Figur, die hinter einem Haus oder unter einer Plane steht
uniform vec3 farbe : source_color = vec3(0.95, 0.86, 0.62);
void fragment() { ALBEDO = farbe; ALPHA = 0.10 + 0.45 * pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.6); }
