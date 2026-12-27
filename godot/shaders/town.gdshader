shader_type spatial;
render_mode diffuse_lambert;
// Houses (scripts/town.gd). COLOR.a: 1 a wall, half a roof, 0 plain. UV: metres along and up it. UV2: how long and high a wall with windows is.
#include "course.gdshaderinc"
uniform float stone = 1.0; // 0 for plaster and boards
varying vec3 w;
varying vec3 tint;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
		if (UV2.x > 2.5) {
			float n = max(1.0, floor(UV2.x / 2.9)), wide = UV2.x / n, k = floor(u.x / wide), storey = floor((u.y - 0.3) / 3.1);
			vec2 p = vec2((fract(u.x / wide) - 0.5) * wide, u.y - 0.3 - storey * 3.1);
			bool door = storey == 0.0 && hs(vec2(k, floor(UV2.x * 7.0))) < 1.4 / n;
			if (storey >= 0.0 && u.y < UV2.y - 0.6) {
				vec2 mid = door ? vec2(0.0, 0.85) : vec2(0.0, 1.65), half_ = door ? vec2(0.52, 1.05) : vec2(0.50, 0.80);
				float round_ = box(p - mid, half_ + 0.16, px), in_ = box(p - mid, half_, px);
				c = mix(c, tint * 1.18, round_);
				vec2 o = p - mid;
				float bar = max(1.0 - smoothstep(0.03, 0.03 + px, abs(o.y)), max(1.0 - smoothstep(0.02, 0.02 + px, abs(o.x)), 1.0 - box(o, half_ - 0.07, px)));
				vec3 pane = mix(vec3(0.020, 0.026, 0.032), vec3(0.20, 0.20, 0.18), step(0.72, hs(vec2(k, storey) + floor(UV2.x))) * smoothstep(-0.1, 0.4, o.y)); // a blind half down
				vec3 paint = hs(vec2(floor(UV2.x * 3.0), 1.0)) < 0.5 ? vec3(0.02, 0.07, 0.10) : vec3(0.16, 0.03, 0.025);
				c = mix(c, door ? paint : mix(pane, vec3(0.62), bar * mix(0.5, 1.0, fine)), in_);
				glass = door ? 0.0 : in_ * (1.0 - bar);
			}
		}
	} else if (COLOR.a > 0.25) {
		float row = floor(u.y / 0.24), x = u.x / 0.30 + hs(vec2(row, 2.0)) * 7.0;
		c *= mix(1.0, (0.74 + 0.46 * hs(vec2(row, floor(x)))) * mix(0.66, 1.0, smoothstep(0.0, 0.05, fract(u.y / 0.24) * 0.24)), fine);
		c *= 0.88 + 0.24 * ns(u * 0.6);
	}
	c *= mix(0.72, 1.0, smoothstep(0.0, 1.2, COLOR.a > 0.75 ? u.y : 9.0)); // damp stone low down
	ALBEDO = c * cloud(w.xz);
	ROUGHNESS = mix(0.92, 0.08, glass);
	SPECULAR = mix(0.2, 0.6, glass);
}
