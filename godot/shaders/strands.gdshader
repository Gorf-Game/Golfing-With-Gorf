shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// Hair and beards: thin ribbons from tools/hair.py, each with a few dozen hairs drawn on it. TANGENT runs along the hair.
// COLOR: red differs from ribbon to ribbon, green is how high it lies, blue runs from root to tip.
uniform vec3 tint : source_color = vec3(0.2, 0.12, 0.08);
uniform float pressed = 0.0; // 1 under a hat, a half under a visor: nothing sticks out through it
uniform vec3 room = vec3(0.0885, 0.1025, 0.1110); // half the size of the inside of the hat, round (0, 0.030, 0.009)
uniform float inside = 0.072; // above this nothing is seen of the hair
uniform int beard = 0; // 1 all of it, 2 a goatee, 3 a moustache
uniform sampler2D hairs : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable; // red: tone of each hair, green: how high it lies
varying vec3 rest;

// Pushes hair in under a hat, or under the band of a visor.
vec3 tucked(vec3 p) {
	const vec3 MIDDLE = vec3(0.0, 0.030, 0.009);
	float much = smoothstep(0.014, 0.042, p.y) * (pressed > 0.7 ? 1.0 : smoothstep(0.100, 0.080, p.y));
	return mix(p, MIDDLE + (p - MIDDLE) / max(1.0, length((p - MIDDLE) / room)), much * step(0.1, pressed));
}
varying vec3 along;
varying float shift;

uniform float cheeks = 0.0; // -1 thin, 1 round
// How far the cheeks and what is under the chin stand out, going round the head by a and up by y.
float plump(float a, float y) {
	vec2 side = vec2((abs(a) - 0.85) / 0.42, (y + 0.050) / 0.030), under_ = vec2(a / 0.9, (y + 0.108) / 0.022);
	float neck = smoothstep(-0.090, -0.130, y);
	return cheeks * (cheeks > 0.0 ? 0.0115 * exp(-dot(side, side)) + 0.015 * exp(-dot(under_, under_)) * (1.0 - neck) + 0.011 * neck : 0.0060 * exp(-dot(side, side)) + 0.002 * exp(-dot(under_, under_)) + 0.005 * neck);
}

uniform vec3 tie = vec3(0.0); // where a tail is tied together; UV2 says how loose each point of it is
uniform vec3 hang = vec3(0.0, -1.0, 0.0); // and which way it hangs, as the head sees it: down the back, however the head is bent

vec3 turned(vec3 p, vec3 axis, float a) { return p * cos(a) + cross(axis, p) * sin(a) + axis * dot(axis, p) * (1.0 - cos(a)); }

void vertex() {
	rest = VERTEX;
	if (beard == 0 && UV2.x > 0.0 && hang.y > -0.9999) {
		vec3 axis = normalize(cross(vec3(0.0, -1.0, 0.0), hang));
		float a = min(acos(clamp(-hang.y, -1.0, 1.0)), 1.7) * UV2.x;
		VERTEX = tie + turned(VERTEX - tie, axis, a);
		NORMAL = turned(NORMAL, axis, a);
		TANGENT = turned(TANGENT, axis, a);
	}
	if (beard > 0) VERTEX += NORMAL * plump(atan(rest.x, 0.012 - rest.z), rest.y);
	along = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
	if ((beard == 2 && UV2.x < 0.5) || (beard == 3 && UV2.y < 0.5)) VERTEX = vec3(0.0); // folded away
	VERTEX = tucked(VERTEX);
	// further away there are fewer ribbons, see Figure._thinner: the rest are wider
	float far = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	float wider = 0.0007 * smoothstep(4.0, 7.0, far) + 0.0012 * smoothstep(9.0, 14.0, far) + 0.0022 * smoothstep(20.0, 30.0, far);
	VERTEX += normalize(cross(NORMAL, TANGENT) + 1e-5) * wider * (VERTEX_ID % 2 == 0 ? 1.0 : -1.0);
}

void fragment() {
	if (pressed > 0.7 && rest.y > inside) discard; // inside the hat
	vec4 h = texture(hairs, UV);
	// far away the drawn hairs melt together: keep as much of them as there was
	ALPHA = clamp(h.a * (1.0 + 0.35 * textureQueryLod(hairs, UV).x), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(hairs, 0));
	float tone = h.r * 0.75 + COLOR.r * 0.25;
	vec3 c = tint * mix(beard > 0 ? 0.70 : 0.50, beard > 0 ? 1.20 : 1.30, tone);
	c = mix(c, c * vec3(1.18, 1.08, 0.95), COLOR.b * COLOR.b * 0.6); // the sun bleaches the tips
	float deep = mix(beard > 0 ? 0.62 : 0.40, 1.0, smoothstep(0.0, 0.75, COLOR.g * 0.65 + h.g * 0.35)) * mix(0.70, 1.0, smoothstep(0.0, 0.35, COLOR.b));
	ALBEDO = c * deep;
	AO = deep;
	shift = h.r - 0.5 + (COLOR.r - 0.5) * 0.5;
	ROUGHNESS = 0.8;
	SPECULAR = 0.05;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

float band(vec3 t, vec3 h, float e) {
	float d = dot(t, h);
	return smoothstep(-1.0, 0.0, d) * pow(sqrt(max(0.0, 1.0 - d * d)), e);
}

void light() {
	float att = mix(ATTENUATION, 1.0, 0.25); // some light gets through hair
	vec3 t = normalize(along + 1e-4);
	float nl = dot(NORMAL, LIGHT);
	float across = sqrt(max(0.0, 1.0 - pow(dot(t, LIGHT), 2.0)));
	float wrap = clamp(nl * 0.7 + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += wrap * mix(0.55, 1.0, across) * att * LIGHT_COLOR / PI;
	// two soft bands: a faint white one off the outside of each hair, and a wider one in its own colour from within
	vec3 h = normalize(LIGHT + VIEW);
	float seen = clamp(nl * 0.8 + 0.2, 0.0, 1.0) * att;
	float a = band(normalize(t + NORMAL * (-0.10 + shift * 0.30)), h, 90.0);
	float b = band(normalize(t + NORMAL * (0.14 + shift * 0.45)), h, 16.0);
	float through = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 6.0) * ATTENUATION * 0.5; // sun from behind
	SPECULAR_LIGHT += (vec3(0.022) * a + ALBEDO * b * 0.42) * seen * LIGHT_COLOR + ALBEDO * through * LIGHT_COLOR;
}
