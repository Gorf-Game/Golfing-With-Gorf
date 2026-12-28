shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Clothes, hats and hair of the bold, simple golfers: plain colours, with patterns and marks laid on where each point is at rest.
uniform vec3 main : source_color = vec3(0.5);
uniform vec3 second : source_color = vec3(1.0);
uniform int pattern = 0; // hoops, a chest band, diamonds, a slash, two-tone
uniform float chest = 1.31; // heights at rest
uniform float shoulder = 1.45;
uniform float sleeve = 0.21; // where the arms begin
uniform vec3 body = vec3(0.18, 0.13, 10.0); // half its width and depth, and how many diamonds go round it (an even number)
uniform float rough = 0.92;
uniform float metal = 0.0;
uniform float rim = 0.0;
uniform sampler2D marks : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int many = 0;
uniform mat4 box[3];
uniform vec4 cell[3];
uniform vec3 ink[3] : source_color;
varying vec3 at;

uniform float tuck = 0.0; // what is worn under a hem gives way above it, by this much
uniform float hem = 1.0;
uniform float inside = 0.3; // this far to the side

void vertex() {
	at = vec3(UV, UV2.x);
	VERTEX -= NORMAL * tuck * smoothstep(hem - 0.004, hem + 0.030, at.y) * step(abs(at.x), 0.22);
}

float band(float x, float w) { float e = fwidth(x) + 0.0004; return smoothstep(-e, e, w - abs(x)); }
float over(float x) { float e = fwidth(x) + 0.0004; return smoothstep(-e, e, x); }

void fragment() {
	if (tuck > 0.0 && at.y > hem + 0.018 && abs(at.x) < inside) discard; // nobody sees it there, unless it comes through
	vec3 c = main;
	float side = abs(at.x), arm = over(side - sleeve);
	if (pattern == 1) { float h = mix(at.y, side + 0.02, step(sleeve, side)); float e = min(fwidth(at.y) + fwidth(at.x), 0.01) + 0.0004; c = mix(c, second, smoothstep(-e, e, 0.0205 - abs(mod(h, 0.085) - 0.0425))); }
	if (pattern == 2) c = mix(c, second, max(band(at.y - chest + 0.015, 0.040), band(at.y - chest + 0.078, 0.007)) * (1.0 - arm));
	if (pattern == 3) {
		float round_ = atan(at.x / body.x, at.z / body.y) / TAU;
		vec2 u = vec2(round_ * body.z, (at.y - chest) / 0.150), f = abs(fract(u) - 0.5), g = abs(fract(u + 0.5) - 0.5);
		float e = min(fwidth(round_), fwidth(fract(round_))) * body.z + fwidth(u.y) + 0.001; // the ends meet at the back
		c = mix(c, second, smoothstep(-e, e, 0.46 - (f.x + f.y)) * (1.0 - arm) * mix(0.35, 1.0, step(0.5, fract((floor(u.x) + floor(u.y)) * 0.5))));
	}
	if (pattern == 4) { float h = at.y + at.x * 0.45 - chest; c = mix(c, second, max(band(h - 0.022, 0.036), band(h - 0.080, 0.008)) * (1.0 - arm)); }
	if (pattern == 5) { float h = at.y - chest; c = mix(c, second, max(max(over(h - 0.078), band(h - 0.056, 0.007)), arm)); }
	for (int i = 0; i < many; i++) {
		vec3 p = (box[i] * vec4(at, 1.0)).xyz;
		vec2 u = cell[i].xy + (p.xy * vec2(0.5, -0.5) + 0.5) * cell[i].zw;
		vec4 m = textureGrad(marks, u, dFdx(p.xy) * 0.5 * cell[i].zw, dFdy(p.xy) * 0.5 * cell[i].zw);
		float on = m.a * step(max(max(abs(p.x), abs(p.y)), abs(p.z)), 1.0);
		c = mix(c, (ink[i] * m.r + vec3(0.87, 0.84, 0.76) * m.g + vec3(0.012, 0.018, 0.012) * m.b) / max(m.r + m.g + m.b, 0.01), on);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.28;
	RIM = rim;
	RIM_TINT = 0.8;
}