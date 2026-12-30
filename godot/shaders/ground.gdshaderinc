// The ground. ground.gdshader draws nearly all of it. ground_cup.gdshader draws the few squares round each pin, with a real hole cut out.
#include "course.gdshaderinc"
uniform sampler2D mown : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D long_t : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones : repeat_enable, filter_linear_mipmap_anisotropic; // colour, and height in alpha
uniform sampler2D grains : repeat_enable, filter_linear_mipmap_anisotropic; // height, lightness
uniform vec3 m_mown = vec3(1.944, 1.764, 2.284);
uniform vec3 m_long = vec3(1.443, 1.341, 1.669);
uniform float contour = 0.0; // how far the lines that show the slope of a green have faded in
uniform vec4 lines = vec4(0.0, 0.0, 1.0, 0.0); // a point they pass through, and which way the first of them run
uniform vec3 sun_dir;
uniform vec3 sand_c = vec3(0.62, 0.53, 0.375);
const float HALF_PATH = 1.35;
#ifdef CUP
uniform vec2 pin;
#endif
varying vec3 wp;
varying float hollow; // how far the ground here lies below what is round it
#ifdef CUT
// The pots and streams near this square, which are cut out of it. See Course.cut_at.
uniform vec4 pots[12]; // x, z, size, how many times longer than wide
uniform vec2 turns[12];
uniform int many_pots = 0;
uniform vec4 brook[128]; // from x, z to x, z
uniform vec2 breadth[128];
uniform int many_brook = 0;
float pot(vec2 q) {
	float d = 60.0;
	for (int i = 0; i < many_pots; i++) {
		vec2 o = q - pots[i].xy;
		o = vec2(dot(o, turns[i]) / pots[i].w, dot(o, vec2(-turns[i].y, turns[i].x)));
		float a = atan(o.y, o.x);
		d = min(d, length(o) - pots[i].z * (1.0 + 0.1 * sin(2.0 * a + 0.6) + 0.05 * sin(3.0 * a)));
	}
	return d;
}
float stream(vec2 q) {
	float d = 60.0;
	for (int i = 0; i < many_brook; i++) {
		vec2 ab = brook[i].zw - brook[i].xy, o = q - brook[i].xy;
		float t = clamp(dot(o, ab) / dot(ab, ab), 0.0, 1.0);
		d = min(d, length(o - ab * t) - mix(breadth[i].x, breadth[i].y, t));
	}
	return d;
}
#endif
#if defined(FLOOR) || defined(BANK)
varying float gully; // how much of a side of a stream is bare rock
varying float inside; // the sand at the bottom of a pot, with a shape of its own: how far it is from the wall
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inside = COLOR.r * 4.0;
	gully = COLOR.g;
	hollow = 0.0;
}
#else
void vertex() { // a flat square of the course, lifted to its height
	vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	ivec2 i = ivec2(round((w - CORNER) / CELL)), e = ivec2(CELLS);
	float l = texelFetch(heights, max(i - ivec2(1, 0), ivec2(0)), 0).r, r = texelFetch(heights, min(i + ivec2(1, 0), e), 0).r;
	float u = texelFetch(heights, max(i - ivec2(0, 1), ivec2(0)), 0).r, d = texelFetch(heights, min(i + ivec2(0, 1), e), 0).r;
	VERTEX.y = texelFetch(heights, i, 0).r;
	NORMAL = normalize(vec3(l - r, 2.0 * CELL, u - d));
	wp = vec3(w.x, VERTEX.y, w.y);
	hollow = (texelFetch(heights, max(i - ivec2(2, 0), ivec2(0)), 0).r + texelFetch(heights, min(i + ivec2(2, 0), e), 0).r
		+ texelFetch(heights, max(i - ivec2(0, 2), ivec2(0)), 0).r + texelFetch(heights, min(i + ivec2(0, 2), e), 0).r) * 0.25 - VERTEX.y;
}
#endif
vec4 smooth_field(vec2 q) { // rounds the corners between the stored points
	vec2 u = (q - CORNER) / CELL, i = floor(u), f = u - i, size = CELLS + 1.0;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0, w2 = 1.0 - w0 - w1 - w3, g0 = w0 + w1, g1 = w2 + w3;
	vec2 a = (i - 0.5 + w1 / g0) / size, b = (i + 1.5 + w3 / g1) / size;
	return g0.y * (g0.x * texture(field, a) + g1.x * texture(field, vec2(b.x, a.y))) + g1.y * (g0.x * texture(field, vec2(a.x, b.y)) + g1.x * texture(field, b));
}
// One scattering of fallen leaves, a leaf at most to each square: its colour, and 1 where it lies.
vec4 fallen(vec2 q, float cell, float much) {
	vec2 u = q / cell, i = floor(u);
	float a = hs(i + 3.7), b = hs(i + 17.3), t = hs(i + 41.9) * 6.283;
	if (a > much) return vec4(0.0);
	vec2 f = fract(u) - 0.5 - (vec2(b, fract(b * 13.7)) - 0.5) * 0.36;
	f = vec2(f.x * cos(t) + f.y * sin(t), f.y * cos(t) - f.x * sin(t)) / 0.46;
	float broad = (0.42 + 0.22 * fract(a * 31.0)) * (1.0 - f.x * f.x) * (0.86 + 0.14 * sin(f.x * 17.0));
	if (abs(f.x) > 1.0 || abs(f.y) > broad) return vec4(0.0);
	float k = fract(b * 7.9);
	vec3 c = k < 0.30 ? vec3(0.46, 0.20, 0.045) : k < 0.55 ? vec3(0.56, 0.32, 0.055) : k < 0.72 ? vec3(0.34, 0.085, 0.035) : vec3(0.25, 0.14, 0.065);
	if (alp > 0.0) c = k < 0.45 ? vec3(0.56, 0.42, 0.07) : k < 0.75 ? vec3(0.48, 0.32, 0.055) : vec3(0.30, 0.19, 0.075); // aspen
	return vec4(c * (0.72 + 0.5 * fract(a * 57.0)) * (1.0 - 0.35 * smoothstep(0.07, 0.0, abs(f.y))) * (0.8 + 0.35 * step(0.0, f.y)), 1.0);
}
float edge(float d) { float w = max(fwidth(d), 0.05); return 1.0 - smoothstep(-w, w, d); }

