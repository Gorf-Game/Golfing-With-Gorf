shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The forest further off (scripts/far.gd): as wood.gdshader, but with no ragged rims and few sums, as it fills much of the picture.
#define STANDIN
#include "course.gdshaderinc"
uniform vec3 gold = vec3(0.0); // for aspens in autumn. COLOR.a: 0 on the trunk
varying vec3 w;
varying vec3 tint;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = hs(floor(MODEL_MATRIX[3].xz * 3.0)), b = hs(floor(MODEL_MATRIX[3].zx * 5.0));
	tint = mix(vec3(0.013, 0.031, 0.013), vec3(0.027, 0.045, 0.017), a) * (0.85 + 0.5 * b) * (0.45 + 0.75 * COLOR.g) * (1.25 - 0.75 * COLOR.r);
	if (gold.r > 0.0) tint = COLOR.a < 0.5 ? vec3(0.42, 0.40, 0.34) : gold * mix(vec3(0.72, 0.66, 0.6), vec3(1.12, 1.12, 1.2), fract(a * 7.0 + UV2.x * 0.37)) * (0.55 + 0.6 * COLOR.g);
	if (real(MODEL_MATRIX, UV2) || elsewhere(MODEL_MATRIX, CAMERA_POSITION_WORLD)) VERTEX = vec3(0.0, -5000.0, 0.0);
}
void fragment() {
	ALBEDO = tint * (0.55 + 0.9 * ns(w.xz * 1.3 + w.y * 1.1)) * cloud(w.xz);
	ROUGHNESS = 1.0;
	BACKLIGHT = gold.r > 0.0 ? ALBEDO * 0.7 : vec3(0.0); // the sun shines through thin leaves
}
