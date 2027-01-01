shader_type sky;
render_mode use_half_res_pass; // the heaped clouds, which are soft anyway, are worked out for one dot in four
uniform vec3 sun_dir;
// the colours: low down, half way and overhead, the glow round the sun, and the clouds in shade and in sun
uniform vec3 low = vec3(0.74, 0.70, 0.60);
uniform vec3 mid = vec3(0.34, 0.53, 0.74);
uniform vec3 top = vec3(0.11, 0.26, 0.52);
uniform vec3 glow = vec3(0.5, 0.32, 0.13);
uniform vec3 shaded = vec3(0.36, 0.41, 0.50);
uniform vec3 sunlit = vec3(0.80, 0.62, 0.40);
uniform vec3 earth = vec3(0.11, 0.14, 0.055);
uniform float clouds = 0.665; // less for more of them
uniform float day = 1.0; // how bright high wisps and far haze are. Less than 1 is night: sun_dir is then the moon, and there are stars
uniform vec3 dusk_dir = vec3(0.0, 0.0, -1.0); // by night: where the sun has gone down, and what it has left there
uniform vec3 ember = vec3(0.0);
uniform float aurora = 0.0; // northern lights
global uniform float passed; // TIME itself would have the light from the whole sky worked out again every frame
uniform int steps = 60;
uniform sampler2D heaps : repeat_enable, filter_linear_mipmap; // see tools/textures.py
uniform sampler3D lumps : repeat_enable, filter_linear;
const float LOW = 900.0; // the flat undersides of the clouds, metres up
const float TALL = 750.0;

// How thick the cloud is here: h runs from the underside, 0, to the highest top, 1. Heap says how near a cloud is: far below 0 where the sky is clear.
float thick(vec2 q, float h, float lod, out float heap) {
	vec2 w = q + passed * vec2(3.6, 1.8);
	float d = textureLod(heaps, w / 9000.0, lod + 2.0).r - clouds - 0.28 * h * h;
	heap = d;
	if (d < -0.24) return 0.0;
	vec3 p = vec3(w.x, h * TALL, w.y);
	d += (textureLod(lumps, p / 1500.0, 0.0).r - 0.50) * 0.42;
	if (d > -0.08 && d < 0.30) d += (textureLod(lumps, p / 430.0, 0.0).r - 0.50) * 0.15 * clamp(1.6 - lod * 0.5, 0.0, 1.0);
	return clamp(d * 7.0, 0.0, 1.0) * smoothstep(0.0, 0.10, h);
}

// The heaped clouds, walked through from below: their light, and how much of the sky behind still shows.
// Even steps, close together: fewer of them moved about from dot to dot leave the edges in speckles and stripes.
vec4 heaped(vec3 v, float y, float s, bool cube) {
	int many = cube ? 5 : steps;
	float up = y + 0.035, len = TALL / up / float(many), clear = 1.0; // the ground curves away, so none are endlessly far
	float lod = clamp(log2(LOW / up / 5200.0 / (y + 0.25)), 0.0, 5.0);
	vec3 lit = vec3(0.0);
	float sunny = 0.0, heap = 0.0, other;
	bool worked = false;
	for (int i = 0; i < many && clear > 0.03; i++) {
		if (heap < -0.36 && (i & 1) == 1 && !cube) continue; // nothing near: every other step will do
		float h = (float(i) + 0.5) / float(many);
		vec2 q = v.xz * (LOW + TALL * h) / up;
		float d = thick(q, h, lod, heap);
		if (d <= 0.0) { worked = false; continue; }
		if (!worked || cube) { // the light through the cloud changes slowly: once for two steps
			float shade = thick(q + sun_dir.xz * 170.0, h + 0.10, lod + 0.5, other) + 0.7 * thick(q + sun_dir.xz * 420.0, h + 0.24, lod + 1.0, other);
			sunny = exp(-shade * 1.8);
			worked = true;
		} else worked = false;
		vec3 col = mix(shaded * vec3(0.66, 0.72, 0.80), shaded + vec3(0.14, 0.15, 0.17), h) + sunlit * sunny * (0.60 + 0.55 * h) * (1.0 + 2.2 * pow(s, 10.0)); // grey below, bright on top, with a shining rim near the sun
		float gone = exp(-d * min(len, 120.0) * 0.022);
		lit += clear * (1.0 - gone) * col;
		clear *= gone;
	}
	return vec4(lit, clear);
}

// Northern lights: folded curtains, green at the hem and violet above, walked through from below. Each is where a slowly changing field crosses the middle.
vec3 curtains(vec3 v, float y, bool cube, float start) {
	vec3 sum = vec3(0.0);
	int many = cube ? 8 : steps / 2;
	float t = passed;
	for (int i = 0; i < many; i++) {
		float h = (float(i) + start) / float(many);
		vec2 q = v.xz * (1.0 + 0.85 * h) / (y + 0.10) + vec2(0.3, 0.9);
		q += (vec2(textureLod(lumps, vec3(q * 0.11, t * 0.0021), 0.0).r, textureLod(lumps, vec3(q.yx * 0.11 + 0.37, t * 0.0017), 0.0).r) - 0.5) * 2.6;
		float field = textureLod(lumps, vec3(q * vec2(0.050, 0.125), 0.2 + t * 0.0009), 0.0).r - 0.5;
		float fold = exp(-abs(field) * mix(11.0, 34.0, smoothstep(0.06, 0.5, y))), rays = 0.45 + 1.1 * textureLod(lumps, vec3(q * vec2(0.9, 0.35), t * 0.006), 0.0).r;
		float strong = smoothstep(0.40, 0.66, textureLod(lumps, vec3(q * 0.045 + 0.5, 0.7 + t * 0.0013), 0.0).r);
		vec3 hue = mix(mix(vec3(0.16, 1.0, 0.42), vec3(0.06, 0.62, 0.62), smoothstep(0.10, 0.45, h)), vec3(0.44, 0.16, 0.72), smoothstep(0.35, 0.95, h));
		sum += hue * fold * rays * strong * smoothstep(0.0, 0.06, h) * exp(-h * 2.3);
	}
	return sum * aurora * 3.4 / float(many) * smoothstep(0.05, 0.28, y);
}

