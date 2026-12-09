shader_type spatial;
render_mode unshaded, cull_front;
uniform vec4 outline_color : source_color;
void vertex() { VERTEX += NORMAL * 0.035; }
void fragment() { ALBEDO = outline_color.rgb; }
