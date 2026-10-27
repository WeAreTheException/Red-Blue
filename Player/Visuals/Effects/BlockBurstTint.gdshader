shader_type canvas_item;
render_mode unshaded;

uniform vec4 body_color : source_color = vec4(0.9490196, 0.67058825, 0.21568628, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.52, 0.24, 0.11, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.98, 0.96, 0.85, 1.0);
varying float opacity;

void vertex() {
    opacity = COLOR.a;
}

void fragment() {
    vec4 source = texture(TEXTURE, UV);
    // The supplied burst uses three shades. Replace their colors rather than
    // multiplying yellow over blue, which would produce a green tint.
    vec3 tone = source.b < 0.65 ? shadow_color.rgb : body_color.rgb;
    tone = source.b > 0.86 ? highlight_color.rgb : tone;
    COLOR = vec4(tone, source.a * opacity);
}
