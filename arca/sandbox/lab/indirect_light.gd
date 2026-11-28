extends Node
## Switchable Cycles indirect-light preview for opaque laboratory surfaces.

const LIGHT_SHADER := preload("res://arca/sandbox/lab/indirect_light.gdshader")
const MAP_ROOT := "res://arca/sandbox/lab/assets/lightmaps/"

var enabled := false
var replacements: Array[Dictionary] = []


func register_mesh(mesh: MeshInstance3D) -> void:
	var path := MAP_ROOT + String(mesh.name) + "_intact_main.exr"
	if not ResourceLoader.exists(path):
		return
	var lightmap := load(path) as Texture2D
	for index in mesh.mesh.get_surface_count():
		var base := mesh.get_surface_override_material(index) as BaseMaterial3D
		if base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var baked := ShaderMaterial.new()
		baked.shader = LIGHT_SHADER
		baked.set_shader_parameter("tint", base.albedo_color)
		baked.set_shader_parameter("roughness_factor", base.roughness)
		baked.set_shader_parameter("metallic_factor", base.metallic)
		baked.set_shader_parameter("textured", base.albedo_texture != null)
		baked.set_shader_parameter("albedo_map", base.albedo_texture)
		baked.set_shader_parameter("has_orm", base is ORMMaterial3D)
		if base is ORMMaterial3D:
			baked.set_shader_parameter("orm_map", base.orm_texture)
			baked.set_shader_parameter("normal_map", base.normal_texture)
		if base.emission_enabled:
			baked.set_shader_parameter("emission_color", base.emission)
			baked.set_shader_parameter("emission_strength", base.emission_energy_multiplier)
		baked.set_shader_parameter("lightmap", lightmap)
		replacements.append({"mesh": mesh, "surface": index, "base": base, "baked": baked})


func set_enabled(value: bool) -> void:
	if enabled == value or replacements.is_empty():
		return
	enabled = value
	for replacement: Dictionary in replacements:
		replacement.mesh.set_surface_override_material(replacement.surface,
			replacement.baked if enabled else replacement.base)
