shader_type canvas_item;


// ====================================================
// RECT SIZE
// ====================================================

uniform vec2 rect_size = vec2(
	32.0,
	24.0
);


// ====================================================
// DIAMOND LOOK
// ====================================================

uniform vec4 diamond_color : source_color = vec4(
	1.0,
	0.55,
	0.55,
	1.0
);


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


// ====================================================
// OSCILLATING DIAMOND SIZE
// ====================================================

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


// ====================================================
// OSCILLATING ROW STAGGER
// ====================================================

// Automatically moves:
//
// 0.0 -> 0.5 -> 0.0
//
// No manual stagger value needed.

uniform float stagger_speed : hint_range(
	0.0,
	5.0,
	0.05
) = 0.40;


// ====================================================
// UPWARD MOTION
// ====================================================

// Pixels per second.

uniform float rise_speed : hint_range(
	0.0,
	32.0,
	0.25
) = 4.0;


// ====================================================
// APPEAR / DISAPPEAR
// ====================================================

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


// ====================================================
// RANDOM
// ====================================================

float random_2d(vec2 position) {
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

	// ------------------------------------------------
	// OSCILLATING STAGGER
	// ------------------------------------------------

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


	// ------------------------------------------------
	// OSCILLATING DIAMOND SIZE
	// ------------------------------------------------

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


	// ------------------------------------------------
	// LOCAL PIXEL POSITION
	// ------------------------------------------------

	vec2 pixel_position = (
		UV
		* rect_size
	);


	// ------------------------------------------------
	// MOVE GRID UPWARD
	// ------------------------------------------------

	pixel_position.y += (
		TIME
		* rise_speed
	);


	// ------------------------------------------------
	// GRID
	// ------------------------------------------------

	vec2 grid_position = (
		pixel_position
		/ diamond_spacing
	);


	float row_id = floor(
		grid_position.y
	);


	// Every second row moves left/right as
	// current_row_stagger oscillates.

	grid_position.x += (
		mod(
			row_id,
			2.0
		)
		* current_row_stagger
	);


	vec2 cell_id = floor(
		grid_position
	);


	vec2 cell_position = (
		fract(
			grid_position
		)
		- vec2(0.5)
	);


	// ------------------------------------------------
	// DIAMOND SHAPE
	// ------------------------------------------------

	float diamond_distance = (
		abs(
			cell_position.x
		)
		+ abs(
			cell_position.y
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


	// ------------------------------------------------
	// UNIQUE RANDOM VALUE
	// ------------------------------------------------

	float random_phase = random_2d(
		cell_id
	);


	// ------------------------------------------------
	// LIFE CYCLE
	// ------------------------------------------------

	float life_time = (
		TIME
		* life_speed
		+ random_phase
	);


	float life_progress = fract(
		life_time
	);


	float life_cycle = floor(
		life_time
	);


	// ------------------------------------------------
	// DECIDE IF DIAMOND EXISTS THIS CYCLE
	// ------------------------------------------------

	float cycle_random = random_2d(
		cell_id
		+ vec2(
			life_cycle * 17.31,
			life_cycle * 9.17
		)
	);


	float active = step(
		1.0 - spawn_chance,
		cycle_random
	);


	// ------------------------------------------------
	// FADE IN
	// ------------------------------------------------

	float fade_in = smoothstep(
		0.0,
		fade_amount,
		life_progress
	);


	// ------------------------------------------------
	// FADE OUT
	// ------------------------------------------------

	float fade_out = (
		1.0
		- smoothstep(
			1.0 - fade_amount,
			1.0,
			life_progress
		)
	);


	float life_visibility = (
		fade_in
		* fade_out
		* active
	);


	// ------------------------------------------------
	// RANDOM BRIGHTNESS
	// ------------------------------------------------

	float random_opacity = mix(
		1.0,
		random_phase,
		opacity_randomness
	);


	// ------------------------------------------------
	// FINAL ALPHA
	// ------------------------------------------------

	float final_alpha = (
		diamond_mask
		* life_visibility
		* diamond_opacity
		* random_opacity
		* diamond_color.a
	);


	// ------------------------------------------------
	// TRANSPARENT BACKGROUND
	// ------------------------------------------------

	COLOR = vec4(
		diamond_color.rgb,
		final_alpha
	);
}