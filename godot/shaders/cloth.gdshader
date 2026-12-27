shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Clothes, hats, gloves and shoes. The model says which of the four colours goes where.
uniform vec3 main : source_color = vec3(0.5);
uniform vec3 red : source_color = vec3(1.0);
uniform vec3 green : source_color = vec3(1.0);
uniform vec3 blue : source_color = vec3(1.0);
uniform int pattern = 0; // hoops, a band across the chest, or diamonds, in the green colour
uniform float shine = 0.0;
uniform sampler2D stuff : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; // what it is made of, from tools/weaves.py
uniform sampler2D creases : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float span = 0.016; // how wide that picture is
uniform float deep = 1.0; // how strongly the threads stand out
uniform float folds = 0.0; // how much it creases
uniform int made = 0; // where the seams run: 1 a top, 2 trousers, 3 a cap, 4 a flat cap, 5 a glove, 6 shoes, 7 a bucket hat, 8 a top with a collar and buttons, 9 a knitted vest over a shirt, 10 a hood with strings
uniform bool leather = false;
// Up to three marks of a brand, each laid on where its own box says; see Brand in scripts/brand.gd.
uniform sampler2D marks : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int many = 0;
uniform mat4 box[3];
uniform vec4 cell[3]; // which part of the picture
uniform vec3 ink[3] : source_color;
varying vec3 at;
varying vec3 way_out;
#include "weave.gdshaderinc"
uniform float belly = 0.0; // for tops and trousers: -1 slim, 1 heavy
uniform float woman = 0.0; // 1: the shape of a woman
uniform float spine = 0.0; // more than nought for clothes on the trunk: they follow the bend of the back
uniform float poke = 0.0; // how far the head is ahead of the shoulders, as in scripts/figure.gd
uniform bool skirt = false; // hangs from the hips
uniform float seated = 0.0; // the skirt lies over the legs then
uniform vec3 lean = vec3(0.0, 1.0, 0.0); // which way the trunk goes
uniform vec3 across = vec3(1.0, 0.0, 0.0); // and its right side

// How much a heavy body gains to the side, in front and behind, every 8 cm (a little less beside the hip, where the thigh already widens) from the thighs at 0.80 m up to the neck at 1.52 m.
const vec3 GIRTH[10] = {vec3(0.0), vec3(-0.012, 0.024, 0.012), vec3(0.027, 0.064, 0.022), vec3(0.052, 0.106, 0.024), vec3(0.049, 0.106, 0.021), vec3(0.038, 0.080, 0.023), vec3(0.026, 0.052, 0.024), vec3(0.014, 0.026, 0.020), vec3(0.003, 0.008, 0.010), vec3(0.0)};

// What a woman has more or less, at the same heights, after the bones have made everything narrower.
const vec3 CURVES[10] = {vec3(0.000, 0.000, 0.000), vec3(0.018, 0.002, 0.016), vec3(0.019, 0.004, 0.011), vec3(0.004, 0.000, -0.006), vec3(-0.007, -0.006, -0.012), vec3(-0.006, -0.002, -0.008), vec3(-0.004, 0.000, -0.004), vec3(-0.002, 0.000, -0.003), vec3(0.0), vec3(0.0)};

vec3 ways(int i) { return GIRTH[i] * (belly > 0.0 ? belly : belly * 0.36) * mix(vec3(1.0), vec3(1.15, 0.78, 1.25), woman) + CURVES[i] * woman; }

// The chest of a woman: how far it stands out, and how that changes to the side and upwards.
vec3 bust(vec3 p) {
	float side = abs(p.x) - 0.058, up = p.y - 1.262, tall = up > 0.0 ? 0.078 : 0.050;
	float h = (0.034 + 0.012 * belly) * exp(-side * side / 0.0042 - up * up / (tall * tall)) * smoothstep(0.02, -0.05, p.z);
	return vec3(h, -2.0 * side / 0.0042 * h * sign(p.x), -2.0 * up / (tall * tall) * h);
}

