shader_type canvas_item;

uniform bool build_mode = false;
uniform vec2 world_size = vec2(3500.0, 3000.0);
uniform float grid_size = 100.0;
uniform vec2 plot_origin = vec2(1000.0, 1000.0);
uniform vec2 plot_area = vec2(1600.0, 1280.0);
uniform float plot_grid_size = 80.0;
uniform vec4 grid_color : source_color = vec4(0.04, 0.06, 0.02, 0.08);
uniform vec4 build_color : source_color = vec4(1.0, 0.83, 0.25, 0.28);

float grid_line(float coord, float spacing) {
	return 1.0 - step(0.75, abs(fract(coord / spacing + 0.5) - 0.5) * spacing);
}

void fragment() {
	vec2 px = UV * world_size;
	float base = max(grid_line(px.x, grid_size), grid_line(px.y, grid_size));
	vec4 col = base > 0.5 ? grid_color : vec4(0.0);

	if (build_mode) {
		vec2 local = px - plot_origin;
		bool inside = local.x >= 0.0 && local.y >= 0.0
			&& local.x <= plot_area.x && local.y <= plot_area.y;
		if (inside) {
			float vertical = grid_line(local.x, plot_grid_size);
			float horizontal = grid_line(local.y, plot_grid_size);
			float dash_vertical = step(mod(px.y, 10.0), 5.0);
			float dash_horizontal = step(mod(px.x, 10.0), 5.0);
			float build = max(vertical * dash_vertical, horizontal * dash_horizontal);
			if (build > 0.5) {
				col = build_color;
			}
		}
	}

	COLOR = col;
}
