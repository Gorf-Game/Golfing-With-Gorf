shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// The far forest (scripts/far.gd). COLOR.r: 1 at the middle of a skirt and 0 at its rim, COLOR.g: how far up the tree.
#define STANDIN
#include "course.gdshaderinc"
varying vec3 w;
varying vec3 tint;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = hs(floor(MODEL_MATRIX[3].xz * 3.0)), b = hs(floor(MODEL_MATRIX[3].zx * 5.0));
	tint = mix(vec3(0.013, 0.031, 0.013), vec3(0.027, 0.045, 0.017), a) * (0.85 + 0.5 * b);
	if (real(MODEL_MATRIX, UV2)) VERTEX = vec3(0.0, -5000.0, 0.0);
}
void fragment() {
	float ds = length(CAMERA_POSITION_WORLD - w), round_ = atan(NORMAL.x, NORMAL.z), lash = ns(vec2(round_ * 11.0, COLOR.g * 30.0)) * 0.45 + ns(vec2(round_ * 37.0, COLOR.g * 110.0)) * 0.55;
	if (COLOR.r < (lash - 0.2) * 1.0 * exp(-ds * 0.004)) discard; // its ragged rim
	float twig = ns(vec2(round_ * 30.0, COLOR.r * 5.0 + COLOR.g * 60.0)) * 0.6 + ns(w.xz * 2.3 + w.y * 2.1) * 0.4;
	vec3 c = tint * (0.45 + 0.75 * COLOR.g) * (0.55 + 0.9 * twig) * (1.25 - 0.75 * COLOR.r); // darker below, and under the skirt above
	ALBEDO = c * cloud(w.xz);
	if (!FRONT_FACING) ALBEDO *= 0.35;
	ROUGHNESS = 1.0;
}