void sky() {
	vec3 v = EYEDIR;
	float y = max(v.y, 0.0), s = max(dot(v, sun_dir), 0.0);
	bool night = day < 0.99;
	if (AT_HALF_RES_PASS) {
		vec4 h = y > 0.010 ? heaped(v, y, s, AT_CUBEMAP_PASS) : vec4(0.0, 0.0, 0.0, 1.0);
		if (aurora > 0.0 && y > 0.03) h.rgb += curtains(v, y, AT_CUBEMAP_PASS, AT_CUBEMAP_PASS ? 0.5 : fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))))) * h.a;
		COLOR = h.rgb; ALPHA = h.a;
	} else {
	vec3 c = mix(mix(low, mid, smoothstep(0.0, 0.26, y)), top, smoothstep(0.18, 0.95, y));
	c *= mix(vec3(1.0), vec3(0.70, 0.84, 1.0), smoothstep(0.03, 0.40, y)); // a deeper blue away from the haze
	vec3 haze = c;
	if (night) {
		float side = max(0.5 + 0.5 * dot(normalize(v.xz + vec2(1e-5)), normalize(dusk_dir.xz)), 0.0); // (never below 0, or pow has no answer)
		c += ember * (pow(side, 5.0) * exp(-y * 7.5) + 0.22 * pow(side, 2.0) * exp(-y * 3.0) * vec3(0.8, 0.5, 1.1));
		haze = c;
		c += glow * (pow(s, 9.0) * 0.35 + pow(s, 260.0) * 0.8);
		if (!AT_CUBEMAP_PASS) {
			vec3 a = abs(v); // stars: one at most in each square of the sides of a cube
			vec2 f = a.y > a.x && a.y > a.z ? v.xz / v.y : a.x > a.z ? v.yz / v.x + 7.0 : v.xy / v.z + 13.0;
			for (int k = 0; k < 2; k++) {
				vec2 g = f * (k == 0 ? 46.0 : 110.0), i = floor(g), o = fract(g) - 0.5;
				vec3 r = fract(sin(vec3(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)), dot(i, vec2(419.2, 371.9)))) * 43758.5);
				float px = length(fwidth(g)) < 0.5 ? max(length(fwidth(g)) * 0.75, 0.02) : 0.3;
				c += mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.70), r.z) * step(0.80, r.x) * (k == 0 ? 0.9 : 0.35) * (0.35 + pow(r.z, 6.0)) * (0.8 + 0.2 * sin(passed * 2.0 + r.y * 40.0)) * smoothstep(px, 0.0, length(o - (r.yz - 0.5) * 0.7)) * smoothstep(0.03, 0.30, y);
			}
			float disc = smoothstep(0.99975, 0.99982, s); // the moon, with its seas
			c = mix(c, vec3(1.9, 1.85, 1.65) * (0.72 + 0.5 * textureLod(lumps, v * 14.0, 0.0).r), disc);
		}
	} else {
	c += glow * (pow(s, 5.0) * 0.70 + pow(s, 28.0) * 0.60) + vec3(1.0, 0.82, 0.55) * (pow(s, 120.0) * 0.45 + pow(s, 900.0) * 1.1); // the glow gathers towards the sun
	if (!AT_CUBEMAP_PASS) c += vec3(9.0, 7.6, 5.4) * smoothstep(0.99955, 0.99990, s);
	}
	if (y > 0.015) {
		// high wisps
		vec2 p = v.xz / (y + 0.10) * 0.11 + passed * 0.00015;
		float w = textureLod(heaps, p, 1.0 + 0.12 / (y + 0.05)).b * 0.75 + textureLod(heaps, p * 3.1, 1.0 + 0.12 / (y + 0.05)).b * 0.25;
		c = mix(c, (vec3(0.95, 0.90, 0.82) + vec3(0.25, 0.14, 0.03) * pow(s, 5.0)) * day, smoothstep(0.50, 0.95, w) * 0.5 * smoothstep(0.02, 0.25, y));
		vec3 lit = HALF_RES_COLOR.rgb;
		float clear = HALF_RES_COLOR.a;
		float far = smoothstep(0.02, 0.20, y);
		vec3 cl = lit + c * clear;
		c = mix(c, mix(mix(haze, vec3(0.72, 0.70, 0.66) * day, 0.3) * (1.0 - clear) + c * clear, cl, far), smoothstep(0.015, 0.07, y));
	}
	if (v.y < 0.0) c = mix(c, earth, smoothstep(0.0, -0.08, v.y));
	COLOR = c;
	}
}
