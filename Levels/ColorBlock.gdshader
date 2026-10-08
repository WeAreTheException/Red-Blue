shader_type canvas_item;


// ====================================================
// READ ACTUAL COLORRECT SIZE
// ====================================================

varying vec2 local_position;


void vertex() {
	local_position = VERTEX;
}


// ====================================================
// EXTERIOR COMIC OUTLINE
// ====================================================

group_uniforms Exterior_Outline;


uniform float outline_size : hint_range(
	0.0,
	12.0,
	1.0
) = 1.0;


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
) = 4.0;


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


uniform float side_distortion_amount : hint_range(
	0.0,
	8.0,
	0.1
) = 1.5;


uniform float vertical_distortion_amount : hint_range(
	0.0,
	8.0,
	0.1
) = 0.8;


uniform float distortion_speed : hint_range(
	0.0,
	5.0,
	0.05
) = 0.65;


uniform float distortion_frequency : hint_range(
	0.1,
	4.0,
	0.05
) = 1.0;


uniform float minimum_squeeze : hint_range(
	0.0,
	1.0,
	0.01
) = 0.15;


uniform float corner_stability : hint_range(
	0.0,
	1.0,
	0.01
) = 0.55;


uniform float distortion_pixel_step : hint_range(
	0.25,
	2.0,
	0.25
) = 0.5;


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


// ACTUAL PIXELS between dots.
uniform float dot_spacing_px : hint_range(
	1.0,
	16.0,
	0.25
) = 2.0;


uniform float top_dot_radius : hint_range(
	0.0,
	0.49,
	0.01
) = 0.03;


uniform float bottom_dot_radius : hint_range(
	0.0,
	0.49,
	0.01
) = 0.20;


uniform float top_dot_strength : hint_range(
	0.0,
	1.0,
	0.01
) = 0.50;


uniform float bottom_dot_strength : hint_range(
	0.0,
	1.0,
	0.01
) = 0.25;


uniform float halftone_curve : hint_range(
	0.1,
	4.0,
	0.1
) = 0.9;


group_uniforms;


// ====================================================
// STATIC BOTTOM BAND
// ====================================================

group_uniforms Bottom_Band;


// Actual pixels.
uniform float band_height_px : hint_range(
	0.0,
	32.0,
	0.5
) = 3.0;


// Actual pixels.
uniform float band_softness_px : hint_range(
	0.0,
	32.0,
	0.5
) = 6.0;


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
// FLOATING DIAMONDS
// ====================================================

group_uniforms Floating_Diamonds;


uniform vec4 diamond_color : source_color = vec4(
	1.0,
	0.55,
	0.55,
	1.0
);


// ACTUAL PIXELS between diamonds.
uniform float diamond_spacing : hint_range(
	2.0,
	32.0,
	1.0
) = 8.0;


uniform float diamond_softness : hint_range(
	0.001,
	0.2,
	0.005
) = 0.025;


uniform float diamond_opacity : hint_range(
	0.0,
	1.0,
	0.01
) = 0.45;


// ----------------------------------------------------
// DIAMOND SIZE
// ----------------------------------------------------

uniform float min_diamond_size : hint_range(
	0.02,
	0.5,
	0.01
) = 0.18;


uniform float max_diamond_size : hint_range(
	0.02,
	0.5,
	0.01
) = 0.30;


uniform float diamond_size_speed : hint_range(
	0.0,
	5.0,
	0.05
) = 0.30;


// ----------------------------------------------------
// ROW STAGGER
// ----------------------------------------------------

uniform float stagger_speed : hint_range(
	0.0,
	5.0,
	0.05
) = 0.40;


// ----------------------------------------------------
// UPWARD MOTION
// ----------------------------------------------------

// ACTUAL pixels per second.
uniform float rise_speed : hint_range(
	0.0,
	32.0,
	0.25
) = 4.0;


// ----------------------------------------------------
// APPEAR / DISAPPEAR
// ----------------------------------------------------

uniform float life_speed : hint_range(
	0.05,
	3.0,
	0.05
) = 0.35;


uniform float spawn_chance : hint_range(
	0.0,
	1.0,
	0.01
) = 0.45;


uniform float fade_amount : hint_range(
	0.01,
	0.45,
	0.01
) = 0.20;


uniform float opacity_randomness : hint_range(
	0.0,
	1.0,
	0.01
) = 0.30;


group_uniforms;


// ====================================================
// INNER BORDER
// ====================================================

group_uniforms Inner_Border;


// ACTUAL pixels.
uniform float inner_border_gap : hint_range(
	0.0,
	32.0,
	1.0
) = 4.0;


// ACTUAL pixels.
uniform float inner_border_size : hint_range(
	1.0,
	16.0,
	1.0
) = 1.0;


uniform vec4 inner_border_color : source_color = vec4(
	1.0,
	0.55,
	0.55,
	1.0
);


uniform float inner_border_corner_radius : hint_range(
	0.0,
	16.0,
	1.0
) = 3.0;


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


// ====================================================
// ORGANIC WAVE
// ====================================================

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


// ====================================================
// PIXEL QUANTIZATION
// ====================================================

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
// RANDOM
// ====================================================

