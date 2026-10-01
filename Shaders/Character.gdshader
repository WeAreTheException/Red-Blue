shader_type canvas_item;


uniform vec4 outline_color : source_color = vec4(
	1.0,
	1.0,
	1.0,
	1.0
);

uniform float outline_size : hint_range(
	0.0,
	8.0,
	1.0
) = 1.0;

uniform vec2 rect_size = vec2(
	8.0,
	11.0
);

uniform bool outline_enabled = true;


void fragment() {
	float original_alpha = COLOR.a;


	vec2 pixel_position = (
		UV * rect_size
	);

	float distance_left = (
		pixel_position.x
	);

	float distance_right = (
		rect_size.x
		- pixel_position.x
	);

	float distance_top = (
		pixel_position.y
	);

	float distance_bottom = (
		rect_size.y
		- pixel_position.y
	);

	float edge_distance = min(
		min(
			distance_left,
			distance_right
		),
		min(
			distance_top,
			distance_bottom
		)
	);


	if (
		outline_enabled
		&& edge_distance < outline_size
	) {
		COLOR = vec4(
			outline_color.rgb,
			outline_color.a * original_alpha
		);
	}
}