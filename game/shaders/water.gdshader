shader_type spatial;
render_mode blend_mix, cull_disabled;
uniform vec4 water_color : source_color;
uniform vec4 foam_color : source_color;
varying float wave;
void vertex() {
    wave = sin(VERTEX.x * 1.3 + TIME * 2.0) * cos(VERTEX.z * 1.7 + TIME);
    VERTEX.y += wave * 0.12;
}
void fragment() {
    ALBEDO = mix(water_color.rgb, foam_color.rgb, smoothstep(0.7, 1.0, wave));
    ROUGHNESS = 0.24;
    ALPHA = 0.78;
}
