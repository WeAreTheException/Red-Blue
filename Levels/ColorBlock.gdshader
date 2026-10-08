shader_type canvas_item;


// ====================================================
// BLOCK SIZE
// ====================================================

group_uniforms Block_Size;


// Size of the actual gameplay block.
// Does NOT include exterior outline.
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


// How far upward the band reaches.
uniform float band_width : hint_range(
	0.01,
	0.5,
	0.01
) = 0.10;


// How gradually it blends back into
// the normal halftone.
uniform float band_softness : hint_range(
	0.001,
	0.5,
	0.01
) = 0.30;


// Dot color inside the bottom band.
uniform vec4 band_dot_color : source_color = vec4(
	0.45,
	0.02,
	0.04,
	1.0
);


// How strongly the bottom-band color
// replaces the normal dot color.
uniform float band_color_strength : hint_range(
	0.0,
	1.0,
	0.01
) = 0.80;


// Keeps the little upward displacement
// that you liked from the old wave.
//
// This is STATIC now.
// Nothing actually travels.
uniform float band_motion_amount : hint_range(
	0.0,
	1.0,
	0.01
) = 0.40;


group_uniforms;


// ====================================================
// ROUNDED RECT DISTANCE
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
	// ORIGINAL BLOCK MASK
	// ==================================================

	vec2 content_half_size = (
		content_size
		* 0.5
	);


	float content_radius = min(
		corner_radius,
		min(
			content_half_size.x,
			content_half_size.y
		)
	);


	float content_distance = rounded_rect_distance(
		snapped_position,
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
		snapped_position,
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

	// Bottom of the block is UV y = 1.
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