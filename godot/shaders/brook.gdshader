shader_type spatial;
render_mode diffuse_lambert;
// Running water. UV: metres along the stream and metres across from its middle. UV2: how fast it runs, and half its width.
#include "course.gdshaderinc"
#include "rings.gdshaderinc"
uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stones : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float deep = 0.5;
varying vec3 w;
varying vec2 way; // which way it runs here
varying float falling; // 1 where it drops
varying float froth; // 1 at the foot of a fall
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = COLOR.rg * 2.0 - 1.0;
	froth = COLOR.b;
	falling = 1.0 - COLOR.a;
}

// The ripples carried along: x downstream, y across.
vec2 wave(vec2 p, vec2 size, float pace) { return texture(ripples, (p - vec2(pace * TIME, 0.0)) / size).xy - 0.5; }
float lace(vec2 p) { // foam: threads drawn out along the current
	float a = ns(p * vec2(1.5, 7.0)), b = ns(p * vec2(4.0, 19.0) + 7.0);
	return smoothstep(0.62, 0.95, a * 0.62 + b * 0.5);
}
void fragment() {
	vec2 q = w.xz, p = UV;
	vec3 to = CAMERA_POSITION_WORLD - w;
	float ds = length(to), pace = UV2.x, in_ = UV2.y - abs(p.y); // how far from the side
	to /= ds;
	p.y += 0.10 * sin(p.x * 0.9) + 0.05 * sin(p.x * 2.3 + 1.0);
	float shoal = smoothstep(0.50, 0.78, ns(vec2(p.x * 0.13, 2.0)) + 0.35 * smoothstep(1.0, 2.2, pace)) ; // here it is shallow, and breaks over the stones
	float depth = deep * smoothstep(-0.05, 1.0, in_) * mix(1.0, 0.45, shoal);
	float hard = (0.5 + 0.5 * smoothstep(0.0, 0.7, in_)) * (0.55 + 0.45 * pace);
	vec2 s = wave(p, vec2(2.6, 1.1), pace * 0.9) * 0.55 + wave(p.xy + 3.7, vec2(1.15, 0.50), pace * 1.25) * 0.45 + wave(p + 9.1, vec2(0.45, 0.24), pace * 1.6) * 0.45 * exp(-ds * 0.07);
	s *= hard * mix(0.55, 1.35, shoal) * exp(-ds * 0.006);
	s += texture(ripples, vec2(p.x, abs(p.y)) / vec2(3.1, 0.8) + vec2(0.0, TIME * 0.05)).xy * 0.10 - 0.05;
	vec3 hit = spread(q, 0.7 * (length(dFdx(q)) + length(dFdy(q))));
	vec2 slope = way * s.x + vec2(-way.y, way.x) * s.y + hit.xy;
	vec3 up = normalize(vec3(slope.x, 1.0, slope.y));
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(up, to), 0.0), 5.0);
	// the bed, seen through the moving surface
	vec2 bend = q - to.xz / max(to.y, 0.25) * depth * 0.6 + slope * depth * 0.9;
	vec4 peb = texture(stones, bend / 0.9), big = texture(stones, bend.yx / 2.7 + 0.3);
	vec3 bed = mix(peb.rgb, big.rgb, 0.45) * vec3(0.72, 0.66, 0.46) * (0.55 + 0.6 * peb.a);
	float sun = pow(1.0 - abs(texture(ripples, bend / 1.3 + TIME * 0.05).x + texture(ripples, bend.yx / 1.1 - TIME * 0.06).x - 1.0), 14.0); // light gathered by the ripples
	bed *= 0.85 + 0.9 * sun * exp(-depth * 1.5);
	vec3 under = mix(vec3(0.030, 0.042, 0.022), bed, exp(-depth * vec3(2.6, 2.1, 2.8)));
	float lines = lace(p - vec2(pace * TIME, 0.0)) * (shoal * 0.85 + 0.10 * smoothstep(1.2, 2.5, pace)) + lace(vec2(p.x * 0.8 - pace * 0.6 * TIME, p.y * 1.4)) * 0.45 * (1.0 - smoothstep(0.0, 0.22, in_));
	// flecks that ride along, which show how it runs
	vec2 r = vec2(p.x - pace * 0.92 * TIME, p.y) / vec2(0.55, 0.22), c = floor(r), o = fract(r) - 0.5 - (vec2(hs(c), hs(c + 9.0)) - 0.5) * 0.6;
	lines = max(lines, step(0.90, hs(c + 3.0)) * (1.0 - smoothstep(0.03, 0.10, length(o * vec2(0.55, 0.22)) * 2.6)) * 0.7 * exp(-ds * 0.05));
	vec3 geo = normalize(cross(dFdy(w), dFdx(w)));
	geo *= sign(geo.y);
	float drop = falling > 0.001 ? falling : smoothstep(0.22, 0.60, 1.0 - geo.y), veil = 1.0; // over a little fall it is white, in strands
	if (drop > 0.0) {
		veil = ns(vec2(UV.y * 5.0, UV.x * 0.45 - TIME * 2.6)) * 0.45 + ns(vec2(UV.y * 13.0 + 4.0, UV.x * 0.9 - TIME * 4.4)) * 0.35 + ns(vec2(UV.y * 29.0, UV.x * 2.0 - TIME * 6.0)) * 0.20;
		lines = max(lines, drop * mix(0.30, 1.0, smoothstep(0.28, 0.58, veil)));
		veil = mix(1.0, 0.62 + 0.62 * veil, drop);
	}
	if (froth > 0.0) lines = max(lines, froth * smoothstep(0.75 - 0.6 * froth, 1.0 - 0.45 * froth, ns(vec2(p.x * 2.2 - TIME * 1.5, p.y * 2.6)) * 0.55 + ns(vec2(p.x * 5.5 - TIME * 2.6, p.y * 6.5 + TIME * 0.4)) * 0.45));
	float foam = clamp(max(lines, hit.z), 0.0, 0.9);
	ALBEDO = mix(under * (1.0 - f), vec3(0.72, 0.77, 0.78) * veil, foam) * cloud(q);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(up, vec3(way.x, 0.5, way.y), drop * 0.6), 0.0)).xyz);
	ROUGHNESS = mix(0.07, 0.8, foam);
	SPECULAR = 0.5;
}
