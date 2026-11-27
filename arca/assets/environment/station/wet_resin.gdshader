shader_type spatial;
render_mode cull_back, shadows_disabled;

uniform vec4 resin_tint : source_color = vec4(0.18, 0.21, 0.22, 1.0);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 patch = UV * 2.0 - 1.0;
	float variation = clamp((texture(grain, UV * 0.35).r - 0.94) / 0.06, 0.0, 1.0);
	float edge = length(patch) + (variation - 0.5) * 0.38;
	float film = 1.0 - smoothstep(0.63, 0.96, edge);
	float pool = 1.0 - smoothstep(0.30, 0.73, edge);
	ALBEDO = resin_tint.rgb * mix(0.93, 0.61, pool);
	ROUGHNESS = mix(0.49, 0.14, pool);
	SPECULAR = 0.5;
	ALPHA = film;
}
