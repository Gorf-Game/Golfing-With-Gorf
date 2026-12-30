shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The country beyond the course (scripts/far.gd). COLOR.r: how far outside the beach, COLOR.g: how far beyond the course.
#include "course.gdshaderinc"
uniform sampler2D long_t : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 sand_c = vec3(0.62, 0.53, 0.375);
uniform sampler2D stones : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float forest = 0.0; // how much of it is wooded
uniform float cherries = 0.0; // how much of that is in blossom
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
	if (heath > 0.0) { // heather between the grass, and moor and bare granite higher up
		float high_ = w.y - WATER + (ns(q / 130.0) - 0.5) * 120.0, moor = smoothstep(60.0, 230.0, high_), patch_ = smoothstep(0.44, 0.60, ns(q * 0.041 + 21.0) * 0.45 + ns(q / 85.0) * 0.55);
		c = mix(c, purple(q, 0.0) * 0.85, max(patch_ * (1.0 - 0.85 * smoothstep(0.35, 0.6, COLOR.g)), moor * patch_ * 0.75) * smoothstep(20.0, 40.0, beach));
		c = mix(c, mix(vec3(0.105, 0.115, 0.050), vec3(0.16, 0.12, 0.07), ns(q / 60.0)), moor * (1.0 - patch_) * 0.8);
		vec3 lie = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		c = mix(c, vec3(0.21, 0.20, 0.19) * (0.7 + 0.6 * ns(q / 14.0)), smoothstep(330.0, 620.0, high_ + 700.0 * (0.86 - lie.y) + 260.0 * (ns(q / 45.0) - 0.5)) * 0.85);
	}
	if (forest > 0.0) { // the tops of trees, seen from afar
		float much = smoothstep(0.62, 0.40, ns(q / 210.0) * 0.6 + ns(q / 70.0) * 0.4 - forest * 0.22), top = ns(q / 9.0) * 0.6 + ns(q / 4.0) * 0.4;
		c = mix(c, mix(vec3(0.030, 0.045, 0.026), vec3(0.085, 0.115, 0.055), top) * (0.85 + 0.3 * ns(q / 120.0)), much * smoothstep(0.02, 0.2, COLOR.g) * smoothstep(1.5, 8.0, w.y - WATER));
		if (cherries > 0.0) c = mix(c, mix(vec3(0.40, 0.20, 0.25), vec3(0.72, 0.50, 0.55), top), cherries * smoothstep(0.58, 0.72, ns(q / 95.0 + 31.0) * 0.5 + ns(q / 31.0 + 8.0) * 0.3 + top * 0.2) * smoothstep(0.02, 0.2, COLOR.g) * smoothstep(4.0, 12.0, w.y - WATER));
	}
	float up = w.y - WATER + (ns(q / 130.0) - 0.5) * 260.0 + (ns(q / 37.0) - 0.5) * 90.0;
	if (alp > 0.0) {
		float top = ns(q / 9.0) * 0.6 + ns(q / 4.0) * 0.4;
		c = mix(c, mix(vec3(0.020, 0.036, 0.022), vec3(0.056, 0.082, 0.040), top) * (0.55 + 0.4 * ns(q / 90.0)), 0.96 * smoothstep(4.0, 9.0, w.y - WATER));
		if (autumn > 0.0) c = mix(c, mix(vec3(0.19, 0.135, 0.020), vec3(0.42, 0.32, 0.055), top) * (0.75 + 0.4 * ns(q / 60.0)), smoothstep(0.56, 0.68, ns(q / 170.0) * 0.55 + ns(q / 48.0) * 0.30 + top * 0.15) * smoothstep(4.0, 9.0, w.y - WATER) * (1.0 - smoothstep(330.0, 520.0, up))); // aspens and larches turned gold
		c = mix(c, vec3(0.085, 0.095, 0.052), smoothstep(600.0, 700.0, up)); // the last grass
	}
	if (jungle > 0.0) { // rainforest over everything, thinner on the cliffs, which rain has cut into flutes, and the bay below
		vec3 lie = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float top = ns(q / 9.0) * 0.6 + ns(q / 4.0) * 0.4;
		c = mix(vec3(0.017, 0.040, 0.014), vec3(0.062, 0.108, 0.030), top) * (0.60 + 0.55 * ns(q / 90.0));
		if (lie.y < 0.90) c = mix(c, pali(w), smoothstep(0.90, 0.62, lie.y));
		float bay = smoothstep(3300.0, 3420.0, -q.y + 700.0 * (ns(vec2(q.x / 900.0, 1.0)) - 0.5) + 160.0 * ns(q / 130.0)) * smoothstep(8.0, 2.0, w.y - WATER);
		c = mix(c, mix(vec3(0.10, 0.25, 0.27), vec3(0.035, 0.115, 0.19), smoothstep(3500.0, 4600.0, -q.y)), bay);
	}
	if (veld > 0.0) { // golden grass and red earth, dotted with thorn trees and brush
		vec2 s = q / 11.0, i = floor(s), o = fract(s) - 0.5 - (vec2(hs(i), hs(i + 9.0)) - 0.5) * 0.5;
		float much = 0.20 + 0.55 * smoothstep(0.38, 0.62, ns(q / 190.0)), bush = step(hs(i + 4.0), much) * smoothstep(0.42, 0.26, length(o) / (0.5 + 0.7 * hs(i + 2.0)));
		c = mix(c, dirt(q, stones), 0.75 * smoothstep(0.52, 0.64, ns(q * 0.052 + 13.0) * 0.6 + ns(q * 0.27 + 2.0) * 0.4));
		c = mix(c, mix(vec3(0.060, 0.068, 0.028), vec3(0.105, 0.105, 0.045), ns(q / 5.0)), mix(much * 0.45, bush * 0.9, exp(-ds * 0.0012)));
	}
	if (arid > 0.0) { // desert, dotted with brush, and with more of it along the washes
		vec2 s = q / 7.0, i = floor(s), o = fract(s) - 0.5 - (vec2(hs(i), hs(i + 9.0)) - 0.5) * 0.5;
		float much = 0.35 + 0.45 * smoothstep(0.45, 0.65, ns(q / 160.0)), bush = step(hs(i + 4.0), much) * smoothstep(0.34, 0.20, length(o) / (0.6 + 0.6 * hs(i + 2.0)));
		float seen = exp(-ds * 0.0012);
		c = mix(dirt(q, stones), vec3(0.090, 0.100, 0.045), mix(much * 0.42, bush * 0.85, seen));
	}
	if (polar > 0.0) { // grass and moss low down, then rock and scree
		c = mix(c, mix(vec3(0.115, 0.120, 0.052), vec3(0.20, 0.095, 0.045), smoothstep(0.42, 0.62, ns(q / 23.0) * 0.6 + ns(q / 7.0) * 0.4)), 0.8);
		c = mix(c, vec3(0.085, 0.088, 0.070) * (0.7 + 0.6 * ns(q / 14.0)), smoothstep(90.0, 210.0, up));
	}
	if (rocky > 0.0 && jungle == 0.0) {
		vec3 lie = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		if (chalk > 0.0) { // the rain has cut flutes into the cliffs
			vec2 along = vec2(-lie.z, lie.x) / max(length(lie.xz), 0.01);
			float u = dot(q, along);
			lie = normalize(lie + vec3(along.x, 0.0, along.y) * (ns(vec2(u / 9.0, w.y / 60.0)) - 0.5) * 1.1 * smoothstep(0.90, 0.60, lie.y));
			NORMAL = normalize((VIEW_MATRIX * vec4(lie, 0.0)).xyz);
		}
		c = mix(c, rock(w, lie, stones), rocky * max(smoothstep(0.86 + 0.10 * arid + 0.07 * chalk, 0.72 + 0.12 * arid + 0.11 * chalk, lie.y + ((ns(q * 0.05) - 0.5) * 0.16 + (ns(q * 0.31) - 0.5) * 0.12) * chalk), (1.0 - smoothstep(1.5, 4.0, w.y - WATER)) * (1.0 - arid)));
	}
	if (alp > 0.0) {
		vec3 lie = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float gully = ns(vec2(dot(q, vec2(0.71, 0.70)) / 46.0, w.y / 260.0)) * 0.6 + ns(vec2(dot(q, vec2(0.71, 0.70)) / 17.0, w.y / 90.0)) * 0.4;
		vec3 cliff = rock(w / vec3(9.0, 7.0, 9.0), lie, stones) * (0.62 + 0.75 * gully);
		c = mix(c, cliff, smoothstep(620.0, 740.0, up + 420.0 * (0.80 - lie.y) + 160.0 * (gully - 0.5)));
		c = mix(c, vec3(0.78, 0.82, 0.88), smoothstep(960.0, 1120.0, up + 230.0 * autumn + 330.0 * (lie.y - 0.72) + 380.0 * (gully - 0.5)));
	}
	if (polar > 0.0) {
		vec3 lie = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float gully = ns(vec2(dot(q, vec2(0.71, 0.70)) / 46.0, w.y / 260.0)) * 0.6 + ns(vec2(dot(q, vec2(0.71, 0.70)) / 17.0, w.y / 90.0)) * 0.4;
		c = mix(c, rock(w / vec3(7.0, 5.0, 7.0), lie, stones) * (0.55 + 0.8 * gully), smoothstep(110.0, 260.0, up + 420.0 * (0.80 - lie.y)));
		c = mix(c, vec3(0.80, 0.85, 0.92), smoothstep(230.0, 330.0, up + 260.0 * (lie.y - 0.80) + 420.0 * (gully - 0.5)));
	}
	c = mix(sand_c * 0.92 * (0.9 + 0.2 * ns(q * 0.3)), c, smoothstep(-0.6, 0.6, beach + (ns(q * 0.4) - 0.5) * 6.0));
	c *= mix(1.0, 0.5, 1.0 - smoothstep(0.02, 0.45, w.y - WATER));
	ALBEDO = c * cloud(q);
	ROUGHNESS = 1.0;
}
