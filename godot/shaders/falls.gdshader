shader_type spatial;
render_mode diffuse_lambert, cull_disabled;
// Falling water (scripts/far.gd). UV: metres across and metres down.
#include "course.gdshaderinc"
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 0.16 * (ns(UV * vec2(0.9, 0.7) - vec2(0.0, TIME * 3.4)) - 0.5);
}
void fragment() {
	vec2 p = UV;
	p.x += (ns(vec2(p.x * 0.5, p.y * 0.12)) - 0.5) * 2.0;
	float run = TIME * 5.5;
	float a = ns(vec2(p.x * 1.6, p.y * 0.35 - run * 0.35)), b = ns(vec2(p.x * 4.5, p.y * 0.9 - run * 0.9)), c = ns(vec2(p.x * 11.0, p.y * 2.2 - run * 2.2));
	float white = smoothstep(0.24, 0.62, a * 0.45 + b * 0.35 + c * 0.25);
	ALBEDO = mix(vec3(0.10, 0.22, 0.21), vec3(0.78, 0.83, 0.85), 0.25 + 0.75 * white) * cloud(w.xz);
	EMISSION = vec3(0.05, 0.06, 0.065) * white;
	ROUGHNESS = mix(0.3, 1.0, white);
	SPECULAR = 0.3;
}
