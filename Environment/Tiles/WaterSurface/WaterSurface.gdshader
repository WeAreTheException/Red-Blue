shader_type canvas_item;
render_mode unshaded;
uniform bool orange = false;
uniform vec4 orange_light : source_color = vec4(0.94902, 0.67059, 0.21569, 1.0);
uniform vec4 orange_dark : source_color = vec4(0.80392, 0.37255, 0.16471, 1.0);
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float visible = step(0.005, distance(pixel.rgb, vec3(14.0, 7.0, 27.0) / 255.0));
	if (orange) {
		float brightness = clamp((pixel.b - 0.25) / 0.55, 0.0, 1.0);
		pixel.rgb = mix(orange_dark.rgb, orange_light.rgb, brightness);
	}
	COLOR = vec4(pixel.rgb, pixel.a * visible) * tint;
}
