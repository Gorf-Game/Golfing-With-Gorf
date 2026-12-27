uniform vec4 rings[16]; // x, z, age, size
// The slope of the rings spreading from whatever fell in, and the foam in the middle of the big ones.
vec3 spread(vec2 q, float px) {
	vec3 o = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		vec4 g = rings[i];
		if (g.w == 0.0) continue;
		vec2 d = q - g.xy;
		float r = length(d) + 0.0001, c = 0.55 + 0.75 * g.w, front = c * g.z;
		if (r > front + 1.0) continue;
		float k = 6.2832 / (0.16 + 0.50 * g.w);
		float wide = 0.10 + front * 0.32, e = (r - front * 0.72) / wide;
		float a = 0.42 * min(1.0, 0.35 + g.w) * exp(-e * e) * exp(-g.z * 0.42 / (0.4 + g.w)) * clamp(1.6 - px * k * 0.5, 0.0, 1.0);
		o.xy += d / r * cos((r - front) * k) * a;
		if (g.w > 0.4) o.z += (1.0 - smoothstep(0.2, 1.0, r / (g.w * (0.35 + g.z * 0.55)))) * exp(-g.z * 1.1) * smoothstep(0.25, 0.75, ns(q * 9.0 + g.z) * 0.6 + ns(q * 23.0) * 0.4 + 0.35 * exp(-g.z * 2.0));
	}
	return o;
}
