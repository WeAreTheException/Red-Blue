shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D surface_texture : repeat_disable, filter_nearest;
uniform float surface_screen_y = 0.5;
uniform float screen_scale = 6.0;
uniform float water_time = 0.0;
uniform float refraction_strength = 0.65;
uniform float reflection_strength = 0.35;
uniform float reflection_depth = 40.0;
uniform float wave_strength = 0.8;
uniform vec4 water_color : source_color = vec4(0.0, 0.22, 0.28, 1.0);
uniform vec4 surface_color : source_color = vec4(0.447, 0.973, 1.0, 1.0);
uniform bool orange_surface = false;
uniform vec4 ripple_0 = vec4(-1000.0, 10.0, 0.0, 0.0);
uniform vec4 ripple_1 = vec4(-1000.0, 10.0, 0.0, 0.0);
uniform vec4 ripple_2 = vec4(-1000.0, 10.0, 0.0, 0.0);
uniform vec4 ripple_3 = vec4(-1000.0, 10.0, 0.0, 0.0);
varying vec2 water_pixel;
void vertex() { water_pixel = VERTEX; }
float ripple(vec4 impulse, float x) {
	float distance_x = abs(x - impulse.x);
	return sin(distance_x * 0.65 - impulse.y * 18.0) * exp(-distance_x * 0.035 - impulse.y * 2.2) * impulse.z;
}
void fragment() {
	float wave = (sin(water_pixel.x * 0.13 + water_time * 2.0) * 0.55 + sin(water_pixel.x * 0.31 - water_time * 1.4) * 0.25) * wave_strength;
	wave += ripple(ripple_0,water_pixel.x) + ripple(ripple_1,water_pixel.x) + ripple(ripple_2,water_pixel.x) + ripple(ripple_3,water_pixel.x);
	float shift = sin(water_pixel.y * 0.65 + water_time * 3.0) * refraction_strength;
	vec2 offset = vec2(shift, sin(water_pixel.x * 0.2 + water_time) * 0.12) * SCREEN_PIXEL_SIZE * screen_scale;
	vec3 submerged = texture(screen_texture,clamp(SCREEN_UV + offset,vec2(0.0),vec2(1.0))).rgb;
	vec2 reflected_uv = vec2(SCREEN_UV.x + offset.x, surface_screen_y * 2.0 - SCREEN_UV.y + wave * SCREEN_PIXEL_SIZE.y * screen_scale);
	float reflection = reflection_strength * exp(-max(water_pixel.y,0.0) / max(reflection_depth,1.0));
	if (reflected_uv.y < 0.0 || reflected_uv.y > 1.0) reflection = 0.0;
	vec3 mirror = texture(screen_texture,clamp(reflected_uv,vec2(0.0),vec2(1.0))).rgb;
	vec3 result = mix(submerged, mirror, reflection);
	result = mix(result,water_color.rgb,0.18 + 0.12 * clamp(water_pixel.y / 96.0,0.0,1.0));
	// Preserve the supplied aquatic waterline's pixel silhouettes.
	float row = floor(water_pixel.y - wave);
	if (row >= 0.0 && row < 3.0) {
		vec2 uv = vec2((136.0 + mod(floor(water_pixel.x),16.0) + 0.5) / 192.0, (8.0 + row + 0.5) / 168.0);
		vec3 line = texture(surface_texture,uv).rgb;
		if (distance(line,vec3(14.0,7.0,27.0)/255.0) > 0.005) {
			result = orange_surface ? mix(vec3(0.80392,0.37255,0.16471),surface_color.rgb,clamp((line.b-0.25)/0.55,0.0,1.0)) : line;
		}
	}
	COLOR = vec4(result,1.0);
}
