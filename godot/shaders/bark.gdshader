shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() { ALBEDO = texture(tex, UV).rgb * COLOR.rgb * 2.0; ROUGHNESS = 1.0; }
