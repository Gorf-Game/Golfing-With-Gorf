shader_type spatial;
render_mode cull_disabled;
uniform float blow = 3.0;
uniform vec3 cloth = vec3(0.54, 0.05, 0.026);
void vertex() { VERTEX.z = sin(VERTEX.x * 9.0 - TIME * (4.0 + blow * 1.6)) * VERTEX.x * 0.16; }
void fragment() { ALBEDO = cloth; EMISSION = cloth * 0.16; ROUGHNESS = 0.9; }
