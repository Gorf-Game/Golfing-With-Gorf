shader_type spatial;
// An eyeball looking along -z: the white, the iris with its dark edge, and the shade the lids throw on it.
uniform vec3 iris : source_color = vec3(0.3, 0.5, 0.7);
varying vec3 at;
float hs(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = normalize(VERTEX); }
void fragment() {
	float r = length(at.xy), a = atan(at.y, at.x);
	vec3 white = mix(vec3(0.72, 0.69, 0.66), vec3(0.60, 0.40, 0.36), smoothstep(0.45, 0.95, r + 0.15 * ns(vec2(a * 5.0, r * 6.0))));
	float ray = ns(vec2(a * 22.0, r * 9.0)) * 0.6 + ns(vec2(a * 9.0, r * 22.0)) * 0.4;
	vec3 ring = iris * mix(0.45, 1.55, ray) * mix(1.30, 0.75, smoothstep(0.18, 0.40, r));
	ring *= mix(1.0, 0.25, smoothstep(0.36, 0.45, r)); // the dark edge
	vec3 c = mix(ring, white, smoothstep(0.42, 0.475, r));
	c = mix(vec3(0.006), c, smoothstep(0.150, 0.180, r));
	c *= mix(0.22, 1.0, smoothstep(0.42, 0.05, at.y)) * mix(0.55, 1.0, smoothstep(-0.42, -0.12, at.y)) * mix(1.0, 0.55, smoothstep(0.55, 0.9, abs(at.x)));
	ALBEDO = c;
	ROUGHNESS = 0.06;
	SPECULAR = 0.5;
}
