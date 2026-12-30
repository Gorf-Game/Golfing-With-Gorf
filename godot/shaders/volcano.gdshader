shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// A mountain far across the sea (tools/blender/sakura.py). Its own haze, deeper towards its foot, as the fog of the course would hide it.
uniform vec3 haze = vec3(0.7, 0.76, 0.8);
uniform vec3 sun_dir = vec3(-0.6, 0.5, 0.4);
varying float up;
varying vec3 n;
void vertex() { up = VERTEX.y; n = normalize(NORMAL); }
void fragment() {
	float lit = clamp(dot(normalize(n), sun_dir), 0.0, 1.0);
	vec3 c = COLOR.rgb * (vec3(0.42, 0.50, 0.66) + vec3(1.05, 0.88, 0.70) * lit);
	ALBEDO = mix(c, haze * vec3(0.80, 0.90, 1.04), mix(0.96, 0.34, smoothstep(0.10, 0.66, up)));
}
