shader_type spatial;
render_mode cull_disabled;
// Hair and beards, drawn as a stack of thin layers: a strand is there up to its own length. Each layer is one instance.
uniform vec3 tint : source_color = vec3(0.2, 0.12, 0.08);
uniform float pressed = 0.0; // 1 under a hat, a half under a visor: nothing sticks out through it
uniform vec3 room = vec3(0.0885, 0.1025, 0.1110); // half the size of the inside of the hat, round (0, 0.030, 0.009)
uniform float inside = 0.072; // above this nothing is seen of the hair
uniform float len = 0.006;
uniform float layers = 12.0;
uniform float under = 0.0; // 1: only fills in below the loose hair of shaders/strands.gdshader, so its shadow is let off
uniform vec3 whorl = vec3(0.0, 0.10, 0.030); // the strands run away from here,
uniform vec3 axis = vec3(0.0, 1.0, 0.0); // round this line
uniform float curl = 0.0;
uniform int beard = 0; // which part of the map: 1 all of it, 2 a goatee, 3 a moustache; nought is hair on the head
uniform sampler2D hairs : hint_default_black, filter_linear_mipmap, repeat_disable;
varying vec3 rest;

// Pushes hair in under a hat, or under the band of a visor.
vec3 tucked(vec3 p) {
	const vec3 MIDDLE = vec3(0.0, 0.030, 0.009);
	float much = smoothstep(0.014, 0.042, p.y) * (pressed > 0.7 ? 1.0 : smoothstep(0.100, 0.080, p.y));
	return mix(p, MIDDLE + (p - MIDDLE) / max(1.0, length((p - MIDDLE) / room)), much * step(0.1, pressed));
}
varying float layer;
varying vec3 way;

float hs(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y); }

uniform float cheeks = 0.0; // -1 thin, 1 round
// How far the cheeks and what is under the chin stand out, going round the head by a and up by y.
float plump(float a, float y) {
	vec2 side = vec2((abs(a) - 0.85) / 0.42, (y + 0.050) / 0.030), under_ = vec2(a / 0.9, (y + 0.108) / 0.022);
	float neck = smoothstep(-0.090, -0.130, y);
	return cheeks * (cheeks > 0.0 ? 0.0115 * exp(-dot(side, side)) + 0.015 * exp(-dot(under_, under_)) * (1.0 - neck) + 0.011 * neck : 0.0060 * exp(-dot(side, side)) + 0.002 * exp(-dot(under_, under_)) + 0.005 * neck);
}

void vertex() {
	rest = beard > 0 ? VERTEX : vec3(UV, UV2.x);
	if (beard > 0) VERTEX += NORMAL * plump(atan(rest.x, 0.012 - rest.z), rest.y);
	layer = (float(INSTANCE_ID) + 0.5) / layers;
	vec3 out_ = rest - whorl;
	vec3 along = beard > 0 ? vec3(0.0, -1.0, -0.15) : normalize(out_ - axis * dot(out_, axis) * 0.2) - axis * 0.35;
	along = normalize(along - NORMAL * dot(along, NORMAL) + 1e-4);
	way = (MODEL_NORMAL_MATRIX * along);
	way = (VIEW_MATRIX * vec4(way, 0.0)).xyz;
	VERTEX += NORMAL * (layer * len - 0.0005) + along * layer * layer * len * (beard > 0 ? 0.9 : 0.8);
	VERTEX = tucked(VERTEX);
}

void fragment() {
	if (pressed > 0.7 && rest.y > inside) discard; // inside the hat
	vec3 d = rest - whorl;
	vec3 e1 = normalize(cross(axis, vec3(0.13, 0.21, 0.97))), e2 = cross(axis, e1);
	float a = atan(dot(d, e2), dot(d, e1)), run = length(d);
	float height, tone, much = 1.0;
	if (beard > 0) {
		vec2 q = vec2(rest.x * 1.0 + rest.z * 0.7 * sign(rest.x), rest.y) + vec2(0.0, layer * len * 0.9);
		q.x += 0.0012 * (ns(q * 260.0) - 0.5) * layer;
		vec2 s = vec2(q.x * 1700.0, q.y * 520.0);
		height = ns(s) * 0.75 + hs(floor(s)) * 0.35;
		tone = ns(s * vec2(1.0, 0.4) + 9.0);
		vec3 m = texture(hairs, UV).rgb;
		much = (beard == 1 ? m.r : beard == 2 ? m.g : m.b);
		height *= smoothstep(0.05, 0.75, much);
		if (much < 0.08) discard;
	} else {
		a += curl * 0.10 * sin(run * 260.0 + 5.0 * ns(vec2(a * 9.0, run * 40.0))) + 0.05 * (ns(vec2(a * 6.0, run * 30.0)) - 0.5);
		float girth = max(length(d - axis * dot(d, axis)), 0.012);
		// three sizes of locks; the finest is one strand
		float lock = ns(vec2(a * 14.0, run * 22.0)), wisp = ns(vec2(a * 55.0, run * 30.0)), strand = ns(vec2(a * 0.085 * 2600.0 * mix(1.0, girth / 0.085, 0.0), run * 45.0));
		height = 0.42 * strand + 0.34 * wisp + 0.40 * lock;
		tone = 0.6 * strand + 0.4 * wisp;
		if (len < 0.003) { // cropped: no locks, only stubs
			vec2 q = vec2(a * 0.085, run) * vec2(1500.0, 900.0);
			height = 0.35 + 0.75 * hs(floor(q)); tone = hs(floor(q) + 5.0) * 0.8;
		}
	}
	if (beard == 0) { height *= mix(0.25, 1.0, COLOR.r); if (hs(floor(vec2(a * 0.085, run) * 1300.0)) > COLOR.r * 1.6 + 0.12) discard; } // the edge thins out
	if (layer > 0.09 && height < layer * (beard > 0 ? 0.95 : 0.98)) discard;
	vec3 c = tint * mix(0.45, 1.30, tone) * mix(0.55, 1.08, sqrt(layer));
	if (under > 0.5) c = tint * mix(0.65, 1.05, tone);
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.10;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

void light() {
	float att = mix(ATTENUATION, 1.0, under * 0.55);
	float wrap = clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0);
	DIFFUSE_LIGHT += wrap * att * LIGHT_COLOR / PI;
	// light on strands: brightest across them
	vec3 t = normalize(way + 1e-4);
	float s = sqrt(max(0.0, 1.0 - pow(dot(t, normalize(LIGHT + VIEW)), 2.0)));
	float lit = clamp(dot(NORMAL, LIGHT) + 0.2, 0.0, 1.0) * ATTENUATION * layer;
	SPECULAR_LIGHT += ((len < 0.003 ? 0.15 : 1.0) * (pow(s, 140.0) * 0.045 + pow(s, 22.0) * 0.35 * ALBEDO)) * lit * LIGHT_COLOR;
}
