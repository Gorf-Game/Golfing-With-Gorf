shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, alpha_to_coverage;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 sun_dir;
uniform float turned = 0.0; // 1 where the leaves have changed colour: they take the tree's own
uniform float bloom = 0.0; // 1 where the bush is all flowers, 2 for a tree in blossom
uniform float edge = 0.0; // squares seen this much from the side are left out, where one would notice them
uniform float frost = 0.0;
instance uniform float gone = 1e6; // from this far on a simpler tree stands in its place (World._plants)
varying vec3 ww;
varying vec3 own;
varying vec3 vn;
void vertex() {
	own = VERTEX;
	vec3 at = MODEL_MATRIX[3].xyz;
	float ph = at.x * 0.7 + at.z * 0.4, r = min(VERTEX.y * 0.28, 1.6);
	VERTEX.x += (sin(TIME * 1.1 + ph + VERTEX.y * 0.35) * 0.035 + sin(TIME * 3.3 + VERTEX.x * 2.7 + VERTEX.z * 3.1) * 0.016) * r;
	VERTEX.z += sin(TIME * 0.9 + ph * 1.3 + VERTEX.y * 0.3) * 0.03 * r;
	ww = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vn = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (distance(at, CAMERA_POSITION_WORLD) >= gone) VERTEX = vec3(0.0, -5000.0, 0.0);
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec2 tx = UV * 512.0;
	float lod = 0.5 * log2(max(1.0, max(dot(dFdx(tx), dFdx(tx)), dot(dFdy(tx), dFdy(tx)))));
	vec3 view = normalize(ww - CAMERA_POSITION_WORLD);
	ALBEDO = t.rgb * COLOR.rgb * 2.0 * (1.0 + vec3(0.85, 0.75, 0.3) * pow(max(dot(view, sun_dir), 0.0), 3.0));
	if (turned > 0.0) ALBEDO = COLOR.rgb * clamp(0.30 + dot(t.rgb, vec3(0.3, 0.6, 0.1)) * 5.0, 0.3, 1.5) * (1.0 + vec3(1.1, 0.7, 0.2) * pow(max(dot(view, sun_dir), 0.0), 3.0));
	if (bloom > 0.0) { // flowers in the tree's own colour, with some leaves between them
		float l = dot(t.rgb, vec3(0.3, 0.6, 0.1));
		float leafy = step(bloom < 0.9 ? 0.50 : 0.80, fract(sin(dot(floor(own * 5.0), vec3(12.98, 78.23, 37.7))) * 43758.5));
		ALBEDO = mix(COLOR.rgb * clamp(0.45 + l * 3.5, 0.45, 1.25), vec3(0.09, 0.17, 0.05) * clamp(0.4 + l * 4.0, 0.4, 1.4), leafy);
	}
	if (frost > 0.0) ALBEDO = mix(ALBEDO, vec3(0.44, 0.49, 0.53), frost * clamp((INV_VIEW_MATRIX * vec4(vn, 0.0)).y * 0.40 + 0.18, 0.0, 0.6));
	BACKLIGHT = ALBEDO * vec3(0.72, 0.66, 0.38); // the sun shines through them, warmer than it came
	ALPHA = t.a * (1.0 + lod * 0.2);
	if (edge > 0.0) ALPHA *= smoothstep(edge * 0.5, edge, abs(dot(normalize(cross(dFdx(ww), dFdy(ww))), view)));
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	NORMAL = normalize(vn);
	ROUGHNESS = 1.0;
}
