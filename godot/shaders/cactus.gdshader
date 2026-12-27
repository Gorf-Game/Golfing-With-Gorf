shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Cacti (tools/cactus.gd). UV: round it in ribs, and metres up it. COLOR.r: 0 a saguaro, 1 a prickly pear, whose pads have dots of spines.
#include "course.gdshaderinc"
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float ds = length(CAMERA_POSITION_WORLD - w), fine = exp(-ds * 0.04), rib = abs(fract(UV.x) - 0.5) * 2.0; // 1 in the groove, 0 on the ridge
	vec3 c = mix(vec3(0.185, 0.225, 0.110), vec3(0.120, 0.165, 0.085), COLOR.r) * (0.82 + 0.36 * ns(w.xz * 3.0 + w.y));
	if (COLOR.r < 0.5) {
		c *= mix(1.0, mix(1.25, 0.42, smoothstep(0.15, 0.95, rib)), 0.35 + 0.65 * fine);
		c = mix(c, vec3(0.42, 0.37, 0.26), fine * (1.0 - smoothstep(0.05, 0.20, rib)) * smoothstep(0.55, 0.75, fract(UV.y * 9.0))); // spines along each ridge
		c = mix(c, vec3(0.20, 0.155, 0.105), smoothstep(0.9, 0.1, UV.y + (ns(UV * vec2(2.0, 5.0)) - 0.5) * 0.8) * 0.85); // corky with age at the foot
	} else {
		vec2 g = fract(UV * 9.0) - 0.5;
		c = mix(c, vec3(0.45, 0.38, 0.24), fine * (1.0 - smoothstep(0.08, 0.16, length(g))));
	}
	ALBEDO = c * cloud(w.xz);
	ROUGHNESS = 1.0;
}
