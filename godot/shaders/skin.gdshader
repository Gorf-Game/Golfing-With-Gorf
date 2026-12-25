shader_type spatial;
render_mode diffuse_lambert_wrap;
// Faces, arms, legs and bare hands. The model says where: red is lips and warm places, green where a beard grows, blue the lashes and the line of the mouth, or a nail.
uniform vec3 tone : source_color = vec3(0.8, 0.6, 0.5);
uniform vec3 beard : source_color = vec3(0.1);
uniform float stubble = 0.0;
uniform float nails = 0.0;
varying vec3 at;

float hs(vec3 p) { return fract(sin(dot(p, vec3(12.98, 78.23, 37.7))) * 43758.5); }

void vertex() { at = vec3(UV, UV2.x); }

void fragment() {
	vec3 c = tone;
	vec3 warm = mix(tone * vec3(1.02, 0.66, 0.62), vec3(0.55, 0.16, 0.13), 0.22);
	c = mix(c, warm, COLOR.r * 0.8);
	float dots = hs(floor(at * 1400.0));
	c = mix(c, beard, COLOR.g * stubble * (0.35 + 0.45 * dots) * smoothstep(4.0, 1.0, -VERTEX.z * 0.6) + COLOR.g * stubble * 0.12);
	c = mix(c, nails > 0.5 ? mix(tone, vec3(0.95, 0.80, 0.76), 0.45) : tone * vec3(0.16, 0.10, 0.09), COLOR.b * (nails > 0.5 ? 1.0 : 0.85));
	c *= 0.97 + 0.06 * hs(floor(at * 700.0));
	ALBEDO = c * 0.90;
	ROUGHNESS = nails > 0.5 && COLOR.b > 0.5 ? 0.35 : mix(0.58, 0.40, COLOR.r);
	SPECULAR = 0.35;
	BACKLIGHT = tone * vec3(0.16, 0.05, 0.03);
}
