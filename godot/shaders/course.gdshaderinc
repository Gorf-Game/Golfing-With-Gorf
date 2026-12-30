// The ground as scripts/course.gd stores it: heights, and distance to short grass, green, sand and path.
uniform vec4 dvt[12]; // divots: x, z, direction, length (negative: a scoop out of sand)
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 CORNER = vec2(-575.0, -576.0); // the land of this course, see Course.use
uniform vec2 CELLS = vec2(768.0, 704.0);
const float CELL = 1.5;
const float WATER = -1.3;
uniform float autumn = 0.0; // 1 where the leaves have fallen
uniform float frost = 0.0; // 1 on a freezing morning
uniform float straw = 0.0; // 1 where the ground under the pines is deep in needles
uniform float lush = 0.0; // 1 for watered, deep green grass
uniform float dry = 0.0; // 1 on links by the sea: long grass gone to straw, and pale, thirsty turf
uniform float rocky = 0.0; // 1 where steep ground is bare rock
uniform float alp = 0.0; // 1 for a mountain valley: dark forest floor beyond the holes, and where the trees stop on the way up, bare rock and snow
uniform float chalk = 0.0; // 1 for white cliffs
uniform float polar = 0.0; // 1 for the far north: bare fells with snow in their gullies, and moss and berries turned red
uniform float jungle = 0.0; // 1 for rainforest: leaf mould under the trees, and green cliffs
uniform float arid = 0.0; // 1 where the ground beyond the watered grass is desert
uniform float veld = 0.0; // 1 where red earth shows through dry, golden grass
uniform float bells = 0.0; // 1 where bluebells grow under the trees
uniform float petals = 0.0; // 1 where cherry blossom has come down under the trees
uniform float heath = 0.0; // 1 where the long grass gives way to heather
uniform vec3 stone_c = vec3(1.0); // what the rocks are tinted with
uniform float first = 13.0; // how far the shorter rough reaches
uniform sampler2D woods : filter_linear, repeat_disable; // how much of the ground is under trees
uniform vec2 drift = vec2(3.0, 1.5); // which way the wind blows, and how hard
global uniform vec2 clouded; // how far the shade of the clouds has come, see World.follow