vec3 girth(vec3 p) { // away from the middle, not along NORMAL: that pulls pockets and hems apart
	if (skirt) p.y = max(p.y, 0.88); // it goes on down as wide as the hips
	float t = clamp((p.y - 0.80) / 0.08, 0.0, 8.999), f = fract(t);
	int i = int(t);
	vec3 a = ways(max(i - 1, 0)), b = ways(i), c = ways(i + 1), d = ways(min(i + 2, 9));
	vec3 g = b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)));
	float r = length(p.xz), side = abs(p.x);
	vec2 way = p.xz / max(r, 0.02), much = way * way;
	float out_ = (much.x * g.x + much.y * (way.y < 0.0 ? g.y : g.z)) * (skirt && p.y < 0.96 ? 1.0 : 1.0 - smoothstep(0.17, 0.23, side));
	out_ += (belly * (belly > 0.0 ? 0.011 : 0.005) - 0.005 * woman) * smoothstep(1.43, 1.48, p.y) * (1.0 - smoothstep(0.09, 0.14, r)); // the neck: the same in shaders/face.gdshader
	float off = (side - 0.105) / 0.050, slope = max(belly, 0.0) * 0.011 * smoothstep(1.36, 1.46, p.y) * exp(-off * off); // from the neck to the shoulder
	return vec3(way.x * out_, slope, way.y * out_);
}

// How far the back stands out behind: rounded over the shoulder blades, hollow above the hips. y: the same, and x: how that changes upwards.
vec2 back(vec3 p) {
	float a = (p.y - 1.350) / 0.085, b = (p.y - 1.095) / 0.070;
	float h = 0.021 * exp(-a * a), l = -0.010 * exp(-b * b);
	return vec2(-2.0 * a / 0.085 * h - 2.0 * b / 0.070 * l, h + l) * smoothstep(-0.03, 0.06, p.z) * (1.0 - smoothstep(0.12, 0.20, abs(p.x)));
}

void vertex() {
	at = vec3(UV, UV2.x);
	way_out = CUSTOM0.xyz;
	if (skirt && seated > 0.0) VERTEX += lean * seated * smoothstep(0.90, 0.72, at.y) * (at.z < 0.0 ? min(at.z + 0.092 + 0.030 * max(belly, 0.0), 0.0) : max(at.z - 0.060, 0.0));
	if (spine > 0.0 && at.y > 0.98) {
		vec2 bent = back(at);
		float neck = smoothstep(1.478, 1.578, at.y); // a collar goes along with the neck, whose points tools/figure.py shares out like this (on_neck)
		VERTEX += cross(across, lean) * (bent.y * spine - neck * poke);
		NORMAL = normalize(NORMAL - lean * bent.x * max(dot(NORMAL, cross(across, lean)), 0.0));
	}
	if (belly != 0.0 || woman > 0.0) {
		vec3 more = girth(at), chest = woman > 0.0 && at.z < 0.02 ? bust(at) : vec3(0.0);
		float slope = (dot(girth(at + vec3(0.0, 0.01, 0.0)) - girth(at - vec3(0.0, 0.01, 0.0)), vec3(at.x, 0.0, at.z)) / max(length(at.xz), 0.02)) / 0.02;
		VERTEX += across * more.x + lean * more.y + cross(across, lean) * (more.z - chest.x);
		NORMAL = normalize(NORMAL - lean * (slope + chest.z) - across * chest.y);
	}
}

float band(float x, float w) { float e = fwidth(x) + 0.0005; return smoothstep(-e, e, w - abs(x)); }

