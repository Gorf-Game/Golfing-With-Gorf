shader_type spatial;
uniform vec3 iris : source_color = vec3(0.3, 0.5, 0.7);
varying vec3 at;
void vertex() { at = normalize(VERTEX); }
void fragment() {
	float r = length(at.xy + vec2(0.0, 0.03)), a = atan(at.y, at.x);
	vec3 c = mix(vec3(0.86, 0.84, 0.80), vec3(0.74, 0.62, 0.57), smoothstep(0.55, 0.95, r));
	vec3 ring = iris * (0.75 + 0.5 * abs(sin(a * 17.0 + 3.0 * sin(a * 5.0)))) * mix(1.5, 0.6, smoothstep(0.18, 0.44, r));
	c = mix(ring, c, smoothstep(0.41, 0.46, r));
	c = mix(vec3(0.01), c, smoothstep(0.16, 0.20, r));
	c *= mix(0.55, 1.0, smoothstep(0.52, 0.10, at.y)); // the shade of the upper lid
	ALBEDO = c;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
