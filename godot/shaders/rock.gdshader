shader_type spatial;
render_mode diffuse_lambert;
// Loose rocks by the water (scripts/far.gd).
#include "course.gdshaderinc"
uniform sampler2D stones : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lift = 0.0; // 1 for rocks on dry land
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float wet = (1.0 - lift) - (1.0 - lift) * smoothstep(0.35, 0.95, w.y - WATER + (ns(w.xz * 1.3) - 0.5) * 0.5);
	vec3 c = rock(w * 1.4, n, stones) * 0.86;
	c = mix(c, c * vec3(0.40, 0.38, 0.33), wet);
	c = mix(c, vec3(0.075, 0.085, 0.030), wet * smoothstep(0.5, 0.7, ns(w.xz * 2.1 + w.y)) * smoothstep(0.2, 0.8, n.y)); // weed
	ALBEDO = c * cloud(w.xz);
	ROUGHNESS = mix(0.95, 0.35, wet);
	SPECULAR = mix(0.2, 0.5, wet);
}