float level(vec2 q) {
	vec2 u = (q - CORNER) / CELL, i = floor(u), f = u - i;
	ivec2 k = ivec2(i);
	return mix(mix(texelFetch(heights, k, 0).r, texelFetch(heights, k + ivec2(1, 0), 0).r, f.x), mix(texelFetch(heights, k + ivec2(0, 1), 0).r, texelFetch(heights, k + ivec2(1, 1), 0).r, f.x), f.y);
}
// A faint square net over a green. Streaks run along it the way a ball would roll, faster where that is steeper, and they alone carry the colour:
// green where the ground is gentle, amber where it slopes and red where it is steep. Returns the colour, and how much of it.
vec4 net(vec2 q) {
	const float GAP = 0.9;
	vec2 d = lines.zw, n = vec2(-d.y, d.x), p = vec2(dot(q - lines.xy, d), dot(q - lines.xy, n)) / GAP;
	vec2 wide = fwidth(p);
	vec4 best = vec4(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 u = k == 0 ? p : p.yx; // along the line, and across it
		float w = k == 0 ? wide.y : wide.x, off = abs(u.y - round(u.y)), half_ = max(0.005, w * 0.5);
		float on = 1.0 - smoothstep(half_, half_ * 1.5 + w * 0.5, off), glow = 1.0 - smoothstep(half_ * 1.3, half_ * 2.0 + w * 0.6, off);
		if (glow <= 0.0) continue;
		vec2 m = vec2(floor(u.x) + 0.5, round(u.y)) * GAP, along = k == 0 ? d : n, side = k == 0 ? n : d;
		vec2 at = lines.xy + along * m.x + side * m.y;
		vec2 fall = vec2(level(at - along * 0.6) - level(at + along * 0.6), level(at - side * 0.6) - level(at + side * 0.6)) / 1.2; // downhill, along and across
		float steep = length(fall), run = abs(fall.x);
		vec3 c = steep < 0.05 ? mix(vec3(0.0, 0.50, 0.06), vec3(0.95, 0.38, 0.0), smoothstep(0.022, 0.05, steep)) : mix(vec3(0.95, 0.38, 0.0), vec3(0.80, 0.0, 0.0), smoothstep(0.05, 0.08, steep));
		float x = (fall.x < 0.0 ? -u.x : u.x) + round(u.y); // one to every two stretches, taking turns with the lines beside it
		float pace = 0.20 * clamp(ceil(run / 0.02), 1.0, 4.0); // stretches a second, in steps, so that a streak goes on from one to the next
		float behind = fract((TIME * pace - x) * 0.5) * 2.0;
		float streak = (1.0 - smoothstep(0.0, 0.42, behind)) * smoothstep(0.0, 0.05, 2.0 - behind) * smoothstep(0.003, 0.010, run);
		float a = max(on * 0.13, glow * streak * 0.9);
		if (a > best.a) best = vec4(mix(vec3(0.85, 0.88, 0.80), c * 1.3, smoothstep(0.0, 0.25, streak)), a);
	}
	best.a *= 1.0 - smoothstep(0.12, 0.35, max(wide.x, wide.y)) * 0.75; // far off they would run together
	return best;
}

