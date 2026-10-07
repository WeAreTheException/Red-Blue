shader_type canvas_item;


uniform vec4 dot_color : source_color = vec4(
	1.0,
	1.0,
	1.0,
	0.18
);

uniform float dot_spacing : hint_range(
	2.0,
	32.0,
	1.0
) = 6.0;

uniform float dot_radius : hint_range(
	0.1,
	0.49,
	0.01
) = 0.22;

uniform vec2 dot_offset = vec2(
	0.0,
	0.0
);


varying vec2 local_position;


void vertex() {
	local_position = VERTEX;
}


void fragment() {
	vec4 base_color = COLOR;

	vec2 grid_position = (
		local_position
		+ dot_offset
	) / dot_spacing;

	vec2 cell = fract(
		grid_position
	);

	vec2 center = vec2(
		0.5
	);

	float distance_from_center = distance(
		cell,
		center
	);

	float dot_mask = (
		1.0
		- step(
			dot_radius,
			distance_from_center
		)
	);

	float blend_amount = (
		dot_mask
		* dot_color.a
	);

	vec3 final_rgb = mix(
		base_color.rgb,
		dot_color.rgb,
		blend_amount
	);

	COLOR = vec4(
		final_rgb,
		base_color.a
	);
}