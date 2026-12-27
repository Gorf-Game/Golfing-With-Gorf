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
uniform float first = 13.0; // how far the shorter rough reaches
uniform sampler2D woods : filter_linear, repeat_disable; // how much of the ground is under trees
uniform vec2 drift = vec2(3.0, 1.5); // how the clouds move, metres a second

float hs(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
float ns(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y);
}
// Mowing stripes: light and dark by turns, with a soft join.
float stripe(float x) { x = fract(x); return smoothstep(0.46, 0.54, x) * (1.0 - smoothstep(0.96, 1.0, x)) + 0.5 * (1.0 - smoothstep(0.0, 0.04, x)); }
float under(vec2 q) { return autumn + straw > 0.0 ? textureLod(woods, (q - CORNER) / (CELL * CELLS), 0.0).r : 0.0; }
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
// The shade of passing clouds.
float cloud(vec2 q) {
	vec2 p = (q - drift * TIME) / 190.0;
	float n = ns(p) * 0.62 + ns(p * 2.3 + 5.0) * 0.28 + ns(p * 5.1) * 0.10;
	return mix(1.0, 0.60, smoothstep(0.50, 0.70, n));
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
