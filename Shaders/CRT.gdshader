shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

uniform float scanlines : hint_range(0.0, 1.0) = 0.12;
uniform float scanline_size : hint_range(2.0, 8.0) = 3.0;
uniform float mask_strength : hint_range(0.0, 1.0) = 0.08;
uniform float vignette : hint_range(0.0, 1.0) = 0.12;
uniform float brightness : hint_range(0.5, 2.0) = 1.07;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;

	// Gentle, smoothly shaded scanlines.
	float wave = 0.5 + 0.5 * cos(
		FRAGCOORD.y / scanline_size * 6.283185
	);
	col *= 1.0 - scanlines * (1.0 - wave);

	// Very subtle RGB phosphor stripes.
	float stripe = mod(floor(FRAGCOORD.x), 3.0);
	vec3 mask = stripe < 1.0
		? vec3(1.0, 0.85, 0.85)
		: (stripe < 2.0
			? vec3(0.85, 1.0, 0.85)
			: vec3(0.85, 0.85, 1.0));
	col *= mix(vec3(1.0), mask, mask_strength);

	// Gentle edge shading, with the whole image still visible.
	vec2 centered = SCREEN_UV * 2.0 - 1.0;
	float edge = dot(centered, centered) * 0.5;
	col *= 1.0 - vignette * edge;

	COLOR = vec4(col * brightness, 1.0);
}