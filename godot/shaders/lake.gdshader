shader_type spatial;
render_mode diffuse_lambert;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(w - CAMERA_POSITION_WORLD), k = 1.0 / (1.0 + d * 0.03), t = TIME;
	vec2 p = w.xz;
	vec3 n = normalize(vec3((sin(p.x * 1.3 + p.y * 0.7 + t * 1.1) + sin(p.x * 2.9 - p.y * 2.1 - t * 1.7) * 0.6 + sin(p.y * 5.3 + p.x * 1.7 + t * 2.3) * 0.35) * 0.028 * k, 1.0,
		(sin(p.y * 1.1 - p.x * 0.5 + t * 0.9) + sin(p.y * 3.1 + p.x * 1.9 + t * 1.5) * 0.6) * 0.034 * k));
	ALBEDO = vec3(0.022, 0.045, 0.045);
	ROUGHNESS = 0.05 + 0.10 * sin(p.x * 0.11 + sin(p.y * 0.07) * 2.0 + t * 0.12) * sin(p.y * 0.16 - t * 0.1) * 0.5 + 0.04;
	SPECULAR = 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
