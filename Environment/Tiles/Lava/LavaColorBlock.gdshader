shader_type canvas_item;
render_mode unshaded;

uniform vec2 content_origin = vec2(0.0);
uniform vec2 content_size = vec2(8.0);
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
varying vec2 local_position;

float quantize_value(float value, float step_size) {
	return floor(value / max(step_size, 0.001) + 0.5) * step_size;
}

float organic_wave(float value, float time, float seed) {
	return 0.5 + 0.25 * sin(value * 6.28318 + time + seed) + 0.25 * sin(value * 12.56636 - time * 0.67 + seed * 1.91);
}

float rounded_box(vec2 point, vec2 half_size, float radius) {
	vec2 q = abs(point) - half_size + radius;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec2 half_size = content_size * 0.5;
	vec2 pixel = floor((local_position - content_origin) / corner_pixel_size) * corner_pixel_size;
	vec2 point = pixel - half_size;
	float time = TIME * distortion_speed;
	float normalized_x = point.x / max(half_size.x, 0.001);
	float normalized_y = point.y / max(half_size.y, 0.001);
	float side_weight = mix(1.0, 1.0 - normalized_y * normalized_y, corner_stability);
	float vertical_weight = mix(1.0, 1.0 - normalized_x * normalized_x, corner_stability);
	float left_inset = quantize_value(side_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_y * distortion_frequency, time, distortion_seed + 0.73)) * side_weight, distortion_pixel_step);
	float right_inset = quantize_value(side_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_y * distortion_frequency, time, distortion_seed + 3.17)) * side_weight, distortion_pixel_step);
	float top_inset = quantize_value(vertical_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_x * distortion_frequency, time, distortion_seed + 6.43)) * vertical_weight, distortion_pixel_step);
	float bottom_inset = quantize_value(vertical_distortion_amount * mix(minimum_squeeze, 1.0, organic_wave(normalized_x * distortion_frequency, time, distortion_seed + 9.81)) * vertical_weight, distortion_pixel_step);
	float x_inset = mix(left_inset, right_inset, step(0.0, point.x));
	float y_inset = mix(top_inset, bottom_inset, step(0.0, point.y));
	float distance_to_shape = rounded_box(point, half_size - vec2(x_inset, y_inset), corner_radius);
	float inside = 1.0 - step(0.0, distance_to_shape);
	float depth = clamp(pixel.y / max(content_size.y, 1.0), 0.0, 1.0);
	vec3 body = mix(vec3(242.0, 171.0, 55.0) / 255.0, vec3(205.0, 95.0, 42.0) / 255.0, depth);
	float outline = step(-1.0, distance_to_shape) * inside;
	body = mix(body, vec3(1.0, 0.91, 0.21), outline);
	COLOR = vec4(body, inside);
}
