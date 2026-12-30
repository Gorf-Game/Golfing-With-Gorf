shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// The big animals (scripts/herds.gd, tools/blender/savanna.py): their coats, and how they walk and put their heads down.
// UV.x: which leg, as its place in the stride, or -1 where there is no pattern. UV.y: how far down that leg. COLOR.a: how far along the neck and head.
#include "course.gdshaderinc"
uniform int kind = 0; // elephant, giraffe, zebra, hippo, sheep
uniform float stride = 2.6; // metres
uniform vec3 pivot; // the root of the neck
uniform float bend = 0.4; // how far the head goes down
instance uniform float walked = 0.0; // metres
instance uniform float going = 0.0; // 0 standing, 1 walking
instance uniform float mood = 0.0; // 0 looking about, 1 head down
instance uniform float own_time = 0.0; // so that they do not all move together
varying vec3 own;
varying vec3 ww;
varying float leg;
void vertex() {
	own = VERTEX; leg = UV.x;
	float t = TIME + own_time, w = UV.x < 0.0 ? 0.0 : UV.y;
	if (kind == 0) {
		float ear = smoothstep(0.55, 1.05, abs(own.x)) * step(own.z, -0.95) * step(1.55, own.y) * step(own.y, 3.4);
		VERTEX.x += sign(own.x) * ear * 0.13 * sin(t * 1.3 + own.y) * (0.5 + 0.5 * sin(t * 0.31));
		float trunk = smoothstep(2.4, 0.4, own.y) * step(own.z, -2.42) * step(abs(own.x), 0.30);
		VERTEX.x += trunk * 0.22 * sin(t * 0.8 + own.y * 0.8);
		VERTEX.z -= trunk * 0.20 * sin(t * 0.55);
	}
	if (w > 0.0) {
		float a = (walked / stride + UV.x) * 6.2832;
		VERTEX.z -= sin(a) * stride * 0.25 * going * w;
		VERTEX.y += max(cos(a), 0.0) * stride * 0.07 * going * w * w;
	}
	if (own.z > 0.5 && UV.x < 0.0) VERTEX.x += sin(t * 2.3) * 0.10 * (1.0 - smoothstep(0.0, 1.2, length(own.y - pivot.y) * 0.0 + own.y / pivot.y)); // the tail
	float down = (mood * bend + 0.03 * sin(t * 0.7) + 0.035 * going * sin(walked / stride * 12.566)) * COLOR.a;
	float c = cos(down), s = sin(down);
	vec3 p = VERTEX - pivot;
	VERTEX = pivot + vec3(p.x, p.y * c + p.z * s, p.z * c - p.y * s);
	NORMAL = vec3(NORMAL.x, NORMAL.y * c + NORMAL.z * s, NORMAL.z * c - NORMAL.y * s);
	ww = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec3 h3(vec3 p) { return fract(sin(vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)))) * 43758.5); }
void fragment() {
	vec3 c = COLOR.rgb;
	if (leg > -0.5) {
		vec3 q = own;
		float blotch = ns(q.zy * 1.7 + q.x * 1.3) - 0.5;
		if (kind == 0) { // folds of skin, and red dust from below
			float folds = ns(vec2(q.y * 9.0, (q.z + q.x) * 2.2)) * 0.6 + ns(vec2(q.y * 23.0, (q.z - q.x) * 6.0)) * 0.4;
			c = mix(c, vec3(0.19, 0.125, 0.090), clamp(0.34 - q.y * 0.10 + blotch * 0.6, 0.0, 0.5)) * (0.72 + 0.56 * folds);
		} else if (kind == 1) { // patches with pale lines between them
			vec3 g = q * vec3(3.4, 3.1, 3.4) * mix(1.0, 1.35, COLOR.a), i = floor(g), f = fract(g); float a = 9.0, b = 9.0;
			for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) { vec3 o = vec3(float(x), float(y), float(z)); float d = length(o + h3(i + o) * 0.8 - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; }
			float patch_ = smoothstep(0.07, 0.13, b - a) * smoothstep(0.75, 1.35, q.y) * (1.0 - smoothstep(4.72, 4.86, q.y)) * (1.0 - smoothstep(0.16, 0.05, abs(q.x)) * step(q.y, 2.05));
			c = mix(c, mix(vec3(0.255, 0.105, 0.036), vec3(0.17, 0.070, 0.028), a), patch_);
			if (q.y > 2.7 && q.y < 4.9 && q.z > -1.9) c = mix(c, vec3(0.20, 0.085, 0.035), smoothstep(0.05, 0.03, abs(q.x)) * step(0.25, NORMAL.y + 1.0) * 0.5);
		} else if (kind == 2) { // stripes: upright on the body, round the legs, slanting over the rump
			float neck = COLOR.a, rump = smoothstep(0.12, 0.62, q.z), down = smoothstep(0.80, 0.62, q.y);
			float along = mix(q.z * 8.2, q.z * 3.0 + q.y * 6.5, rump);
			along = mix(along, (q.y * 0.55 + q.z * 0.85) * 11.0, neck * step(0.02, neck));
			along = mix(along, q.y * 13.0, down);
			float s = sin((along + blotch * 0.55 + abs(q.x) * 0.8) * 6.2832 * 0.62), wide = fwidth(along) * 2.0;
			c = mix(c, vec3(0.022, 0.018, 0.016), mix(smoothstep(-0.15, 0.15, s), 0.5, clamp(wide - 0.4, 0.0, 1.0)) * (1.0 - smoothstep(0.18, 0.05, abs(q.x)) * step(q.y, 0.75) * step(abs(q.z), 0.32)));
			if (q.z < -1.22) c = vec3(0.030, 0.025, 0.022);
		} else c = mix(c, vec3(0.30, 0.165, 0.150), smoothstep(1.0, 0.55, q.y + blotch * 0.3) * 0.6) * (0.85 + 0.3 * ns(q.zy * 9.0));
		if (kind == 4) { // wool, and a dark face and legs, or white ones
			float bare_ = max(smoothstep(0.93, 1.0, COLOR.a), smoothstep(0.42, 0.36, q.y));
			c = c * (0.70 + 0.42 * ns(q.zy * 26.0 + q.x * 19.0) + 0.16 * ns(q.zy * 7.0 + q.x * 5.0)) * mix(vec3(0.80, 0.70, 0.52), vec3(1.0), smoothstep(0.36, 0.62, q.y));
			c = mix(c, step(0.45, fract(own_time * 0.37)) > 0.5 ? vec3(0.030, 0.026, 0.024) : vec3(0.42, 0.37, 0.30), bare_);
		}
		if (kind != 3) c = mix(c, vec3(0.06, 0.05, 0.045), smoothstep(0.10, 0.06, q.y) * (kind == 0 ? 0.35 : 1.0));
	}
	ALBEDO = c * cloud(ww.xz);
	ROUGHNESS = kind == 3 ? 0.35 : 0.9;
	SPECULAR = kind == 3 ? 0.5 : 0.15;
}
