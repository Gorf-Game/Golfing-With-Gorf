shader_type spatial;
render_mode cull_disabled;
uniform float blow = 3.0;
void vertex() { VERTEX.z = sin(VERTEX.x * 9.0 - TIME * (4.0 + blow * 1.6)) * VERTEX.x * 0.16; }
void fragment() { ALBEDO = vec3(0.54, 0.05, 0.026); EMISSION = vec3(0.09, 0.008, 0.004); ROUGHNESS = 0.9; }
