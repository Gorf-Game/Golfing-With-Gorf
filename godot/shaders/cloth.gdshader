shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Clothes, hats, gloves and shoes. The model says which of the four colours goes where.
uniform vec3 main : source_color = vec3(0.5);
uniform vec3 red : source_color = vec3(1.0);
uniform vec3 green : source_color = vec3(1.0);
uniform vec3 blue : source_color = vec3(1.0);
uniform int pattern = 0; // hoops, a band across the chest, or diamonds, in the green colour
uniform float knit = 0.0; // 0 is a fine weave, 1 wool, 2 leather
uniform float shine = 0.0;
// Up to three marks of a brand, each laid on where its own box says; see Brand in scripts/brand.gd.
uniform sampler2D marks : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int many = 0;
uniform mat4 box[3];
uniform vec4 cell[3]; // which part of the picture
uniform vec3 ink[3] : source_color;
varying vec3 at;
uniform float belly = 0.0; // for tops and trousers: -1 slim, 1 heavy
uniform vec3 lean = vec3(0.0, 1.0, 0.0); // which way the trunk goes

void vertex() {
	at = vec3(UV, UV2.x);
	if (belly != 0.0) { // rounder at the waist, most of all in front
		float wide = at.y > 1.09 ? 0.125 : 0.080, up = (at.y - 1.09) / wide; // it hangs a little over the belt
		float out_ = belly * (1.0 - smoothstep(0.17, 0.23, abs(at.x))) * exp(-up * up) * (belly > 0.0 ? mix(0.020, 0.085, smoothstep(0.03, -0.10, at.z)) : 0.008);
		VERTEX += NORMAL * out_;
		NORMAL = normalize(NORMAL + lean * out_ * 2.0 * up / wide);
	}
}

float hs(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
float band(float x, float w) { float e = fwidth(x) + 0.0005; return smoothstep(-e, e, w - abs(x)); }

void fragment() {
	vec3 c = main;
	float y = at.y - 0.941, arm = smoothstep(0.215, 0.235, abs(at.x));
	if (pattern == 1) c = mix(c, green, band(fract(at.y / 0.075) - 0.5, 0.25));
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
	c = mix(c, green, step(0.5, COLOR.g));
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
	// the threads, faded out before they get too fine to draw
	float far = -VERTEX.z;
	vec2 w = vec2(abs(NORMAL.x) > 2.0 ? at.z : at.x + at.z, at.y);
	if (knit < 1.5) {
		float size = mix(2600.0, 700.0, knit);
		vec2 t = w * size;
		float weave = knit > 0.5 ? abs(sin(t.x + 0.9 * abs(sin(t.y * 0.8)))) : 0.5 + 0.5 * sin(t.x) * sin(t.y);
		c *= mix(1.0, mix(0.90, 0.80, knit) + mix(0.15, 0.30, knit) * weave, smoothstep(mix(0.9, 2.5, knit), 0.25, far) * (1.0 - sewn));
	} else c *= 0.97 + 0.06 * hs(floor(w * 900.0));
	ALBEDO = c;
	ROUGHNESS = mix(knit > 1.5 ? 0.55 : 0.92, 0.3, shine);
	SPECULAR = knit > 1.5 ? 0.4 : 0.2;
	RIM = knit > 1.5 ? 0.0 : 0.25;
	RIM_TINT = 0.8;
	BACKLIGHT = c * 0.06;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
