shader_type sky;
uniform vec3 sun_dir;
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	vec3 v = EYEDIR;
	float y = max(v.y, 0.0), s = max(dot(v, sun_dir), 0.0);
	vec3 c = mix(mix(vec3(0.74, 0.70, 0.60), vec3(0.34, 0.53, 0.74), smoothstep(0.0, 0.26, y)), vec3(0.11, 0.26, 0.52), smoothstep(0.18, 0.95, y));
	c += vec3(0.5, 0.32, 0.13) * pow(s, 6.0) * 0.75 + vec3(1.0, 0.85, 0.6) * pow(s, 90.0) * 0.35;
	if (!AT_CUBEMAP_PASS) c += vec3(3.0, 2.5, 1.7) * smoothstep(0.9994, 0.9997, s);
	vec2 p = v.xz / (y + 0.12);
	p = vec2(p.x * 0.8 + p.y * 0.35, p.y * 2.1 - p.x * 0.5) + TIME * 0.002;
	float f = n2(p) * 0.5 + n2(p * 2.1 + 3.0) * 0.27 + n2(p * 4.3) * 0.15 + n2(p * 9.1) * 0.08;
	f = smoothstep(0.46, 0.86, f) * smoothstep(0.02, 0.2, v.y);
	c = mix(c, vec3(0.93, 0.87, 0.78) + vec3(0.12, 0.06, 0.0) * pow(s, 5.0), f * 0.85);
	if (v.y < 0.0) c = mix(c, vec3(0.11, 0.14, 0.055), smoothstep(0.0, -0.08, v.y));
	COLOR = c;
}
