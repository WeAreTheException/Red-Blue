shader_type canvas_item;


// Actual size of the ColorRect in game pixels.
//
// Example:
// ColorRect is 32 x 24
// set this to (32, 24)
uniform vec2 rect_size = vec2(
	32.0,
	24.0
);


// Distance between the OUTER edge
// and the beginning of the border.
uniform float border_gap : hint_range(
	0.0,
	32.0,
	1.0
) = 4.0;


// Thickness of the inner border.
uniform float border_size : hint_range(
	1.0,
	16.0,
	1.0
) = 1.0;


uniform vec4 border_color : source_color = vec4(
	1.0,
	1.0,
	1.0,
	1.0
);


void fragment() {
	vec4 base_color = COLOR;


	// --------------------------------
	// UV -> LOCAL PIXELS
	// --------------------------------

	vec2 pixel_position = (
		UV
		* rect_size
	);


	// --------------------------------
	// DISTANCE FROM OUTER EDGE
	// --------------------------------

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


	float distance_from_edge = min(
		min(
			distance_left,
			distance_right
		),
		min(
			distance_top,
			distance_bottom
		)
	);


	// --------------------------------
	// INNER BORDER
	// --------------------------------

	float border_start = (
		border_gap
	);

	float border_end = (
		border_gap
		+ border_size
	);


	float inside_start = step(
		border_start,
		distance_from_edge
	);

	float inside_end = (
		1.0
		- step(
			border_end,
			distance_from_edge
		)
	);

	float border_mask = (
		inside_start
		* inside_end
	);


	// --------------------------------
	// FINAL
	// --------------------------------

	COLOR = mix(
		base_color,
		border_color,
		border_mask
	);
}