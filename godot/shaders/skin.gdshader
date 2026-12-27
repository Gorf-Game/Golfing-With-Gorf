shader_type spatial;
render_mode diffuse_burley;
// Arms, legs and bare hands. The model says where: red is warm places and knuckles, blue a nail.
uniform vec3 tone : source_color = vec3(0.8, 0.6, 0.5);
uniform float nails = 0.0;
uniform sampler2D pores : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable; // from tools/weaves.py
varying vec3 at;
varying vec3 way_out;
#include "weave.gdshaderinc"
uniform float cheeks = 0.0;
uniform float hem = 9.0; // legs are left out above this, for the same reason
uniform float sleeve = 0.0; // how much of an upper arm is under one: it is left out, or it would come through where the sleeve folds

void vertex() { at = vec3(UV, UV2.x); way_out = CUSTOM0.xyz; }

void fragment() {
	if (at.y > hem) discard;
	if (sleeve > 0.0 && dot(vec3(abs(at.x), at.yz) - vec3(0.185, 1.426, 0.0), vec3(0.4226, -0.9063, 0.0)) < sleeve) discard;
	vec3 n = normalize(way_out), c = tone;
	vec4 fine = weave(pores, at, n, 0.036), wide = weave(pores, at + 0.4, n, 0.19);
	float dark = 1.0 - clamp(dot(tone, vec3(0.3, 0.6, 0.1)) * 1.6, 0.0, 1.0);
	float blood = clamp((wide.w - 0.5) * 0.9 + (fine.w - 0.5) * 0.7 + COLOR.r * 0.75, -0.5, 1.0);
	c = mix(c, c * mix(vec3(1.08, 0.72, 0.64), vec3(0.88, 0.70, 0.64), dark), max(blood, 0.0) * 0.85);
	c = mix(c, c * vec3(0.96, 1.0, 0.93), max(-blood, 0.0));
	c *= 0.93 + 0.14 * wide.w;
	vec4 more = weave(pores, at * vec3(1.0, 0.55, 1.0) + 0.2, n, 0.075); // the skin over the knuckles lies in folds
	float nail = nails * smoothstep(0.35, 0.65, COLOR.b);
	c *= 1.0 - 0.30 * COLOR.r * nails * smoothstep(0.55, 0.30, more.w) * (1.0 - nail);
	c = mix(c, mix(tone, vec3(0.93, 0.74, 0.69), 0.45), nail);
	c *= 1.0 - 0.35 * nails * (1.0 - abs(COLOR.b * 2.0 - 1.0)) * step(0.02, COLOR.b);
	ALBEDO = c * 0.88;
	vec3 rise = (fine.xyz * 0.75 + more.xyz * (0.10 + 1.6 * COLOR.r * nails) + wide.xyz * 0.25) * (1.0 - nail);
	NORMAL = tilted(NORMAL, dFdx(VERTEX), dFdy(VERTEX), vec2(dot(rise, dFdx(at)), dot(rise, dFdy(at))));
	ROUGHNESS = mix(0.50 + 0.22 * fine.w, 0.28, nail);
	SPECULAR = 0.42;
	BACKLIGHT = tone * vec3(0.12, 0.04, 0.02);
}
