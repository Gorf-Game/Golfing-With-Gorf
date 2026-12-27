shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// The upright side of a pot bunker, built of strips of turf laid on each other, or of a walled stream, built of stones.
// UV: metres along the wall, and metres down from its top.
#include "course.gdshaderinc"
uniform float stone = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = UV;
	float ds = length(CAMERA_POSITION_WORLD - wp), fine = exp(-ds * 0.05);
	vec3 c;
	float high; // how far this bit stands out
	if (stone < 0.5) {
		u.y += (ns(vec2(u.x * 0.9, 3.0)) - 0.5) * 0.09 + (ns(vec2(u.x * 5.0, 9.0)) - 0.5) * 0.018;
		float row = floor(u.y / 0.085), f = fract(u.y / 0.085), brick = floor(u.x / 0.45 + hs(vec2(row, 1.0)) * 7.0);
		float a = hs(vec2(row, brick)), grain = ns(u * vec2(28.0, 90.0)) * 0.6 + ns(u * vec2(90.0, 160.0)) * 0.4;
		c = mix(vec3(0.150, 0.115, 0.066), vec3(0.235, 0.195, 0.110), a); // dry roots and earth
		c = mix(c, vec3(0.135, 0.165, 0.070), smoothstep(0.55, 0.9, hs(vec2(row, brick + 40.0)) + 0.25 * (ns(u * 3.0) - 0.5)) * 0.8); // still green here and there
		c *= 0.70 + 0.62 * grain;
		high = smoothstep(0.0, 0.22, f) * smoothstep(1.0, 0.80, f);
		c *= mix(0.42, 1.0, mix(0.75, high, 0.35 + 0.65 * fine));
		c = mix(c, vec3(0.130, 0.185, 0.075) * (0.7 + 0.6 * grain), 1.0 - smoothstep(0.02, 0.10, UV.y + 0.04 * grain)); // the living turf at the top
		high += grain * 0.6;
	} else {
		float row = floor(u.y / 0.21 + (ns(vec2(u.x * 0.6, 2.0)) - 0.5) * 0.7), f = fract(u.y / 0.21 + (ns(vec2(u.x * 0.6, 2.0)) - 0.5) * 0.7);
		float x = u.x / 0.52 + hs(vec2(row, 5.0)) * 9.0, brick = floor(x), g = fract(x), a = hs(vec2(row, brick));
		float grain = ns(u * 22.0) * 0.55 + ns(u * 70.0) * 0.45;
		c = mix(vec3(0.200, 0.185, 0.155), vec3(0.330, 0.300, 0.245), a) * (0.72 + 0.5 * grain);
		high = smoothstep(0.0, 0.12, f) * smoothstep(1.0, 0.88, f) * smoothstep(0.0, 0.06, g) * smoothstep(1.0, 0.94, g);
		c *= mix(0.45, 1.0, mix(0.8, high, 0.3 + 0.7 * fine));
		c = mix(c, vec3(0.105, 0.130, 0.050), smoothstep(0.52, 0.75, ns(u * vec2(1.7, 3.0) + 4.0) * 0.75 + ns(u * 9.0) * 0.25) * 0.65); // moss
		float damp = 1.0 - smoothstep(0.05, 0.32, UV2.x + (ns(u * 3.0) - 0.5) * 0.12); // UV2.x: how high over the water
		c *= mix(1.0, 0.42, damp);
		c = mix(c, vec3(0.035, 0.050, 0.020), damp * 0.4);
		high += grain * 0.5;
		ROUGHNESS = mix(1.0, 0.4, damp);
	}
	c = mix(c, vec3(0.46, 0.52, 0.57), frost * 0.25);
	ALBEDO = c * cloud(wp.xz);
	SPECULAR = 0.2;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float hx = dFdx(high), hy = dFdy(high);
	vec3 r1 = cross(dy, n), r2 = cross(n, dx);
	float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * n - sign(det) * clamp(hx, -0.5, 0.5) * r1 * 0.014 * fine - sign(det) * clamp(hy, -0.5, 0.5) * r2 * 0.014 * fine);
}
