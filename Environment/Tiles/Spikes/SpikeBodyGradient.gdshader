shader_type canvas_item;

// The authored PNG has a flat yellow body, a dark contour and a pale needle.
// Match only the original body color; preserve every other RGB pixel exactly.
uniform vec3 body_key = vec3(0.9490196, 0.67058825, 0.21568628);
uniform vec4 top_color : source_color = vec4(0.9490196, 0.67058825, 0.21568628, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.8039216, 0.37254903, 0.16470589, 1.0);
uniform float attachment_gradient : hint_range(0.0, 1.0) = 0.0;
varying float layer_opacity;

void vertex() {
    layer_opacity = COLOR.a;
}

void fragment() {
    vec4 source = texture(TEXTURE, UV);
    float body = 1.0 - step(0.005, distance(source.rgb, body_key));
    vec3 target = mix(top_color.rgb, bottom_color.rgb, attachment_gradient);
    COLOR = vec4(mix(source.rgb, target, body), source.a * layer_opacity);
}
