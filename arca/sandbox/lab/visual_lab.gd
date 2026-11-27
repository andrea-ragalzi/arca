extends "res://arca/raptor_room.gd"
## Playable baseline for the laboratory experiments.

const LAB_ROOT := "res://arca/sandbox/lab/"
const INDIRECT_LIGHT := preload("res://arca/sandbox/lab/indirect_light.gd")
const STATION_ENV := preload("res://arca/assets/environment/atmosphere/station_interior.tres")

var layout: Dictionary
var geometry: Node3D
var indirect_light := INDIRECT_LIGHT.new()


func _ready() -> void:
	layout = JSON.parse_string(FileAccess.get_file_as_string(LAB_ROOT + "lab_layout.json"))
	var model := load(LAB_ROOT + "assets/visual_lab.glb") as PackedScene
	geometry = model.instantiate()
	geometry.name = "Laboratory"
	add_child(indirect_light)
	_apply_materials()
	for child: Node in get_children():
		if child == player or child == enemy or child == $NavigationRegion3D:
			continue
		if child is VisualInstance3D or child is Label3D or child is StaticBody3D:
			child.hide()
		if child is StaticBody3D:
			child.collision_layer = 0
			child.collision_mask = 0
	$WorldEnvironment.environment = STATION_ENV
	add_child(geometry)
	var colliders := Node3D.new()
	colliders.name = "LabColliders"
	add_child(colliders)
	_build_collision(colliders)
	_bake_navigation(colliders)
	_build_lights()
	player.position = _vec3(layout.markers.spawn)
	player.player_input.camera_base.rotation.y = float(layout.markers.spawn_yaw)
	enemy.position = _vec3(layout.markers.raptor_spawn) + Vector3(2.5, 0, 0)
	super._ready()
	hud.get_node("Frame/Subtitle").text = "CONTINUITY STATION   /   VISUAL SANDBOX"
	hud.get_node("Frame/Tag").text = "LABORATORY\nBASELINE"
	hud.set_status("Explore the service corridor and research laboratory.")

	_update_lighting_label()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1 or event.keycode == KEY_F2:
			set_indirect_light(event.keycode == KEY_F2)
			get_viewport().set_input_as_handled()


func set_indirect_light(value: bool) -> void:
	indirect_light.set_enabled(value)
	_update_lighting_label()


func _update_lighting_label() -> void:
	if indirect_light.replacements.is_empty():
		return
	var lighting := "BAKED INDIRECT" if indirect_light.enabled else "BASELINE"
	hud.get_node("Frame/Tag").text = "LABORATORY  /  %s\nF1 BASELINE   F2 INDIRECT" % lighting


func _apply_materials() -> void:
	var materials: Dictionary = {}
	for name: String in layout.materials:
		materials[name] = _make_material(name, layout.materials[name])
	for mesh: MeshInstance3D in geometry.find_children("*", "MeshInstance3D", true, false):
		for index in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(index)
			mesh.set_surface_override_material(index, materials[source.resource_name.trim_prefix("Export_")])
		indirect_light.register_mesh(mesh)
		if mesh.name == &"LabAbandoned" or mesh.name.begins_with("Broken") or mesh.name.begins_with("Loose"):
			mesh.hide()
		if mesh.name in [&"WaterCorridor", &"WaterPuddle"]:
			mesh.hide()


func _make_material(name: String, spec: Dictionary) -> BaseMaterial3D:
	var material: BaseMaterial3D
	if spec.textures != null:
		var folder := LAB_ROOT + "textures/" + String(spec.textures) + "/"
		var pbr := ORMMaterial3D.new()
		pbr.albedo_texture = load(folder + "albedo.jpg")
		pbr.orm_texture = load(folder + "orm.png")
		pbr.normal_enabled = true
		pbr.normal_texture = load(folder + "normal.png")
		pbr.normal_scale = 0.8
		pbr.ao_enabled = true
		if ResourceLoader.exists(folder + "albedo_cutout.png"):
			pbr.albedo_texture = load(folder + "albedo_cutout.png")
			pbr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			pbr.alpha_scissor_threshold = 0.5
		material = pbr
	else:
		material = StandardMaterial3D.new()
		material.roughness = float(spec.roughness)
		material.metallic = float(spec.metallic)
		if name == "hazard":
			material.albedo_texture = load(LAB_ROOT + "textures/hazard.png")
	var tint: Array = spec.tint
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.albedo_color = Color(tint[0], tint[1], tint[2]).linear_to_srgb()
	if name.begins_with("glass"):
		material.albedo_color.a = 0.24
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if spec.emission != null:
		var colour: Array = spec.emission[0]
		material.emission_enabled = true
		material.emission = Color(colour[0], colour[1], colour[2]).linear_to_srgb()
		material.emission_energy_multiplier = minf(float(spec.emission[1]), 2.0)
	return material


func _build_collision(parent: Node3D) -> void:
	for spec: Dictionary in layout.collisions:
		var box := BoxShape3D.new()
		box.size = _vec3(spec.size)
		var body := _add_body(parent, spec.name, box)
		body.position = _vec3(spec.center)
		body.rotation.y = spec.rotation_y
	for spec: Dictionary in layout.ramps:
		var ramp := ConvexPolygonShape3D.new()
		ramp.points = PackedVector3Array([
			Vector3(spec.x[0], -0.05, spec.z[0]), Vector3(spec.x[1], -0.05, spec.z[0]),
			Vector3(spec.x[0], -0.05, spec.z[1]), Vector3(spec.x[1], -0.05, spec.z[1]),
			Vector3(spec.x[0], 0, spec.z[0]), Vector3(spec.x[1], 0, spec.z[0]),
			Vector3(spec.x[0], spec.rise, spec.z[1]), Vector3(spec.x[1], spec.rise, spec.z[1]),
		])
		_add_body(parent, spec.name, ramp)


func _add_body(parent: Node3D, body_name: String, shape: Shape3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	return body


func _bake_navigation(colliders: Node3D) -> void:
	var mesh := NavigationMesh.new()
	mesh.agent_radius = 0.75
	mesh.agent_height = 1.5
	mesh.agent_max_climb = 0.25
	mesh.cell_size = 0.25
	mesh.cell_height = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# Limit rasterization to the interior so the soffit tops cannot become walkable.
	mesh.filter_baking_aabb = AABB(Vector3(-5, -0.25, -17), Vector3(10, 2.5, 29))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, colliders)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	$NavigationRegion3D.navigation_mesh = mesh


func _build_lights() -> void:
	for spec: Dictionary in layout.lights:
		if "intact" not in spec.states or spec.group != "A":
			continue
		var light: Light3D
		if spec.kind == "spot":
			var spot := SpotLight3D.new()
			spot.spot_range = spec.range
			spot.spot_angle = spec.angle * 0.5
			light = spot
		else:
			var omni := OmniLight3D.new()
			omni.omni_range = spec.range
			light = omni
		light.name = spec.name
		light.position = _vec3(spec.position)
		light.light_color = Color(spec.colour[0], spec.colour[1], spec.colour[2])
		light.light_energy = spec.energy
		light.shadow_enabled = spec.shadow
		add_child(light)
		if light is SpotLight3D:
			var direction := _vec3(spec.direction).normalized()
			var up := Vector3.FORWARD if absf(direction.y) > 0.99 else Vector3.UP
			light.look_at(light.global_position + direction, up)


func _vec3(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])
