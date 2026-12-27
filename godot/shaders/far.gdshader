shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The country beyond the course (scripts/far.gd). COLOR.r: how far outside the beach, COLOR.g: how far beyond the course.
#include "course.gdshaderinc"
uniform sampler2D long_t : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 sand_c = vec3(0.62, 0.53, 0.375);
uniform float plots = 0.0; // 1 for farmland: fields with hedges between them
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = w.xz, r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q;
	float ds = length(CAMERA_POSITION_WORLD - w), beach = (COLOR.r - 0.5) * 100.0;
	vec3 c = mix(vec3(0.235, 0.225, 0.105), vec3(0.17, 0.20, 0.10), ns(q * 0.05));
	c *= mix(vec3(1.0), texture(long_t, r / 6.7).rgb * vec3(1.443, 1.341, 1.669), 0.42);
	c *= mix(vec3(1.0), vec3(1.10, 1.02, 0.84), smoothstep(0.45, 0.8, ns(q * 0.11 + 7.0)) * 0.8);
	if (lush > 0.0) c = greener(c, 1.0);
	if (dry > 0.0) c = paler(c, 1.0, q);
	if (plots > 0.0) {
		vec2 f = r + (vec2(ns(q / 260.0), ns(q / 240.0 + 9.0)) - 0.5) * 130.0;
		float row = floor(f.y / 190.0);
		f.x += hs(vec2(row, 3.0)) * 400.0;
		vec2 cell = vec2(floor(f.x / 260.0), row), in_ = vec2(fract(f.x / 260.0) * 260.0, fract(f.y / 190.0) * 190.0);
		float a = hs(cell), side = min(min(in_.x, 260.0 - in_.x), min(in_.y, 190.0 - in_.y));
		vec3 crop = a < 0.35 ? vec3(0.19, 0.25, 0.085) : a < 0.6 ? vec3(0.36, 0.31, 0.15) : a < 0.8 ? vec3(0.15, 0.21, 0.075) : vec3(0.23, 0.17, 0.105);
		crop *= 0.88 + 0.24 * ns(q * 0.06) * (0.9 + 0.2 * sin((a < 0.5 ? f.x : f.y) * 0.9) * exp(-ds * 0.004));
		crop = mix(vec3(0.055, 0.075, 0.035), crop, smoothstep(2.0, 4.5, side + ns(q * 0.3) * 2.0));
		c = mix(c, crop, plots * smoothstep(0.30, 0.55, COLOR.g + (ns(q * 0.01) - 0.5) * 0.3) * smoothstep(60.0, 100.0, beach + 60.0));
	}
	c = mix(sand_c * 0.92 * (0.9 + 0.2 * ns(q * 0.3)), c, smoothstep(-0.6, 0.6, beach + (ns(q * 0.4) - 0.5) * 6.0));
	c *= mix(1.0, 0.5, 1.0 - smoothstep(0.02, 0.45, w.y - WATER));
	ALBEDO = c * cloud(q);
	ROUGHNESS = 1.0;
}
