shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Small plants made in Blender (tools/blender): colours in the corners, and in their alpha how much a part moves in the wind.
#include "course.gdshaderinc"
uniform float till = 90.0; // how far off they are drawn: they shrink into the ground before that
varying vec3 ww;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float ph = at.x * 0.7 + at.z * 0.4;
	VERTEX *= 1.0 - smoothstep(till * 0.72, till, distance(at, CAMERA_POSITION_WORLD));
	ww = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 sway = vec3(sin(TIME * 1.7 + ph + ww.x) * 0.5 + sin(TIME * 4.1 + ww.z * 5.0) * 0.25, 0.0, sin(TIME * 1.4 + ph * 1.3) * 0.4) * COLOR.a * COLOR.a * 0.055 * length(drift) * 0.3;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * sway;
	NORMAL = normalize(mix(NORMAL * sign(NORMAL.y + 0.001), vec3(0.0, 1.0, 0.0), 0.72)); // lit much like the ground they stand on
}
void fragment() {
	ALBEDO = COLOR.rgb * cloud(ww.xz);
	BACKLIGHT = ALBEDO * 0.45;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 1.0;
}
