shader_type canvas_item;

// Select only pink/magenta hues; keep skin, hair, whites and transparency.
uniform vec4 dress_color : source_color = vec4(0.9490196, 0.67058825, 0.21568628, 1.0);

vec3 rgb_to_hsv(vec3 c) {
    vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
    vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
    vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
    float d = q.x - min(q.w, q.y);
    return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 0.0000001)), d / (q.x + 0.0000001), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
    vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
    return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

varying vec4 sprite_tint;

void vertex() {
    sprite_tint = COLOR;
}

void fragment() {
    vec4 source = texture(TEXTURE, UV);
    vec3 hsv = rgb_to_hsv(source.rgb);
    float wrapped_pink = (1.0 - smoothstep(0.015, 0.045, hsv.x)) * smoothstep(0.90, 1.02, source.b / max(source.g, 0.0001));
    float pink = max(smoothstep(0.76, 0.82, hsv.x), wrapped_pink);
    pink *= smoothstep(0.04, 0.12, hsv.y);
    // Keep the original saturation/value ramp so highlights and shadows survive.
    vec3 target = rgb_to_hsv(dress_color.rgb);
    vec3 shifted = hsv_to_rgb(vec3(target.x + ((hsv.x < 0.1 ? hsv.x + 1.0 : hsv.x) - 0.92) * 0.20, clamp(hsv.y * target.y / 0.6, 0.0, 1.0), hsv.z * target.z));
    COLOR = vec4(mix(source.rgb, shifted, pink), source.a) * sprite_tint;
}
