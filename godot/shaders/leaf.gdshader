shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// A leaf on the wind: each one tumbles about its own axis at its own speed.
void vertex() {
	float r = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453), t = TIME * (2.0 + 5.0 * r) + r * 40.0;
	vec3 k = normalize(vec3(r - 0.5, 0.4, fract(r * 7.3) - 0.5));
	float c = cos(t), s = sin(t);
	VERTEX = VERTEX * c + cross(k, VERTEX) * s + k * dot(k, VERTEX) * (1.0 - c);
	NORMAL = NORMAL * c + cross(k, NORMAL) * s + k * dot(k, NORMAL) * (1.0 - c);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	BACKLIGHT = COLOR.rgb * 0.5;
	ROUGHNESS = 1.0;
}
