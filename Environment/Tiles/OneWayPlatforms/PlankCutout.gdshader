shader_type canvas_item;
render_mode unshaded;
uniform bool hide_support = false;
varying vec4 tile_tint;
void vertex() {
 tile_tint = COLOR;
}
void fragment() {
 vec4 pixel = texture(TEXTURE, UV);
 float visible = step(0.005, distance(pixel.rgb, vec3(14.0, 7.0, 27.0) / 255.0));
 float row = mod(floor(UV.y * float(textureSize(TEXTURE, 0).y)), 8.0);
 if (hide_support && row >= 3.0) visible = 0.0;
 COLOR = vec4(pixel.rgb, pixel.a * visible) * tile_tint;
}
