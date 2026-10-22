shader_type canvas_item;
varying vec4 art_tint;
uniform vec4 contour_color : source_color = vec4(0.12941177, 0.09411765, 0.105882354, 1.0);
void vertex() {
    art_tint = COLOR;
}
void fragment() {
    vec4 source = texture(TEXTURE, UV);
    float border = 1.0 - step(0.20, max(source.r, max(source.g, source.b)));
    COLOR = vec4(mix(source.rgb * art_tint.rgb, contour_color.rgb, border), source.a * art_tint.a);
}
