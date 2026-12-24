shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Weicher dunkler Fleck unter den Fuessen, damit Figuren auch im Schatten der Haeuser am Boden stehen
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(1.0 - 0.55 * smoothstep(1.0, 0.1, r)); }
