shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Buildings made in Blender (tools/blender), coloured in their corners. Dark blue corners are window glass.
uniform float brick = 1.0; // 0 for what no one has built
uniform float boards = 0.0; // 1 for walls of upright boards, and for light in the windows where a corner has an alpha of 1
varying vec3 at;
varying vec3 up;
float hs(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void vertex() { at = VERTEX; up = NORMAL; }
void fragment() {
	vec3 c = COLOR.rgb;
	float pane = step(c.r * 1.25, c.g) * step(c.r, 0.045);
	vec2 u = vec2(abs(up.x) > abs(up.z) ? at.z : at.x, at.y);
	float near = exp(-length(VERTEX) * 0.012);
	vec2 b = vec2(u.x / 0.46 + 0.5 * step(0.5, fract(u.y / 0.30)), u.y / 0.15);
	c *= 1.0 + (1.0 - pane) * brick * ((hs(floor(b)) - 0.5) * 0.35 * near + (hs(floor(u * 0.6)) - 0.5) * 0.10);
	if (brick < 0.5) c *= 0.80 + 0.22 * sin(at.y * 5.0 + 2.5 * sin(at.x * 3.1 + at.z * 2.3)) * sin(at.x * 6.0 + at.z * 7.0 + at.y * 1.3) + 0.30 * hs(floor(vec2(atan(at.x, at.z) * 14.0, at.y * 3.0)));
	if (boards > 0.0 && abs(up.y) < 0.3) {
		float x = u.x / 0.17, seam = abs(fract(x) - 0.5);
		c *= 1.0 + (1.0 - pane) * ((hs(vec2(floor(x), 1.0)) - 0.5) * 0.28 - 0.5 * smoothstep(0.42, 0.47, seam)) * exp(-length(VERTEX) * 0.03);
	}
	if (boards > 0.0 && COLOR.a > 0.5) { EMISSION = COLOR.rgb * 1.15 * (0.75 + 0.5 * hs(floor(at.xz * 0.7))); c = vec3(0.02); }
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.12, pane);
	SPECULAR = mix(0.2, 0.7, pane);
}
