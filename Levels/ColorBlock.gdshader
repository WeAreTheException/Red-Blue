shader_type canvas_item;


// ====================================================
// BLOCK SIZE
// ====================================================

group_uniforms Block_Size;

uniform vec2 content_size = vec2(
	32.0,
	24.0
);

group_uniforms;


// ====================================================
// EXTERIOR COMIC OUTLINE
// ====================================================

group_uniforms Exterior_Outline;

uniform float outline_size : hint_range(
	0.0,
	12.0,
	1.0
) = 2.0;

uniform vec4 outline_color : source_color = vec4(
	0.08,
	0.02,
	0.02,
	1.0
);

group_uniforms;


// ====================================================
// PIXEL-ROUNDED CORNERS
// ====================================================

group_uniforms Pixel_Corners;

uniform float corner_radius : hint_range(
	0.0,
	16.0,
	1.0
) = 3.0;

uniform float corner_pixel_size : hint_range(
	1.0,
	4.0,
	1.0
) = 1.0;

group_uniforms;


// ====================================================
// ORGANIC DISTORTION
// ====================================================

group_uniforms Organic_Distortion;


// Maximum inward movement of
// LEFT and RIGHT edges.
uniform float side_distortion_amount : hint_range(
	0.0,
	8.0,
	0.1
) = 1.5;


// Maximum inward movement of
// TOP and BOTTOM edges.
uniform float vertical_distortion_amount : hint_range(
	0.0,
	8.0,
	0.1
) = 0.8;


// Overall animation speed.
uniform float distortion_speed : hint_range(
	0.0,
	5.0,
	0.05
) = 0.65;


// Controls how much variation exists
// across each edge.
uniform float distortion_frequency : hint_range(
	0.1,
	4.0,
	0.05
) = 1.0;


// Keeps a little bit of permanent squeeze.
//
// 0 = edge can return completely normal
// 1 = always fully squeezed
uniform float minimum_squeeze : hint_range(
	0.0,
	1.0,
	0.01
) = 0.15;


// Protects the corners from moving too much.
//
// 0 = edges distort equally everywhere
// 1 = corners are much more stable
uniform float corner_stability : hint_range(
	0.0,
	1.0,
	0.01
) = 0.55;


// Quantizes the deformation.
//
// 1.0 = whole-pixel movement
// 0.5 = subtler half-pixel stepping
uniform float distortion_pixel_step : hint_range(
	0.25,
	2.0,
	0.25
) = 0.5;


// Changes the animation pattern.
uniform float distortion_seed : hint_range(
	0.0,
	100.0,
	0.1
) = 1.0;

group_uniforms;


// ====================================================
// BASE GRADIENT
// ====================================================

group_uniforms Base_Gradient;

uniform vec4 top_color : source_color = vec4(
	1.0,
	0.30,
	0.30,
	1.0
);

uniform vec4 bottom_color : source_color = vec4(
	0.65,
	0.05,
	0.05,
	1.0
);

group_uniforms;


// ====================================================
// HALFTONE
// ====================================================

group_uniforms Halftone;

uniform vec4 dot_color : source_color = vec4(
	0.35,
	0.02,
	0.02,
	1.0
);

uniform float dot_density : hint_range(
	1.0,
	50.0,
	1.0
) = 8.0;

uniform float top_dot_radius : hint_range(
	0.0,
	0.49,
	0.01
) = 0.04;

uniform float bottom_dot_radius : hint_range(
	0.0,
	0.49,
	0.01
) = 0.30;

uniform float top_dot_strength : hint_range(
	0.0,
	1.0,
	0.01
) = 0.0;

uniform float bottom_dot_strength : hint_range(
	0.0,
	1.0,
	0.01
) = 0.45;

uniform float halftone_curve : hint_range(
	0.1,
	4.0,
	0.1
) = 1.0;

group_uniforms;


// ====================================================
// STATIC BOTTOM BAND
// ====================================================

group_uniforms Bottom_Band;

uniform float band_width : hint_range(
	0.01,
	0.5,
	0.01
) = 0.10;

uniform float band_softness : hint_range(
	0.001,
	0.5,
	0.01
) = 0.30;

uniform vec4 band_dot_color : source_color = vec4(
	0.45,
	0.02,
	0.04,
	1.0
);

uniform float band_color_strength : hint_range(
	0.0,
	1.0,
	0.01
) = 0.80;

uniform float band_motion_amount : hint_range(
	0.0,
	1.0,
	0.01
) = 0.40;

group_uniforms;


// ====================================================
// HELPERS
// ====================================================

