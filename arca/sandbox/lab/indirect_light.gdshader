shader_type spatial;

uniform vec4 tint : source_color = vec4(1.0);
uniform bool textured = false;
uniform bool has_orm = false;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform float roughness_factor = 0.5;
uniform float metallic_factor = 0.0;
uniform vec4 emission_color : source_color = vec4(0.0);
uniform float emission_strength = 0.0;
uniform float indirect_strength = 0.18;

void fragment() {
	ALBEDO = tint.rgb;
	if (textured) {
		ALBEDO *= texture(albedo_map, UV).rgb;
	}
	if (has_orm) {
		vec3 orm = texture(orm_map, UV).rgb;
		AO = orm.r;
		ROUGHNESS = orm.g;
		METALLIC = orm.b;
		NORMAL_MAP = texture(normal_map, UV).rgb;
		NORMAL_MAP_DEPTH = 0.8;
	} else {
		ROUGHNESS = roughness_factor;
		METALLIC = metallic_factor;
	}
	EMISSION = emission_color.rgb * emission_strength;
	if (indirect_strength > 0.0) {
		EMISSION += ALBEDO * (1.0 - METALLIC) * texture(lightmap, UV2).rgb * indirect_strength;
	}
}
