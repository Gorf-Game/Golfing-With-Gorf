// The same shapes as scripts/course.gd: change both.
uniform vec4 dvt[12]; // divots: x, z, direction, length (negative: a scoop out of sand)
const vec2 PIN = vec2(48.0, -333.0);
const vec2 GREEN = vec2(45.0, -330.0);

float hs(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
float ns(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y);
}
float fair_x(float z) { return 45.0 * smoothstep(110.0, 320.0, -z); }
float blob(vec2 p, vec2 c, float r) {
	vec2 q = p - c;
	float a = atan(q.y, q.x);
	return length(q) - r * (1.0 + 0.1 * sin(2.0 * a + 0.6) + 0.05 * sin(3.0 * a));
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
