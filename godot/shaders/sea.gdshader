shader_type spatial;
render_mode diffuse_lambert, ambient_light_disabled;
// The open sea (scripts/far.gd), or a river. COLOR.r: metres from the shore, in hundreds. On a river, COLOR.gb: which way it runs, COLOR.a: how white it is.
#include "course.gdshaderinc"
#include "rings.gdshaderinc"
uniform sampler2D ripples : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir;
uniform vec3 low; // the sky low down, and higher
uniform vec3 mid;
uniform vec3 shoal = vec3(0.10, 0.17, 0.15); // the water where you see the bottom, and out where you do not
uniform vec3 depths = vec3(0.018, 0.045, 0.062);
uniform float river = 0.0;
varying vec3 w;
// Foam drawn out along the current.
float threads(vec2 q, vec2 go) {
	vec2 u = go * 0.9;
	return (ns(q * 1.1) + ns((q + u) * 1.1) + ns((q + u * 2.0) * 1.1) + ns((q + u * 3.0) * 1.1)) * 0.25 * 0.6 + (ns(q * 2.9) + ns((q + u * 0.4) * 2.9) + ns((q + u * 0.8) * 2.9)) * 0.1333;
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = w.xz, go = normalize(drift + vec2(0.001));
	// what is carried along by a river goes with it for a while and then starts again, by two turns, so that bends do not tear it
	float beat = 3.0, t1 = fract(TIME / beat), t2 = fract(TIME / beat + 0.5), turn = abs(t1 * 2.0 - 1.0), pace = 2.8 + 2.5 * COLOR.a;
	vec2 run = normalize(COLOR.gb * 2.0 - 1.0 + vec2(0.0001));
	vec2 q1 = q - run * pace * beat * (t1 - 0.5), q2 = q - run * pace * beat * (t2 - 0.5) + 31.7;
	vec3 to = CAMERA_POSITION_WORLD - w;
	float ds = length(to), d = COLOR.r * 100.0;
	to /= ds;
	// swell, waves and ripples. The small ones are gone before they could shimmer
	vec2 s = (texture(ripples, q / 61.0 - go * TIME * 0.030).xy - 0.5) * 0.30 + (texture(ripples, q.yx / 19.0 - go.yx * TIME * 0.055).xy - 0.5) * 0.34 * exp(-ds * 0.0012)
		+ (texture(ripples, q / 5.3 - go * TIME * 0.12).xy - 0.5) * 0.30 * exp(-ds * 0.006);
	if (river > 0.5) {
		vec2 a = (texture(ripples, q1 / 9.0).xy - 0.5) * 0.22 + (texture(ripples, q1.yx / 3.1).xy - 0.5) * 0.34 * exp(-ds * 0.008), b = (texture(ripples, q2 / 9.0).xy - 0.5) * 0.22 + (texture(ripples, q2.yx / 3.1).xy - 0.5) * 0.34 * exp(-ds * 0.008);
		s = mix(a, b, turn) * (1.6 + 1.2 * COLOR.a);
	} else
	s *= mix(0.45, 1.0, smoothstep(0.0, 25.0, d));
	vec3 hit = spread(q, 0.7 * (length(dFdx(q)) + length(dFdy(q))));
	s += hit.xy;
	vec3 n = normalize(vec3(s.x, 1.0, s.y));
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(n, to), 0.0), 5.0);
	f *= mix(1.0, 0.62, smoothstep(60.0, 900.0, ds)); // far off you look at the fronts of the waves, not along them
	vec3 r = reflect(-to, n);
	vec3 look = mix(low, mid, smoothstep(0.0, 0.42, abs(r.y))) * 0.92;
	vec3 under = mix(shoal, depths, 1.0 - exp(-d * 0.035)) * (0.85 + 0.3 * ns(q / 140.0));
	// the waves coming in: each a line along the shore that steepens, breaks and spreads out as lace
	float swell = d / 15.0 + TIME * 0.11 + ns(q / 34.0) * 1.3 + ns(q / 4.5) * 0.16 + ns(q * 1.4) * 0.05, crest = fract(swell), id = floor(swell);
	float lace = ns(q * 0.9 + id * 3.0) * 0.5 + ns(q * 2.7) * 0.3 + ns(q * 7.0) * 0.2;
	float high = smoothstep(46.0, 14.0, d + 20.0 * (hs(vec2(id, 4.0)) - 0.5)) * smoothstep(0.30, 0.55, ns(q / 48.0 + id * 5.0));
	float front = smoothstep(0.90, 0.97, crest) * (1.0 - smoothstep(0.985, 1.0, crest));
	float trail = smoothstep(0.30, 0.95, crest) * (1.0 - smoothstep(0.975, 1.0, crest)) * smoothstep(0.52, 0.72, lace);
	float foam = high * max(front * smoothstep(0.25, 0.5, lace), trail * 0.75);
	foam = max(foam, (1.0 - smoothstep(1.0, 5.5 + 2.0 * sin(TIME * 0.5 + ns(q / 20.0) * 6.0), d)) * smoothstep(0.35, 0.62, lace) * 0.9);
	foam = max(foam, smoothstep(0.80, 0.90, ns(q / vec2(4.0, 1.6) - go * TIME * 0.2) * 0.5 + ns(q * 1.1) * 0.3 + ns(q / 45.0) * 0.2) * 0.45 * smoothstep(40.0, 90.0, d) * exp(-ds * 0.004)); // white horses
	if (river > 0.5) {
		float quick = smoothstep(0.52, 0.72, ns(q / 60.0) * 0.7 + ns(q / 23.0 + 4.0) * 0.3) * 0.24 + 0.05 + 0.55 * COLOR.a + 0.10 * (1.0 - smoothstep(1.0, 6.0, d)); // here it breaks over stones
		foam = smoothstep(0.80 - quick, 0.98 - quick, mix(threads(q1, run), threads(q2, run), turn) * 1.18) * (0.85 - 0.35 * smoothstep(60.0, 400.0, ds) * (1.0 - COLOR.a));
		high = 0.0;
	}
	foam = clamp(max(foam, hit.z), 0.0, 0.95);
	under *= 1.0 + 0.7 * high * smoothstep(0.65, 0.92, crest); // light through the rising wave
	float shade = cloud(q);
	ALBEDO = mix(under * (1.0 - f) * shade, vec3(0.80, 0.84, 0.85) * shade, foam);
	EMISSION = (look * f + under * 0.22) * (1.0 - foam) + foam * vec3(0.10, 0.12, 0.13);
	ROUGHNESS = mix(0.16, 1.0, foam);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	if ((CAMERA_VISIBLE_LAYERS & (1u << 19u)) == 0u) { // the small picture from above, as for the lakes
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(0.16, 0.25, 0.27), vec3(0.075, 0.165, 0.225), smoothstep(0.0, 25.0, d));
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}
