shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Hair and beards. Under a hat it is pressed flat inside the crown.
uniform vec3 tint : source_color = vec3(0.2);
uniform float pressed = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
	const vec3 mid = vec3(0.0, 0.030, 0.012), size = vec3(0.0865, 0.101, 0.1035);
	float n = length((VERTEX - mid) / size), under = smoothstep(-0.010, 0.004, VERTEX.y - 0.040 + VERTEX.z * 0.035) * pressed;
	VERTEX = mix(VERTEX, mid + (VERTEX - mid) * min(1.0, 0.985 / n), under);
}

void fragment() {
	float s = sin(at.x * 900.0 + 14.0 * sin(at.y * 30.0 + at.z * 21.0)) * 0.5 + 0.5;
	float near = smoothstep(2.5, 0.4, -VERTEX.z);
	ALBEDO = tint * mix(1.0, 0.72 + 0.5 * s, near);
	ROUGHNESS = 0.50;
	SPECULAR = 0.35;
	RIM = 0.35;
	RIM_TINT = 0.7;
	BACKLIGHT = tint * 0.15;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
