shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Blades live on patches that wrap round the camera. 
#include "course.gdshaderinc"
uniform vec2 mid;
uniform vec2 wind;
uniform vec3 ball;
uniform vec3 sun_dir;
uniform float size = 15.0;
uniform float wide = 0.0042;
uniform int kind = 0;
uniform vec4 decks[2]; // bridges, from end to end: no grass comes up through them
uniform float deck_half = 3.0;
varying vec3 gc;
varying float sd;
varying vec3 vn;

vec4 spot(ivec2 i) { // height, and distance to short grass, green, and bare ground
	vec4 d = texelFetch(field, i, 0);
	return vec4(texelFetch(heights, i, 0).r, d.r, d.g, min(d.b, d.a));
}
vec4 course(vec2 w, out vec2 sl) {
	vec2 u = clamp((w - CORNER) / CELL, vec2(0.0), CELLS - 1.0);
	ivec2 i = ivec2(floor(u));
	vec2 f = fract(u);
	vec4 p = spot(i), q = spot(i + ivec2(1, 0)), r = spot(i + ivec2(0, 1)), s = spot(i + ivec2(1, 1));
	sl = vec2(mix(q.x - p.x, s.x - r.x, f.y), mix(r.x - p.x, s.x - q.x, f.x)) / CELL;
	return f.x + f.y < 1.0 ? p + (q - p) * f.x + (r - p) * f.y : s + (r - s) * (1.0 - f.x) + (q - s) * (1.0 - f.y);
}
void vertex() {
	vec4 bl = CUSTOM0, ins = INSTANCE_CUSTOM;
	vec2 o = ins.xy * size, b = mid + mod(o - mid + size * 0.5, size) - size * 0.5, sl;
	// three clumps in four are behind you or out of the picture: leave those before the real work. The margin covers the clump, its height and the slope under it
	const float ROOM = 2.2;
	vec4 at = PROJECTION_MATRIX * VIEW_MATRIX * vec4(b.x, texelFetch(heights, ivec2(clamp((b - CORNER) / CELL, vec2(0.0), CELLS - 1.0)), 0).r, b.y, 1.0);
	vec2 cell = (b - CORNER) / CELL; // none past the end of the land
	bool seen = cell == clamp(cell, vec2(0.0), CELLS - 1.0) && max(abs(b.x - mid.x), abs(b.y - mid.y)) < size * 0.5 && at.w > -ROOM
		&& abs(at.x) - at.w < ROOM * length(vec2(PROJECTION_MATRIX[0][0], 1.0)) && abs(at.y) - at.w < ROOM * length(vec2(PROJECTION_MATRIX[1][1], 1.0));
	VERTEX = vec3(0.0, -500.0, 0.0);
	if (seen) {
		float ca = cos(ins.z * 6.28), sa = sin(ins.z * 6.28);
		vec2 root = b + mat2(vec2(ca, sa), vec2(-sa, ca)) * bl.xy;
		vec4 m = course(root, sl);
		float sht = m.y + (ns(root * 2.6) - 0.5) * 0.2;
		float dp = smoothstep(first - 4.0, first + 4.0, m.y + (ns(root * 0.4) - 0.5) * 7.0), cl = ns(root * 0.9);
		float ed = 1.0 - smoothstep(0.36, 0.5, max(abs(b.x - mid.x), abs(b.y - mid.y)) / size);
		float hgt = sht < -0.2 ? 0.020 : mix(mix(0.055, 0.10, cl) * smoothstep(-0.2, 1.3, sht) + 0.020, mix(0.20, 0.52, cl * cl + 0.25 * ins.w), dp);
		if (m.w < 0.45 && sht > -9.0) hgt = max(hgt, 0.085); // ragged bunker lip
		if (kind == 1 && sht < 0.1) hgt = 0.0;
		if (kind == 2) hgt *= step(0.35, dp);
		// mown blades are thinner than a dot of the screen a few steps away. There they only flicker, and the ground has the look of them
		if (kind == 0 && sht < 0.6) hgt *= mix(1.0, smoothstep(5.2, 3.6, distance(root, mid)), smoothstep(0.6, 0.0, sht));
		if (m.z < 0.0 || m.w < 0.0 || m.x < -1.25) hgt = 0.0;
		if (rocky > 0.0) hgt *= 1.0 - smoothstep(0.65, 0.95, length(sl));
		hgt *= 1.0 + 0.35 * dry * dp;
		if (jungle > 0.0) hgt *= 1.0 - 0.6 * smoothstep(24.0, 46.0, m.y + (ns(root * 0.08) - 0.5) * 22.0);
		if (alp > 0.0) hgt *= 1.0 - 0.8 * smoothstep(24.0, 46.0, m.y + (ns(root * 0.08) - 0.5) * 22.0);
		if (chalk > 0.0) hgt *= 1.0 - 0.72 * smoothstep(first + 3.0, first + 14.0, m.y + (ns(root * 0.08) - 0.5) * 14.0); // cropped by sheep
		if (arid > 0.0) hgt *= mix(1.0, 0.75 * step(0.80, ns(root * 0.55)) * step(0.45, ins.w), arid * smoothstep(first - 0.4, first + 0.2, m.y)); // a dry tuft here and there
		float grown = heath > 0.0 ? heather(root, m.y) * smoothstep(1.0, 3.0, m.w) : 0.0;
		if (heath > 0.0) hgt = mix(hgt, hgt * 0.72, grown) + 0.40 * heath * smoothstep(1.3, 0.4, m.w) * step(0.05, m.w) * smoothstep(1.5, 3.0, sht); // the beards of the bunkers
		hgt *= ed * (0.6 + 0.8 * ins.w);
		if (autumn > 0.0) hgt *= 1.0 - 0.82 * under(root); // pressed down by the fallen leaves
		if (veld > 0.0) hgt *= (1.0 + 0.45 * dp) * (1.0 - 0.95 * smoothstep(0.15, 0.7, bald(root, m.y)));
		if (bells > 0.0) hgt *= 1.0 - 0.55 * smoothstep(0.15, 0.6, under(root)); // thin in the shade, so that the bluebells show
		if (petals > 0.0) hgt *= 1.0 - 0.55 * under(root);
		if (straw > 0.0) hgt *= 1.0 - 0.97 * smoothstep(0.10, 0.45, under(root) + (ns(root * 0.6) - 0.5) * 0.35);
		if (decks[0] != decks[1]) for (int i = 0; i < 2; i++) {
			vec2 way = decks[i].zw - decks[i].xy, to = root - decks[i].xy;
			if (distance(to, way * clamp(dot(to, way) / max(dot(way, way), 0.01), 0.0, 1.0)) < deck_half) hgt = 0.0;
		}
		float dz;
		if (hgt > 0.0 && divot(root, 0.0, dz) > 0.25) hgt = 0.0;
		hgt *= mix(0.22, 1.0, smoothstep(0.08, 0.42, distance(root, ball.xz))); // the ball presses the grass down
		float h = fract(bl.w) / 0.999, face = floor(bl.w) * 0.1 + ins.z * 6.28;
		vec2 fd = vec2(cos(face), sin(face));
		float gust = ns(root * 0.09 - wind * TIME * 0.35) * 0.8 + 0.25 * sin(TIME * 2.6 + root.x * 1.7 + root.y * 1.3 + ins.w * 6.0);
		vec2 bend = fd * (0.28 + 0.5 * fract(ins.w * 7.3)) + wind * gust * 0.16;
		float tall = smoothstep(0.02, 0.3, hgt), w = wide * (0.45 + 0.55 * smoothstep(0.02, 0.12, hgt)) * step(0.002, hgt);
		if (kind > 0) w *= mix(kind == 1 ? 0.45 : 0.14, 1.0, smoothstep(kind == 1 ? 1.5 : 5.0, kind == 1 ? 7.0 : 26.0, distance(vec3(root.x, m.x, root.y), CAMERA_POSITION_WORLD))); // the broad blades are for further off
		VERTEX = vec3(root.x, m.x - 0.006, root.y);
		VERTEX.xz += vec2(-fd.y, fd.x) * bl.z * w + bend * h * h * hgt * mix(0.75, 1.0, tall);
		VERTEX.y += h * hgt * (1.0 - 0.22 * h * length(bend));
		NORMAL = normalize(vec3(-sl.x, 1.0, -sl.y) + 0.22 * vec3(fd.x, 0.0, fd.y));
		vn = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float cut = first_cut(sht);
		vec3 dc = mix(vec3(0.235, 0.225, 0.105), vec3(0.17, 0.20, 0.10), ns(root * 0.05));
		vec3 c = mix(mix(vec3(0.135, 0.200, 0.098), dc, dp), mix(vec3(0.205, 0.290, 0.135), vec3(0.225, 0.312, 0.150), stripe(root.y / 11.0)), cut);
		c = mix(c, vec3(0.34, 0.29, 0.15), step(0.86, ins.w) * mix(0.55, 0.12, cut)); // dead stalks
		c *= 0.82 + 0.4 * fract(ins.w * 13.7);
		float sh = mix(1.0, 0.25, cut);
		vec3 view = normalize(VERTEX - CAMERA_POSITION_WORLD);
		gc = c * mix(1.0 - 0.52 * sh, 1.0 + 0.42 * sh, h) + vec3(0.20, 0.19, 0.05) * h * sh * pow(max(dot(view, sun_dir), 0.0), 3.0);
		gc = mix(gc, mix(gc, vec3(0.42, 0.35, 0.19), 0.6), dp * smoothstep(0.6, 1.0, h));
		gc *= mix(vec3(1.0), vec3(1.22, 1.10, 0.72), smoothstep(0.5, 0.85, ns(root * 0.23 + 3.0)) * 0.6) * mix(vec3(1.0), vec3(0.80, 0.96, 0.84), smoothstep(0.5, 0.8, ns(root * 0.07 + 11.0)) * 0.6);
		if (lush > 0.0) gc = greener(gc, 1.0 - cut);
		if (arid > 0.0) gc = mix(gc, vec3(0.44, 0.35, 0.19) * (0.7 + 0.5 * h), arid * smoothstep(first - 0.4, first + 0.2, m.y));
		if (dry > 0.0) gc = paler(gc, dp * (1.0 - cut), root);
		if (polar > 0.0) gc = berried(gc, root, (1.0 - cut) * smoothstep(first - 6.0, first + 5.0, m.y));
		if (grown > 0.0) gc = mix(gc, purple(root, 1.0) * mix(0.55, 1.45, h) * (0.8 + 0.4 * fract(ins.w * 13.7)), grown * 0.9);
		if (autumn > 0.0) gc *= mix(vec3(1.0), vec3(1.25, 0.98, 0.62), autumn * mix(0.8, 0.25, cut));
		if (frost > 0.0) {
			gc = mix(gc, vec3(dot(gc, vec3(0.3, 0.6, 0.1))) * vec3(1.15, 1.05, 0.80), frost * 0.5);
			gc = mix(gc, vec3(0.52, 0.58, 0.63), frost * rime(root) * mix(0.15, 0.85, h * h) * mix(0.95, 0.55, cut));
		}
		gc *= cloud(root);
		if (hgt <= 0.0) VERTEX = vec3(0.0, -500.0, 0.0);
	}
	sd = bl.z;
}
void fragment() {
	vec3 c = gc * (1.0 + 0.26 * clamp(sd, -1.0, 1.0)) * (1.0 - 0.22 * smoothstep(0.16, 0.0, abs(sd)));
	ALBEDO = clamp(c, vec3(0.045, 0.06, 0.02), vec3(1.0)); // values run past the ends of a blade at its very edge
	float whole = dot(vn, vn) + dot(c, c); // so do these, and one dot without a proper value would glow white
	if (!(whole > 0.01 && whole < 100.0)) ALBEDO = vec3(0.12, 0.17, 0.08);
	NORMAL = whole > 0.01 && whole < 100.0 ? normalize(vn + vec3(0.0, 0.001, 0.0)) : vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