float random_2d(
	vec2 position
) {
	return fract(
		sin(
			dot(
				position,
				vec2(
					127.1,
					311.7
				)
			)
		)
		* 43758.5453
	);
}


// ====================================================
// FRAGMENT
// ====================================================

void fragment() {

	// ==================================================
	// DETECT REAL CURRENT COLORRECT SIZE
	// ==================================================

	vec2 uv_x_gradient = vec2(
		dFdx(UV.x),
		dFdy(UV.x)
	);


	vec2 uv_y_gradient = vec2(
		dFdx(UV.y),
		dFdy(UV.y)
	);


	vec2 pos_x_gradient = vec2(
		dFdx(local_position.x),
		dFdy(local_position.x)
	);


	vec2 pos_y_gradient = vec2(
		dFdx(local_position.y),
		dFdy(local_position.y)
	);


	float actual_width = abs(
		dot(
			pos_x_gradient,
			uv_x_gradient
		)
		/ max(
			dot(
				uv_x_gradient,
				uv_x_gradient
			),
			0.000001
		)
	);


	float actual_height = abs(
		dot(
			pos_y_gradient,
			uv_y_gradient
		)
		/ max(
			dot(
				uv_y_gradient,
				uv_y_gradient
			),
			0.000001
		)
	);


	vec2 actual_rect_size = vec2(
		actual_width,
		actual_height
	);


	// ==================================================
	// CONTENT SIZE
	// ==================================================

	// The ColorRect includes room for the exterior
	// outline on every side.

	vec2 content_size = max(
		actual_rect_size
		- vec2(
			outline_size
			* 2.0
		),
		vec2(1.0)
	);


	// ==================================================
	// LOCAL PIXEL POSITION
	// ==================================================

	vec2 pixel_position = (
		UV
		* actual_rect_size
	);


	vec2 center = (
		actual_rect_size
		* 0.5
	);


	// ==================================================
	// PIXEL-SNAPPED SILHOUETTE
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


	vec2 content_half_size = (
		content_size
		* 0.5
	);


	// ==================================================
	// NORMALIZED SILHOUETTE POSITION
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
	// ORGANIC DISTORTION
	// ==================================================

	float distortion_time = (
		TIME
		* distortion_speed
	);


	// One distortion unit every 8 local pixels.
	float distortion_x = (
		snapped_position.x
		/ 8.0
		* distortion_frequency
	);


	float distortion_y = (
		snapped_position.y
		/ 8.0
		* distortion_frequency
	);


	float left_wave = organic_wave(
		distortion_y,
		distortion_time,
		distortion_seed
		+ 0.73
	);


	float right_wave = organic_wave(
		distortion_y,
		distortion_time,
		distortion_seed
		+ 3.17
	);


	float top_wave = organic_wave(
		distortion_x,
		distortion_time,
		distortion_seed
		+ 6.43
	);


	float bottom_wave = organic_wave(
		distortion_x,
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
	// DISTORTION AMOUNTS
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
	// DISTORTED POSITION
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
	// BLOCK MASK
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
	// EXTERIOR COMIC OUTLINE
	// ==================================================

	vec2 outer_half_size = (
		content_half_size
		+ vec2(outline_size)
	);


	float outer_radius = min(
		corner_radius
		+ outline_size,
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
	// ACTUAL CONTENT PIXELS
	// ==================================================

	vec2 content_pixel_position = (
		pixel_position
		- vec2(outline_size)
	);


	// Only use this normalized coordinate for effects
	// which SHOULD span the entire block.
	vec2 content_uv = (
		content_pixel_position
		/ content_size
	);


	// ==================================================
	// BASE GRADIENT
	// ==================================================

	float gradient_y = clamp(
		content_uv.y,
		0.0,
		1.0
	);


	vec4 base_color = mix(
		top_color,
		bottom_color,
		gradient_y
	);


	float halftone_gradient = pow(
		gradient_y,
		halftone_curve
	);


	// ==================================================
	// BOTTOM BAND
	// ACTUAL PIXELS
	// ==================================================

	float distance_from_bottom_px = (
		content_size.y
		- content_pixel_position.y
	);


	float band_mask = (
		1.0
		- smoothstep(
			band_height_px,
			band_height_px
			+ band_softness_px,
			distance_from_bottom_px
		)
	);


	// ==================================================
	// HALFTONE GRID
	// ACTUAL PIXELS
	// ==================================================

	vec2 tiled_dot_position = (
		content_pixel_position
		/ max(
			dot_spacing_px,
			0.001
		)
	);


	float motion_mask = sin(
		band_mask
		* 1.5707963
	);


	tiled_dot_position.y += (
		motion_mask
		* band_motion_amount
	);


	vec2 dot_cell = fract(
		tiled_dot_position
	);


	float distance_to_dot = distance(
		dot_cell,
		vec2(0.5)
	);


	float dot_radius = mix(
		top_dot_radius,
		bottom_dot_radius,
		halftone_gradient
	);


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


	float dot_strength = mix(
		top_dot_strength,
		bottom_dot_strength,
		halftone_gradient
	);


	dot_mask *= (
		dot_strength
	);


	vec3 current_dot_color = mix(
		dot_color.rgb,
		band_dot_color.rgb,
		band_mask
		* band_color_strength
	);


	vec3 content_rgb = mix(
		base_color.rgb,
		current_dot_color,
		dot_mask
	);


	// ==================================================
	// FLOATING DIAMONDS
	// ACTUAL PIXELS
	// ==================================================

	float stagger_phase = (
		sin(
			TIME
			* stagger_speed
		)
		* 0.5
		+ 0.5
	);


	float current_row_stagger = mix(
		0.0,
		0.5,
		stagger_phase
	);


	float size_phase = (
		sin(
			TIME
			* diamond_size_speed
		)
		* 0.5
		+ 0.5
	);


	float current_diamond_size = mix(
		min_diamond_size,
		max_diamond_size,
		size_phase
	);


	vec2 diamond_pixel_position = (
		content_pixel_position
	);


	diamond_pixel_position.y += (
		TIME
		* rise_speed
	);


	vec2 diamond_grid_position = (
		diamond_pixel_position
		/ max(
			diamond_spacing,
			0.001
		)
	);


	float diamond_row_id = floor(
		diamond_grid_position.y
	);


	diamond_grid_position.x += (
		mod(
			diamond_row_id,
			2.0
		)
		* current_row_stagger
	);


	vec2 diamond_cell_id = floor(
		diamond_grid_position
	);


	vec2 diamond_cell_position = (
		fract(
			diamond_grid_position
		)
		- vec2(0.5)
	);


	float diamond_distance = (
		abs(
			diamond_cell_position.x
		)
		+ abs(
			diamond_cell_position.y
		)
	);


	float diamond_mask = (
		1.0
		- smoothstep(
			current_diamond_size,
			current_diamond_size
			+ diamond_softness,
			diamond_distance
		)
	);


	float diamond_random_phase = random_2d(
		diamond_cell_id
	);


	float diamond_life_time = (
		TIME
		* life_speed
		+ diamond_random_phase
	);


	float diamond_life_progress = fract(
		diamond_life_time
	);


	float diamond_life_cycle = floor(
		diamond_life_time
	);


	float diamond_cycle_random = random_2d(
		diamond_cell_id
		+ vec2(
			diamond_life_cycle
			* 17.31,
			diamond_life_cycle
			* 9.17
		)
	);


	float diamond_active = step(
		1.0
		- spawn_chance,
		diamond_cycle_random
	);


	float diamond_fade_in = smoothstep(
		0.0,
		fade_amount,
		diamond_life_progress
	);


	float diamond_fade_out = (
		1.0
		- smoothstep(
			1.0
			- fade_amount,
			1.0,
			diamond_life_progress
		)
	);


	float diamond_life_visibility = (
		diamond_fade_in
		* diamond_fade_out
		* diamond_active
	);


	float diamond_random_opacity = mix(
		1.0,
		diamond_random_phase,
		opacity_randomness
	);


	float diamond_alpha = (
		diamond_mask
		* diamond_life_visibility
		* diamond_opacity
		* diamond_random_opacity
		* diamond_color.a
	);


	content_rgb = mix(
		content_rgb,
		diamond_color.rgb,
		diamond_alpha
	);


	// ==================================================
	// INNER BORDER
	// ACTUAL PIXELS
	// ==================================================

	vec2 inner_border_outer_half = max(
		content_half_size
		- vec2(
			inner_border_gap
		),
		vec2(0.001)
	);


	float inner_border_outer_radius = min(
		inner_border_corner_radius,
		min(
			inner_border_outer_half.x,
			inner_border_outer_half.y
		)
	);


	float inner_border_outer_distance = rounded_rect_distance(
		distorted_position,
		inner_border_outer_half,
		inner_border_outer_radius
	);


	float inner_border_outer_mask = (
		1.0
		- step(
			0.0,
			inner_border_outer_distance
		)
	);


	float inner_border_total_gap = (
		inner_border_gap
		+ inner_border_size
	);


	vec2 inner_border_inner_half = max(
		content_half_size
		- vec2(
			inner_border_total_gap
		),
		vec2(0.001)
	);


	float inner_border_inner_radius = max(
		inner_border_outer_radius
		- inner_border_size,
		0.0
	);


	inner_border_inner_radius = min(
		inner_border_inner_radius,
		min(
			inner_border_inner_half.x,
			inner_border_inner_half.y
		)
	);


	float inner_border_inner_distance = rounded_rect_distance(
		distorted_position,
		inner_border_inner_half,
		inner_border_inner_radius
	);


	float inner_border_inner_mask = (
		1.0
		- step(
			0.0,
			inner_border_inner_distance
		)
	);


	float inner_border_mask = (
		inner_border_outer_mask
		* (
			1.0
			- inner_border_inner_mask
		)
		* content_mask
	);


	content_rgb = mix(
		content_rgb,
		inner_border_color.rgb,
		inner_border_mask
		* inner_border_color.a
	);


	// ==================================================
	// CONTENT + OUTER OUTLINE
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