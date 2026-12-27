shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

void fragment() {
	vec2 flow = UV * vec2(15.0, 25.0) + vec2(TIME * 0.06, -TIME * 0.12);
	float ripple_x = sin(flow.x + sin(flow.y)) * 0.025;
	float ripple_y = cos(flow.y + sin(flow.x)) * 0.025;
	ALBEDO = vec3(0.12, 0.24, 0.24);
	METALLIC = 0.08;
	ROUGHNESS = 0.16;
	SPECULAR = 0.65;
	NORMAL_MAP = vec3(0.5 + ripple_x, 0.5 + ripple_y, 1.0);
	ALPHA = 0.82;
}