float rounded_rect_distance(
	vec2 position,
	vec2 half_size,
	float radius
) {
	vec2 q = (
		abs(position)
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


// Mix several waves together.
//
// This gives us smooth unpredictable-looking
// motion without actual random flickering.
float organic_wave(
	float coordinate,
	float time_value,
	float phase
) {
	float wave_a = sin(
		coordinate * 3.1
		+ time_value * 0.93
		+ phase
	);

	float wave_b = sin(
		coordinate * 6.7
		- time_value * 0.57
		+ phase * 1.73
	);

	float wave_c = sin(
		coordinate * 1.9
		+ time_value * 0.37
		+ phase * 2.41
	);

	float result = (
		wave_a * 0.50
		+ wave_b * 0.30
		+ wave_c * 0.20
	);

	result = (
		result * 0.5
		+ 0.5
	);

	return clamp(
		result,
		0.0,
		1.0
	);
}


float quantize_value(
	float value,
	float step_size
) {
	return (
		floor(
			value / step_size
			+ 0.5
		)
		* step_size
	);
}


// ====================================================
// FRAGMENT
// ====================================================

void fragment() {

	// ==================================================
	// TOTAL COLORRECT SIZE
	// ==================================================

	vec2 total_size = (
		content_size
		+ vec2(
			outline_size
			* 2.0
		)
	);


	vec2 pixel_position = (
		UV
		* total_size
	);


	vec2 center = (
		total_size
		* 0.5
	);


	// ==================================================
	// PIXEL-SNAPPED SHAPE
	// ==================================================

	vec2 centered_position = (
		pixel_position
		- center
	);


	vec2 snapped_position = (
		floor(
			centered_position
			/ corner_pixel_size
		)
		* corner_pixel_size
		+ vec2(
			corner_pixel_size
			* 0.5
		)
	);


	// ==================================================
	// ORIGINAL BLOCK SIZE
	// ==================================================

	vec2 content_half_size = (
		content_size
		* 0.5
	);


	// ==================================================
	// NORMALIZED POSITION
	// ==================================================

	float normalized_x = clamp(
		snapped_position.x
		/ max(
			content_half_size.x,
			0.001
		),
		-1.0,
		1.0
	);


	float normalized_y = clamp(
		snapped_position.y
		/ max(
			content_half_size.y,
			0.001
		),
		-1.0,
		1.0
	);


	// ==================================================
	// ORGANIC EDGE MOTION
	// ==================================================

	float distortion_time = (
		TIME
		* distortion_speed
	);


	// ------------------------------------------------
	// LEFT
	// ------------------------------------------------

	float left_wave = organic_wave(
		normalized_y
		* distortion_frequency,
		distortion_time,
		distortion_seed
		+ 0.73
	);


	// ------------------------------------------------
	// RIGHT
	// ------------------------------------------------

	float right_wave = organic_wave(
		normalized_y
		* distortion_frequency,
		distortion_time,
		distortion_seed
		+ 3.17
	);


	// ------------------------------------------------
	// TOP
	// ------------------------------------------------

	float top_wave = organic_wave(
		normalized_x
		* distortion_frequency,
		distortion_time,
		distortion_seed
		+ 6.43
	);


	// ------------------------------------------------
	// BOTTOM
	// ------------------------------------------------

	float bottom_wave = organic_wave(
		normalized_x
		* distortion_frequency,
		distortion_time,
		distortion_seed
		+ 9.81
	);


	// ==================================================
	// CORNER STABILITY
	// ==================================================

	float side_center_weight = (
		1.0
		- pow(
			abs(normalized_y),
			2.0
		)
	);


	float vertical_center_weight = (
		1.0
		- pow(
			abs(normalized_x),
			2.0
		)
	);


	float side_weight = mix(
		1.0,
		side_center_weight,
		corner_stability
	);


	float vertical_weight = mix(
		1.0,
		vertical_center_weight,
		corner_stability
	);


	// ==================================================
	// EDGE INSETS
	// ==================================================

	float left_inset = (
		side_distortion_amount
		* mix(
			minimum_squeeze,
			1.0,
			left_wave
		)
		* side_weight
	);


	float right_inset = (
		side_distortion_amount
		* mix(
			minimum_squeeze,
			1.0,
			right_wave
		)
		* side_weight
	);


	float top_inset = (
		vertical_distortion_amount
		* mix(
			minimum_squeeze,
			1.0,
			top_wave
		)
		* vertical_weight
	);


	float bottom_inset = (
		vertical_distortion_amount
		* mix(
			minimum_squeeze,
			1.0,
			bottom_wave
		)
		* vertical_weight
	);


	// ==================================================
	// PIXELATE DISTORTION
	// ==================================================

	left_inset = quantize_value(
		left_inset,
		distortion_pixel_step
	);


	right_inset = quantize_value(
		right_inset,
		distortion_pixel_step
	);


	top_inset = quantize_value(
		top_inset,
		distortion_pixel_step
	);


	bottom_inset = quantize_value(
		bottom_inset,
		distortion_pixel_step
	);


	// ==================================================
	// DISTORTED SILHOUETTE POSITION
	// ==================================================

	vec2 distorted_position = (
		snapped_position
	);


	if (distorted_position.x < 0.0) {
		distorted_position.x -= (
			left_inset
		);
	}
	else if (distorted_position.x > 0.0) {
		distorted_position.x += (
			right_inset
		);
	}


	if (distorted_position.y < 0.0) {
		distorted_position.y -= (
			top_inset
		);
	}
	else if (distorted_position.y > 0.0) {
		distorted_position.y += (
			bottom_inset
		);
	}


	// ==================================================
	// ORIGINAL BLOCK MASK
	// ==================================================

	float content_radius = min(
		corner_radius,
		min(
			content_half_size.x,
			content_half_size.y
		)
	);


	float content_distance = rounded_rect_distance(
		distorted_position,
		content_half_size,
		content_radius
	);


	float content_mask = (
		1.0
		- step(
			0.0,
			content_distance
		)
	);


	// ==================================================
	// EXTERIOR OUTLINE MASK
	// ==================================================

	vec2 outer_half_size = (
		content_half_size
		+ vec2(outline_size)
	);


	float outer_radius = (
		corner_radius
		+ outline_size
	);


	outer_radius = min(
		outer_radius,
		min(
			outer_half_size.x,
			outer_half_size.y
		)
	);


	float outer_distance = rounded_rect_distance(
		distorted_position,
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


	float outline_mask = (
		outer_mask
		* (
			1.0
			- content_mask
		)
	);


	// ==================================================
	// CONTENT UV
	// ==================================================

	vec2 content_pixel_position = (
		pixel_position
		- vec2(outline_size)
	);


	vec2 uv = (
		content_pixel_position
		/ content_size
	);


	// ==================================================
	// BASE GRADIENT
	// ==================================================

	float gradient_y = clamp(
		uv.y,
		0.0,
		1.0
	);


	vec4 base_color = mix(
		top_color,
		bottom_color,
		gradient_y
	);


	// ==================================================
	// HALFTONE GRADIENT
	// ==================================================

	float halftone_gradient = pow(
		gradient_y,
		halftone_curve
	);


	// ==================================================
	// PERMANENT BOTTOM BAND
	// ==================================================

	float distance_from_bottom = (
		1.0
		- uv.y
	);


	float band_mask = (
		1.0
		- smoothstep(
			band_width,
			band_width
			+ band_softness,
			distance_from_bottom
		)
	);


	// ==================================================
	// KEEP DOTS CIRCULAR
	// ==================================================

	vec2 uv_derivative = fwidth(
		uv
	);


	float aspect_ratio = (
		uv_derivative.y
		/ max(
			uv_derivative.x,
			0.00001
		)
	);


	vec2 dot_uv = uv;


	dot_uv.x *= (
		aspect_ratio
	);


	// ==================================================
	// DOT GRID
	// ==================================================

	vec2 tiled_uv = (
		dot_uv
		* dot_density
	);


	// ==================================================
	// STATIC BAND DOT OFFSET
	// ==================================================

	float motion_mask = sin(
		band_mask
		* 1.5707963
	);


	tiled_uv.y += (
		motion_mask
		* band_motion_amount
	);


	// ==================================================
	// DOT CELL
	// ==================================================

	vec2 cell_uv = fract(
		tiled_uv
	);


	float distance_to_dot = distance(
		cell_uv,
		vec2(0.5)
	);


	// ==================================================
	// DOT SIZE
	// ==================================================

	float dot_radius = mix(
		top_dot_radius,
		bottom_dot_radius,
		halftone_gradient
	);


	// ==================================================
	// DOT MASK
	// ==================================================

	float dot_edge_softness = max(
		fwidth(
			distance_to_dot
		),
		0.001
	);


	float dot_mask = (
		1.0
		- smoothstep(
			dot_radius
			- dot_edge_softness,
			dot_radius
			+ dot_edge_softness,
			distance_to_dot
		)
	);


	// ==================================================
	// DOT STRENGTH
	// ==================================================

	float dot_strength = mix(
		top_dot_strength,
		bottom_dot_strength,
		halftone_gradient
	);


	dot_mask *= (
		dot_strength
	);


	// ==================================================
	// BOTTOM BAND DOT COLOR
	// ==================================================

	vec3 current_dot_color = mix(
		dot_color.rgb,
		band_dot_color.rgb,
		band_mask
		* band_color_strength
	);


	// ==================================================
	// HALFTONE RESULT
	// ==================================================

	vec3 content_rgb = mix(
		base_color.rgb,
		current_dot_color,
		dot_mask
	);


	// ==================================================
	// COMBINE CONTENT + OUTLINE
	// ==================================================

	vec3 final_rgb = (
		content_rgb
		* content_mask
		+ outline_color.rgb
		* outline_mask
	);


	float final_alpha = (
		base_color.a
		* content_mask
		+ outline_color.a
		* outline_mask
	);


	// ==================================================
	// FINAL
	// ==================================================

	COLOR = vec4(
		final_rgb,
		final_alpha
	);
}