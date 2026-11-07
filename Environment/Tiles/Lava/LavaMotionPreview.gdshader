shader_type canvas_item;
render_mode unshaded;

uniform bool use_color_block_distortion = false;
uniform vec2 content_size = vec2(120.0, 80.0);
uniform vec4 top_color : source_color = vec4(1.0, 0.91, 0.21, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.80, 0.15, 0.0, 1.0);
uniform float corner_radius = 4.0;
uniform float corner_pixel_size = 1.0;
uniform float side_distortion_amount = 1.5;
uniform float vertical_distortion_amount = 6.0;
uniform float distortion_speed = 5.0;
uniform float distortion_frequency = 1.0;
uniform float minimum_squeeze = 0.15;
uniform float corner_stability = 0.55;
uniform float distortion_pixel_step = 0.5;
uniform float distortion_seed = 1.0;

float pixel_step(float value, float step_size) {
	return floor(value / max(step_size, 0.001) + 0.5) * step_size;
}

float organic_wave(float value, float time, float seed) {
	return 0.5 + 0.25 * sin(value * 6.28318 + time + seed) + 0.25 * sin(value * 12.56636 - time * 0.67 + seed * 1.91);
}

float rounded_box(vec2 point, vec2 half_size, float radius) {
	vec2 q = abs(point) - half_size + radius;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	vec2 pixel = floor(UV * content_size);
	vec2 half_size = content_size * 0.5;
	vec2 point = pixel - half_size;
	float shape_distance = 0.0;
	if (use_color_block_distortion) {
		float time = TIME * distortion_speed;
		float normalized_x = point.x / max(half_size.x, 0.001);
		float normalized_y = point.y / max(half_size.y, 0.001);
		float side_weight = mix(1.0, 1.0 - normalized_y * normalized_y, corner_stability);
		float vertical_weight = mix(1.0, 1.0 - normalized_x * normalized_x, corner_stability);
		float left_inset = side_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_y * distortion_frequency, time, distortion_seed + 0.73)) * side_weight;
		float right_inset = side_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_y * distortion_frequency, time, distortion_seed + 3.17)) * side_weight;
		float top_inset = vertical_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_x * distortion_frequency, time, distortion_seed + 6.43)) * vertical_weight;
		float bottom_inset = vertical_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_x * distortion_frequency, time, distortion_seed + 9.81)) * vertical_weight;
		left_inset = pixel_step(left_inset, distortion_pixel_step);
		right_inset = pixel_step(right_inset, distortion_pixel_step);
		top_inset = pixel_step(top_inset, distortion_pixel_step);
		bottom_inset = pixel_step(bottom_inset, distortion_pixel_step);
		float x_inset = mix(left_inset, right_inset, step(0.0, point.x));
		float y_inset = mix(top_inset, bottom_inset, step(0.0, point.y));
		shape_distance = rounded_box(point, half_size - vec2(x_inset, y_inset), corner_radius);
	} else {
		float crest = 3.0 * pow(max(0.0, sin(pixel.x * 0.13 + TIME * 2.0)), 4.0);
		shape_distance = (4.0 + floor(crest)) - pixel.y;
	}
	float inside = 1.0 - step(0.0, shape_distance);
	float depth = clamp(pixel.y / max(content_size.y, 1.0), 0.0, 1.0);
	vec3 body = mix(top_color.rgb, bottom_color.rgb, depth);
	float outline = step(-1.0, shape_distance) * inside;
	body = mix(body, top_color.rgb, outline);
	COLOR = vec4(body, inside);
}
