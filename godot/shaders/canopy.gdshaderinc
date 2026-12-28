// The tops of the rainforest (scripts/far.gd), near by with NEAR and further off without. COLOR.r: which tree, COLOR.g: how far up.
#define STANDIN
#include "course.gdshaderinc"
#ifdef NEAR
uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
varying vec3 w;
varying vec3 tint;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = hs(floor(MODEL_MATRIX[3].xz * 3.0) + floor(COLOR.r * 50.0)), b = hs(floor(MODEL_MATRIX[3].zx * 5.0) + floor(COLOR.r * 90.0));
	tint = mix(vec3(0.020, 0.050, 0.014), vec3(0.070, 0.115, 0.026), a * a) * (0.75 + 0.5 * b) * mix(0.34, 1.15, COLOR.g * COLOR.g);
	if (real(MODEL_MATRIX, UV2) || elsewhere(MODEL_MATRIX, CAMERA_POSITION_WORLD)) VERTEX = vec3(0.0, -5000.0, 0.0);
}
void fragment() {
	float ds = length(CAMERA_POSITION_WORLD - w);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 at = abs(n.y) > 0.6 ? w.xz : abs(n.x) > abs(n.z) ? w.zy : w.xy;
#ifdef NEAR
	vec4 one = texture(leaves, at / 1.9), two = texture(leaves, at.yx / 1.3 + 0.37);
	float edge = abs(dot(normalize(NORMAL), VIEW)), thin = max(one.a, two.a);
	if (thin < 0.5 && ns(at * 0.8) > 0.25 + edge * 0.6 || ns(at * 2.3) * 0.6 + ns(at * 6.0) * 0.4 > 0.42 + edge * 1.6) discard;
#endif
	vec2 q = at * 0.9;
	float leaf = ns(q * 1.1) * 0.55 + mix(0.5, ns(q * 4.3), exp(-ds * 0.006)) * 0.45;
	ALBEDO = tint * (0.25 + 1.5 * smoothstep(0.15, 0.85, leaf)) * cloud(w.xz);
#ifdef NEAR
	ALBEDO *= mix(0.42, 0.6 + 2.2 * max(dot(one.rgb, vec3(0.3, 0.6, 0.1)) * one.a, dot(two.rgb, vec3(0.3, 0.6, 0.1)) * two.a), 0.9);
	ALBEDO *= mix(0.8, 2.1, smoothstep(0.3, 0.7, ns(at * 0.55)));
#endif
	if (!FRONT_FACING) ALBEDO *= 0.6;
	ROUGHNESS = 1.0;
}
