shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, alpha_to_coverage;
// Bare twigs, on the same squares that carry the leaves in summer. Far off they thin out, and the branches are left.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float frost = 0.0;
varying vec3 vn;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float ph = at.x * 0.7 + at.z * 0.4, r = min(VERTEX.y * 0.28, 1.6);
	VERTEX.x += sin(TIME * 1.1 + ph + VERTEX.y * 0.35) * 0.014 * r;
	VERTEX.z += sin(TIME * 0.9 + ph * 1.3 + VERTEX.y * 0.3) * 0.012 * r;
	vn = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * COLOR.rgb * 2.0;
	ALBEDO = mix(ALBEDO, vec3(0.52, 0.57, 0.61), frost * clamp((INV_VIEW_MATRIX * vec4(vn, 0.0)).y * 0.25 + 0.20, 0.0, 0.45));
	vec2 tx = UV * 256.0;
	float lod = 0.5 * log2(max(1.0, max(dot(dFdx(tx), dFdx(tx)), dot(dFdy(tx), dFdy(tx)))));
	ALPHA = t.a * (1.0 + lod * 0.45);
	ALPHA_SCISSOR_THRESHOLD = 0.40;
	NORMAL = normalize(vn);
	ROUGHNESS = 1.0;
}
