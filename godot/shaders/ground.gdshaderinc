// The ground. ground.gdshader draws nearly all of it. ground_cup.gdshader draws the few squares round each pin, with a real hole cut out.
#include "course.gdshaderinc"
uniform sampler2D mown : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D long_t : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones : repeat_enable, filter_linear_mipmap_anisotropic; // colour, and height in alpha
uniform sampler2D grains : repeat_enable, filter_linear_mipmap_anisotropic; // height, lightness
uniform vec3 m_mown = vec3(1.944, 1.764, 2.284);
uniform vec3 m_long = vec3(1.443, 1.341, 1.669);
uniform float contour = 0.0;
uniform vec3 sun_dir;
const float HALF_PATH = 1.35;
#ifdef CUP
uniform vec2 pin;
#endif
varying vec3 wp;

void vertex() { // a flat square of the course, lifted to its height
	vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	ivec2 i = ivec2(round((w - CORNER) / CELL)), e = ivec2(CELLS);
	float l = texelFetch(heights, max(i - ivec2(1, 0), ivec2(0)), 0).r, r = texelFetch(heights, min(i + ivec2(1, 0), e), 0).r;
	float u = texelFetch(heights, max(i - ivec2(0, 1), ivec2(0)), 0).r, d = texelFetch(heights, min(i + ivec2(0, 1), e), 0).r;
	VERTEX.y = texelFetch(heights, i, 0).r;
	NORMAL = normalize(vec3(l - r, 2.0 * CELL, u - d));
	wp = vec3(w.x, VERTEX.y, w.y);
}
vec4 smooth_field(vec2 q) { // rounds the corners between the stored points
	vec2 u = (q - CORNER) / CELL, i = floor(u), f = u - i, size = CELLS + 1.0;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0, w2 = 1.0 - w0 - w1 - w3, g0 = w0 + w1, g1 = w2 + w3;
	vec2 a = (i - 0.5 + w1 / g0) / size, b = (i + 1.5 + w3 / g1) / size;
	return g0.y * (g0.x * texture(field, a) + g1.x * texture(field, vec2(b.x, a.y))) + g1.y * (g0.x * texture(field, vec2(a.x, b.y)) + g1.x * texture(field, b));
}
float edge(float d) { float w = max(fwidth(d), 0.05); return 1.0 - smoothstep(-w, w, d); }

