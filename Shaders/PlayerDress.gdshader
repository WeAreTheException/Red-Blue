shader_type canvas_item;
render_mode unshaded;

// Character-only CRT, matching Ch1_L1's authored settings.
uniform bool crt_enabled = true;
uniform float scanlines : hint_range(0.0, 1.0) = 0.12;
uniform float scanline_size : hint_range(2.0, 8.0) = 8.0;
uniform float mask_strength : hint_range(0.0, 1.0) = 0.08;
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
uniform float brightness : hint_range(0.5, 2.0) = 1.07;

// Select only pink/magenta hues; keep skin, hair, whites and transparency.
uniform vec4 dress_color : source_color = vec4(0.9490196, 0.67058825, 0.21568628, 1.0);

// Whole-character color immersion while travelling inside a color block.
uniform bool block_tint_enabled = false;
uniform vec4 block_tint_color : source_color = vec4(0.95, 0.5, 0.15, 1.0);
uniform float block_tint_opacity : hint_range(0.0, 1.0) = 0.45;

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
    vec3 col = mix(source.rgb, shifted, pink);
    if (block_tint_enabled) {
        // Replace all source hues, retaining a readable light/shadow ramp.
        float value = dot(source.rgb, vec3(0.299, 0.587, 0.114));
        col = block_tint_color.rgb * mix(0.3, 1.15, value);
    }
    if (crt_enabled) {
        float wave = 0.5 + 0.5 * cos(FRAGCOORD.y / scanline_size * 6.283185);
        col *= 1.0 - scanlines * (1.0 - wave);
        float stripe = mod(floor(FRAGCOORD.x), 3.0);
        vec3 mask = stripe < 1.0 ? vec3(1.0, 0.85, 0.85)
            : (stripe < 2.0 ? vec3(0.85, 1.0, 0.85) : vec3(0.85, 0.85, 1.0));
        col *= mix(vec3(1.0), mask, mask_strength);
        vec2 centered = UV * 2.0 - 1.0;
        col *= 1.0 - vignette * dot(centered, centered) * 0.5;
        col *= brightness;
    }
    // Sample this sprite only. Never replace transparent pixels with the screen.
    COLOR = vec4(col, source.a * (block_tint_enabled ? block_tint_opacity : 1.0)) * sprite_tint;
}
