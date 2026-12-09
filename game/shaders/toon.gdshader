shader_type spatial;
render_mode diffuse_toon, specular_toon;
uniform vec4 base_color : source_color;
uniform vec4 rim_color : source_color;
void fragment() {
    ALBEDO = base_color.rgb;
    ROUGHNESS = 0.8;
    RIM = 0.6;
    RIM_TINT = 0.4;
    EMISSION = rim_color.rgb * pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 4.0) * 0.12;
}