float hs(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
// Chance for a corner of the squares of ns, in whole numbers. The sine of hs will not do there: neighbouring squares ask for the same corner in two ways,
// graphics cards round those differently, and the squares then meet in a hard, straight line.
float corner(uint n) {
	n = (n ^ (n >> 15u)) * 0x2C1B3C6Du;
	n = (n ^ (n >> 13u)) * 0x297A2D39u;
	return float(n >> 8u) / 16777216.0;
}
float ns(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	uvec2 a = uvec2(ivec2(i)) * uvec2(0x9E3779B1u, 0x85EBCA77u), b = a + uvec2(0x9E3779B1u, 0x85EBCA77u);
	return mix(mix(corner(a.x ^ a.y), corner(b.x ^ a.y), f.x), mix(corner(a.x ^ b.y), corner(b.x ^ b.y), f.x), f.y);
}
// Mowing stripes: light and dark by turns, with a soft join.
float stripe(float x) { x = fract(x); return smoothstep(0.46, 0.54, x) * (1.0 - smoothstep(0.96, 1.0, x)) + 0.5 * (1.0 - smoothstep(0.0, 0.04, x)); }
// Bare rock in rough layers. n: which way it faces. stones: a texture of gravel, which gives it its grain.
vec3 rock(vec3 w, vec3 n, sampler2D grain) {
	vec2 u = abs(n.x) > abs(n.z) ? w.zy : w.xy;
	if (n.y > 0.75) u = w.xz;
	float layer = w.y * 1.1 + 2.4 * ns(w.xz * 0.11) + 0.8 * ns(u * 0.6), band = ns(vec2(layer * 1.6, 3.0));
	vec3 g = texture(grain, u / 2.9).rgb, h = texture(grain, u.yx / 11.0).rgb;
	vec3 c = mix(vec3(0.120, 0.096, 0.070), vec3(0.250, 0.205, 0.150), band * 0.6 + 0.4 * ns(u * vec2(0.5, 1.3)));
	c *= 0.30 + 0.80 * dot(g, vec3(1.0)) + 0.60 * dot(h, vec3(1.0));
	c *= stone_c * (0.62 + 0.38 * smoothstep(0.03, 0.22, abs(fract(layer * 0.8) - 0.5))); // cracks between the layers
	if (chalk > 0.0) c = mix(c, vec3(0.70, 0.67, 0.59) * (0.72 + 0.20 * band + 0.55 * dot(g, vec3(0.33))) * mix(1.0, 0.80, smoothstep(0.55, 0.75, ns(vec2(u.x / 9.0, w.y / 60.0)))), 0.86 * chalk); // hardly layered, streaked by the rain
	return c;
}
// A cliff overgrown with green, cut into flutes by the rain.
vec3 pali(vec3 w) {
	vec2 q = w.xz;
	float u = dot(q, vec2(0.80, -0.60)) + 26.0 * ns(vec2(w.y / 120.0, 2.0)), flute = abs(fract(u / 74.0 + 0.3 * ns(q / 300.0)) - 0.5) * 2.0, fine = abs(fract(u / 23.0 + 0.5 * ns(vec2(w.y / 60.0, u / 90.0))) - 0.5) * 2.0;
	vec3 c = mix(vec3(0.060, 0.098, 0.034), vec3(0.030, 0.056, 0.022), ns(vec2(u / 14.0, w.y / 40.0))) * (0.30 + 0.62 * smoothstep(0.0, 0.8, flute) + 0.38 * smoothstep(0.0, 0.7, fine)) * (0.72 + 0.56 * ns(vec2(u, w.y) * 0.7));
	return mix(c, vec3(0.070, 0.056, 0.044), 0.55 * smoothstep(0.70, 0.86, ns(vec2(u / 33.0, w.y / 21.0)))); // bare rock here and there
}
// Berries and dwarf birch, red in autumn, in the long grass of the north. c: the grass.
vec3 berried(vec3 c, vec2 q, float long_) {
	float a = ns(q * 0.047 + 9.0) * 0.6 + ns(q * 0.21 + 3.0) * 0.4, l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(1.42, 1.10, 0.50) * l, mix(0.42, 0.75, long_)); // yellower throughout: the light is blue enough
	return mix(c, mix(vec3(1.9, 0.72, 0.36), vec3(1.7, 0.95, 0.38), ns(q * 0.6)) * l, smoothstep(0.50, 0.62, a) * 0.85 * long_);
}
// The desert floor: baked earth and grit, paler where water has run.
vec3 dirt(vec2 q, sampler2D grain) {
	float l = dot(texture(grain, q / 2.3).rgb, vec3(0.33)), far_ = dot(texture(grain, q.yx / 9.7).rgb, vec3(0.33));
	vec3 c = mix(vec3(0.215, 0.122, 0.070), vec3(0.300, 0.190, 0.118), smoothstep(0.25, 0.75, ns(q * 0.045) * 0.7 + ns(q * 0.31) * 0.3));
	return c * (0.42 + 2.6 * l + 1.5 * far_);
}
// Where the grass of the veld is trodden and grazed away.
float bald(vec2 q, float out_) { return veld * smoothstep(0.52, 0.64, ns(q * 0.052 + 13.0) * 0.6 + ns(q * 0.27 + 2.0) * 0.4) * smoothstep(first + 1.0, first + 7.0, out_); }
// How much of the ground here is heather, this far from the fairway. tools/bake.gd plants its clumps by the same rule.
float heather(vec2 q, float out_) { return heath * smoothstep(0.485, 0.565, ns(q * 0.041 + 21.0) * 0.62 + ns(q * 0.19 + 4.0) * 0.38) * smoothstep(first - 4.0, first + 1.0, out_); }
// Its colour: dark twigs and green, under flowers from pink to purple.
vec3 purple(vec2 q, float near) {
	float f = mix(0.50, ns(q * 7.0) * 0.5 + ns(q * 23.0) * 0.5, near), tuft = ns(q * 0.9) * 0.6 + ns(q * 2.3) * 0.4; // it grows in cushions, some past their best
	vec3 bloom = mix(vec3(0.150, 0.058, 0.128), vec3(0.215, 0.098, 0.185), ns(q * 0.09 + 3.0));
	bloom = mix(bloom, vec3(0.115, 0.078, 0.050), 0.75 * smoothstep(0.50, 0.75, ns(q * 0.17 + 8.0)));
	return mix(vec3(0.050, 0.050, 0.022), bloom, smoothstep(0.26, 0.70, f * 0.6 + tuft * 0.4)) * (0.55 + 0.80 * tuft);
}
float under(vec2 q) { return autumn + straw + petals + bells > 0.0 ? textureLod(woods, (q - CORNER) / (CELL * CELLS), 0.0).r : 0.0; }
// Watered grass: greener, and most of all where it would be dry and yellow.
vec3 greener(vec3 c, float long_) { return mix(c, mix(c, vec3(0.54, 1.0, 0.33) * dot(c, vec3(0.3, 0.6, 0.1)) * 0.98, mix(0.45, 0.80, long_)), lush); }
// Links turf: a duller, yellower green where it is short, golden where it is long.
vec3 paler(vec3 c, float long_, vec2 q) {
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	vec3 straw_ = mix(vec3(1.50, 1.12, 0.52), vec3(1.30, 1.16, 0.56), ns(q * 0.031 + 5.0)) * l * 0.98, thirsty = vec3(1.10, 1.06, 0.55) * l;
	return mix(c, mix(mix(c, thirsty, 0.42 + 0.30 * smoothstep(0.35, 0.75, ns(q * 0.043))), straw_, long_ * (0.55 + 0.45 * smoothstep(0.25, 0.6, ns(q * 0.05 + 2.0)))), dry);
}
// How white the grass is with frost, here: thick in the hollows and long grass, thin where it has begun to melt.
float rime(vec2 q) { return smoothstep(0.10, 0.75, ns(q * 0.045 + 3.0) * 0.6 + ns(q * 0.21) * 0.3 + ns(q * 1.1) * 0.22); }
// The first cut: how much of the fairway is left this far outside its edge.
float first_cut(float d) { return 1.0 - smoothstep(-0.20, 0.95, d); }
// The shade of passing clouds, with wide, soft edges.
float cloud(vec2 q) {
	vec2 p = (q - clouded) / 190.0;
	float n = ns(p) * 0.62 + ns(p * 2.3 + 5.0) * 0.28 + ns(p * 5.1) * 0.10;
	return mix(1.0, 0.60, smoothstep(0.44, 0.76, n));
}
float divot(vec2 q, float wob, out float sandy) {
	float o = 0.0;
	sandy = 0.0;
	for (int i = 0; i < 12; i++) {
		vec4 d = dvt[i];
		if (d.w == 0.0) continue;
		vec2 p = q - d.xy;
		float L = abs(d.w);
		if (dot(p, p) > L * L * 2.0) continue;
		vec2 f = vec2(sin(d.z), -cos(d.z));
		float a = dot(p, f) - L * 0.42, b = p.x * f.y - p.y * f.x;
		float e = length(vec2(a / (L * 0.5), b / (L * (0.17 + 0.05 * step(a, 0.0))))) - 1.0 + wob;
		e = 1.0 - smoothstep(-0.22, 0.06, e);
		if (e > o) { o = e; sandy = step(d.w, 0.0); }
	}
	return o;
}

#ifdef STANDIN
uniform float about = 46.0; // as far as this, in metres
uniform vec2 here = vec2(1e6); // round this place real trees stand instead of the simple ones (scripts/far.gd)
bool real(mat4 m, vec2 tree) { return distance((m * vec4(tree.x, 0.0, tree.y, 1.0)).xz, here) < about; }
instance uniform vec2 seen = vec2(0.0, 1e6); // from how near to how far it is drawn, for each tree by itself (Far.only)
bool elsewhere(mat4 m, vec3 cam) { float d = distance(m[3].xyz, cam); return d < seen.x || d >= seen.y; }
#endif
