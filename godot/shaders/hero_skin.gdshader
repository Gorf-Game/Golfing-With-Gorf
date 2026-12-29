shader_type spatial;
render_mode diffuse_lambert_wrap;
// The skin and the eyes of the bold, simple golfers.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform vec3 beard : source_color = vec3(0.1);
uniform float stubble = 0.0; // the head has where it grows in its red
uniform bool eye = false;
uniform vec3 iris : source_color = vec3(0.3);

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	if (eye) {
		float d = length(UV - vec2(0.5)), light = dot(c, vec3(0.3, 0.55, 0.15)), on = smoothstep(0.106, 0.094, d) * smoothstep(0.036, 0.046, d) * smoothstep(0.55, 0.35, light);
		c = mix(c, iris * clamp(0.55 + light * 9.0, 0.0, 1.9), on);
		ROUGHNESS = 0.12; SPECULAR = 0.5;
	} else {
		c = c * tint;
		if (stubble > 0.0) { // short hair is a shadow on the skin, also when the hair is pale
			vec3 grow = mix(c * 0.35, beard, 0.45), l = vec3(0.3, 0.55, 0.15);
			c = mix(c, grow * min(1.0, 0.66 * dot(c, l) / max(dot(grow, l), 0.001)), COLOR.r * stubble);
		}
		ROUGHNESS = 0.78; SPECULAR = 0.28; RIM = 0.12; RIM_TINT = 0.5;
	}
	ALBEDO = c;
}