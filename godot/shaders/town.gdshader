shader_type spatial;
render_mode diffuse_lambert;
// Houses (scripts/town.gd). COLOR.a: 1 a wall, half a roof, .2 a row of people, 0 plain. UV: metres along and up it. UV2: how long and high a wall with windows is. CUSTOM0: how high the ground is at either end of it.
#include "course.gdshaderinc"
uniform float stone = 1.0; // 0 for plaster and boards
varying vec3 w;
varying vec3 tint;
varying flat vec2 ground;
varying flat vec2 wall; // UV2 a hair larger, the same over the whole wall: a number that chooses a door must not waver from dot to dot
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wall = floor(UV2 * 100.0 + 0.5) / 100.0 + 0.004;
	ground = CUSTOM0.xy;
	tint = pow(COLOR.rgb, vec3(2.2)); // the colours are given as they look
}
float box(vec2 p, vec2 half_, float soft) { vec2 d = abs(p) - half_; return 1.0 - smoothstep(-soft, soft, max(d.x, d.y)); }
void fragment() {
	vec2 u = UV;
	float ds = length(CAMERA_POSITION_WORLD - w), fine = exp(-ds * 0.012), px = max(fwidth(u.x) + fwidth(u.y), 0.012) * 0.5;
	vec3 c = tint;
	float glass = 0.0;
	if (COLOR.a > 0.75) {
		float row = floor(u.y / 0.32), x = u.x / 0.62 + hs(vec2(row, 5.0)) * 9.0;
		c *= mix(1.0, 0.80 + 0.36 * hs(vec2(row, floor(x))), fine * stone);
		vec2 g = vec2(fract(x) * 0.62, fract(u.y / 0.32) * 0.32);
		c *= mix(1.0, 0.72 + 0.28 * smoothstep(0.0, 0.03, min(g.x, g.y)), fine * fine * stone);
		c *= 0.86 + 0.26 * ns(u * vec2(0.5, 0.22) + tint.xy * 40.0); // weather
		if (wall.x > 2.5) {
			float n = max(1.0, floor(wall.x / 2.9)), wide = wall.x / n, k = floor(u.x / wide), storey = floor((u.y - 0.3) / 3.1);
			vec2 p = vec2((fract(u.x / wide) - 0.5) * wide, u.y - 0.3 - storey * 3.1);
			float soil = mix(ground.x, ground.y, (k + 0.5) / n);
			bool door = storey == 0.0 && soil > -0.7 && soil < 0.35 && hs(vec2(k, floor(wall.x * 7.0))) < 1.4 / n;
			if ((door || storey * 3.1 + 0.95 > soil + 0.35) && u.y < wall.y - 0.6) {
				vec2 mid = door ? vec2(0.0, 0.85) : vec2(0.0, 1.65), half_ = door ? vec2(0.52, 1.05) : vec2(0.50, 0.80);
				float round_ = box(p - mid, half_ + 0.16, px), in_ = box(p - mid, half_, px);
				c = mix(c, tint * 1.18, round_);
				vec2 o = p - mid;
				float bar = max(1.0 - smoothstep(0.03, 0.03 + px, abs(o.y)), max(1.0 - smoothstep(0.02, 0.02 + px, abs(o.x)), 1.0 - box(o, half_ - 0.07, px)));
				vec3 pane = mix(vec3(0.020, 0.026, 0.032), vec3(0.20, 0.20, 0.18), step(0.72, hs(vec2(k, storey) + floor(wall.x))) * smoothstep(-0.1, 0.4, o.y)); // a blind half down
				vec3 paint = hs(vec2(floor(wall.x * 3.0), 1.0)) < 0.5 ? vec3(0.02, 0.07, 0.10) : vec3(0.16, 0.03, 0.025);
				c = mix(c, door ? paint : mix(pane, vec3(0.62), bar * mix(0.5, 1.0, fine)), in_);
				glass = door ? 0.0 : in_ * (1.0 - bar);
			}
		}
	} else if (COLOR.a > 0.25) {
		float row = floor(u.y / 0.24), x = u.x / 0.30 + hs(vec2(row, 2.0)) * 7.0;
		c *= mix(1.0, (0.74 + 0.46 * hs(vec2(row, floor(x)))) * mix(0.66, 1.0, smoothstep(0.0, 0.05, fract(u.y / 0.24) * 0.24)), fine);
		c *= 0.88 + 0.24 * ns(u * 0.6);
	}
	else if (COLOR.a > 0.1) { // people sitting side by side, in summer clothes
		float k = floor(u.x / 0.52), a = hs(vec2(k, wall.x)), b = hs(vec2(k + 3.0, wall.x)), high = 1.02 + 0.16 * b;
		vec2 p = vec2(fract(u.x / 0.52) * 0.52 - 0.26 + (b - 0.5) * 0.08, u.y + 0.03 * sin(TIME * (1.0 + a) + a * 40.0) * step(0.8, b));
		float head = length((p - vec2(0.0, high - 0.13)) / vec2(0.095, 0.125)), body = max(abs(p.x) - 0.21 * smoothstep(high - 0.22, high - 0.36, p.y), p.y - high + 0.25);
		if (a > 0.90 || min(head - 1.0, body * 5.0) > 0.0) discard;
		vec3 shirt = b < 0.30 ? vec3(0.62, 0.62, 0.60) : b < 0.45 ? vec3(0.045, 0.10, 0.28) : b < 0.58 ? vec3(0.45, 0.05, 0.045) : b < 0.70 ? vec3(0.07, 0.27, 0.13) : b < 0.80 ? vec3(0.60, 0.42, 0.06) : b < 0.9 ? vec3(0.13, 0.36, 0.52) : vec3(0.05);
		vec3 skin = mix(vec3(0.52, 0.31, 0.21), vec3(0.17, 0.085, 0.05), smoothstep(0.55, 0.95, fract(a * 7.3)));
		vec3 cap = fract(a * 13.0) < 0.55 ? shirt.bgr * 0.9 + 0.05 : fract(a * 5.0) < 0.5 ? vec3(0.07, 0.045, 0.03) : vec3(0.28, 0.19, 0.09);
		c = head < 1.0 ? (p.y > high - 0.10 ? cap : skin) : p.y < 0.30 ? vec3(0.16, 0.15, 0.14) : shirt;
		c *= 0.75 + 0.25 * smoothstep(0.0, 0.5, p.y);
	}
	c *= mix(0.72, 1.0, smoothstep(0.0, 1.2, COLOR.a > 0.75 ? u.y - (wall.x > 1.0 ? mix(ground.x, ground.y, u.x / wall.x) : 0.0) : 9.0)); // damp stone low down
	ALBEDO = c * cloud(w.xz);
	ROUGHNESS = mix(0.92, 0.08, glass);
	SPECULAR = mix(0.2, 0.6, glass);
}