void fragment() {
	const float px = 2.0 / 1024.0;
	vec2 q = wp.xz;
	float ds = length(CAMERA_POSITION_WORLD - wp);
#ifdef CUT
	float to_pot = pot(q);
	if (min(to_pot, stream(q)) < 0.0) discard;
#endif
	vec4 fd = smooth_field(q);
#ifdef CUT
	fd.b = fd.b < -1.6 && to_pot > 3.0 ? fd.b : to_pot + 0.04; // well inside sand that is no pot: a beach
#endif
#ifdef FLOOR
	fd = vec4(20.0, 20.0, -0.4 - inside, 20.0);
#endif
#ifdef BANK
	fd = vec4(max(fd.r, 5.0), 20.0, 20.0, 20.0);
#endif
	float F = fd.r, G = fd.g, B = fd.b;
	float wob = (ns(q * 2.6) - 0.5) * 0.5 + (ns(q * 11.0) - 0.5) * 0.16;
	F = min(F + wob * 0.4, max(G - 1.8, F)); 
#if !defined(CUT) && !defined(FLOOR)
	B += wob * 0.5;
#endif
	// where two kinds of ground meet, the taller tufts of the rough and the bigger stones reach over the line
	vec2 ul = q / 1.5;
	vec3 tb = texture(long_t, ul).rgb * m_long;
	float tuft = clamp(dot(tb, vec3(0.33)), 0.0, 2.0) - 1.0, near = exp(-ds * 0.05);
	vec4 st = texture(stones, q / 1.2);
	float P = fd.a + wob * 0.9 + (ns(q * 0.8) - 0.5) * 0.5;
	float shorty = first_cut(F + tuft * 1.3 * near), isG = 1.0 - smoothstep(-0.10, max(fwidth(G), 0.14), G), sand = edge(B + tuft * 0.07 * near);
	float way = (1.0 - smoothstep(-0.45, 0.30, P + (0.35 - st.a) * 0.5 * near + tuft * 0.18 * near)) * (1.0 - max(shorty, sand));
	vec3 deep = mix(vec3(0.235, 0.225, 0.105), vec3(0.17, 0.20, 0.10), ns(q * 0.05));
	vec3 c = mix(vec3(0.135, 0.200, 0.098), deep, smoothstep(first - 4.0, first + 4.0, min(F, G)));
	c = mix(c, mix(vec3(0.205, 0.290, 0.135), vec3(0.225, 0.312, 0.150), stripe(q.y / 11.0)), shorty);
	c = mix(c, mix(vec3(0.275, 0.385, 0.195), vec3(0.292, 0.402, 0.208), stripe((q.x * 0.7 + q.y * 0.7) / 2.6)), isG);
	c = mix(c, sand_c, sand);
	float bare = 0.0;
	vec3 lie = vec3(0.0, 1.0, 0.0);
	if (rocky > 0.0) {
		lie = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef BANK
		vec3 side = lie; // near its top a bank is as bare as the land it is cut into, or the line between them would show
		if (jungle == 0.0) lie = normalize(vec3(level(q - vec2(CELL, 0.0)) - level(q + vec2(CELL, 0.0)), 2.0 * CELL, level(q - vec2(0.0, CELL)) - level(q + vec2(0.0, CELL))));
#endif
		bare = rocky * smoothstep(0.80, 0.70, lie.y + (ns(q * 0.9) - 0.5) * 0.12) * (1.0 - sand) * smoothstep(1.0, 3.0, G);
		bare *= 1.0 - 0.8 * alp * smoothstep(25.0, 45.0, F) * smoothstep(12.0, 24.0, wp.y - WATER); // the wooded mountainsides
		bare = max(bare, rocky * (1.0 - smoothstep(1.3, 2.4, wp.y - WATER + (ns(q * 0.6) - 0.5) * 1.4)) * (1.0 - sand) * smoothstep(3.0, 9.0, min(F, G))) * (1.0 - arid);
#ifdef BANK
		bare *= jungle > 0.0 ? 0.0 : 1.0 - smoothstep(0.10, 0.75, level(q) - wp.y + (ns(q * 1.7) - 0.5) * 0.3); // lower down, grass grows to the stream
		lie = side;
#endif
	}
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
	if (lush > 0.0) c = mix(c, greener(c, lng), turfy * (1.0 - bare));
#ifdef BANK
	if (jungle > 0.0) bump *= 0.0;
	if (jungle > 0.0) c = mix(rock(wp, lie, stones) * 0.9, vec3(0.050, 0.085, 0.022) * (0.6 + 0.8 * ns(q * 5.0 + wp.y * 4.0)), mix(0.55, 0.05, gully * smoothstep(0.85, 0.5, lie.y)) + 0.45 * smoothstep(0.40, 0.62, ns(q * 0.9 + wp.y) * 0.6 + ns(q * 3.7 - wp.y * 2.0) * 0.4)); // wet rock and moss
#endif
	if (jungle > 0.0) c *= 1.0 - 0.38 * turfy * smoothstep(3.0, 14.0, F); // it soon grows darker beside the fairway
	if (jungle > 0.0) c = mix(c, mix(vec3(0.030, 0.026, 0.015), vec3(0.036, 0.062, 0.018), smoothstep(0.35, 0.65, ns(q * 0.23) * 0.6 + ns(q * 1.3) * 0.4)) * (0.6 + 0.8 * ns(q * 3.1)), jungle * turfy * smoothstep(20.0, 42.0, F + (ns(q * 0.08) - 0.5) * 22.0)); // leaf mould and moss
	if (alp > 0.0) c = mix(c, c * vec3(0.42, 0.36, 0.34) + vec3(0.012, 0.008, 0.004), alp * turfy * smoothstep(24.0, 50.0, F + (ns(q * 0.08) - 0.5) * 22.0)); // needles under the trees
	if (jungle > 0.0 && lie.y < 0.90 && F > 30.0) c = mix(c, pali(wp), smoothstep(0.90, 0.62, lie.y) * smoothstep(30.0, 55.0, F)); // as shaders/far.gdshader goes on
	if (bare > 0.0) { c = mix(c, jungle > 0.0 ? pali(wp) : rock(wp, lie, stones), bare); turfy *= 1.0 - bare; bump *= 1.0 - bare; }
	if (arid > 0.0) {
		float wild_ = arid * smoothstep(first - 0.5, first + 0.5, F + (ns(q * 1.3) - 0.5) * 1.6 + tuft * 0.6 * near) * smoothstep(3.0, 4.0, G) * turfy;
		c = mix(c, dirt(q, stones), wild_);
		turfy *= 1.0 - wild_;
		bump = mix(bump, exp(-ds * 0.10) * 0.7 * (vec2(texture(stones, q / 1.2 + vec2(px, 0.0)).a, texture(stones, q / 1.2 + vec2(0.0, px)).a) - st.a), wild_);
	}
	if (dry > 0.0) c = mix(c, paler(c, lng * smoothstep(first - 6.0, first + 5.0, min(F, G)) * 0.85 + lng * 0.15, q), turfy);
	if (polar > 0.0) c = mix(c, berried(c, q, lng * smoothstep(first - 6.0, first + 5.0, min(F, G))), turfy);
	if (veld > 0.0) {
		float red_ = bald(q, min(F, G + 4.0) + (ns(q * 1.1) - 0.5) * 3.0) * turfy * smoothstep(1.0, 3.0, B);
		c = mix(c, dirt(q, stones), red_ * 0.9);
		bump *= 1.0 - 0.6 * red_;
	}
	if (heath > 0.0) {
		float grown = heather(q, min(F, G) + (ns(q * 1.1) - 0.5) * 2.0) * lng * turfy * smoothstep(1.0, 3.0, B);
		c = mix(c, purple(q, exp(-ds * 0.05)), grown * 0.94);
		bump *= 1.0 + 0.6 * grown;
	}
	if (bells > 0.0) { // the floor of a wood, and further off the blue of the bells that stand there (tools/bake.gd)
		float shade = smoothstep(0.25, 0.85, under(q) + (ns(q * 0.5) - 0.5) * 0.4) * lng * turfy;
		if (shade > 0.0) {
			c = mix(c, vec3(0.075, 0.085, 0.034) * (0.6 + 0.8 * ns(q * 2.1)), shade * 0.35);
			float blue = smoothstep(0.46, 0.53, ns(q * 0.045 + 31.0) * 0.7 + ns(q * 0.21) * 0.3) * shade;
			c = mix(c, vec3(0.105, 0.115, 0.360) * (0.7 + 0.6 * ns(q * 1.3)), blue * mix(0.62, 0.05, exp(-ds * 0.018)));
		}
	}
	if (petals > 0.0) { // cherry blossom, each petal to be seen near by
		float lots = petals * clamp(under(q) * 1.25 * (0.55 + 0.9 * ns(q * 0.8)), 0.0, 1.0) * mix(1.0, 0.35, shorty) * mix(1.0, 0.15, isG);
		if (lots > 0.0) {
			vec2 p = q * 22.0, i = floor(p), o = fract(p) - 0.5 - (vec2(hs(i), hs(i + 7.0)) - 0.5) * 0.6;
			float t = hs(i + 3.0) * 6.28, seen = exp(-ds * 0.16);
			o = vec2(o.x * cos(t) + o.y * sin(t), (o.y * cos(t) - o.x * sin(t)) * 1.7);
			float one = step(hs(i + 5.0), lots * 0.85) * smoothstep(0.30, 0.22, length(o));
			c = mix(c, mix(vec3(0.78, 0.42, 0.52), vec3(0.88, 0.62, 0.69), hs(i + 9.0)), mix(lots * 0.66, one * 0.9, seen));
		}
	}
	if (straw > 0.0) { // needles, lying every way
		float lots = straw * smoothstep(0.12, 0.60, under(q) + (ns(q * 0.6) - 0.5) * 0.35 + (ns(q * 3.0) - 0.5) * 0.2) * lng * turfy;
		if (lots > 0.0) {
			vec2 r1 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q, r2 = mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28)) * q;
			float n = max(max(ns(q * vec2(9.0, 130.0)), ns(r1 * vec2(130.0, 9.0))), ns(r2 * vec2(9.0, 130.0)));
			n = mix(0.72, n, exp(-ds * 0.10));
			c = mix(c, mix(vec3(0.070, 0.036, 0.020), vec3(0.270, 0.150, 0.080), n) * (0.78 + 0.44 * ns(q * 0.9)), lots * 0.93);
			bump *= 1.0 - 0.6 * lots;
		}
	}
	if (autumn > 0.0) {
		c *= mix(vec3(1.0), vec3(1.16, 0.97, 0.66), autumn * turfy * mix(0.75, 0.25, max(shorty, isG)));
		float lots = clamp(0.03 + 0.95 * under(q) * (0.6 + 0.8 * ns(q * 0.7)), 0.0, 0.92) * mix(1.0, 0.30, shorty) * mix(1.0, 0.25, isG);
		float fine_ = 1.0 - smoothstep(0.018, 0.07, fwidth(q.x) + fwidth(q.y));
		vec3 mean = mix(vec3(0.36, 0.175, 0.055), vec3(0.38, 0.28, 0.065), alp) * (0.75 + 0.5 * ns(q * 0.9));
		vec3 plain_ = mix(c, mean, lots * 0.72);
		if (fine_ > 0.0) {
			vec3 near_ = mix(c, mean * 0.62, lots * lots * 0.6);
			vec2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q;
			for (int i = 0; i < 3; i++) {
				float cell = 0.115 + 0.022 * float(i);
				vec2 at = (i == 1 ? r : q) + float(i) * 5.31;
				float dim = fallen(at + sun_dir.xz * 0.014, cell, lots).a;
				near_ *= 1.0 - 0.35 * dim;
				vec4 l = fallen(at, cell, lots);
				near_ = mix(near_, l.rgb, l.a);
				bump *= 1.0 - 0.7 * l.a;
			}
			plain_ = mix(plain_, near_, fine_);
		}
		c = plain_;
	}
	if (frost > 0.0) {
		float wh = frost * rime(q) * mix(0.70, 0.50, max(shorty, isG)) * mix(1.0, 0.35, max(sand, way));
		c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(1.10, 1.04, 0.80), frost * turfy * 0.45); // winter grass has little green in it
		c = mix(c, vec3(0.46, 0.52, 0.57) * (0.45 + 0.55 * clamp(dot(det, vec3(0.33)), 0.3, 1.6)), wh);
		vec2 g = floor(q * 260.0);
		c += vec3(0.9, 0.95, 1.0) * step(0.9965, hs(g)) * step(0.4, fract(hs(g + 7.0) + dot(CAMERA_POSITION_WORLD.xz, vec2(1.7, 2.3)))) * wh * exp(-ds * 0.22) * 1.6; // glints
	}
	float dsnd;
	float dv = divot(q, (ns(q * 46.0) - 0.5) * 0.42 + (ns(q * 140.0) - 0.5) * 0.25, dsnd);
	if (dv > 0.0) {
		vec3 soil = mix(vec3(0.115, 0.072, 0.040), vec3(0.21, 0.14, 0.082), ns(q * 95.0)) * (0.72 + 0.5 * hs(floor(q * 330.0)));
		c = mix(c, mix(soil, c * 0.62, dsnd), dv);
		float dz, w1 = divot(q + sun_dir.xz * 0.016, (ns(q * 46.0) - 0.5) * 0.42, dz);
		c *= 1.0 - 0.55 * dv * (1.0 - w1);
		bump *= 1.0 - dv * 0.4;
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
	float shape = (1.0 - smoothstep(0.0, 9.0, G)) * (1.0 - max(sand, way)); // greens are close-cut, so light shows every rise and fall of them: more than it would really, to read a putt by. Less where the sun is low, which shows them by itself
	if (shape > 0.0) {
		vec3 up = (INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz;
		NORMAL = (VIEW_MATRIX * vec4(normalize(vec3(up.xz * (1.0 + clamp((sun_dir.y - 0.19) * 18.0, 0.8, 4.0) * shape), up.y).xzy), 0.0)).xyz;
		float low = clamp(hollow * 9.0, -0.45, 0.55) * shape;
		ALBEDO *= mix(1.0, 0.82 - 0.14 * smoothstep(0.35, 0.6, sun_dir.y), shape) * mix(vec3(1.0), low > 0.0 ? vec3(0.52, 0.66, 0.60) : vec3(1.34, 1.30, 1.12), abs(low) * 1.6); // damp and dark in the hollows, dry and pale on the crowns
	}
	if (contour > 0.01 && isG > 0.0) {
		vec4 l = net(q);
		l.a *= contour * isG * (1.0 - smoothstep(26.0, 34.0, distance(q, lines.xy)));
		ALBEDO = mix(ALBEDO, l.rgb * 0.6, l.a);
		EMISSION = l.rgb * l.a * 0.35; // as easy to see in the shade
	}
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(bump.x, 0.0, bump.y, 0.0)).xyz);
}
