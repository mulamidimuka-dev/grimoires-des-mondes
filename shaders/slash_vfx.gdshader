shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 slash_color : source_color = vec4(0.24, 0.72, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.94, 0.78, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    float band = smoothstep(0.0, 0.24, UV.y) * (1.0 - smoothstep(0.76, 1.0, UV.y));
    float core = smoothstep(0.34, 0.48, UV.y) * (1.0 - smoothstep(0.52, 0.66, UV.y));
    float sweep = smoothstep(progress - 0.38, progress, UV.x) * (1.0 - smoothstep(progress, progress + 0.12, UV.x));
    float fade = 1.0 - smoothstep(0.62, 1.0, progress);
    ALBEDO = mix(slash_color.rgb, core_color.rgb, core * 0.9) * 1.7;
    ALPHA = clamp(band * sweep * fade * slash_color.a, 0.0, 1.0);
}
