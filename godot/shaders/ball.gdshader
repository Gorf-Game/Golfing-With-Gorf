shader_type spatial;
// A golf ball: dimples when you are near enough to see them, and a line to show how it turns.
const float DIMPLES = 336.0;
varying vec3 p;

void vertex() { p = normalize(VERTEX); }

void fragment() {
	vec3 o = normalize(p), n = o;
	float far = length(VERTEX), shade = 1.0;
	if (far < 5.0) {
		// dimples sit on a spiral from pole to pole; find the nearest
		float best = -1.0;
		vec3 mid = o;
		float row = (1.0 - o.y) * 0.5 * DIMPLES;
		for (int i = max(0, int(row) - 32); i < min(int(DIMPLES), int(row) + 33); i++) {
			float y = 1.0 - (float(i) + 0.5) * 2.0 / DIMPLES, a = float(i) * 2.399963, r = sqrt(1.0 - y * y);
			vec3 c = vec3(cos(a) * r, y, sin(a) * r);
			float d = dot(c, o);
			if (d > best) { best = d; mid = c; }
		}
		float away = acos(clamp(best, -1.0, 1.0)) / 0.098, show = 1.0 - smoothstep(2.0, 5.0, far);
		float dip = 1.0 - smoothstep(0.55, 1.0, away);
		n = normalize(o + (o - mid) * -3.2 * dip * show);
		shade = 1.0 - 0.14 * dip * show;
	}
	float line = 1.0 - smoothstep(0.035, 0.05, abs(o.x));
	line *= 1.0 - smoothstep(0.55, 0.6, abs(o.z)) * step(o.y, 2.0);
	line *= step(0.0, o.y);
	ALBEDO = mix(vec3(0.90, 0.90, 0.88), vec3(0.62, 0.06, 0.05), line) * shade;
	ROUGHNESS = 0.32;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
}
