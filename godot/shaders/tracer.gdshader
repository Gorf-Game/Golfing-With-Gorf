shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// What a perfect shot's line has round it: a faint blue glow, and little stars that twinkle. Built by Main._draw_glow.
uniform vec3 blue : source_color = vec3(.22, .56, 1.);
varying float star;

void vertex() { star = UV2.x; }

void fragment() {
	float glow = pow(max(1. - abs(UV.y), 0.), 2.2);
	vec2 p = abs(UV);
	float r = length(UV);
	float points = max(0., 1. - r) * (.02 / (p.x * p.y + .02)); // four thin points
	float a = mix(glow, points, star);
	ALBEDO = mix(blue, vec3(.86, .95, 1.), star * smoothstep(.45, .0, r));
	ALPHA = clamp(a * COLOR.a, 0., 1.);
}