void fragment() {
	const float px = 2.0 / 1024.0;
	vec2 q = wp.xz;
	float ds = length(CAMERA_POSITION_WORLD - wp);
	vec4 fd = smooth_field(q);
	float F = fd.r, G = fd.g, B = fd.b;
	float wob = (ns(q * 2.6) - 0.5) * 0.5 + (ns(q * 11.0) - 0.5) * 0.16;
	F = min(F + wob * 0.4, max(G - 1.8, F)); B += wob * 0.5;
	// where two kinds of ground meet, the taller tufts of the rough and the bigger stones reach over the line
	vec2 ul = q / 1.5;
	vec3 tb = texture(long_t, ul).rgb * m_long;
	float tuft = clamp(dot(tb, vec3(0.33)), 0.0, 2.0) - 1.0, near = exp(-ds * 0.05);
	vec4 st = texture(stones, q / 1.2);
	float P = fd.a + wob * 0.9 + (ns(q * 0.8) - 0.5) * 0.5;
	float shorty = first_cut(F + tuft * 1.3 * near), isG = 1.0 - smoothstep(-0.10, max(fwidth(G), 0.14), G), sand = edge(B + tuft * 0.07 * near);
	float way = (1.0 - smoothstep(-0.45, 0.30, P + (0.35 - st.a) * 0.5 * near + tuft * 0.18 * near)) * (1.0 - max(shorty, sand));
	vec3 deep = mix(vec3(0.235, 0.225, 0.105), vec3(0.17, 0.20, 0.10), ns(q * 0.05));
	vec3 c = mix(vec3(0.135, 0.200, 0.098), deep, smoothstep(9.0, 17.0, min(F, G)));
	c = mix(c, mix(vec3(0.205, 0.290, 0.135), vec3(0.225, 0.312, 0.150), stripe(q.y / 11.0)), shorty);
	c = mix(c, mix(vec3(0.275, 0.385, 0.195), vec3(0.292, 0.402, 0.208), stripe((q.x * 0.7 + q.y * 0.7) / 2.6)), isG);
	c = mix(c, vec3(0.62, 0.53, 0.375), sand);
	// gravel: pressed flat and dusty where the wheels run, loose between them, thinning into the grass at the sides
	vec2 qs = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q;
	float rut = exp(-pow((fd.a + HALF_PATH - 0.62 + (ns(q * 0.5) - 0.5) * 0.22) / 0.24, 2.0)) * (0.65 + 0.5 * ns(q * 0.7 + 4.0));
	if (way > 0.004) {
		vec3 far_st = texture(stones, qs / 4.7).rgb;
		vec3 gr = st.rgb * mix(vec3(1.0), far_st * 2.5, 0.35) * mix(0.86, 1.12, ns(q * 0.35));
		vec3 dust = mix(vec3(0.36, 0.295, 0.21), vec3(0.45, 0.38, 0.285), ns(q * 3.1)) * (0.90 + 0.2 * far_st.r);
		gr = mix(gr, dust, clamp(rut * (0.95 - st.a * 0.55), 0.0, 0.85));
		gr = mix(gr, c * 1.05, smoothstep(0.60, 0.80, ns(q * 1.7 + 9.0) + 0.10 * tuft) * (1.0 - rut) * 0.7); // weeds
		c = mix(c, gr, way);
	}
	float rough = 1.0 - max(isG, max(sand, way));
	c *= mix(1.0, 0.62, rough * (1.0 - shorty) * exp(-ds * 0.045)); // shade under the blades
	c = mix(c, c * vec3(0.52, 0.5, 0.46), sand * smoothstep(-0.55, 0.0, B)); // damp sand under the lip
	c *= 1.0 + sand * 0.07 * sin(q.y * 34.0 + ns(q * 1.7) * 7.0) * exp(-ds * 0.09);
	c *= mix(vec3(1.0), vec3(1.10, 1.02, 0.84), smoothstep(0.45, 0.8, ns(q * 0.11 + 7.0)) * rough * 0.8);
	// turf at two sizes, the second turned so the tiling never lines up
	float lng = 1.0 - max(shorty, isG), turfy = 1.0 - max(sand, way);
	vec2 q2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q;
	vec2 um = q / 0.56, ug = q / 0.34;
	vec3 ta = mix(texture(mown, um).rgb, texture(mown, ug).rgb, isG) * m_mown;
	vec3 tc = texture(long_t, q2 / 6.7).rgb * m_long, td = texture(mown, q2 / 5.1).rgb * m_mown;
	vec3 det = mix(mix(ta, vec3(1.0), isG * 0.45), tb, lng), mac = mix(td, tc, lng);
	float fade = exp(-ds * 0.035);
	c *= mix(vec3(1.0), pow(max(det, vec3(0.02)), vec3(mix(0.55, 1.1, lng))), turfy * (0.25 + 0.75 * fade));
	c *= mix(vec3(1.0), mix(vec3(1.0), mac, 0.42), turfy * exp(-ds * 0.008) * (1.0 - 0.5 * isG));
	// light catching the blades
	const vec3 third = vec3(0.33);
	vec2 hl = vec2(dot(texture(long_t, ul + vec2(px, 0.0)).rgb * m_long, third), dot(texture(long_t, ul + vec2(0.0, px)).rgb * m_long, third)) - dot(tb, third);
	vec2 on = mix(um, ug, step(0.5, isG));
	vec2 hm = vec2(dot(texture(mown, on + vec2(px, 0.0)).rgb * m_mown, third), dot(texture(mown, on + vec2(0.0, px)).rgb * m_mown, third)) - dot(texture(mown, on).rgb * m_mown, third);
	vec2 bump = mix(hm, hl, lng) * turfy * exp(-ds * 0.13) * mix(0.42, 1.2, lng) * (1.0 - 0.6 * isG);
	c *= mix(vec3(1.0), vec3(1.16, 1.08, 0.82), smoothstep(0.55, 0.85, ns(q * 0.23 + 3.0)) * turfy * 0.55);
	c *= mix(vec3(1.0), vec3(0.84, 0.95, 0.86), smoothstep(0.5, 0.8, ns(q * 0.07 + 11.0)) * turfy * 0.6);
	if (sand > 0.01) {
		vec2 us = q / 1.1;
		vec2 gn = texture(grains, us).rg, gf = texture(grains, qs / 6.3).rg;
		c *= mix(1.0, (0.62 + 0.74 * gn.g) * (0.86 + 0.28 * gf.r), sand);
		c *= mix(1.0, 0.84 + 0.26 * gn.r, sand * near);
		const float p2 = 1.5 / 512.0;
		bump += sand * exp(-ds * 0.16) * 0.55 * (vec2(texture(grains, us + vec2(p2, 0.0)).r, texture(grains, us + vec2(0.0, p2)).r) - gn.r);
		bump += sand * exp(-ds * 0.12) * vec2(0.0, 0.13 * cos(q.y * 34.0 + ns(q * 1.7) * 7.0));
	}
	if (way > 0.004) bump += way * exp(-ds * 0.10) * (1.0 - 0.7 * clamp(rut, 0.0, 1.0)) * 0.9 * (vec2(texture(stones, q / 1.2 + vec2(px, 0.0)).a, texture(stones, q / 1.2 + vec2(0.0, px)).a) - st.a);
	float dsnd;
	float dv = divot(q, (ns(q * 46.0) - 0.5) * 0.42 + (ns(q * 140.0) - 0.5) * 0.25, dsnd);
	if (dv > 0.0) {
		vec3 soil = mix(vec3(0.115, 0.072, 0.040), vec3(0.21, 0.14, 0.082), ns(q * 95.0)) * (0.72 + 0.5 * hs(floor(q * 330.0)));
		c = mix(c, mix(soil, c * 0.62, dsnd), dv);
		float dz, w1 = divot(q + sun_dir.xz * 0.016, (ns(q * 46.0) - 0.5) * 0.42, dz);
		c *= 1.0 - 0.55 * dv * (1.0 - w1);
		bump *= 1.0 - dv * 0.4;
	}
	if (contour > 0.01) { // height lines on the green
		float hh = wp.y / 0.08, l = abs(fract(hh) - 0.5) / max(fwidth(hh), 1e-4);
		c = mix(c, vec3(0.75, 0.80, 0.62), (1.0 - smoothstep(0.4, 1.4, l)) * contour * 0.55 * isG);
	}
#ifdef CUP
	float hole = length(q - pin);
	if (hole < CUP) discard;
	c *= mix(0.55, 1.0, smoothstep(CUP, CUP + 0.012, hole)); // the cut edge of the turf
	c *= mix(0.86, 1.0, smoothstep(CUP, CUP + 0.10, hole)); // and the grass worn round it
#endif
	float wet = 1.0 - smoothstep(0.02, 0.30, wp.y - WATER + (ns(q * 1.9) - 0.5) * 0.16); // the damp edge of a lake
	c *= mix(1.0, 0.42, wet);
	c *= cloud(q);
	ALBEDO = c;
	ROUGHNESS = mix(1.0, 0.45, wet);
	SPECULAR = mix(0.2 * turfy, 0.4, wet);
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(bump.x, 0.0, bump.y, 0.0)).xyz);
}
