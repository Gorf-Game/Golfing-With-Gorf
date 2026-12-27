shader_type spatial;
render_mode diffuse_lambert, ambient_light_disabled;
#include "course.gdshaderinc"
// The mirror is a picture of the course taken from under the water (see World._mirror). Without it, on low graphics, the lake shows the sky.
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float mirrored = 0.0;
uniform vec4 crop = vec4(0.0, 0.0, 1.0, 1.0); // the part of the screen that the picture covers
uniform float blow = 2.0;
uniform vec3 sun_dir;
uniform vec4 rings[16]; // x, z, age, size
uniform vec4 fish[6]; // x, z, which way, how long. Less than 0 long: a golden one
varying vec3 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float bed(vec2 q) {
	vec2 u = (q - CORNER) / CELL, f = fract(u);
	ivec2 i = ivec2(floor(u));
	return mix(mix(texelFetch(heights, i, 0).r, texelFetch(heights, i + ivec2(1, 0), 0).r, f.x), mix(texelFetch(heights, i + ivec2(0, 1), 0).r, texelFetch(heights, i + ivec2(1, 1), 0).r, f.x), f.y);
}

// The slope of the rings spreading from whatever fell in, and the foam in the middle of the big ones.
vec3 spread(vec2 q, float px) {
	vec3 o = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		vec4 g = rings[i];
		if (g.w == 0.0) continue;
		vec2 d = q - g.xy;
		float r = length(d) + 0.0001, c = 0.55 + 0.75 * g.w, front = c * g.z;
		if (r > front + 1.0) continue;
		float k = 6.2832 / (0.16 + 0.50 * g.w);
		float wide = 0.10 + front * 0.32, e = (r - front * 0.72) / wide;
		float a = 0.42 * min(1.0, 0.35 + g.w) * exp(-e * e) * exp(-g.z * 0.42 / (0.4 + g.w)) * clamp(1.6 - px * k * 0.5, 0.0, 1.0);
		o.xy += d / r * cos((r - front) * k) * a;
		if (g.w > 0.4) o.z += (1.0 - smoothstep(0.2, 1.0, r / (g.w * (0.35 + g.z * 0.55)))) * exp(-g.z * 1.1) * smoothstep(0.25, 0.75, ns(q * 9.0 + g.z) * 0.6 + ns(q * 23.0) * 0.4 + 0.35 * exp(-g.z * 2.0));
	}
	return o;
}

void fragment() {
	vec2 q = w.xz, go = normalize(drift + vec2(0.001));
	vec3 to = CAMERA_POSITION_WORLD - w;
	float ds = length(to);
	to /= ds;
	float deep = max(WATER - bed(q), 0.0);
	// three sizes of ripple, driven by the wind, with calm patches between the gusts
	vec2 a = texture(ripples, q / 7.3 - go * TIME * 0.045).xy + texture(ripples, q.yx / 4.1 - go.yx * TIME * 0.07).xy - 1.0;
	vec2 b = texture(ripples, q / 1.35 - go * TIME * 0.21).xy - 0.5;
	float gust = smoothstep(0.30, 0.75, ns(q / 21.0 - go * TIME * 0.12)), chop = clamp(blow / 4.5, 0.12, 1.0);
	float calm = smoothstep(0.0, 0.5, deep);
	vec2 s = (a * 0.13 + b * 0.13 * exp(-ds * 0.03)) * chop * mix(0.35, 1.0, gust) * mix(0.4, 1.0, calm);
	vec3 hit = spread(q, 0.7 * min(length(dFdx(q)) + length(dFdy(q)), 4.0 * length(dFdx(q))));
	s += hit.xy;
	vec3 n = normalize(vec3(s.x, 1.0, s.y));
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(n, to), 0.0), 5.0);
	vec3 r = reflect(-to, n);
	r.y = abs(r.y);
	// low graphics: a sky of the right colours. Otherwise the picture, pushed about by the ripples
	vec3 look = mix(vec3(0.62, 0.58, 0.48), vec3(0.22, 0.36, 0.52), smoothstep(0.0, 0.5, r.y));
	if (mirrored > 0.5) {
		vec2 push = s * vec2(0.9, 1.6) / (1.0 + ds * 0.012);
		vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (VIEW_MATRIX * vec4(push.x, 0.0, push.y, 0.0)).xz * vec2(1.0, -1.0) * 0.55;
		look = textureLod(mirror, clamp((uv - crop.xy) / crop.zw, vec2(0.002), vec2(0.998)), 0.0).rgb;
	}
	vec3 under = mix(vec3(0.125, 0.105, 0.055), vec3(0.012, 0.030, 0.026), 1.0 - exp(-deep * 2.2)) * cloud(q);
	if (ds < 45.0) for (int i = 0; i < 6; i++) { // fish, not far down
		vec2 d = q - fish[i].xy + s * 0.5;
		float len = abs(fish[i].w);
		if (len == 0.0 || dot(d, d) > len * len) continue;
		vec2 e = vec2(dot(d, vec2(cos(fish[i].z), sin(fish[i].z))), dot(d, vec2(-sin(fish[i].z), cos(fish[i].z)))) / len; // along it from the middle, and across
		e.y += 0.05 * sin(e.x * 7.0 + TIME * 7.0 + float(i)) * smoothstep(0.3, -0.6, e.x);
		float along = pow(abs(e.x - 0.08) / 0.42, 2.4), body = along < 1.0 ? 0.115 * sqrt(1.0 - along) : -0.1, tail = abs(e.x + 0.42) < 0.08 ? 0.03 + 0.9 * max(0.0, -0.36 - e.x) : -0.1;
		float on = 1.0 - smoothstep(-0.03, 0.035, abs(e.y) - max(body, tail));
		vec3 c = fish[i].w < 0.0 ? mix(vec3(0.30, 0.095, 0.022), vec3(0.32, 0.26, 0.19), smoothstep(0.52, 0.60, ns(e * 7.0 + float(i) * 9.0))) : vec3(0.075, 0.072, 0.040) * (0.75 + 0.5 * smoothstep(0.02, 0.09, abs(e.y)));
		under = mix(under, c, on * 0.9);
		f *= 1.0 - 0.45 * on; // a little clearer than it would really be, or you would hardly ever see one from the bank
	}
	float edge = smoothstep(0.0, 0.05, deep + (ns(q * 5.0 + TIME * 0.2) - 0.5) * 0.03);
	ALBEDO = under * (1.0 - f) * mix(0.6, 1.0, edge);
	EMISSION = look * f * edge + under * 0.10;
	ALBEDO = mix(ALBEDO, vec3(0.80, 0.84, 0.85), min(hit.z, 0.9));
	if (frost > 0.0) { // a rim of thin ice along the bank
		float ice = frost * (1.0 - smoothstep(0.10, 0.34, deep + (ns(q * 0.6) - 0.5) * 0.30 + (ns(q * 3.7) - 0.5) * 0.08));
		ALBEDO = mix(ALBEDO, vec3(0.42, 0.48, 0.52) * (0.8 + 0.4 * ns(q * vec2(7.0, 19.0))), ice * 0.75);
		EMISSION *= 1.0 - 0.6 * ice;
	}
	ROUGHNESS = 0.09;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	if ((CAMERA_VISIBLE_LAYERS & (1u << 19u)) == 0u) { // the small picture from above (see Spot): the mirror is not made for it, so plain blue
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(0.16, 0.25, 0.27), vec3(0.075, 0.165, 0.225), smoothstep(0.0, 1.2, deep));
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}