// Seams. x: how far it is to the nearest one, y: how far along it, z: how far from it the stitches run (0: none).
vec3 near_(vec3 s, float d, float along, float beside) { return abs(d) < abs(s.x) ? vec3(d, along, beside) : s; }
const vec3 SHOULDER = vec3(0.185, 1.426, 0.0), ARM = vec3(0.4226, -0.9063, 0.0);
vec3 seams(vec3 p, bool peak) {
	vec3 s = vec3(1.0, 0.0, 0.0), q = vec3(abs(p.x), p.yz);
	if (made == 1 || made >= 8) {
		float t = dot(q - SHOULDER, ARM), out_ = dot(q - SHOULDER, normalize(vec3(0.93, -0.36, 0.0)));
		if (q.y > 1.33) s = near_(s, out_ - 0.006, atan(q.y - 1.41, q.z) * 0.06, 0.004); // where the sleeve is set in
		if (out_ < 0.0 && q.y > 1.40) s = near_(s, q.z - 0.012, q.x, 0.004); // along the shoulder
		if (out_ < 0.0 && q.x > 0.10 && q.y < 1.34) s = near_(s, q.z - 0.004, q.y, 0.0); // down the side
		if (out_ > 0.02 && q.y < 1.40) s = near_(s, q.z - 0.004, t, 0.0);
	} else if (made == 2) {
		if (q.y < 0.965) s = near_(s, q.z - 0.004, q.y, q.x > 0.094 ? 0.0035 : 0.0); // down the legs, outside and inside
		vec2 a = vec2(0.088, 0.965), b = vec2(0.150, 0.835), ab = b - a; // the pockets
		float k = dot(q.xy - a, ab) / dot(ab, ab);
		if (q.z < 0.01 && k > 0.0 && k < 1.0) s = near_(s, (q.xy - a).x * ab.y / length(ab) - (q.xy - a).y * ab.x / length(ab), k * length(ab), 0.004);
		if (q.z > 0.02 && q.x > 0.040 && q.x < 0.125) s = near_(s, q.y - 0.905, q.x, 0.004);
		if (q.z < 0.0 && q.y > 0.86 && p.x > 0.0) s = near_(s, p.x - 0.024 * smoothstep(0.86, 0.885, q.y), q.y, 0.0015); // the fly
	} else if (made == 3 || made == 7) {
		float a = atan(p.x, p.z - 0.012), r = length(vec2(p.x, p.z - 0.012));
		if (!peak && made == 3) { s = near_(s, sin(a * 3.0) / 3.0 * r, p.y, 0.003); s = near_(s, p.y - 0.0475 - 0.035 * -p.z, a * 0.09, 0.0025); }
		if (made == 7) { s = near_(s, p.y - 0.044, a * 0.09, 0.003); s = near_(s, p.y - 0.110, a * 0.08, 0.003); if (r < 0.10) s = near_(s, abs(sin(a)) * r, p.y, 0.003); }
	} else if (made == 4) {
		float r = length(vec2(p.x, p.z - 0.004));
		if (p.y > 0.055) { s = near_(s, p.x, p.z, 0.003); s = near_(s, q.x - 0.062 - 0.10 * (0.125 - p.y), p.z, 0.0); }
	}
	return s;
}

