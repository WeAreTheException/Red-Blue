shader_type canvas_item;
render_mode unshaded;
uniform vec4 body_color: source_color = vec4(0.949,0.671,0.216,1.0);
uniform vec4 highlight_color: source_color = vec4(0.98,0.961,0.847,1.0);
varying vec4 sprite_tint;
void vertex() { sprite_tint = COLOR; }
void fragment() {
    vec4 source = texture(TEXTURE,UV);
    float lightness = max(source.r,max(source.g,source.b));
    vec3 shade = mix(body_color.rgb*0.65,body_color.rgb,smoothstep(0.25,0.8,lightness));
    shade = mix(shade,highlight_color.rgb,smoothstep(0.8,0.98,lightness));
    COLOR = vec4(shade,source.a) * sprite_tint;
}
