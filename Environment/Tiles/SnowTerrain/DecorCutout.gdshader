shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float visible = step(0.005, distance(pixel.rgb, vec3(14.0, 7.0, 27.0) / 255.0));
	COLOR *= vec4(pixel.rgb, pixel.a * visible);
}