void fragment() {
	vec3 c = main;
	float y = at.y - 0.941, arm = smoothstep(0.215, 0.235, abs(at.x));
	if (pattern == 1) c = mix(c, green, smoothstep(-1.0, 1.0, (0.01875 - abs(mod(at.y, 0.075) - 0.0375)) / (fwidth(at.y) + 0.0003)));
	if (pattern == 2) c = mix(c, green, max(band(y - 0.335, 0.040), band(y - 0.265, 0.008)) * (1.0 - arm));
	if (pattern == 3) {
		vec2 u = vec2(at.x / 0.075, at.y / 0.115);
		vec2 f = abs(fract(u) - 0.5);
		float e = fwidth(u.x) + fwidth(u.y), here = step(0.5, fract((floor(u.x) + floor(u.y)) * 0.5));
		float inside = smoothstep(-e, e, 0.47 - (f.x + f.y)) * (1.0 - arm) * step(0.03, y);
		c = mix(c, green, inside * mix(0.45, 1.0, here));
		vec2 g = abs(fract(u + 0.5) - 0.5);
		c = mix(c, green * 0.7 + 0.25, band(g.x + g.y - 0.5, 0.012) * (1.0 - arm) * step(0.03, y) * 0.7);
	}
	float second = step(0.5, COLOR.g);
	if (made == 9 && at.z < 0.0 && at.y < 1.475 && abs(at.x) < 0.075) { // the neck of a vest, drawn sharper than the model is
		vec3 e = (at - vec3(0.0, 1.486, -0.115)) / vec3(0.050, 0.120, 0.075);
		float d = (length(e) - 1.0) * 0.05, w = fwidth(d) + 0.0001;
		second = smoothstep(w, -w, d);
	}
	if ((made == 1 || made == 8 || made == 9) && at.z > 0.02 && at.y > 1.38 && abs(at.x) < 0.12) { // at the back a collar goes on down inside the shirt: only what stands above it is the collar
		float d = at.y - 1.477 - (at.z - 0.014) * 0.30, w = fwidth(d) + 0.0001;
		second *= smoothstep(-w, w, d);
	}
	if (made == 10 && at.z < -0.06 && abs(at.x) < 0.06 && at.y < 1.47) { // and the strings of a hood
		float d = abs(abs(at.x) - 0.0235) - 0.0030, w = fwidth(d) + 0.0001;
		second = smoothstep(w, -w, d) * step(1.300, at.y) * step(at.y, 1.450);
	}
	if (skirt && made == 8) second = max(second, band(at.y - 0.590, 0.018)); // the hem of a dress
	c = mix(c, green, second);
	c = mix(c, red, step(0.5, COLOR.r));
	c = mix(c, blue, step(0.5, COLOR.b));
	float sewn = 0.0;
	for (int i = 0; i < many; i++) {
		vec3 p = (box[i] * vec4(at, 1.0)).xyz;
		vec2 u = cell[i].xy + (p.xy * vec2(0.5, -0.5) + 0.5) * cell[i].zw;
		vec4 m = textureGrad(marks, u, dFdx(p.xy) * 0.5 * cell[i].zw, dFdy(p.xy) * 0.5 * cell[i].zw);
		float on = m.a * step(max(max(abs(p.x), abs(p.y)), abs(p.z)), 1.0);
		vec3 k = (ink[i] * m.r + vec3(0.87, 0.84, 0.76) * m.g + vec3(0.012, 0.018, 0.012) * m.b) / max(m.r + m.g + m.b, 0.01);
		c = mix(c, k * (0.88 + 0.16 * sin((at.x + at.y + at.z) * 3200.0) * smoothstep(1.2, 0.3, -VERTEX.z)), on);
		sewn = max(sewn, on);
	}
	// how the cloth is shaped: its threads, its creases, its seams with their stitches
	vec3 n = normalize(way_out);
	float far = -VERTEX.z, plain = 1.0 - sewn;
	vec4 w = weave(stuff, at, n, span);
	vec3 rise = w.xyz * deep * plain;
	float light = mix(1.0, w.w, plain);
	float shade = 1.0;
	if (folds > 0.0) {
		float much = 0.40;
		if (made == 2) much += 0.8 * exp(-pow((at.y - 0.86) / 0.07, 2.0)) + 0.6 * exp(-pow((at.y - 0.49) / 0.08, 2.0)) + 0.9 * smoothstep(0.22, 0.08, at.y);
		else if (made == 1 || made >= 8) {
			vec3 q = vec3(abs(at.x), at.yz);
			float pit = length(q - vec3(0.165, 1.33, 0.0)), elbow = length(q - vec3(0.3075, 1.163, 0.0));
			much += 0.9 * exp(-pit * pit / 0.006) + 0.8 * exp(-pow((at.y - 1.02) / 0.075, 2.0)) * (1.0 - arm) + 0.9 * exp(-elbow * elbow / 0.005);
		}
		vec4 f = weave(creases, at, n, 0.50);
		rise += f.xyz * folds * much * 2.4;
		shade = mix(1.0, clamp(f.w * 1.25, 0.6, 1.1), folds * min(much, 1.0));
	}
	if (made == 5) { // soft leather wrinkles over the knuckles
		vec4 f = weave(stuff, at * vec3(1.0, 0.6, 1.0) + 0.3, n, span * 5.0);
		rise += f.xyz * (0.25 + 0.9 * COLOR.r);
		shade *= 1.0 - (1.0 - smoothstep(0.82, 0.96, f.w)) * (0.05 + 0.18 * COLOR.r);
	}
	if (made == 10 && at.z < -0.06 && at.y > 1.300 && at.y < 1.450) { // the strings of a hood are round, and end in a knot
		float x = abs(at.x) - 0.0235;
		rise.x += second * x / 0.0030 * 0.9 * sign(at.x);
		shade *= 1.0 - 0.45 * smoothstep(0.0075, 0.0030, abs(x)) * (1.0 - second);
		shade *= mix(1.0, 0.75 + 0.25 * smoothstep(0.0, 0.5, abs(fract(at.y / 0.004 + x * 90.0) - 0.5) * 2.0), second);
	}
	vec3 s = seams(at, COLOR.g > 0.4);
	float px = max(fwidth(s.x), 1e-5);
	if (px < 0.01 && abs(s.x) < 0.02) {
		float here = smoothstep(0.004, 0.0015, px) * plain;
		float dip = exp(-pow(s.x / 0.0011, 2.0));
		shade *= 1.0 - 0.38 * dip * min(0.0016 / px, 1.0) * plain;
		if (s.z > 0.0) { // a row of stitches on each side, pulled a little into the cloth
			float d = abs(s.x) - s.z, on = smoothstep(0.0009, 0.0003, abs(d)), tick = smoothstep(0.15, 0.30, abs(fract(s.y / 0.0032) - 0.5));
			c = mix(c, mix(c * 1.25 + 0.03, c * 0.6, step(0.45, dot(c, vec3(0.33)))), on * tick * here * 0.75);
			shade *= 1.0 - 0.14 * exp(-pow(d / 0.0014, 2.0)) * here;
		}
	}
	float metal = 0.0, rough = leather ? 0.62 : 0.90;
	if (made == 8 && at.z < 0.0) { // the buttons
		for (int i = 0; i < 3; i++) {
			float r = length(at.xy - vec2(0.0, 1.382 + float(i) * 0.036));
			float e = fwidth(r) + 0.0001;
			float on = smoothstep(e, -e, r - 0.0052);
			float holes = smoothstep(e, -e, length(abs(at.xy - vec2(0.0, 1.382 + float(i) * 0.036)) - 0.0012) - 0.0006);
			c = mix(c, mix(vec3(0.80, 0.78, 0.72), vec3(0.18), holes), on);
			shade *= 1.0 - 0.35 * smoothstep(0.0085, 0.0052, r) * (1.0 - on);
			rise = mix(rise, vec3((at.xy - vec2(0.0, 1.382 + float(i) * 0.036)) / 0.0052 * 0.35 * step(0.0030, r), 0.0), on);
			light = mix(light, 1.0, on);
			rough = mix(rough, 0.30, on);
		}
	}
	if (made == 2 && COLOR.g + COLOR.b > 0.5) { // the belt: leather, with a buckle, and loops of the cloth to hold it
		rough = 0.48;
		float x = abs(at.x), up = at.y - 0.981;
		float loop = max(band(x - 0.075, 0.0055), at.z > 0.0 ? band(x, 0.0055) : 0.0);
		c = green;
		shade *= 1.0 - 0.45 * smoothstep(0.010, 0.0055, min(abs(x - 0.075), at.z > 0.0 ? x : 1.0)) * (1.0 - loop);
		shade *= 0.80 + 0.20 * smoothstep(0.0158, 0.0135, abs(up));
		if (at.z < -0.08) {
			vec2 b = abs(vec2(at.x, up)) - vec2(0.0205, 0.0145);
			float outer = max(b.x, b.y), e = fwidth(outer) + 0.0001;
			float frame = smoothstep(e, -e, outer) * smoothstep(-e, e, outer + 0.0042);
			frame = max(frame, smoothstep(e, -e, max(abs(up) - 0.0014, abs(at.x - 0.004) - 0.017)));
			c = mix(c, vec3(0.78, 0.75, 0.68), frame);
			metal = frame; rough = mix(rough, 0.26, frame); light = mix(light, 1.0, frame);
			rise = mix(rise, vec3(0.0), frame);
			shade *= 1.0 - 0.4 * smoothstep(0.004, 0.0, abs(outer)) * (1.0 - frame);
		}
		c = mix(c, main, loop); rough = mix(rough, 0.90, loop);
	}
	if (made == 3 && COLOR.g > 0.5) { // rows of stitches round the peak
		float r = length(vec2(at.x / 0.080, (at.z + 0.075) / 0.082)) * 0.081, row = abs(fract(r / 0.0095) - 0.5) * 0.0095;
		float here = smoothstep(0.0015, 0.0005, fwidth(r)) * step(0.03, r);
		shade *= 1.0 - 0.25 * smoothstep(0.0011, 0.0003, row) * here;
	}
	if (made == 3 && COLOR.g < 0.4) { // air holes
		float a = atan(at.x, at.z - 0.012);
		vec2 u = vec2((abs(fract(a * 3.0 / PI) - 0.5)) * PI / 3.0 * length(vec2(at.x, at.z - 0.012)), at.y - 0.112);
		float r = length(u), e = fwidth(r) + 0.0001;
		if (e < 0.004) { c = mix(c, c * 0.75, smoothstep(e, -e, abs(r - 0.0032) - 0.0010)); c = mix(c, vec3(0.02), smoothstep(e, -e, r - 0.0020)); }
	}
	ALBEDO = c * light * shade;
	vec3 at_x = dFdx(at), at_y = dFdy(at);
	NORMAL = tilted(NORMAL, dFdx(VERTEX), dFdy(VERTEX), vec2(dot(rise, at_x), dot(rise, at_y)));
	METALLIC = metal;
	ROUGHNESS = mix(rough + (0.5 - w.w) * (leather ? 0.35 : 0.0), 0.3, shine);
	SPECULAR = leather ? 0.32 : 0.18;
	RIM = leather ? 0.0 : 0.22;
	RIM_TINT = 0.8;
	AO = shade;
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = c * 0.06;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
