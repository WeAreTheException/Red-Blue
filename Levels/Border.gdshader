shader_type canvas_item;


// ====================================================
// COLOR RECT SIZE
// ====================================================

// Must match the actual ColorRect size.
uniform vec2 rect_size = vec2(
	32.0,
	24.0
);


// ====================================================
// BORDER
// ====================================================

// Distance from the OUTER edge of the ColorRect
// to the border.
uniform float border_gap : hint_range(
	0.0,
	32.0,
	1.0
) = 4.0;


// Thickness of the border.
uniform float border_size : hint_range(
	1.0,
	16.0,
	1.0
) = 1.0;


uniform vec4 border_color : source_color = vec4(
	1.0,
	0.55,
	0.55,
	1.0
);


// ====================================================
// BORDER CORNERS
// ====================================================

// Rounding of the border itself.
uniform float corner_radius : hint_range(
	0.0,
	16.0,
	1.0
) = 3.0;


// 1 = subtle pixel steps.
// 2+ = chunkier.
uniform float corner_pixel_size : hint_range(
	1.0,
	4.0,
	1.0
) = 1.0;


// ====================================================
// ROUNDED RECT DISTANCE
// ====================================================

float rounded_rect_distance(
	vec2 position,
	vec2 center,
	vec2 half_size,
	float radius
) {
	vec2 q = (
		abs(
			position
			- center
		)
		- (
			half_size
			- vec2(radius)
		)
	);

	return (
		length(
			max(
				q,
				vec2(0.0)
			)
		)
		+ min(
			max(
				q.x,
				q.y
			),
			0.0
		)
		- radius
	);
}


// ====================================================
// FRAGMENT
// ====================================================

void fragment() {
	vec2 pixel_position = (
		UV
		* rect_size
	);


	// ------------------------------------------------
	// PIXELATE CORNER CALCULATION
	// ------------------------------------------------

	vec2 snapped_position = (
		floor(
			pixel_position
			/ corner_pixel_size
		)
		* corner_pixel_size
		+ vec2(
			corner_pixel_size
			* 0.5
		)
	);


	vec2 center = (
		rect_size
		* 0.5
	);


	// ==================================================
	// OUTSIDE EDGE OF BORDER
	// ==================================================

	vec2 outer_half_size = (
		center
		- vec2(border_gap)
	);


	float outer_radius = min(
		corner_radius,
		min(
			outer_half_size.x,
			outer_half_size.y
		)
	);


	float outer_distance = rounded_rect_distance(
		snapped_position,
		center,
		outer_half_size,
		outer_radius
	);


	float outer_mask = (
		1.0
		- step(
			0.0,
			outer_distance
		)
	);


	// ==================================================
	// INSIDE EDGE OF BORDER
	// ==================================================

	float inner_gap = (
		border_gap
		+ border_size
	);


	vec2 inner_half_size = (
		center
		- vec2(inner_gap)
	);


	float inner_radius = max(
		outer_radius
		- border_size,
		0.0
	);


	inner_radius = min(
		inner_radius,
		min(
			inner_half_size.x,
			inner_half_size.y
		)
	);


	float inner_distance = rounded_rect_distance(
		snapped_position,
		center,
		inner_half_size,
		inner_radius
	);


	float inner_mask = (
		1.0
		- step(
			0.0,
			inner_distance
		)
	);


	// ==================================================
	// BORDER RING
	// ==================================================

	float border_mask = (
		outer_mask
		* (
			1.0
			- inner_mask
		)
	);


	// ==================================================
	// TRANSPARENT EXCEPT BORDER
	// ==================================================

	COLOR = vec4(
		border_color.rgb,
		border_color.a
		* border_mask
	);
}