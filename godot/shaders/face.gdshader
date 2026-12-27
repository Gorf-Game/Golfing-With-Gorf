shader_type spatial;
render_mode diffuse_burley, sss_mode_skin;
// A head. Everybody shares one map: red the lips, green eyebrows and lashes, blue where the blood shows, alpha the line of the mouth. The other map says where a beard grows.
uniform vec3 tone : source_color = vec3(0.8, 0.6, 0.5);
uniform vec3 beard : source_color = vec3(0.1);
uniform vec3 brow : source_color = vec3(0.1);
uniform float stubble = 0.0;
uniform float brows = 1.0;
uniform float age = 0.0; // how deep the lines are
uniform int grown = 0; // a beard over it: 1 all of it, 2 a goatee, 3 a moustache. The skin under it is dark with roots, so nothing pale shows through
uniform sampler2D lines : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable; // red and green: how steeply the skin rises, blue: how light it is there; from tools/face_paint.py
uniform sampler2D pores : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; // from tools/weaves.py
uniform sampler2D map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D hairs : hint_default_black, filter_linear_mipmap, repeat_disable;
varying vec3 rest;
varying float up;
varying vec3 at;
varying vec3 way_out;
#include "weave.gdshaderinc"

float hs(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float ns(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hs(i), hs(i + vec3(1, 0, 0)), f.x), mix(hs(i + vec3(0, 1, 0)), hs(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hs(i + vec3(0, 0, 1)), hs(i + vec3(1, 0, 1)), f.x), mix(hs(i + vec3(0, 1, 1)), hs(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

uniform float woman = 0.0; // a slimmer neck
uniform float cheeks = 0.0; // -1 thin, 1 round
// How far the cheeks and what is under the chin stand out, going round the head by a and up by y.
float plump(float a, float y) {
	vec2 side = vec2((abs(a) - 0.85) / 0.42, (y + 0.050) / 0.030), under_ = vec2(a / 0.9, (y + 0.108) / 0.022);
	float neck = smoothstep(-0.090, -0.130, y);
	return -0.005 * woman * neck + cheeks * (cheeks > 0.0 ? 0.0115 * exp(-dot(side, side)) + 0.015 * exp(-dot(under_, under_)) * (1.0 - neck) + 0.011 * neck : 0.0060 * exp(-dot(side, side)) + 0.002 * exp(-dot(under_, under_)) + 0.005 * neck);
}

// How far round the head a point is, from the middle of the face. Not from UV: at the back that runs through the whole face from one side to the other.
float round_(vec3 p) { return atan(p.x, 0.012 - p.z); }

void vertex() {
	rest = vec3(UV.x * 0.27, UV.y * -0.24, UV2.x); // not VERTEX, which moves as the golfer does
	at = vec3(UV2.y, -UV.y * 0.24, UV2.x);
	up = NORMAL.y;
	way_out = vec3(at.x, max(at.y - 0.03, 0.0) * 1.2, at.z - 0.012); // near enough: a head is round
	if (COLOR.r < 0.2) VERTEX += NORMAL * plump(round_(at), 0.08 - UV.y * 0.24);
}

void fragment() {
	float front = smoothstep(1.74, 1.60, abs(round_(at))); // the maps stop behind the ears
	vec4 m = texture(map, UV) * front;
	vec3 grow = texture(hairs, UV).rgb * front;
	float dark = 1.0 - clamp(dot(tone, vec3(0.3, 0.6, 0.1)) * 1.6, 0.0, 1.0);
	vec3 c = tone;
	vec3 n = normalize(way_out);
	vec4 fine = weave(pores, at, n, 0.030), wide = weave(pores, at + 0.4, n, 0.17);
	// blotches, then the blood under the skin
	c *= 0.90 + 0.20 * wide.w;
	c = mix(c, c * vec3(1.06, 0.88, 0.83), clamp((fine.w - 0.42) * 1.6, 0.0, 1.0) * (0.55 + m.b));
	c = mix(c, c * mix(vec3(1.10, 0.66, 0.60), vec3(0.95, 0.72, 0.66), dark), m.b * (0.55 + 0.45 * wide.w));
	c *= mix(vec3(1.0), vec3(1.02, 0.99, 0.92), smoothstep(0.30, 0.18, UV.y) * 0.8); // the forehead is yellower,
	c *= mix(vec3(1.0), vec3(0.95, 0.97, 0.98), smoothstep(0.55, 0.68, UV.y) * smoothstep(0.95, 0.8, UV.y) * 0.6); // the jaw greyer
	float spot = ns(at * 330.0 + 3.0) * ns(at * 90.0); // a few freckles
	c = mix(c, c * vec3(0.72, 0.55, 0.45), smoothstep(0.62, 0.74, spot) * 0.7);
	vec3 line = texture(lines, UV).rgb;
	if (COLOR.r < 0.02) c *= mix(1.0, line.b * 1.1, (0.30 + 0.70 * age) * front);
	vec3 lip = mix(tone * vec3(0.93, 0.56, 0.54), vec3(0.42, 0.15, 0.13), 0.18);
	c = mix(c, lip * (0.90 + 0.16 * ns(vec3(rest.x * 900.0, rest.y * 160.0, 0.0))), m.r * 0.80);
	c = mix(c, tone * vec3(0.20, 0.10, 0.09), m.a * 0.75);
	float dots = smoothstep(0.55, 0.80, hs(floor(rest * 1700.0)));
	c = mix(c, mix(c, beard, 0.75), grow.r * stubble * (0.30 + 0.45 * dots));
	float root = grown == 1 ? grow.r : grown == 2 ? grow.g : grown == 3 ? grow.b : 0.0;
	c = mix(c, mix(beard * 0.55, c, 0.12), smoothstep(0.10, 0.55, root * (0.75 + 0.5 * hs(floor(at * 900.0)))) * 0.92);
	c = mix(c, brow, clamp(m.g * brows * 1.15, 0.0, 0.95));
	c *= 0.90;
	c = mix(c, vec3(0.10, 0.02, 0.02), smoothstep(0.15, 0.55, COLOR.r)); // inside the mouth
	ALBEDO = c;
	vec3 rise = fine.xyz * (0.9 + 1.2 * m.b) * (1.0 - m.r) + wide.xyz * 0.3;
	vec2 slope = (line.rg * 2.0 - 1.0) * (0.35 + 0.65 * age) * step(0.01, line.b) * front;
	vec2 d = vec2(dot(rise, dFdx(at)), dot(rise, dFdy(at)));
	d += vec2(dot(slope, dFdx(UV) * vec2(0.27, -0.24)), dot(slope, dFdy(UV) * vec2(0.27, -0.24)));
	d *= 1.0 - smoothstep(0.01, 0.08, COLOR.r); // the maps stop at the lips
	NORMAL = tilted(NORMAL, dFdx(VERTEX), dFdy(VERTEX), d);
	ROUGHNESS = mix(mix(0.50, 0.40, max(m.b, smoothstep(0.32, 0.22, UV.y) * 0.6)) + 0.20 * fine.w, 0.36, m.r);
	SPECULAR = 0.46 * (1.0 - m.a) * (1.0 - smoothstep(0.05, 0.40, COLOR.r)) * (1.0 - smoothstep(0.1, 0.5, root));
	vec2 lips_ = vec2(at.x / 0.030, (at.y + 0.142) / 0.0075); // the edge of the lower lip that faces up, in the gap: no light gets in there
	float inner = max(smoothstep(0.0, 0.22, COLOR.r), smoothstep(0.70, 0.90, up) * smoothstep(1.2, 0.8, length(lips_)) * step(at.z, -0.04) * 0.92);
	AO = 1.0 - inner;
	AO_LIGHT_AFFECT = 1.0;
	SSS_STRENGTH = 0.22 * (1.0 - inner);
	BACKLIGHT = tone * vec3(0.10, 0.03, 0.02) * (1.0 - inner);
}
