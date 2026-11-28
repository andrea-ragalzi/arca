extends SceneTree
## Deterministically generate the mission areas and maintenance dressing.
## Run: godot --headless --path . -s res://arca/tools/build_areas.gd
##
## Each area's local origin is at floor level on the entry plane, with the area
## extending toward +Z. Attach_Office and Attach_Lift mark the outer faces of
## the corridor's walls so the adjoining floors and doorways line up.
##
## All four spaces share one wall family from arca/assets/environment/station/:
## steel skirting 0.00-0.10 m, washable band 0.10-1.10 m and clinical white
## above, measured from the local finished floor. Rooms have a 2.65 m clear
## height and the security corridor 2.50 m. Two raised 3.10 m bays keep the
## authored raptor leaps clear of the soffit. Route openings stay 3.0 m wide for
## the predators' navigation and the existing door leaves, with a 2.40 m head.

const OUT_DIR: String = "res://arca/areas/"
const KIT: String = "res://arca/assets/environment/kit/"
const OFFICE: String = "res://arca/assets/environment/office/"
const STATION: String = "res://arca/assets/environment/station/"
const INTERIOR: String = STATION + "interior/"
const SYSTEMS: String = STATION + "systems/"
const FITTINGS: String = STATION + "fittings/"
## Cable tray underside under a 2.65 m soffit; brackets end at 2.30 m, the
## overhead clearance kept over the main path.
const TRAY_HEIGHT: float = 2.52
const ROOM_CEILING: float = 2.65
const CORRIDOR_CEILING: float = 2.50
const RAISED_CEILING: float = 3.10
## Wall collision reaches the highest soffit; the finish above a lower ceiling
## stays hidden in the plenum.
const WALL_HEIGHT: float = 3.10
const WALL: float = 0.5
const BAY: float = 2.0
const MODULE_DEPTH: float = 0.18
const DOOR_WIDTH: float = 3.0
const DOOR_HEIGHT: float = 2.40
## The maintenance airlock leaves the mission's 3.2 m sliding leaf in place.
const AIRLOCK_WIDTH: float = 3.2
const SHELL_THICKNESS: float = 0.4

var materials: Dictionary[String, BaseMaterial3D] = {}
var kit_meshes: Dictionary[String, ArrayMesh] = {}
var track_mesh: ArrayMesh


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	load_materials()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and (args.size() != 1 or args[0] not in ["control_office", "security_corridor", "interior", "continuity"]):
		printerr("Pass control_office, security_corridor, interior or continuity after -- to rebuild selected areas.")
		quit(2)
		return
	var selected := "all" if args.is_empty() else args[0]
	var ok := true
	if selected in ["all", "control_office", "interior"]:
		ok = save(build_control_office(), "control_office") and ok
	if selected in ["all", "security_corridor", "interior", "continuity"]:
		ok = save(build_security_corridor(), "security_corridor") and ok
	if selected in ["all", "continuity"]:
		ok = save(build_maintenance_dressing(), "maintenance_dressing") and ok
		ok = save(build_exit_lift(), "exit_lift") and ok
	print("AREAS BUILD: ", "ok" if ok else "FAILED")
	quit(0 if ok else 1)


func load_materials() -> void:
	# Shared station finishes. Builder-local names map onto the palette.
	for pair: Array in [["floor_plate", "floor_resin"], ["wall_panel", "clinical_wall"],
			["frame", "industrial_blue"], ["service_blue", "industrial_blue"], ["pipe", "steel_painted"],
			["bare_steel", "steel_bare"],
			["gasket", "steel_painted"], ["steel", "steel_painted"], ["hazard_trim", "safety"],
			["oxidized_steel", "oxidation"], ["emergency_red", "emergency_alarm"],
			["mineral_liner", "clinical_wall"], ["wash_band", "wash_band"], ["ceramic", "ceramic"],
			["third_energy", "third_energy"], ["ceiling_panel", "ceiling_panel"],
			["light_emissive", "lamp_diffuser"], ["ceiling_soffit", "ceiling_soffit"], ["ceiling_pan", "ceiling_pan"]]:
		materials[pair[0]] = load(STATION + pair[1] + ".tres")
	for name: String in ["dark_glass", "indicator"]:
		materials[name] = load(KIT + name + ".tres")
	materials["red_status"] = shell_material(Color("#a43832"), 0.1, 0.42)
	materials["red_status"].emission_enabled = true
	materials["red_status"].emission = Color("#a43832")
	var module: Node3D = load(KIT + "console.tscn").instantiate()
	kit_meshes["console"] = (module.get_node("Visual") as MeshInstance3D).mesh
	module.free()
	materials["dried_blood"] = shell_material(Color(0.113, 0.039, 0.031), 0.0, 0.95)
	materials["track"] = shell_material(Color(0.097, 0.077, 0.057), 0.0, 0.97)
	materials["water"] = shell_material(Color(0.077, 0.125, 0.124), 0.12, 0.21)
	materials["damp"] = shell_material(Color(0.36, 0.36, 0.31, 0.55), 0.0, 0.32)
	materials["damp"].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materials["inspection_glass"] = shell_material(Color(0.31, 0.41, 0.41, 0.38), 0.1, 0.38)
	materials["inspection_glass"].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materials["paper"] = shell_material(Color(0.68, 0.61, 0.44), 0.0, 0.92)
	materials["timber"] = shell_material(Color(0.36, 0.25, 0.15), 0.0, 0.9)
	materials["tyre"] = shell_material(Color(0.13, 0.135, 0.135), 0.0, 0.55)
	materials["egress"] = shell_material(Color(0.05, 0.42, 0.18), 0.0, 0.4)
	materials["egress"].emission_enabled = true
	materials["egress"].emission = Color(0.1, 0.85, 0.35)
	materials["egress"].emission_energy_multiplier = 1.4
	track_mesh = floor_mark(PackedVector2Array([
		Vector2(-0.027, -0.17), Vector2(0.026, -0.15), Vector2(0.041, -0.066),
		Vector2(0.127, -0.09), Vector2(0.092, -0.015), Vector2(0.048, 0.016),
		Vector2(0.024, 0.13), Vector2(-0.007, 0.159), Vector2(-0.025, 0.028),
		Vector2(-0.082, 0.04), Vector2(-0.13, 0.008), Vector2(-0.062, -0.042),
	]), materials["track"])


func shell_material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


func save(root: Node3D, file: String) -> bool:
	_own(root, root)
	var packed := PackedScene.new()
	if packed.pack(root) != OK:
		push_error("Cannot pack " + file)
		root.free()
		return false
	var result := ResourceSaver.save(packed, OUT_DIR + file + ".tscn")
	root.free()
	if result != OK:
		push_error("Cannot save %s: %s" % [file, error_string(result)])
	return result == OK


func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		# Instanced kit scenes keep their own internals.
		if child.scene_file_path.is_empty():
			_own(child, owner_node)


# --- primitives ---------------------------------------------------------------

func solid(parent: Node3D, node_name: String, size: Vector3, center: Vector3, material: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	if node_name.begins_with("Desk") and not material.is_empty():
		dress_desk(body, size)
	elif not material.is_empty():
		visual(body, "Mesh", size, Vector3.ZERO, material)
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body


func dress_desk(body: StaticBody3D, size: Vector3) -> void:
	var scale := Vector3(size.x / 1.5, size.y / 1.5, size.z / 0.5)
	var part := MeshInstance3D.new()
	part.name = "Mesh"
	part.mesh = kit_meshes["console"]
	part.transform = Transform3D(Basis.from_scale(scale), Vector3.DOWN * size.y * 0.5)
	body.add_child(part)


func visual(parent: Node3D, node_name: String, size: Vector3, center: Vector3, material: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.position = center
	var box := BoxMesh.new()
	box.size = size
	box.material = materials[material]
	mesh.mesh = box
	parent.add_child(mesh)
	return mesh


## Instance the shared wall bay along a run. Standard bays are 2.00 m; the two
## end bays share the remainder so the run fits the existing footprint. Bays
## scale only in length and depth. World triplanar finishes keep their density.
func wall_finish(parent: Node3D, node_name: String, base: Vector3, length: float,
		thickness: float, along_z: bool) -> Node3D:
	var run_node := group(parent, node_name)
	run_node.position = base
	var widths: Array[float] = []
	var full := floori(length / BAY + 0.001)
	var remainder := length - full * BAY
	if full == 0:
		widths.append(length)
	elif remainder < 0.01:
		for index: int in full:
			widths.append(BAY)
	else:
		var end_bay := (remainder + BAY) * 0.5
		widths.append(end_bay)
		for index: int in full - 1:
			widths.append(BAY)
		widths.append(end_bay)
	var cursor := -length * 0.5
	for index: int in widths.size():
		var bay := kit(run_node, "wall_bay", "Bay%d" % index, Vector3.ZERO, 0.0, STATION)
		var center := cursor + widths[index] * 0.5
		bay.position = Vector3(0, 0, center) if along_z else Vector3(center, 0, 0)
		bay.rotation.y = PI * 0.5 if along_z else 0.0
		bay.scale = Vector3(widths[index] / BAY, 1, thickness / MODULE_DEPTH)
		cursor += widths[index]
	return run_node


## Wall along Z at x, spanning z0..z1.
func wall_z(parent: Node3D, node_name: String, x: float, z0: float, z1: float, thickness: float = WALL) -> void:
	var body := solid(parent, node_name, Vector3(thickness, WALL_HEIGHT, z1 - z0),
		Vector3(x, WALL_HEIGHT * 0.5, (z0 + z1) * 0.5), "")
	wall_finish(body, "Finish", Vector3.DOWN * WALL_HEIGHT * 0.5, z1 - z0, thickness, true)


## Wall along X at z, spanning x0..x1.
func wall_x(parent: Node3D, node_name: String, z: float, x0: float, x1: float, thickness: float = WALL) -> void:
	var body := solid(parent, node_name, Vector3(x1 - x0, WALL_HEIGHT, thickness),
		Vector3((x0 + x1) * 0.5, WALL_HEIGHT * 0.5, z), "")
	wall_finish(body, "Finish", Vector3.DOWN * WALL_HEIGHT * 0.5, x1 - x0, thickness, false)


## Wall along X at z with a centred doorway at x = door_x.
func doorway_x(parent: Node3D, node_name: String, z: float, x0: float, x1: float, door_x: float,
		width: float = DOOR_WIDTH, thickness: float = WALL) -> void:
	var left: float = door_x - width * 0.5
	var right: float = door_x + width * 0.5
	if left > x0:
		wall_x(parent, node_name + "L", z, x0, left, thickness)
	if x1 > right:
		wall_x(parent, node_name + "R", z, right, x1, thickness)
	_lintel(parent, node_name, Vector3(width, WALL_HEIGHT - DOOR_HEIGHT, thickness), Vector3(door_x, 0, z))
	opening_frame(parent, node_name + "Frame", Vector3(door_x, 0, z), 0.0, width, thickness)


## Wall along Z at x with a centred doorway at z = door_z.
func doorway_z(parent: Node3D, node_name: String, x: float, z0: float, z1: float, door_z: float) -> void:
	var near: float = door_z - DOOR_WIDTH * 0.5
	var far: float = door_z + DOOR_WIDTH * 0.5
	if near > z0:
		wall_z(parent, node_name + "Near", x, z0, near)
	if z1 > far:
		wall_z(parent, node_name + "Far", x, far, z1)
	_lintel(parent, node_name, Vector3(WALL, WALL_HEIGHT - DOOR_HEIGHT, DOOR_WIDTH), Vector3(x, 0, door_z))
	opening_frame(parent, node_name + "Frame", Vector3(x, 0, door_z), 90.0, DOOR_WIDTH, WALL)


func opening_frame(parent: Node3D, node_name: String, base: Vector3, yaw: float, width: float,
		thickness: float) -> Node3D:
	var frame := kit(parent, "wall_opening", node_name, base, yaw, STATION)
	frame.scale = Vector3(width / DOOR_WIDTH, 1, thickness / MODULE_DEPTH)
	return frame


## Collision-only header. The opening frame supplies the visible infill.
func _lintel(parent: Node3D, node_name: String, size: Vector3, base: Vector3) -> void:
	solid(parent, node_name + "Lintel", size, Vector3(base.x, DOOR_HEIGHT + size.y * 0.5, base.z), "")


## Continuous technical resin floor; one opaque slab per footprint.
func floor_slab(parent: Node3D, node_name: String, x0: float, x1: float, z0: float, z1: float) -> void:
	solid(parent, node_name, Vector3(x1 - x0, 0.6, z1 - z0), Vector3((x0 + x1) * 0.5, -0.3, (z0 + z1) * 0.5),
		"floor_plate")


## External corner guard and internal corner cove of the wall family.
func corner(parent: Node3D, node_name: String, point: Vector3, external: bool = true) -> void:
	kit(parent, "wall_corner" if external else "wall_corner_joint", node_name, point, 0.0, STATION)


func kit(parent: Node3D, piece: String, node_name: String, position: Vector3, yaw_degrees: float = 0.0,
		folder: String = KIT) -> Node3D:
	var instance: Node3D = load(folder + piece + ".tscn").instantiate()
	instance.name = node_name
	instance.position = position
	instance.rotation.y = deg_to_rad(yaw_degrees)
	parent.add_child(instance)
	return instance


func lamp(parent: Node3D, node_name: String, position: Vector3, color: Color, energy: float, light_range: float, shadow: bool = false) -> void:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = position
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.4
	light.shadow_enabled = shadow
	fade_shadow(light)
	parent.add_child(light)


func work_light(parent: Node3D, node_name: String, fixture: Vector3, target: Vector3,
		color: Color, energy: float, distance: float, angle: float, shadows: bool = false) -> void:
	var light := SpotLight3D.new()
	light.name = node_name
	light.position = fixture - Vector3.UP * 0.14
	light.basis = Basis.looking_at(target - light.position)
	light.light_color = color
	light.light_energy = energy
	light.spot_range = distance
	light.spot_angle = angle
	light.spot_angle_attenuation = 0.7
	light.shadow_enabled = shadows
	fade_shadow(light)
	parent.add_child(light)


## Shadowed lights stop rendering their shadow maps beyond ~12 m of the camera.
## Omni shadows cost six faces per frame even when the light is behind walls
## but inside the view frustum (release route: threshold p99 9.0 ms with them).
func fade_shadow(light: Light3D) -> void:
	if not light.shadow_enabled:
		return
	light.distance_fade_enabled = true
	light.distance_fade_begin = 18.0
	light.distance_fade_shadow = 9.0
	light.distance_fade_length = 3.0


func sign_label(parent: Node3D, node_name: String, text: String, position: Vector3, yaw_degrees: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = position
	label.rotation.y = deg_to_rad(yaw_degrees)
	label.font_size = 44
	label.pixel_size = 0.007
	label.modulate = color
	label.double_sided = false
	label.outline_size = 3
	label.outline_modulate = Color(0.02, 0.03, 0.04)
	parent.add_child(label)
	return label


func marker(parent: Node3D, node_name: String, position: Vector3, yaw_degrees: float = 0.0) -> Marker3D:
	var point := Marker3D.new()
	point.name = node_name
	point.position = position
	point.rotation.y = deg_to_rad(yaw_degrees)
	parent.add_child(point)
	return point


func group(parent: Node3D, node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	parent.add_child(node)
	return node


# --- areas -------------------------------------------------------------------

## Normal lamps are neutral white. Red is reserved for active alarms.
const NEUTRAL := Color(1.0, 0.97, 0.92)
const COOL := Color(0.62, 0.8, 1.0)
const ALARM := Color(1.0, 0.25, 0.2)
const SIGN_TEXT := Color(0.88, 0.86, 0.72)
## The raised bay keeps the marked crate leap and the raptor standing on the
## crate clear of the 2.50 m corridor soffit.
const CRATE_BAY := Vector2(16.5, 22.5)


## 4 m wide, 30 m long corridor with a left recess leading to the office
## and a far doorway leading to the lift hall.
func build_security_corridor() -> Node3D:
	var root := Node3D.new()
	root.name = "SecurityCorridor"
	var shell := group(root, "Shell")
	floor_slab(shell, "Floor", -2.5, 2.5, 0.0, 30.5)
	floor_slab(shell, "RecessFloor", -5.5, -2.5, 8.0, 14.0)
	for floor_name: String in ["Floor", "RecessFloor"]:
		shell.get_node(floor_name + "/Mesh").material_override = load(OFFICE + "resin.tres")
	wall_z(shell, "WallLeftNear", -2.25, 0.0, 8.0)
	wall_z(shell, "WallLeftFar", -2.25, 14.0, 30.5)
	doorway_z(shell, "RecessBack", -5.25, 7.5, 14.5, 11.0)
	wall_x(shell, "RecessNear", 8.0 - WALL * 0.5, -5.5, -2.0)
	wall_x(shell, "RecessFar", 14.0 + WALL * 0.5, -5.5, -2.0)
	wall_z(shell, "WallRight", 2.25, 0.0, 30.5)
	ceiling(shell, "MainCeiling", Rect2(-2.5, 0, 5, CRATE_BAY.x), CORRIDOR_CEILING, "ceiling_pan")
	ceiling(shell, "CrateBayCeiling", Rect2(-2.5, CRATE_BAY.x, 5, CRATE_BAY.y - CRATE_BAY.x), RAISED_CEILING, "ceiling_soffit", "x")
	ceiling(shell, "FarCeiling", Rect2(-2.5, CRATE_BAY.y, 5, 30.5 - CRATE_BAY.y), CORRIDOR_CEILING, "ceiling_pan")
	ceiling(shell, "RecessCeiling", Rect2(-5.5, 8, 3, 6), CORRIDOR_CEILING, "ceiling_pan")
	for z: float in [CRATE_BAY.x, CRATE_BAY.y]:
		soffit_step(shell, "SoffitStep%d" % roundi(z * 10), Vector3(0, 0, z), 4.0, false,
			CORRIDOR_CEILING, RAISED_CEILING)
	for x: float in [-2.0, 2.0]:
		upstand(shell, "BayUpstand%d" % roundi(x * 10), Vector3(x - signf(x) * 0.005, 0, 19.5),
			CRATE_BAY.y - CRATE_BAY.x, true, CORRIDOR_CEILING, RAISED_CEILING)
	doorway_x(shell, "WallEntry", 0.25, -2.5, 2.5, 0.0)
	doorway_x(shell, "WallEnd", 30.25, -2.5, 2.5, 0.0)
	for point: Vector3 in [Vector3(-2.0, 0, 8.0), Vector3(-2.0, 0, 14.0)]:
		corner(shell, "RecessCorner%d" % roundi(point.z * 10), point)
	for point: Vector3 in [Vector3(-5.0, 0, 8.0), Vector3(-5.0, 0, 14.0)]:
		corner(shell, "RecessCove%d" % roundi(point.z * 10), point, false)
	var dressing := group(root, "Dressing")
	corridor_services(dressing)
	fit_security_interior(dressing)
	for z: float in [6.0, 9.0, 12.0, 15.0, 18.0, 21.0, 24.0, 27.0]:
		var height := RAISED_CEILING if z > CRATE_BAY.x and z < CRATE_BAY.y else CORRIDOR_CEILING
		luminaire(dressing, Vector3(0, height, z), 90.0, z == 18.0)
	var entry_strip := kit(dressing, "ceiling_luminaire", "PoweredEntryStrip",
		Vector3(0, CORRIDOR_CEILING, 3.0), 90.0, STATION)
	kit(dressing, "ceiling_luminaire_unlit", "StandbyEntryStrip", entry_strip.position, 90.0, STATION)
	entry_strip.hide()
	luminaire(dressing, Vector3(-3.9, CORRIDOR_CEILING, 11.0), 90.0)
	kit(dressing, "crate", "CrateEntry", Vector3(1.2, 0.0, 5.0), 90.0)
	kit(dressing, "crate", "CrateMid", Vector3(-1.4, 0.0, 20.5), 90.0)
	security_checkpoint(dressing)
	interior_model(dressing, "RecessVent", "air_intake", Vector3(-4.95, 0.62, 13.15), 90.0)
	var lights := group(root, "Lights")
	lamp(lights, "LightEntry", Vector3(0, 2.28, 3.0), Color(0.75, 0.86, 1.0), 1.38, 6.5)
	lamp(lights, "LightRecess", Vector3(-3.9, 2.25, 11.0), Color(1.0, 0.88, 0.71), 1.55, 4.8)
	lamp(lights, "LightMiddle", Vector3(0, 2.80, 18.0), Color(0.83, 0.91, 1.0), 1.11, 7.5, true)
	var breaker_light := group(dressing, "LiftAlarmFixture")
	breaker_light.position = Vector3(-1.78, 2.18, 29.93)
	breaker_light.rotation.y = PI
	fault_beacon(breaker_light)
	luminaire(dressing, Vector3(0, CORRIDOR_CEILING, 28.65))
	lamp(lights, "LightLift", Vector3(0.32, 2.28, 28.65), NEUTRAL, 1.24, 5.8)
	var signs := group(root, "Signs")
	station_sign(signs, "SignEntry", "B-02   /   SECURITY", Vector3(1.957, 1.75, 2.0), -90, 2.5)
	station_sign(signs, "SignOffice", "B-03   /   CONTROL OFFICE", Vector3(-1.957, 1.75, 6.4), 90, 3.3)
	station_sign(signs, "SignLift", "B-04   /   EXIT LIFT", Vector3(1.957, 1.75, 28.2), -90, 2.55)
	dress_security(dressing)
	security_gate_reader(dressing)
	security_extract(root)
	var markers := group(root, "Markers")
	marker(markers, "Spawn_SleepingRaptor", Vector3(-3.75, 0.05, 9.35), 157.5)
	marker(markers, "Spawn_CorridorAmbush", Vector3(0.0, 0.05, 27.5), 180.0)
	marker(markers, "Pickup_Ammo", Vector3(1.55, 0.1, 21.5))
	marker(markers, "Note_1", Vector3(1.2, 1.05, 5.0))
	marker(markers, "Door_ToOffice", Vector3(-5.25, 0.0, 11.0), -90.0)
	marker(markers, "Door_ToLift", Vector3(0.0, 0.0, 29.75))
	marker(markers, "Attach_Office", Vector3(-5.5, 0.0, 11.0), -90.0)
	marker(markers, "Attach_Lift", Vector3(0.0, 0.0, 30.5))
	var jump := marker(markers, "CrateJump", Vector3(-1.35, 0, 18.0))
	jump.add_to_group("arca_raptor_jump", true)
	marker(jump, "Landing", Vector3(0, 1.04, 2.5))
	return root


## 12 x 10 m office entered from the corridor recess.
func build_control_office() -> Node3D:
	var root := Node3D.new()
	root.name = "ControlOffice"
	materials["office_resin"] = load(OFFICE + "resin.tres")
	materials["office_paint"] = load(OFFICE + "paint.tres")
	materials["office_worktop"] = load(OFFICE + "worktop.tres")
	var shell := group(root, "Shell")
	floor_slab(shell, "Floor", -6.5, 6.5, 0.0, 10.5)
	shell.get_node("Floor/Mesh").material_override = materials["office_resin"]
	wall_z(shell, "WallLeft", -6.25, 0.0, 10.5)
	wall_z(shell, "WallRight", 6.25, 0.0, 10.5)
	wall_x(shell, "WallBack", 10.25, -6.5, 6.5)
	doorway_x(shell, "WallFront", 0.25, -6.5, 6.5, 0.0)
	ceiling(shell, "OfficeCeiling", Rect2(-6.5, 0, 13, 10.5), ROOM_CEILING, "ceiling_panel")
	office_architecture(shell)
	for point: Vector3 in [Vector3(-6.0, 0, 0.5), Vector3(6.0, 0, 0.5), Vector3(-6.0, 0, 10.0), Vector3(6.0, 0, 10.0)]:
		corner(shell, "Cove_%d_%d" % [roundi(point.x), roundi(point.z)], point, false)
	office_desk(shell, "DeskLeft", Vector3(2.2, 0.8, 1.0), Vector3(-3.4, 0.4, 4.0))
	office_desk(shell, "DeskRight", Vector3(2.2, 0.8, 1.0), Vector3(2.6, 0.4, 4.0))
	office_desk(shell, "DeskCorner", Vector3(1.6, 0.8, 0.9), Vector3(4.7, 0.4, 8.6))
	var screen := solid(shell, "GlassScreen", Vector3(0.1, 2.2, 3.2),
		Vector3(3.2, 1.1, 7.9), "inspection_glass")
	screen.get_node("Mesh").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	office_glass_damage(screen)
	visual(screen, "KickPlate", Vector3(0.13, 0.10, 3.22), Vector3(0, -1.05, 0), "steel")
	for edge: float in [-1.58, 0, 1.58]:
		visual(screen, "Mullion%d" % roundi(edge * 100), Vector3(0.13, 2.20, 0.062),
			Vector3(0, 0, edge), "frame")
	visual(screen, "CapRail", Vector3(0.15, 0.065, 3.26), Vector3(0, 1.09, 0), "frame")
	var cabinet := solid(shell, "Cabinet", Vector3(0.6, 2.0, 2.4), Vector3(-5.85, 1.0, 6.5), "")
	var cabinet_model := office_model(cabinet, "CabinetModel", "filing_cabinet", Vector3.DOWN)
	cabinet_model.rotation.y = PI * 0.5
	var dressing := group(root, "Dressing")
	office_story(dressing)
	fit_office_interior(dressing)
	interior_model(dressing, "AirReturn", "air_intake", Vector3(5.92, 1.2, 5.5), -90.0)
	for location: Vector3 in [Vector3(0, 0, 2), Vector3(-2.5, 0, 5.5), Vector3(3.5, 0, 8.5),
			Vector3(-2.5, 0, 2), Vector3(3.5, 0, 5.5), Vector3(-2.5, 0, 8.5)]:
		var lit := location.z == 2.0 and location.x == 0.0 or location.x == -2.5 and location.z == 5.5 \
			or location.x == 3.5 and location.z == 5.5
		luminaire(dressing, location + Vector3.UP * ROOM_CEILING, 0.0, lit)
	office_instruments(dressing)
	var lights := group(root, "Lights")
	lamp(lights, "LightEntry", Vector3(0, 2.38, 2.0), Color(0.79, 0.88, 0.85), 0.87, 5.0)
	lamp(lights, "LightDesks", Vector3(-2.5, 2.38, 5.5), Color(1.0, 0.84, 0.65), 2.55, 5.0, true)
	lamp(lights, "LightConsoles", Vector3(3.5, 2.38, 5.5), Color(0.74, 0.88, 1.0), 1.65, 6.2)
	lamp(lights, "RackServiceLight", Vector3(2.7, 2.22, 9.29), Color(0.53, 0.76, 0.78), 0.59, 3.2)
	var signs := group(root, "Signs")
	station_sign(signs, "SignOffice", "B-03   /   HABITAT OPERATIONS", Vector3(-1.25, 2.47, 9.954), 180, 3.4, 0.24)
	dress_office(dressing)
	office_badge_terminal(dressing)
	var markers := group(root, "Markers")
	marker(markers, "Pickup_Keycard", Vector3(4.7, 0.85, 8.6))
	marker(markers, "Pickup_Medkit", Vector3(-5.2, 0.1, 1.4))
	marker(markers, "Checkpoint", Vector3(-5.2, 0.0, 9.3), 180.0)
	marker(markers, "Note_2", Vector3(-3.4, 0.85, 4.0))
	marker(markers, "Spawn_Ambush", Vector3(5.0, 0.05, 5.5), -90.0)
	return root


## 14 x 14 m hall beyond the corridor's far doorway, with a lift alcove.
func build_exit_lift() -> Node3D:
	var root := Node3D.new()
	root.name = "ExitLift"
	var shell := group(root, "Shell")
	floor_slab(shell, "Floor", -7.5, 7.5, 0.0, 14.5)
	floor_slab(shell, "LiftFloor", -2.5, 2.5, 14.5, 18.0)
	doorway_x(shell, "WallFront", 0.25, -7.5, 7.5, 0.0)
	doorway_z(shell, "WallLeft", -7.25, 0.0, 14.5, 11.5)
	floor_slab(shell, "FreightGalleryFloor", -13.0, -7.5, 9.5, 14.5)
	wall_x(shell, "FreightGallerySouth", 9.75, -13.0, -7.5)
	wall_x(shell, "FreightGalleryNorth", 14.25, -13.0, -7.5)
	wall_z(shell, "FreightBulkhead", -12.75, 9.5, 14.5)
	wall_z(shell, "WallRight", 7.25, 0.0, 14.5)
	doorway_x(shell, "WallBack", 14.25, -7.5, 7.5, 0.0)
	wall_z(shell, "LiftLeft", -2.25, 14.5, 18.0)
	wall_z(shell, "LiftRight", 2.25, 14.5, 18.0)
	wall_x(shell, "LiftBack", 17.75, -2.5, 2.5)
	ceiling(shell, "HallCeiling", Rect2(-7.5, 0, 15, 14.5), ROOM_CEILING, "ceiling_soffit", "x")
	ceiling(shell, "CabinCeiling", Rect2(-2.5, 14.5, 5, 3.5), ROOM_CEILING, "ceiling_pan")
	ceiling(shell, "FreightCeiling", Rect2(-13, 9.5, 5.5, 5), ROOM_CEILING, "ceiling_soffit", "z")
	for point: Vector3 in [Vector3(-7.0, 0, 0.5), Vector3(7.0, 0, 0.5), Vector3(-7.0, 0, 14.0),
			Vector3(7.0, 0, 14.0), Vector3(-2.0, 0, 17.5), Vector3(2.0, 0, 17.5),
			Vector3(-12.5, 0, 10.0), Vector3(-12.5, 0, 14.0)]:
		corner(shell, "Cove_%d_%d" % [roundi(point.x * 10), roundi(point.z * 10)], point, false)
	var dressing := group(root, "Dressing")
	for spot in [Vector3(-4, 0, 5), Vector3(4, 0, 5), Vector3(-4, 0, 10), Vector3(4, 0, 10)]:
		kit(dressing, "pillar", "Pillar_%d_%d" % [int(spot.x), int(spot.z)], spot)
	kit(dressing, "crate", "CoverLeft", Vector3(-2.2, 0.0, 7.5))
	kit(dressing, "crate", "CoverRight", Vector3(2.6, 0.0, 3.2), 90.0)
	kit(dressing, "console", "LiftConsole", Vector3(3.6, 0.0, 13.75), 180.0)
	for location: Vector3 in [Vector3(0, 0, 3), Vector3(0, 0, 6.6), Vector3(0, 0, 10.2),
			Vector3(-5.4, 0, 7.2), Vector3(5.4, 0, 7.2), Vector3(0, 0, 16.2), Vector3(-10.2, 0, 12.0)]:
		var lit := location.x < -10.0 or location.z == 6.6 or location.z == 16.2
		luminaire(dressing, location + Vector3.UP * ROOM_CEILING, 90.0, lit)
	lift_systems(dressing)
	for x: float in [-1.54, 1.54]:
		visual(dressing, "CabinServiceStrip", Vector3(0.042, 1.72, 0.055),
			Vector3(x, 1.19, 13.955), "light_emissive")
	visual(dressing, "CabinHeader", Vector3(2.87, 0.10, 0.10), Vector3(0, 2.45, 13.91), "steel")
	sign_label(dressing, "ActiveCar", "EVACUATION LIFT", Vector3(0, 2.45, 13.846), 180, COOL).pixel_size = 0.0045
	extractor(dressing)
	var lights := group(root, "Lights")
	lamp(lights, "LightHall", Vector3(-0.48, 2.38, 6.6), Color(0.78, 0.85, 0.94), 1.45, 9.6, true)
	lamp(lights, "LightLift", Vector3(0, 2.38, 16.2), Color(0.84, 0.95, 1.0), 1.72, 7.0)
	lamp(lights, "LightAlarm", Vector3(-6.55, 2.15, 13.4), ALARM, 0.95, 6.0)
	lamp(lights, "FreightInspectionLight", Vector3(-10.4, 2.38, 12.0), Color(0.86, 0.93, 1.0), 1.12, 5.4)
	var signs := group(root, "Signs")
	station_sign(signs, "SignLift", "B-04   /   EVACUATION LIFT", Vector3(-3.7, 1.75, 13.957), 180, 3.6)
	dress_freight(dressing)
	lift_transport_systems(dressing)
	lift_interrupted_load(root, dressing)
	freight_extract(root)
	freight_handling(dressing)
	var markers := group(root, "Markers")
	marker(markers, "Lift_Panel", Vector3(3.6, 0.0, 13.2), 180.0)
	marker(markers, "Door_Lift", Vector3(0.0, 0.0, 13.75))
	marker(markers, "Exit_Zone", Vector3(0.0, 0.0, 16.3))
	marker(markers, "Spawn_FinalRaptor", Vector3(-9.35, 0.05, 11.5), -90.0)
	marker(markers, "Pickup_Ammo", Vector3(5.9, 0.1, 1.6))
	return root


# --- evidence and room-specific fixtures --------------------------------------

func wet_resin(parent: Node3D, node_name: String, point: Vector3, size: Vector2) -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	patch.name = node_name
	patch.position = point
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = preload("res://arca/assets/environment/station/wet_resin.tres")
	patch.mesh = plane
	parent.add_child(patch)
	return patch


func floor_mark(outline: PackedVector2Array, material: Material) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var triangles := Geometry2D.triangulate_polygon(outline)
	for index: int in triangles:
		var point := outline[index]
		surface.set_normal(Vector3.UP)
		surface.add_vertex(Vector3(point.x, 0, point.y))
	return surface.commit()


func stain(parent: Node3D, node_name: String, point: Vector3, radius: Vector2, material: String) -> MeshInstance3D:
	var outline := PackedVector2Array()
	for index: int in 13:
		var angle := TAU * float(index) / 13.0
		var edge := 0.79 + 0.16 * cos(angle * 4.0) + 0.09 * sin(angle * 7.0)
		outline.append(Vector2(cos(angle), sin(angle)) * radius * edge)
	var mark := MeshInstance3D.new()
	mark.name = node_name
	mark.mesh = floor_mark(outline, materials[material])
	mark.position = point
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	return mark


## A stain on a wall face. The mark lies in the local XY plane facing +Z.
func wall_stain(parent: Node3D, node_name: String, point: Vector3, yaw_degrees: float, radius: Vector2,
		material: String) -> MeshInstance3D:
	var mark := stain(parent, node_name, point, radius, material)
	mark.rotation = Vector3(PI * 0.5, deg_to_rad(yaw_degrees), 0)
	return mark


func tracks(parent: Node3D, start: Vector3, end: Vector3, count: int) -> void:
	var group_node := group(parent, "Trackway")
	var forward := (end - start).normalized()
	var side := Vector3.UP.cross(forward)
	var yaw := atan2(forward.x, forward.z)
	var variation: Array[float] = [0.89, 0.96, 0.83, 1.04]
	for index: int in count:
		var print_mesh := MeshInstance3D.new()
		print_mesh.name = "Print%d" % index
		print_mesh.mesh = track_mesh
		var lateral: float = (0.14 if index % 2 == 0 else -0.14)
		print_mesh.position = start.lerp(end, float(index) / (count - 1)) + side * lateral
		print_mesh.rotation.y = yaw + lateral
		print_mesh.scale = Vector3.ONE * variation[index % variation.size()]
		group_node.add_child(print_mesh)


func tubing(parent: Node3D, node_name: String, start: Vector3, end: Vector3, radius: float, material: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = start.distance_to(end)
	mesh.radial_segments = 12
	mesh.rings = 0
	mesh.material = materials[material]
	var segment := MeshInstance3D.new()
	segment.name = node_name
	segment.mesh = mesh
	var away := (end - start).normalized()
	segment.transform = Transform3D(Basis(Quaternion(Vector3.UP, away)), (start + end) * 0.5)
	parent.add_child(segment)
	return segment


## Short collar on a pipe run along the given axis.
func flange(parent: Node3D, node_name: String, center: Vector3, axis: Vector3, radius: float,
		material: String = "steel") -> void:
	tubing(parent, node_name, center - axis * 0.025, center + axis * 0.025, radius, material)


## Shell walls of the inherited maintenance room. The test-room walls keep
## their own collision and receive the station finish here. The mission-owned
## airlock, service corridor and hatch bay are generated with collision.
func maintenance_shell(root: Node3D) -> void:
	var shell := group(root, "Shell")
	var inherited := group(shell, "InheritedWallFinish")
	wall_finish(inherited, "WallBack", Vector3(0, 0, -14), 22.0, SHELL_THICKNESS, false)
	wall_finish(inherited, "WallLeft", Vector3(-11, 0, 0), 28.0, SHELL_THICKNESS, true)
	wall_finish(inherited, "WallRight", Vector3(11, 0, 0), 28.0, SHELL_THICKNESS, true)
	for z: float in [10.8, 14.0]:
		var label := "Airlock" if z < 12.0 else "Front"
		doorway_x(shell, label, z, -11.0, 11.0, 0.0, AIRLOCK_WIDTH, SHELL_THICKNESS)
	wall_z(shell, "ServicePartition", 5.8, -5.4, 10.8, SHELL_THICKNESS)
	wall_z(shell, "ServiceLining", 10.8, -5.4, 10.8, SHELL_THICKNESS)
	wall_x(shell, "AlcoveScreen", 6.0, 5.6, 8.4, SHELL_THICKNESS)
	# The service entrance is open between its yellow posts.
	var entrance := opening_frame(shell, "ServiceEntranceFrame", Vector3(8.3, 0, -5.4), 0.0, 4.6, SHELL_THICKNESS)
	for jamb: String in ["WestJamb", "EastJamb"]:
		entrance.get_node(jamb).free()
	# Live-cargo hatch bay. Its roof meets the room soffit and needs no finish.
	wall_x(shell, "HatchSideNear", 6.6, 2.2, 5.6, 0.3)
	wall_x(shell, "HatchSideFar", 10.5, 2.2, 5.6, 0.3)
	solid(shell, "HatchRoof", Vector3(3.0, 0.3, 4.2), Vector3(3.9, ROOM_CEILING + 0.15, 8.55), "")
	var header := solid(shell, "HatchHeader", Vector3(0.2, 0.4, 4.2), Vector3(1.95, 2.45, 8.55), "frame")
	visual(header, "HazardEdge", Vector3(0.21, 0.06, 4.2), Vector3(0, -0.17, 0), "hazard_trim")
	ceiling(shell, "MaintenanceCeiling", Rect2(-11, -9.6, 22, 23.8), ROOM_CEILING, "ceiling_soffit", "x")
	ceiling(shell, "MaintenanceCeilingWest", Rect2(-11, -14, 4.4, 4.4), ROOM_CEILING, "ceiling_soffit", "x")
	ceiling(shell, "MaintenanceCeilingEast", Rect2(-0.4, -14, 11.4, 4.4), ROOM_CEILING, "ceiling_soffit", "x")
	# Raised over the diagnostic table so the authored table leap stays clear.
	ceiling(shell, "WorkstationBayCeiling", Rect2(-6.6, -14, 6.2, 4.4), RAISED_CEILING, "ceiling_soffit", "x")
	soffit_step(shell, "BayStepNorth", Vector3(-3.5, 0, -9.6), 6.2, false, ROOM_CEILING, RAISED_CEILING)
	soffit_step(shell, "BayStepWest", Vector3(-6.6, 0, -11.8), 4.4, true, ROOM_CEILING, RAISED_CEILING)
	soffit_step(shell, "BayStepEast", Vector3(-0.4, 0, -11.8), 4.4, true, ROOM_CEILING, RAISED_CEILING)
	upstand(shell, "BayUpstandBack", Vector3(-3.5, 0, -13.795), 6.2, false, ROOM_CEILING, RAISED_CEILING)
	for point: Vector3 in [Vector3(-10.8, 0, -13.8), Vector3(10.8, 0, -13.8), Vector3(5.6, 0, -5.4),
			Vector3(6.0, 0, -5.4), Vector3(8.4, 0, 5.8), Vector3(8.4, 0, 6.2)]:
		var external := is_equal_approx(point.z, -5.4) or is_equal_approx(point.x, 8.4)
		corner(shell, ("Guard_%d_%d" if external else "Cove_%d_%d") % [roundi(point.x * 10), roundi(point.z * 10)],
			point, external)


func build_maintenance_dressing() -> Node3D:
	var root := Node3D.new()
	root.name = "MaintenanceDressing"
	maintenance_shell(root)
	var station := group(root, "TransferEquipment")
	for index: int in 3:
		var z: float = -7.2 + 2.3 * index
		if index == 1:
			continue # Opened for service; see maintenance_pump_service().
		if index == 2:
			z = -1.55 # Leaves a bay for the wall service bench beside P-02.
		var cabinet := solid(station, "Pump%d" % index, Vector3(0.58, 1.86, 1.52),
			Vector3(-10.51, 0.93, z), "frame")
		visual(cabinet, "Door", Vector3(0.08, 1.37, 1.27), Vector3(0.31, -0.1, 0), "wash_band")
		visual(cabinet, "Control", Vector3(0.055, 0.25, 0.60), Vector3(0.36, 0.52, 0), "gasket")
		visual(cabinet, "Pilot", Vector3(0.06, 0.035, 0.12), Vector3(0.39, 0.52, -0.16), "indicator")
		visual(cabinet, "Handle", Vector3(0.04, 0.22, 0.035), Vector3(0.365, -0.1, 0.5), "hazard_trim")
		tubing(station, "SupplyDrop%d" % index, Vector3(-10.1, 1.86, z),
			Vector3(-10.1, 2.30, z), 0.065, "pipe")
		flange(station, "DropFlange%d" % index, Vector3(-10.1, 2.02, z), Vector3.UP, 0.095)
	tubing(station, "SupplyManifold", Vector3(-10.1, 2.30, -8.2), Vector3(-10.1, 2.30, 5.6), 0.11, "pipe")
	tubing(station, "ReturnManifold", Vector3(-10.5, 2.50, -8.2), Vector3(-10.5, 2.50, 5.6), 0.08, "pipe")
	for index: int in 6:
		var z: float = -8.0 + 2.3 * index
		flange(station, "ManifoldFlange%d" % index, Vector3(-10.1, 2.30, z), Vector3.BACK, 0.15)
		visual(station, "ManifoldBracket%d" % index, Vector3(0.62, 0.05, 0.06), Vector3(-10.48, 2.16, z), "steel")
	# The weeping flange over the second pump leaves rust and a damp run.
	flange(station, "WeepingFlange", Vector3(-10.1, 2.30, -4.9), Vector3.BACK, 0.16, "oxidized_steel")
	wall_stain(station, "RustRun", Vector3(-10.785, 1.95, -4.9), 90, Vector2(0.09, 0.32), "oxidized_steel")
	wet_resin(station, "PumpLeak", Vector3(-9.97, 0.004, -4.90), Vector2(1.04, 0.67))
	var pump_label := sign_label(station, "PumpBankIdentification", "TRANSFER PUMPS",
		Vector3(-10.075, 1.51, -7.2), 90, Color(0.74, 0.84, 0.82))
	pump_label.pixel_size = 0.0032
	for location: Vector3 in [Vector3(-7, 0, -7), Vector3(7, 0, 5), Vector3(-6, 0, 8), Vector3(5, 0, -9),
			Vector3(-7, 0, 1), Vector3(0, 0, -5), Vector3(0, 0, 2), Vector3(8.3, 0, 1)]:
		luminaire(station, location + Vector3.UP * ROOM_CEILING, 90.0)
	luminaire(station, Vector3(-3.5, RAISED_CEILING, -11.8), 90.0)
	maintenance_services(station)
	maintenance_pump_service(station)
	maintenance_extract(root)
	maintenance_islands(root)
	# Existing cover remains the collision envelope for this work surface.
	visual(station, "Worktop", Vector3(2.5, 0.07, 1.42), Vector3(-3.8, 1.78, -3.0), "steel")
	visual(station, "OpenToolTray", Vector3(0.54, 0.09, 0.35), Vector3(-4.36, 1.865, -3.18), "gasket")
	visual(station, "WorkOrder", Vector3(0.27, 0.006, 0.19), Vector3(-3.14, 1.824, -2.86), "paper").rotation.y = 0.24
	for index: int in 4:
		visual(station, "Tool%d" % index, Vector3(0.021, 0.021, 0.19 - 0.018 * index),
			Vector3(-4.52 + 0.092 * index, 1.923, -3.18), "bare_steel").rotation.y = 0.17 * index - 0.23
	station_sign(station, "BenchTag", "TRANSFER DIAGNOSTICS", Vector3(-3.65, 1.75, -13.757), 0, 2.77)
	visual(station, "TestBenchTop", Vector3(2.29, 0.064, 1.48), Vector3(4, 1.782, 1.0), "steel")
	visual(station, "InsulatedCase", Vector3(0.53, 0.19, 0.32), Vector3(4.59, 1.906, 1.22), "gasket")
	visual(station, "CaseLatch", Vector3(0.075, 0.055, 0.03), Vector3(4.59, 1.903, 1.048), "pipe")
	add_maintenance_workstation(root)
	fuse_service_corridor(root)
	maintenance_perimeter(root)
	var evidence := group(root, "TransferLockEvidence")
	for index: int in 4:
		var point := Vector3(1.842, 2.58 - index * 0.085, 7.1 + index * 0.115)
		visual(evidence, "FrameGouge%d" % index, Vector3(0.008, 0.019, 0.48 - 0.056 * index),
			point, "pipe").rotation.x = -0.46
	visual(evidence, "WaterTrough", Vector3(0.57, 0.22, 0.94),
		Vector3(4.91, 0.11, 9.86), "oxidized_steel")
	visual(evidence, "TroughWater", Vector3(0.44, 0.02, 0.8),
		Vector3(4.91, 0.225, 9.86), "water")
	visual(evidence, "TornGuide", Vector3(0.09, 0.09, 2.2),
		Vector3(1.75, 0.073, 9.9), "oxidized_steel").rotation.y = -0.20
	stain(evidence, "WipedSmear", Vector3(1.85, 0.014, 8.18), Vector2(0.84, 0.27), "dried_blood")
	stain(evidence, "DrySpot", Vector3(0.69, 0.015, 8.31), Vector2(0.23, 0.14), "dried_blood")
	kit(root, "threshold_tread", "SecurityThresholdTread", Vector3(0, 0.002, 14.20), 0.0, STATION)
	# The exit names the next department from inside the room.
	station_sign(station, "AirlockExitSign", "EXIT   /   B-02 SECURITY", Vector3(0, 2.52, 10.553), 180, 2.7, 0.22)
	var fixtures := group(root, "MaintenanceWorkLights")
	var pump_fixture := Vector3(-8.15, ROOM_CEILING, -5.7)
	luminaire(fixtures, pump_fixture, 90.0)
	work_light(fixtures, "PumpInspection", pump_fixture, Vector3(-9.9, 0.6, -4.65),
		Color(1.0, 0.83, 0.60), 2.90, 6.0, 58.0, true)
	# The airlock fixture is on the Sector B circuit: dark until the fuse is in.
	var airlock_fixture := Vector3(0, ROOM_CEILING, 12.35)
	var powered := group(fixtures, "AirlockPowered")
	powered.add_to_group(&"arca_sector_b_powered", true)
	luminaire(powered, airlock_fixture, 0.0)
	work_light(powered, "AirlockWash", airlock_fixture, Vector3(0, 0.0, 13.55),
		Color(1.0, 0.89, 0.69), 2.45, 5.4, 62.0)
	var standby := group(fixtures, "AirlockStandby")
	standby.add_to_group(&"arca_sector_b_standby", true)
	luminaire(standby, airlock_fixture, 0.0, false)
	return root


func add_maintenance_workstation(root: Node3D) -> void:
	var work := group(root, "DiagnosticWorkstation")
	var desk := solid(work, "ServiceTable", Vector3(2.05, 0.86, 0.94),
		Vector3(-3.55, 0.43, -11.8), "frame")
	desk.get_node("Mesh").free()
	visual(desk, "BenchSurface", Vector3(2.05, 0.095, 0.94), Vector3(0, 0.3825, 0), "frame")
	for side: float in [-0.86, 0.86]:
		visual(desk, "Leg%d" % roundi(side * 100), Vector3(0.12, 0.77, 0.81),
			Vector3(side, -0.045, 0), "steel")
	var display := kit(work, "instrument_display", "DiagnosticCRT", Vector3(-4.12, 1.086, -12.04))
	display.scale = Vector3(0.57, 0.55, 2.8)
	visual(work, "PowerLamp", Vector3(0.028, 0.026, 0.02), Vector3(-3.95, 0.92, -11.833), "indicator")
	visual(work, "ServiceMap", Vector3(0.46, 0.007, 0.31), Vector3(-3.52, 0.866, -11.93), "paper").rotation.y = 0.21
	for index in 4:
		visual(work, "MapRoute%d" % index, Vector3(0.23 - index * 0.025, 0.003, 0.015),
			Vector3(-3.54, 0.872, -12.005 + index * 0.041), "track").rotation.y = 0.21
	var chair := group(work, "KnockedChair")
	chair.position = Vector3(-4.23, 0.32, -10.92)
	chair.rotation = Vector3(0.39, -0.36, -1.21)
	visual(chair, "Seat", Vector3(0.40, 0.073, 0.37), Vector3(0, 0.11, 0), "gasket")
	visual(chair, "Back", Vector3(0.39, 0.33, 0.072), Vector3(0, 0.34, -0.18), "frame")
	var feet: Array[Vector2] = [Vector2(-0.15, -0.14), Vector2(0.15, -0.14), Vector2(-0.15, 0.14), Vector2(0.15, 0.14)]
	for index: int in feet.size():
		var leg := feet[index]
		visual(chair, "Leg%d" % index, Vector3(0.046, 0.36, 0.052), Vector3(leg.x, -0.09, leg.y), "pipe")
	var shelf := group(work, "SpareParts")
	shelf.position = Vector3(-10.55, 0, 0.6)
	for tier in 3:
		var y: float = 0.46 + tier * 0.53
		visual(shelf, "Tray%d" % tier, Vector3(0.65, 0.065, 1.75), Vector3(0, y, 0), "wash_band")
		visual(shelf, "PartsBin%d" % tier, Vector3(0.43, 0.24, 0.52), Vector3(-0.04, y + 0.15, 0.39 - tier * 0.36),
			"hazard_trim" if tier == 0 else "gasket")
	for end: float in [-0.83, 0.83]:
		visual(shelf, "Upright%d" % roundi(end * 100), Vector3(0.55, 1.83, 0.076), Vector3(0, 0.915, end), "steel")
	# Reserve supervision beside the bench, clear of the raptor's table leap on the east side.
	var rack_body := solid(work, "ReserveRack", Vector3(0.96, 2.12, 0.62), Vector3(-5.6, 1.06, -13.49), "")
	var captions: Array[String] = ["TRANSFER LOOP", "THIRD ENERGY RESERVE"]
	var colors: Array[Color] = [Color(0.48, 0.70, 0.41), Color(0.298, 0.659, 0.718)]
	supervision_rack(rack_body, "Rack", Vector3(0, -1.06, 0.03), 0.0, captions, colors)
	var takeoff := marker(work, "TableJump", Vector3(-1.08, 0, -11.8))
	takeoff.add_to_group("arca_raptor_jump", true)
	marker(takeoff, "Landing", Vector3(-2.47, 0.905, 0))
	var descent := marker(work, "TableDescent", Vector3(-3.55, 0.87, -11.8))
	descent.add_to_group("arca_raptor_jump", true)
	marker(descent, "Landing", Vector3(-2.21, -0.825, 0))


## The lowered corridor carries services beside the passage: wall trunking on
## the right and one supported pipe on the left. Nothing on the route hangs
## below 2.30 m.
func corridor_services(parent: Node3D) -> void:
	var services := group(parent, "WallServices")
	visual(services, "CableTrunking", Vector3(0.07, 0.11, 29.5), Vector3(1.965, 2.22, 15.25), "steel")
	visual(services, "TrunkingDrop", Vector3(0.07, 1.0, 0.11), Vector3(1.965, 1.67, 15.25 + 0.75), "steel")
	tubing(services, "ServicePipe", Vector3(-1.87, 2.37, 0.5), Vector3(-1.87, 2.37, 30.0), 0.055, "pipe")
	for z: float in [0.5, 30.0]:
		flange(services, "WallCollar%d" % roundi(z * 10), Vector3(-1.87, 2.37, z + (0.03 if z < 1 else -0.03)),
			Vector3.BACK, 0.1)
	for index: int in 15:
		var z: float = 1.5 + 2.0 * index
		if z > 8.0 and z < 14.0:
			continue # The pipe spans the recess mouth without a wall bracket.
		visual(services, "PipeBracket%d" % index, Vector3(0.16, 0.03, 0.05), Vector3(-1.93, 2.30, z), "steel")
	for z: float in [6.0, 14.5, 23.0]:
		flange(services, "PipeFlange%d" % roundi(z * 10), Vector3(-1.87, 2.37, z), Vector3.BACK, 0.085)


func interior_model(parent: Node3D, node_name: String, model: String, point: Vector3,
		yaw_degrees: float = 0.0) -> Node3D:
	var instance: Node3D = load(INTERIOR + model + ".glb").instantiate()
	instance.name = node_name
	instance.position = point
	instance.rotation.y = deg_to_rad(yaw_degrees)
	parent.add_child(instance)
	return instance


func fit_security_interior(parent: Node3D) -> void:
	var fit := group(parent, "InteriorKit")
	for z: float in [2.05, 7.65, 14.65, 24.55, 28.2]:
		interior_model(fit, "ServicePortal", "service_portal", Vector3(0, 0, z))
	for z: float in [3.95, 7.05, 15.55, 24.05, 27.65]:
		# A shallow cross-section keeps the shoulder camera below the bridge.
		interior_model(fit, "DuctBridge", "duct_bridge", Vector3(0, CORRIDOR_CEILING, z)).scale = Vector3(2.0, 0.30, 1.0)
	for z: float in [3.4, 5.4, 9.05, 11.05, 13.05, 17.65, 23.1, 27.2]:
		interior_model(fit, "EastCassette", "wall_cassette", Vector3(1.96, 0, z), -90.0)
	for z: float in [4.5, 15.2, 25.8]:
		interior_model(fit, "WestCassette", "wall_cassette", Vector3(-1.96, 0, z), 90.0)
	materials["corridor_enamel"] = load(OFFICE + "paint.tres")
	for z: float in [3.4, 5.4, 9.05, 11.05, 13.05, 23.1, 27.2]:
		visual(fit, "UpperEnamel", Vector3(0.018, 0.41, 1.73),
			Vector3(1.974, 1.947, z), "corridor_enamel")
	kit(fit, "threshold_tread", "RecessTread", Vector3(-5.18, 0, 11.0), 90.0, STATION)
	for x: float in [-0.84, 0.84]:
		visual(fit, "GuideStripe", Vector3(0.045, 0.0025, 26.3), Vector3(x, 0.003, 15), "hazard_trim")
	var title := sign_label(fit, "RecessDirection", "B-03  /  HABITAT OPS",
		Vector3(-4.906, 2.451, 11.0), 90.0, SIGN_TEXT)
	title.pixel_size = 0.003
	wall_stain(fit, "CondensateRun", Vector3(1.918, 1.93, 13.65), -90.0,
		Vector2(0.18, 0.23), "oxidized_steel")


func fit_office_interior(parent: Node3D) -> void:
	var fit := group(parent, "InteriorKit")
	# The steel face sits beyond the finished bore. Opening collision is owned by the shell.
	interior_model(fit, "EntryPortal", "service_portal", Vector3(0, 0, 0.60)).scale = Vector3(0.82, 1.026, 1.0)
	for x: float in [-4.55, 4.55]:
		for z: float in [2.1, 4.1, 6.1, 8.1]:
			interior_model(fit, "CeilingService", "duct_bridge", Vector3(x, ROOM_CEILING, z), 90.0)
	for z: float in [2.6, 4.56, 7.4]:
		interior_model(fit, "EastCassette", "wall_cassette", Vector3(5.94, 0, z), -90.0)
	for x: float in [-3.0, -1.0]:
		# Fit the new instrumentation to the existing 1.5 x 1.5 x 0.5 m hull.
		var body := solid(fit, "ConsoleHull", Vector3(1.5, 1.5, 0.5), Vector3(x, 0.75, 9.75), "")
		interior_model(body, "Console", "service_console", Vector3(0, -0.75, 0.04), 180.0)
		var face := kit(fit, "instrument_display", "OperationsDisplay", Vector3(x, 1.28, 9.48), 180.0)
		face.scale = Vector3.ONE * 0.74
		var screen: MeshInstance3D = face.get_node("Phosphor")
		var phosphor: ShaderMaterial = screen.mesh.material.duplicate()
		phosphor.set_shader_parameter("sweep_speed", 0.0)
		screen.material_override = phosphor
	kit(fit, "threshold_tread", "OfficeTread", Vector3(0, 0, 0.32), 0.0, STATION)
	visual(fit, "RecordsFloorJoint", Vector3(0.048, 0.002, 6.1), Vector3(-2.04, 0.003, 5.33), "bare_steel")
	visual(fit, "TelemetryFloorJoint", Vector3(0.048, 0.002, 6.1), Vector3(1.94, 0.003, 5.33), "bare_steel")


func dress_security(parent: Node3D) -> void:
	var evidence := group(parent, "CondensateAndTracks")
	visual(evidence, "CondensateHousing", Vector3(0.20, 0.85, 0.78), Vector3(-4.90, 0.49, 8.61), "frame")
	tubing(evidence, "CondensateFeed", Vector3(-4.87, CORRIDOR_CEILING, 8.55), Vector3(-4.87, 0.89, 8.55), 0.065, "pipe")
	flange(evidence, "FeedFlange", Vector3(-4.87, 1.62, 8.55), Vector3.UP, 0.09, "oxidized_steel")
	tubing(evidence, "DrainSpout", Vector3(-4.86, 0.70, 8.55), Vector3(-4.55, 0.58, 8.55), 0.043, "pipe")
	wet_resin(evidence, "WaterAtDrain", Vector3(-4.28, 0.004, 8.64), Vector2(1.92, 0.94))
	wall_stain(evidence, "DampWall", Vector3(-4.995, 1.05, 8.55), 90, Vector2(0.24, 0.62), "damp")
	wall_stain(evidence, "RustUnderFlange", Vector3(-4.994, 1.38, 8.8), 90, Vector2(0.06, 0.22), "oxidized_steel")
	condensate_evidence(parent, evidence)
	visual(evidence, "FeedTray", Vector3(0.47, 0.085, 0.32), Vector3(-4.67, 0.06, 9.31), "oxidized_steel").rotation.y = -0.49
	for index: int in 3:
		visual(evidence, "FeedWrapper%d" % index, Vector3(0.17, 0.014, 0.14),
			Vector3(-4.53 + index * 0.13, 0.022, 9.43 + index * 0.105), "paper").rotation.y = index * 0.68
	tracks(evidence, Vector3(0.36, 0.026, 28.25), Vector3(-0.33, 0.026, 24.5), 6)
	var alcove := group(evidence, "AlcoveTracks")
	tracks(alcove, Vector3(-0.4, 0.026, 12.8), Vector3(-3.75, 0.026, 9.45), 7)
	# Emergency storage is recessed into the side of the circulation path.
	var locker := solid(parent, "RescueLocker", Vector3(0.44, 1.36, 1.18),
		Vector3(1.77, 0.68, 15.25), "wash_band")
	visual(locker, "DoorPanel", Vector3(0.034, 1.12, 0.99), Vector3(-0.236, 0, 0), "frame")
	visual(locker, "Latch", Vector3(0.043, 0.15, 0.065), Vector3(-0.264, 0.12, 0.39), "hazard_trim")
	sign_label(parent, "RescueLockerLabel", "EMERGENCY\nRESPONSE", Vector3(1.503, 1.08, 15.25), -90, COOL)


func dress_office(parent: Node3D) -> void:
	var desk := group(parent, "EvacuationRecords")
	for index: int in 3:
		var x: float = -4.2 + index * 1.43
		var shelf := office_model(desk, "FileBay%d" % index, "records_shelf", Vector3(x, 1.94, 9.84))
		shelf.rotation.y = PI
		for slot: int in 3:
			visual(desk, "File%d_%d" % [index, slot], Vector3(0.33, 0.36, 0.17),
				Vector3(x - 0.38 + slot * 0.38, 1.87, 9.77), "paper" if slot == 1 else "frame")
	var board := visual(desk, "TransferBoard", Vector3(2.12, 0.86, 0.065), Vector3(0.33, 1.90, 9.95), "gasket")
	visual(board, "Line", Vector3(1.86, 0.014, 0.012), Vector3(0, 0.11, -0.037), "pipe")
	var board_text := sign_label(desk, "TransferStatus", "FREIGHT STATUS\n01   LIVE CARGO\n02   HOLD / LOCKDOWN",
		Vector3(0.33, 1.93, 9.905), 180, Color(0.69, 0.86, 0.79))
	board_text.pixel_size = 0.0036
	# The existing desk shells still own the collision and interaction positions.
	for x: float in [-3.4, 2.6]:
		var suffix := str(roundi(x * 10))
		visual(desk, "WorktopEdge" + suffix, Vector3(2.02, 0.027, 0.035),
			Vector3(x, 0.778, 3.48), "bare_steel")
	var display := kit(desk, "instrument_display", "HabitatMonitor", Vector3(2.79, 1.15, 4.18), 180)
	display.scale = Vector3.ONE * 0.78
	var phosphor: MeshInstance3D = display.get_node("Phosphor")
	var signal_material: ShaderMaterial = phosphor.mesh.material.duplicate()
	signal_material.set_shader_parameter("sweep_speed", 0.0)
	phosphor.material_override = signal_material
	visual(desk, "DisplayStand", Vector3(0.22, 0.12, 0.20), Vector3(2.79, 0.86, 4.18), "gasket")
	visual(desk, "Keyboard", Vector3(0.42, 0.026, 0.16), Vector3(2.79, 0.826, 3.86), "gasket")
	for index: int in 4:
		visual(desk, "LooseReport%d" % index, Vector3(0.21, 0.006, 0.30),
			Vector3(3.05 + 0.14 * index, 0.818 + 0.007 * index, 4.05 - 0.12 * index),
			"paper").rotation.y = 0.9 * index
	visual(desk, "TippedTray", Vector3(0.32, 0.052, 0.26), Vector3(4.98, 0.12, 9.37), "oxidized_steel").rotation.z = 0.63
	for page: int in 3:
		visual(desk, "DroppedManifest%d" % page, Vector3(0.22, 0.006, 0.30),
			Vector3(-5.08 + page * 0.12, 0.025 + page * 0.008, 6.0 - page * 0.32),
			"paper").rotation.y = -0.29 + 0.41 * page
	# Wear at the contact points: scuffed band under the air return and worn
	# floor in front of the consoles.
	wall_stain(desk, "ScuffedBand", Vector3(5.995, 0.55, 4.4), -90, Vector2(0.42, 0.18), "oxidized_steel")
	stain(desk, "WornResin", Vector3(-2.0, 0.011, 9.05), Vector2(1.3, 0.36), "track")


func dress_freight(parent: Node3D) -> void:
	var breach := group(parent, "DamagedFreightEntrance")
	var steel := "oxidized_steel"
	# Broken shutter pieces face the hall. All remnants stay above the 2.40 m bore.
	visual(breach, "ShutterDrum", Vector3(0.29, 0.22, 3.33), Vector3(-6.92, 2.54, 11.5), steel)
	for index: int in 4:
		var rib := visual(breach, "BentSlat%d" % index, Vector3(0.05, 0.05, 1.48 - 0.23 * index),
			Vector3(-6.86 + 0.02 * index, 2.42 + 0.035 * index, 12.17 + 0.09 * index), steel)
		rib.rotation.x = 0.06 + 0.04 * index
	visual(breach, "PulledGuide", Vector3(0.11, 2.2, 0.12), Vector3(-6.95, 1.18, 13.16), "pipe").rotation.x = -0.12
	visual(breach, "FallenSection", Vector3(0.95, 0.065, 0.53), Vector3(-6.47, 0.068, 12.88), steel).rotation.y = 0.44
	tubing(breach, "TrunkCable", Vector3(-7.02, 2.38, 9.78), Vector3(-7.02, 1.9, 9.78), 0.025, "gasket")
	tubing(breach, "TornCableTail", Vector3(-7.02, 1.9, 9.78), Vector3(-6.63, 1.6, 9.77), 0.025, "gasket")
	visual(breach, "FreightBulkheadLeaf", Vector3(0.31, 2.55, 2.96), Vector3(-12.41, 1.275, 11.94), "frame")
	for index: int in 5:
		visual(breach, "BulkheadRib%d" % index, Vector3(0.11, 0.12, 2.81),
			Vector3(-12.22, 0.40 + 0.45 * index, 11.94), steel)
	sign_label(breach, "BulkheadNotice", "FREIGHT SHAFT  /  SEALED", Vector3(-12.245, 2.13, 11.94), 90, COOL).pixel_size = 0.0045
	for z: float in [10.84, 12.12]:
		visual(breach, "TransportGuide%d" % roundi(z * 100), Vector3(4.7, 0.027, 0.10), Vector3(-9.9, 0.022, z), "bare_steel")
	tracks(breach, Vector3(-11.69, 0.029, 11.44), Vector3(-4.72, 0.029, 11.75), 10)
	stain(breach, "DraggedBlood", Vector3(-7.01, 0.032, 12.04), Vector2(0.98, 0.19), "dried_blood")
	stain(breach, "SeepAtBulkhead", Vector3(-12.0, 0.012, 13.2), Vector2(0.55, 0.42), "water")
	wall_stain(breach, "RustAtSeal", Vector3(-12.495, 0.55, 13.75), 90, Vector2(0.12, 0.42), "oxidized_steel")
	visual(parent, "CabinKickPlate", Vector3(2.78, 0.24, 0.1), Vector3(0, 0.12, 17.452), "bare_steel")
	for sign_x: float in [-1.97, 1.97]:
		tubing(parent, "CabinHandrail%d" % roundi(sign_x * 100), Vector3(sign_x, 1.08, 15.27),
			Vector3(sign_x, 1.08, 17.33), 0.049, "bare_steel")


## A suspended ceiling at a local clear height. The collision is a one-sided
## plane so a future navigation bake cannot mistake the roof for a walking
## floor. The panel material is world triplanar, so the 0.60 m grid keeps one
## phase and orientation across every connected space.
## Soffit finishes follow the room's function: painted concrete with shallow
## steel ribs in plant and freight rooms, steel pans in corridors and the cabin,
## and the acoustic grid only in the habitat office.
func ceiling(parent: Node3D, node_name: String, footprint: Rect2, height: float,
		finish: String = "ceiling_soffit", rib_axis: String = "") -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_mask = 0
	body.position = Vector3(footprint.get_center().x, height, footprint.get_center().y)
	var corner_point := Vector3(footprint.size.x * 0.5, 0, footprint.size.y * 0.5)
	var a := -corner_point
	var b := Vector3(corner_point.x, 0, -corner_point.z)
	var c := corner_point
	var d := Vector3(-corner_point.x, 0, corner_point.z)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(PackedVector3Array([a, d, c, a, c, b]))
	var collider := CollisionShape3D.new()
	collider.name = "Underside"
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	var panels := visual(body, "Visual", Vector3(footprint.size.x, 0.04, footprint.size.y),
		Vector3.UP * 0.02, finish)
	panels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if rib_axis.is_empty():
		return
	# Shallow downstand ribs on a 2.0 m grid, 0.09 m deep so the TPS camera
	# keeps its clearance below the 2.65 m soffit.
	var along_x := rib_axis == "x"
	var span := footprint.size.y if along_x else footprint.size.x
	var length := footprint.size.x if along_x else footprint.size.y
	var count := floori(span / BAY)
	for index: int in range(1, count + 1):
		var offset := -span * 0.5 + (span - (count - 1) * BAY) * 0.5 + (index - 1) * BAY
		var size := Vector3(length, 0.09, 0.16) if along_x else Vector3(0.16, 0.09, length)
		var center := Vector3(0, -0.045, offset) if along_x else Vector3(offset, -0.045, 0)
		var rib := visual(body, "Rib%d" % index, size, center, "steel")
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Vertical closure between two soffit heights, with collision so the camera
## cannot look into the plenum.
func soffit_step(parent: Node3D, node_name: String, base: Vector3, length: float, along_z: bool,
		low: float, high: float) -> void:
	var size := Vector3(0.06, high - low, length) if along_z else Vector3(length, high - low, 0.06)
	var step := solid(parent, node_name, size, Vector3(base.x, (low + high) * 0.5, base.z), "wall_panel")
	step.get_node("Mesh").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var edge := Vector3(0.08, 0.03, length) if along_z else Vector3(length, 0.03, 0.08)
	visual(step, "Edge", edge, Vector3.DOWN * ((high - low) * 0.5 - 0.015), "steel")


## Clinical white wall face above the 2.65 m bay top inside a raised soffit.
func upstand(parent: Node3D, node_name: String, base: Vector3, length: float, along_z: bool,
		low: float, high: float) -> void:
	var size := Vector3(0.01, high - ROOM_CEILING, length) if along_z else Vector3(length, high - ROOM_CEILING, 0.01)
	visual(parent, node_name, size, Vector3(base.x, (ROOM_CEILING + high) * 0.5, base.z), "wall_panel")


func station_sign(parent: Node3D, node_name: String, text: String, center: Vector3,
		yaw: float, width: float, height: float = 0.34) -> void:
	var sign_root := group(parent, node_name)
	sign_root.position = center
	sign_root.rotation.y = deg_to_rad(yaw)
	visual(sign_root, "EnamelPlate", Vector3(width, height, 0.085), Vector3.ZERO, "service_blue")
	visual(sign_root, "CodeStripe", Vector3(0.064, height * 0.78, 0.009),
		Vector3(-width * 0.5 + 0.077, 0, 0.046), "hazard_trim")
	var label := sign_label(sign_root, "Stencil", text, Vector3(0.042, 0, 0.054), 0, SIGN_TEXT)
	label.pixel_size = 0.0041 * minf(1.0, height / 0.34)


## Surface-mounted industrial luminaire under a soffit; lowest point 0.085 m
## below the ceiling.
func luminaire(parent: Node3D, point: Vector3, yaw: float = 0.0, lit: bool = true) -> void:
	var piece := "ceiling_luminaire" if lit else "ceiling_luminaire_unlit"
	kit(parent, piece, "Luminaire_%d_%d" % [roundi(point.x * 100), roundi(point.z * 100)],
		point, yaw, STATION)


func fault_beacon(parent: Node3D) -> void:
	visual(parent, "Housing", Vector3(0.37, 0.23, 0.105), Vector3.ZERO, "frame")
	visual(parent, "RedLens", Vector3(0.27, 0.12, 0.045), Vector3(0, 0, 0.075), "emergency_red")


func animate_loop(parent: Node3D, node_name: String, target: NodePath, times: Array[float], values: Array) -> void:
	var clip := Animation.new()
	clip.length = times[-1]
	clip.loop_mode = Animation.LOOP_LINEAR
	var track := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(track, target)
	for index: int in times.size():
		clip.track_insert_key(track, times[index], values[index])
	var library := AnimationLibrary.new()
	library.add_animation("cycle", clip)
	var animation := AnimationPlayer.new()
	animation.name = node_name
	animation.add_animation_library("", library)
	animation.autoplay = "cycle"
	parent.add_child(animation)


func local_sound(parent: Node3D, node_name: String, file: String, point: Vector3, volume: float, distance: float) -> void:
	var audio := AudioStreamPlayer3D.new()
	audio.name = node_name
	audio.stream = load("res://arca/audio/env/" + file + ".wav")
	audio.position = point
	audio.volume_db = volume
	audio.max_distance = distance
	audio.autoplay = true
	parent.add_child(audio)


func condensate_evidence(parent: Node3D, evidence: Node3D) -> void:
	# The smaller prints stop underneath the damaged return, separate from the
	# large raptor trail to the drinking station.
	var trace := group(evidence, "SmallClawTrail")
	trace.position = Vector3(-4.62, 0.025, 12.55)
	trace.scale = Vector3(0.39, 1, 0.39)
	tracks(trace, Vector3(-0.38, 0, -2.0), Vector3(-0.46, 0, 2.25), 6)
	for index: int in 3:
		var scar := visual(evidence, "GrilleClaw%d" % index, Vector3(0.013, 0.018, 0.25 - index * 0.034),
			Vector3(-4.68, 0.92 + index * 0.092, 13.22 - index * 0.058), "oxidized_steel")
		scar.rotation.x = 0.52
	visual(evidence, "PriedLouver", Vector3(0.075, 0.048, 0.38), Vector3(-4.61, 0.86, 13.17), "pipe").rotation.y = -0.41
	var droplet := visual(evidence, "FallingCondensate", Vector3(0.016, 0.043, 0.016),
		Vector3(-4.54, 0.55, 8.55), "water")
	droplet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	animate_loop(evidence, "DripFall", NodePath("FallingCondensate:position:y"),
		[0.0, 1.60, 1.96, 2.10], [0.57, 0.57, 0.024, 0.024])
	local_sound(evidence, "LeakingDrain", "condensate", Vector3(-4.54, 0.18, 8.55), -15, 6.0)
	station_sign(parent, "InspectionNotice", "RETURN AIR  /  B-02", Vector3(-4.957, 1.95, 13.3), 90, 1.25, 0.26)


func office_instruments(parent: Node3D) -> void:
	var wall := group(parent, "HabitatTelemetry")
	wall.position = Vector3(2.69, 1.6, 9.74)
	wall.rotation.y = PI
	office_model(wall, "Rack", "telemetry_rack", Vector3.ZERO)
	visual(wall, "InstrumentRail", Vector3(3.03, 0.10, 0.06), Vector3(0, 0.48, 0.163), "pipe")
	visual(wall, "ServiceLampHousing", Vector3(1.14, 0.085, 0.14), Vector3(0, 0.67, 0.222), "gasket")
	visual(wall, "ServiceLampDiffuser", Vector3(1.07, 0.018, 0.09), Vector3(0, 0.618, 0.234), "light_emissive")
	var panel_labels := ["PADDOCK A", "PADDOCK B", "THIRD ENERGY"]
	for index: int in panel_labels.size():
		var x := (index - 1) * 1.02
		var monitor := kit(wall, "instrument_display", "Monitor%d" % index, Vector3(x, 0.068, 0.208))
		var screen: MeshInstance3D = monitor.get_node("Phosphor")
		var material: ShaderMaterial = screen.mesh.material.duplicate()
		material.set_shader_parameter("channel", 0.29 * index)
		material.set_shader_parameter("sweep_speed", 0.0)
		material.set_shader_parameter("offline", index == 1)
		material.set_shader_parameter("phosphor", Color(0.298, 0.659, 0.718) if index == 2 else Color(0.48, 0.70, 0.41))
		screen.material_override = material
		var caption := sign_label(wall, "MonitorCaption%d" % index, panel_labels[index],
			Vector3(x, -0.44, 0.162), 0, COOL)
		caption.pixel_size = 0.0024
		for button: int in 4:
			visual(wall, "Switch%d_%d" % [index, button], Vector3(0.09, 0.058, 0.035),
				Vector3(x - 0.21 + 0.14 * button, -0.56, 0.167),
				"indicator" if button == 0 else "gasket")
	# Third Energy reaches the rack through one insulated, lit conductor.
	tubing(parent, "RackMains", Vector3(3.91, 2.31, 9.75), Vector3(3.91, ROOM_CEILING, 9.75), 0.049, "gasket")
	tubing(parent, "ThirdEnergyFeed", Vector3(3.71, 2.31, 9.75), Vector3(3.71, ROOM_CEILING, 9.75), 0.03, "third_energy")
	for y: float in [2.38, 2.56]:
		flange(parent, "FeedInsulator%d" % roundi(y * 100), Vector3(3.71, y, 9.75), Vector3.UP, 0.05, "ceramic")
	local_sound(parent, "RackHum", "equipment_hum", Vector3(2.7, 1.6, 9.6), -20, 7.5)

	# The protruding drawer is in the cabinet recess, outside the playable lane.
	var cabinet := group(parent, "RecordsCabinetFront")
	cabinet.position = Vector3(-5.51, 1.0, 6.5)
	cabinet.rotation.y = PI * 0.5
	for index: int in 4:
		var height: float = -0.65 + index * 0.42
		var extension: float = 0.19 if index == 2 else 0.01
		visual(cabinet, "Drawer%d" % index, Vector3(2.23, 0.36, 0.09),
			Vector3(0, height, extension), "service_blue")
		visual(cabinet, "Pull%d" % index, Vector3(0.26, 0.045, 0.05),
			Vector3(0, height + 0.055, extension + 0.063), "hazard_trim")
	visual(cabinet, "FilingTray", Vector3(2.16, 0.043, 0.32), Vector3(0, 0.041, 0.02), "gasket")
	for index: int in 3:
		visual(cabinet, "File%d" % index, Vector3(0.23, 0.019, 0.25),
			Vector3(-0.62 + 0.52 * index, 0.068, 0.08), "paper").rotation.y = 0.08 * index


func lift_systems(parent: Node3D) -> void:
	var cabin := group(parent, "EvacuationCarriage")
	visual(cabin, "BackLiner", Vector3(4.02, 2.45, 0.10), Vector3(0, 1.325, 17.43), "service_blue")
	for x: float in [-1.81, 1.81]:
		var rib := visual(cabin, "VerticalRib%d" % roundi(x * 100), Vector3(0.125, 2.5, 0.12),
			Vector3(x, 1.35, 17.34), "pipe")
		visual(rib, "DoorGuideLamp", Vector3(0.035, 1.47, 0.014), Vector3(0, -0.14, -0.067),
			"light_emissive").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	station_sign(cabin, "CarNumber", "B-04   /   SURFACE TRANSFER", Vector3(0, 2.12, 17.36), 180, 3.42)
	var call_panel := group(cabin, "CallPanel")
	call_panel.position = Vector3(1.23, 1.4, 17.30)
	call_panel.rotation.y = PI
	visual(call_panel, "Plate", Vector3(0.43, 0.62, 0.066), Vector3.ZERO, "frame")
	visual(call_panel, "ReadyLamp", Vector3(0.10, 0.048, 0.026), Vector3(0.10, 0.18, 0.044), "indicator")
	visual(call_panel, "EmergencyStop", Vector3(0.089, 0.089, 0.034), Vector3(0.10, -0.17, 0.044), "emergency_red")
	var beacon := group(parent, "FreightFaultBeacon")
	beacon.position = Vector3(-6.94, 2.15, 13.6)
	beacon.rotation.y = PI * 0.5
	fault_beacon(beacon)
	for z: float in [10.84, 12.12]:
		visual(parent, "HallCargoGuide%d" % roundi(z * 100), Vector3(4.12, 0.016, 0.10),
			Vector3(-5.15, 0.011, z), "bare_steel")
	for x: float in [-1.27, 1.27]:
		visual(cabin, "ThresholdStripe%d" % roundi(x * 100), Vector3(0.13, 0.008, 1.75),
			Vector3(x, 0.012, 14.15), "hazard_trim")
	kit(cabin, "threshold_tread", "Sill", Vector3(0, 0.002, 14.53), 0.0, STATION)
	local_sound(parent, "CableDrive", "equipment_hum", Vector3(1.7, 2.3, 16.1), -25, 8.0)


func maintenance_services(parent: Node3D) -> void:
	station_sign(parent, "SectorMark", "B-01   /   TRANSFER MAINTENANCE",
		Vector3(-10.757, 1.75, 3.4), 90, 3.1)
	var manifold := group(parent, "IsolationManifold")
	manifold.position = Vector3(-10.10, 2.30, -8.2)
	visual(manifold, "FeedBox", Vector3(0.66, 0.62, 0.6), Vector3(-0.37, -0.12, 0), "frame")
	visual(manifold, "FeedCover", Vector3(0.10, 0.42, 0.39), Vector3(-0.013, -0.12, 0), "service_blue")
	tubing(parent, "MainRiser", Vector3(-10.35, 2.42, -8.2), Vector3(-10.35, ROOM_CEILING, -8.2), 0.10, "pipe")
	tubing(parent, "ReturnRiser", Vector3(-10.50, 2.50, 5.6), Vector3(-10.50, ROOM_CEILING, 5.6), 0.08, "pipe")
	tubing(parent, "SupplyTurnDown", Vector3(-10.1, 2.30, 5.6), Vector3(-10.1, 1.95, 5.6), 0.11, "pipe")
	visual(parent, "IsolationBox", Vector3(0.64, 0.56, 0.58), Vector3(-10.39, 1.81, 5.6), "frame")
	visual(parent, "IsolationHandle", Vector3(0.11, 0.11, 0.40), Vector3(-10.02, 1.86, 5.6), "hazard_trim")
	var grille := kit(parent, "vent_grille", "InspectionGrille", Vector3(-10.75, 0.18, -10.4), 90.0)
	grille.scale = Vector3(0.6, 0.55, 0.4)
	local_sound(parent, "PumpHum", "equipment_hum", Vector3(-10, 1.1, -2.9), -16, 11.0)


func extractor(parent: Node3D) -> void:
	var fan := group(parent, "ShaftExtractor")
	fan.position = Vector3(6.9, 1.75, 9.6)
	fan.rotation.y = -PI * 0.5
	visual(fan, "Housing", Vector3(1.28, 1.28, 0.23), Vector3.ZERO, "frame")
	var recess := group(fan, "Recess")
	recess.rotation.x = PI * 0.5
	tubing(recess, "Duct", Vector3(0, 0.12, 0), Vector3(0, 0.18, 0), 0.55, "gasket")
	var rotor := group(fan, "Rotor")
	rotor.position.z = 0.20
	for blade: int in 5:
		var arm := group(rotor, "Arm%d" % blade)
		arm.rotation.z = blade * TAU / 5.0
		visual(arm, "Blade", Vector3(0.21, 0.40, 0.038), Vector3(0.03, 0.26, 0),
			"oxidized_steel").rotation.z = -0.29
	tubing(recess, "Hub", Vector3(0, 0.19, 0), Vector3(0, 0.23, 0), 0.095, "pipe")
	for index: int in 5:
		var height := (index - 2) * 0.18
		visual(fan, "Guard%d" % index, Vector3(0.94 - absf(height) * 0.6, 0.025, 0.033),
			Vector3(0, height, 0.24), "pipe")
	animate_loop(fan, "FanMotor", NodePath("Rotor:rotation:z"), [0.0, 1.15], [0.0, TAU])
	local_sound(fan, "FanRumble", "equipment_hum", Vector3(0, 0, 0.25), -26, 6.0)


func office_model(parent: Node3D, node_name: String, model: String, point: Vector3) -> Node3D:
	var instance: Node3D = load(OFFICE + model + ".glb").instantiate()
	instance.name = node_name
	instance.position = point
	parent.add_child(instance)
	return instance


func office_desk(parent: Node3D, node_name: String, size: Vector3, point: Vector3) -> void:
	var body := solid(parent, node_name, size, point, "")
	var model := office_model(body, "DeskModel", "operations_desk", Vector3.DOWN * size.y * 0.5)
	model.scale = size / Vector3(2.2, 0.8, 1.0)
	# An overlay stays just inside the chamfer and uses world-scale UVs.
	visual(body, "Laminate", Vector3(size.x - 0.07, 0.003, size.z - 0.07),
		Vector3(0, size.y * 0.5 + 0.0006, 0), "office_worktop")


func office_architecture(shell: Node3D) -> void:
	var trim := group(shell, "OfficeFinishes")
	office_wall_panels(trim, "BackPanels", Vector3(0, 0, 9.989), PI, 6, 2.0)
	office_wall_panels(trim, "LeftPanels", Vector3(-5.989, 0, 5.23), PI * 0.5, 5, 1.86)
	office_wall_panels(trim, "RightPanels", Vector3(5.989, 0, 5.23), -PI * 0.5, 5, 1.86)
	office_wall_panels(trim, "FrontPanelsLeft", Vector3(-3.75, 0, 0.511), 0, 2, 2.25)
	office_wall_panels(trim, "FrontPanelsRight", Vector3(3.75, 0, 0.511), 0, 2, 2.25)
	# Face both halves of the joined bore with one folded steel liner.
	# The two shared frames reach 0.583 m from the attachment plane.
	visual(trim, "HeadLiner", Vector3(DOOR_WIDTH, 0.008, 1.18),
		Vector3(0, DOOR_HEIGHT + 0.002, 0), "frame")
	for x: float in [-1.62, 1.62]:
		visual(trim, "JambCover", Vector3(0.082, 2.4, 0.045), Vector3(x, 1.2, 0.527), "bare_steel")
		for y: float in [0.28, 1.2, 2.19]:
			visual(trim, "JambFastener", Vector3(0.022, 0.028, 0.011), Vector3(x, y, 0.555), "gasket")

	# Expose a service pocket above the visual ceiling. The one-sided
	# soffit collision stays continuous across the opening.
	var roof := shell.get_node("OfficeCeiling/Visual") as MeshInstance3D
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tile := BoxMesh.new()
	for segment: Array in [
		[Vector2(13.0, 6.99), Vector2(0, 3.495)],
		[Vector2(13.0, 1.71), Vector2(0, 9.645)],
		[Vector2(6.19, 1.8), Vector2(-3.405, 7.89)],
		[Vector2(5.01, 1.8), Vector2(3.995, 7.89)],
	]:
		var size: Vector2 = segment[0]
		var center: Vector2 = segment[1]
		tile.size = Vector3(size.x, 0.04, size.y)
		tiles.append_from(tile, 0, Transform3D(Basis.IDENTITY, Vector3(center.x, 0, center.y - 5.25)))
	tiles.set_material(materials["ceiling_panel"])
	roof.mesh = tiles.commit()
	visual(trim, "PlenumBacking", Vector3(2.1, 0.04, 2.1), Vector3(0.59, 3.015, 7.89), "gasket")
	for x: float in [-0.31, 0.29, 0.89, 1.49]:
		visual(trim, "CeilingTee", Vector3(0.027, 0.029, 1.82), Vector3(x, 2.674, 7.89), "bare_steel")
	for z: float in [6.99, 7.59, 8.19, 8.79]:
		visual(trim, "CeilingTee", Vector3(1.83, 0.028, 0.027), Vector3(0.59, 2.674, z), "bare_steel")
	visual(trim, "ShiftedTile", Vector3(0.575, 0.027, 0.57),
		Vector3(1.15, 2.744, 8.51), "ceiling_panel").rotation.z = 0.16
	visual(trim, "SupplyDuct", Vector3(0.41, 0.19, 2.02), Vector3(0.42, 2.926, 7.9), "bare_steel")
	for z: float in [7.20, 7.78, 8.36]:
		visual(trim, "DuctStrap", Vector3(0.45, 0.21, 0.032), Vector3(0.42, 2.926, z), "steel")
	tubing(trim, "CondensatePipe", Vector3(1.11, 2.82, 7), Vector3(1.11, 2.82, 8.8), 0.039, "oxidized_steel")


func office_wall_panels(parent: Node3D, node_name: String, point: Vector3, yaw: float,
		count: int, spacing: float) -> void:
	var wall := group(parent, node_name)
	wall.position = point
	wall.rotation.y = yaw
	var hardware := SurfaceTool.new()
	hardware.begin(Mesh.PRIMITIVE_TRIANGLES)
	var screw := BoxMesh.new()
	screw.size = Vector3(0.024, 0.024, 0.009)
	for index: int in count:
		var x := (index - (count - 1) * 0.5) * spacing
		visual(wall, "EnamelPanel%d" % index, Vector3(spacing - 0.022, 1.51, 0.012),
			Vector3(x, 1.87, 0.001), "office_paint")
		for offset: float in [-0.5, 0.5]:
			for y: float in [1.18, 2.55]:
				var position := Vector3(x + offset * (spacing - 0.11), y, 0.01)
				hardware.append_from(screw, 0, Transform3D(Basis.IDENTITY, position))
	hardware.set_material(materials["bare_steel"])
	var fasteners := MeshInstance3D.new()
	fasteners.name = "Fasteners"
	fasteners.mesh = hardware.commit()
	fasteners.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall.add_child(fasteners)


func office_story(parent: Node3D) -> void:
	var evidence := group(parent, "EvacuationEvidence")
	var chair := solid(evidence, "OverturnedChair", Vector3(0.70, 0.66, 1.10), Vector3(-4.95, 0.33, 8.18), "")
	var chair_model := office_model(chair, "ChairModel", "operator_chair", Vector3(0, -0.015, -0.485))
	chair_model.rotation.x = PI * 0.5
	var film := wet_resin(evidence, "CondensateFilm", Vector3(0.9, 0.009, 7.76), Vector2(2.78, 1.67))
	var film_material: ShaderMaterial = film.mesh.material.duplicate()
	film_material.set_shader_parameter("resin_tint", Color(0.27, 0.32, 0.32))
	film.material_override = film_material
	stain(evidence, "LeakDebris", Vector3(1.45, 0.005, 8.01), Vector2(0.33, 0.22), "track")
	for index: int in 3:
		var scratch := wall_stain(evidence, "ClawScuff%d" % index,
			Vector3(5.976, 0.87 + index * 0.072, 5.94 + index * 0.058),
			-90, Vector2(0.24, 0.016), "gasket")
		scratch.rotate_object_local(Vector3.UP, -0.34)
	station_sign(evidence, "EvacuationPlate", "EVACUATE VIA B-04", Vector3(-5.962, 1.53, 2.86), 90, 1.5, 0.23)
	var mug := CylinderMesh.new()
	mug.top_radius = 0.044
	mug.bottom_radius = 0.037
	mug.height = 0.094
	mug.radial_segments = 16
	mug.rings = 1
	mug.material = materials["ceramic"]
	var cup := MeshInstance3D.new()
	cup.name = "AbandonedMug"
	cup.mesh = mug
	cup.position = Vector3(-3.96, 0.849, 4.21)
	evidence.add_child(cup)
	visual(cup, "DarkRim", Vector3(0.055, 0.003, 0.055), Vector3(0, 0.048, 0), "gasket")
	visual(cup, "Handle", Vector3(0.029, 0.045, 0.013), Vector3(0.049, -0.002, 0), "ceramic")
	office_records(evidence)

func office_glass_damage(screen: Node3D) -> void:
	var smudge := shell_material(Color(0.42, 0.48, 0.44, 0.16), 0.0, 0.88)
	smudge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smudge.cull_mode = BaseMaterial3D.CULL_DISABLED
	materials["glass_contact"] = smudge
	for index: int in 4:
		wall_stain(screen, "Fingerprint%d" % index,
			Vector3(-0.052, 0.18 + 0.016 * absi(index - 1), -1.29 + index * 0.024),
			-90, Vector2(0.009, 0.019), "glass_contact")
	var starts := [Vector2(0.50, 0.54), Vector2(0.39, 0.62), Vector2(0.39, 0.62),
		Vector2(0.50, 0.54), Vector2(0.64, 0.43)]
	var ends := [Vector2(0.39, 0.62), Vector2(0.13, 0.61), Vector2(0.32, 0.82),
		Vector2(0.64, 0.43), Vector2(0.75, 0.22)]
	for index: int in starts.size():
		var a: Vector2 = starts[index]
		var b: Vector2 = ends[index]
		var link := b - a
		var mid := (a + b) * 0.5
		var crack := visual(screen, "Crack%d" % index, Vector3(0.003, 0.004, link.length()),
			Vector3(-0.052, mid.y, mid.x), "bare_steel")
		crack.rotation.x = -link.angle()
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func office_records(evidence: Node3D) -> void:
	# Printout and binder sit clear of the interactable note at desk centre.
	var binder := visual(evidence, "ShiftBinder", Vector3(0.25, 0.043, 0.31),
		Vector3(-2.67, 0.825, 4.12), "frame")
	binder.rotation.y = -0.11
	visual(binder, "PageEdges", Vector3(0.23, 0.027, 0.289), Vector3(0.004, 0, -0.01), "paper")
	var report := visual(evidence, "IntakeReport", Vector3(0.21, 0.004, 0.297),
		Vector3(-3.91, 0.806, 3.79), "paper")
	report.rotation.y = 0.12
	var ink := sign_label(report, "Print", "INTAKE / 06\n\nPADDOCK A   HOLD\nPADDOCK B   HOLD\n\nACCESS SUSPENDED",
		Vector3(0, 0.003, 0), 0, Color(0.12, 0.15, 0.14))
	ink.rotation.x = -PI * 0.5
	ink.pixel_size = 0.00043

	# Floor stencil points back through security to the transfer lift.
	var stencil := sign_label(evidence, "FloorStencil", "B-03   HABITAT OPS",
		Vector3(0.0, 0.004, 1.88), 0, Color(0.60, 0.63, 0.53))
	stencil.rotation = Vector3(-PI * 0.5, PI, 0)
	stencil.pixel_size = 0.0036
	for x: float in [-1.4, 1.4]:
		var mark := visual(evidence, "FloorMark", Vector3(0.047, 0.003, 0.49),
			Vector3(x, 0.003, 1.88), "hazard_trim")
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- S2-14 Ark-project station systems ------------------------------------------
# One equipment family (Blender shells in station/systems/) shared by every
# department. Shells are visual; new collision is a simple box kept against
# the walls, outside the baked predator paths.

func system_model(parent: Node3D, node_name: String, model: String, point: Vector3,
		yaw_degrees: float = 0.0) -> Node3D:
	var instance: Node3D = load(SYSTEMS + model + ".glb").instantiate()
	instance.name = node_name
	instance.position = point
	instance.rotation.y = deg_to_rad(yaw_degrees)
	parent.add_child(instance)
	return instance


## A still phosphor trace for a system display bed. `tilt` follows the raked bed.
func system_screen(parent: Node3D, node_name: String, point: Vector3, size: Vector2, tilt: float,
		channel: float, color: Color, offline: bool = false) -> MeshInstance3D:
	var screen := MeshInstance3D.new()
	screen.name = node_name
	var quad := QuadMesh.new()
	quad.size = size
	var phosphor := ShaderMaterial.new()
	phosphor.shader = load(KIT + "instrument_display.gdshader")
	phosphor.set_shader_parameter("channel", channel)
	phosphor.set_shader_parameter("sweep_speed", 0.0)
	phosphor.set_shader_parameter("offline", offline)
	phosphor.set_shader_parameter("phosphor", color)
	quad.material = phosphor
	screen.mesh = quad
	screen.position = point
	screen.rotation.x = -tilt
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(screen)
	return screen


## Habitat supervision rack with its two raked displays and captions.
func supervision_rack(parent: Node3D, node_name: String, point: Vector3, yaw_degrees: float,
		captions: Array[String], colors: Array[Color]) -> Node3D:
	var rack := group(parent, node_name)
	rack.position = point
	rack.rotation.y = deg_to_rad(yaw_degrees)
	system_model(rack, "Shell", "habitat_rack", Vector3.ZERO)
	for index: int in 2:
		var y: float = 1.80 - 0.32 * index
		system_screen(rack, "Display%d" % index, Vector3(0, y, 0.348), Vector2(0.74, 0.20), 0.20,
			0.37 * index + point.x * 0.1, colors[index])
		var caption := sign_label(rack, "Caption%d" % index, captions[index],
			Vector3(0, y + 0.135, 0.36), 0, COOL)
		caption.pixel_size = 0.0019
	visual(rack, "StatusLamp", Vector3(0.05, 0.03, 0.012), Vector3(0.38, 0.94, 0.432), "indicator")
	return rack


## Static transport or gate state on the shared status panel.
func status_panel(parent: Node3D, node_name: String, point: Vector3, yaw_degrees: float,
		text: String, color: Color, lamp_material: String) -> Node3D:
	var panel := group(parent, node_name)
	panel.position = point
	panel.rotation.y = deg_to_rad(yaw_degrees)
	system_model(panel, "Shell", "status_panel", Vector3.ZERO)
	var readout := sign_label(panel, "Readout", text, Vector3(0, 0.04, 0.088), 0, color)
	readout.pixel_size = 0.0017
	readout.outline_size = 0
	for index: int in 3:
		visual(panel, "Lamp%d" % index, Vector3(0.06, 0.022, 0.008), Vector3(-0.35 + 0.15 * index, -0.21, 0.101),
			lamp_material if index == 0 else "gasket")
	return panel


## Maintenance focal point: pump P-02 opened for service under the weeping
## flange and the existing inspection light.
func maintenance_pump_service(parent: Node3D) -> void:
	var service := group(parent, "PumpUnderService")
	var body := solid(service, "Pump1", Vector3(0.62, 1.30, 1.80), Vector3(-10.47, 0.65, -4.9), "")
	var pump := system_model(body, "TransferPump", "transfer_pump", Vector3(0, -0.65, 0), 90.0)
	pump.scale = Vector3.ONE * 0.85
	# Discharge from the riser flange up to the supply manifold.
	tubing(service, "DischargeRiser", Vector3(-10.47, 1.55, -5.39), Vector3(-10.47, 2.22, -5.39), 0.075, "pipe")
	tubing(service, "DischargeElbow", Vector3(-10.47, 2.22, -5.39), Vector3(-10.10, 2.22, -5.39), 0.075, "pipe")
	tubing(service, "DischargeTee", Vector3(-10.10, 2.22, -5.39), Vector3(-10.10, 2.30, -5.39), 0.075, "pipe")
	flange(service, "IsolationValve", Vector3(-10.47, 1.92, -5.39), Vector3.UP, 0.11, "hazard_trim")
	# Third Energy test lead from the insulated tap to the diagnostic case.
	tubing(service, "TestLead", Vector3(-10.06, 0.88, -5.08), Vector3(-9.52, 0.03, -4.30), 0.012, "third_energy")
	visual(service, "MeterCase", Vector3(0.34, 0.16, 0.24), Vector3(-9.45, 0.08, -4.18), "frame").rotation.y = 0.35
	visual(service, "MeterFace", Vector3(0.20, 0.004, 0.12), Vector3(-9.45, 0.162, -4.18), "indicator").rotation.y = 0.35
	# The removed coupling guard and the open cabinet cover lie aside.
	var cover := visual(service, "LeaningServiceCover", Vector3(0.06, 1.10, 0.86), Vector3(-10.68, 0.56, -8.55), "wash_band")
	cover.rotation.z = -0.09
	maintenance_bench(service)
	visual(service, "Toolbox", Vector3(0.48, 0.20, 0.24), Vector3(-9.35, 0.10, -5.55), "emergency_red").rotation.y = -0.2
	visual(service, "ToolboxLid", Vector3(0.48, 0.02, 0.24), Vector3(-9.35, 0.215, -5.55), "frame").rotation.y = -0.2
	# Lockout tag and floor tape mark the work zone around the open machine.
	visual(service, "LockoutTag", Vector3(0.012, 0.11, 0.07), Vector3(-10.22, 0.98, -4.48), "hazard_trim")
	for z: float in [-5.95, -3.85]:
		visual(service, "ZoneTape%d" % roundi(-z * 100), Vector3(0.95, 0.003, 0.07), Vector3(-10.33, 0.004, z), "hazard_trim")
	visual(service, "ZoneTapeFront", Vector3(0.07, 0.003, 2.17), Vector3(-9.85, 0.004, -4.9), "hazard_trim")
	station_sign(service, "ServiceTag", "P-02  /  ISOLATED", Vector3(-9.98, 0.28, -4.90), 90, 0.94, 0.19)


func security_gate_reader(parent: Node3D) -> void:
	# On the east wall beside the gate leaf, below the B-04 sign.
	var reader := group(parent, "LiftGateReader")
	visual(reader, "Head", Vector3(3.92, 0.11, 0.28), Vector3(0, 2.445, 30.1), "steel")
	for x: float in [-1.78, 1.78]:
		visual(reader, "Upright", Vector3(0.22, 2.4, 0.26), Vector3(x, 1.2, 30.1), "steel")
		visual(reader, "RubPlate", Vector3(0.16, 0.46, 0.018), Vector3(x, 0.58, 29.960), "bare_steel")
	visual(reader, "Conduit", Vector3(0.075, 0.82, 0.065), Vector3(1.95, 1.81, 29.35), "steel")
	visual(reader, "ConduitBend", Vector3(0.052, 0.075, 0.22), Vector3(1.955, 2.22, 29.45), "steel")
	visual(reader, "Junction", Vector3(0.058, 0.14, 0.15), Vector3(1.959, 2.22, 29.57), "frame")
	visual(reader, "StateRecess", Vector3(1.10, 0.084, 0.023), Vector3(0, 2.442, 29.947), "gasket")
	visual(reader, "LockedBar", Vector3(0.94, 0.034, 0.013), Vector3(0, 2.442, 29.929), "red_status")
	visual(reader, "ClearedBar", Vector3(0.94, 0.034, 0.013), Vector3(0, 2.442, 29.927), "indicator").hide()
	system_model(reader, "Terminal", "badge_terminal", Vector3(1.995, 0, 29.35), -90.0)
	system_screen(reader, "ReaderScreen", Vector3(1.838, 1.38, 29.35), Vector2(0.15, 0.085), 0.0, 0.6,
		Color(0.85, 0.32, 0.25)).rotation.y = -PI * 0.5
	# The mission sets this readout and the trace colour from the real gate state.
	var state := sign_label(reader, "ReaderState", "LOCKED", Vector3(1.834, 1.38, 29.35), -90, Color(0.95, 0.42, 0.34))
	state.pixel_size = 0.0016
	state.outline_size = 0


func office_badge_terminal(parent: Node3D) -> void:
	var reader := group(parent, "BadgeTerminal")
	system_model(reader, "Terminal", "badge_terminal", Vector3(5.99, 0, 9.42), -90.0)
	system_screen(reader, "ReaderScreen", Vector3(5.833, 1.38, 9.42), Vector2(0.15, 0.085), 0.0, 0.2,
		Color(0.48, 0.70, 0.41)).rotation.y = -PI * 0.5
	var caption := sign_label(reader, "ReaderCaption", "KEYCARD\nENCODER", Vector3(5.975, 1.60, 9.42), -90, COOL)
	caption.pixel_size = 0.0018


## B-04: lift destination and car state, the freight portal and its fault state.
func lift_transport_systems(parent: Node3D) -> void:
	var systems := group(parent, "TransportSystems")
	status_panel(systems, "LiftStatus", Vector3(-3.7, 1.08, 14.0), 180.0,
		"SURFACE TRANSFER\nCAR AT B-04   DOORS OPEN\nREADY FOR EVACUATION", Color(0.55, 0.92, 0.70), "indicator")
	var drive := solid(systems, "LiftDriveRack", Vector3(0.96, 2.12, 0.62), Vector3(5.6, 1.06, 13.69), "")
	var captions: Array[String] = ["CABLE DRIVE", "CAR POSITION"]
	var colors: Array[Color] = [Color(0.48, 0.70, 0.41), Color(0.298, 0.659, 0.718)]
	supervision_rack(drive, "Rack", Vector3(0, -1.06, -0.03), 180.0, captions, colors)
	# Freight portal around the sealed bulkhead, with its own fault readout.
	var portal := group(systems, "FreightPortal")
	system_model(portal, "Frame", "freight_portal", Vector3(-12.30, 0, 11.94), 90.0)
	for z: float in [10.24, 13.64]:
		solid(portal, "GuideColumn%d" % roundi(z * 100), Vector3(0.40, 2.62, 0.38), Vector3(-12.30, 1.31, z), "")
	status_panel(systems, "FreightStatus", Vector3(-7.0, 1.30, 8.6), 90.0,
		"LIVE CARGO / SHAFT F-1\nCAR BELOW   GATE SEALED\nDRIVE FAULT  -  NO ENTRY", Color(0.95, 0.45, 0.36), "emergency_red")
	# Shared interior kit continues from B-02 so the hall reads as the same station.
	for z: float in [2.6, 4.6, 6.6]:
		interior_model(systems, "EastCassette", "wall_cassette", Vector3(6.96, 0, z), -90.0)
	for x: float in [-6.0, 6.0]:
		for z: float in [2.0, 4.0, 6.0, 8.0, 10.0, 12.0]:
			interior_model(systems, "CeilingService", "duct_bridge", Vector3(x, ROOM_CEILING, z), 90.0)
	kit(systems, "threshold_tread", "FreightTread", Vector3(-7.22, 0.002, 11.5), 90.0, STATION)
	# The B-02 walking lane continues to the car so the destination reads from the entry.
	for x: float in [-0.84, 0.84]:
		visual(systems, "GuideStripe%d" % roundi(x * 100), Vector3(0.045, 0.0025, 13.4), Vector3(x, 0.003, 7.15), "hazard_trim")


# --- S2-14 second pass: one interrupted evacuation -------------------------------
# Each department shows how staff worked, where the work stopped and what still
# runs. Wall-side furniture stays within 0.6 m of the wall, inside the baked
# navigation margin; open-floor props reuse existing collision envelopes.

## B-01: wall bench beside P-02 with the removed coupling guard and the job tools.
func maintenance_bench(parent: Node3D) -> void:
	var bench := solid(parent, "ServiceBench", Vector3(0.55, 0.95, 1.30), Vector3(-10.525, 0.475, -3.15), "")
	system_model(bench, "Bench", "service_bench", Vector3(-0.275, -0.475, 0), 90.0)
	var top := 0.94
	var guard := visual(parent, "CouplingGuardOnBench", Vector3(0.05, 0.42, 0.46), Vector3(-10.66, top + 0.22, -3.42), "hazard_trim")
	guard.rotation.z = -0.22
	visual(parent, "ToolRoll", Vector3(0.30, 0.012, 0.56), Vector3(-10.42, top + 0.006, -2.92), "gasket")
	for index: int in 5:
		visual(parent, "RollTool%d" % index, Vector3(0.20 - index * 0.015, 0.018, 0.02),
			Vector3(-10.42, top + 0.02, -3.12 + index * 0.08), "bare_steel")
	flange(parent, "SpareGasket", Vector3(-10.40, top + 0.01, -3.55), Vector3.UP, 0.10, "gasket")
	visual(parent, "JobCard", Vector3(0.21, 0.004, 0.29), Vector3(-10.30, top + 0.003, -2.66), "paper").rotation.y = 0.3
	visual(parent, "Torch", Vector3(0.05, 0.05, 0.22), Vector3(-10.27, top + 0.025, -3.30), "emergency_red").rotation.y = 0.8
	# A rag dropped where the job stopped, wet from the weeping flange.
	stain(parent, "DropRag", Vector3(-9.95, 0.016, -3.95), Vector2(0.22, 0.14), "damp")
	for pump: Array in [["P-01  RUN", -7.2], ["P-03  RUN", -1.55]]:
		var tag_name: String = "RunTag" + str(pump[0]).substr(0, 4).replace("-", "")
		var run_label := sign_label(parent, tag_name, pump[0], Vector3(-10.205, 1.22, pump[1]), 90, Color(0.55, 0.92, 0.70))
		run_label.pixel_size = 0.0024
	# Painted keep-clear line in front of the pump bank and the walking lane.
	visual(parent, "PumpBayLine", Vector3(0.06, 0.003, 9.6), Vector3(-9.45, 0.004, -4.0), "hazard_trim")
	for x: float in [-0.84, 0.84]:
		visual(parent, "LaneStripe%d" % roundi(x * 100), Vector3(0.045, 0.0025, 18.6), Vector3(x, 0.003, 1.2), "hazard_trim")


## B-01: the inherited cover blocks become service islands with drawer banks.
func maintenance_islands(root: Node3D) -> void:
	var islands := group(root, "ServiceIslands")
	for spot: Vector3 in [Vector3(-3.8, 0, -3), Vector3(4, 0, 1), Vector3(-6, 0, 6), Vector3(-7, 0, -9)]:
		system_model(islands, "Island_%d_%d" % [roundi(spot.x), roundi(spot.z)], "service_island", spot)
	# Spares left on the storage islands during the evacuation.
	for index: int in 3:
		tubing(islands, "FilterCartridge%d" % index, Vector3(-6.7 + index * 0.32, 1.77, 6.1),
			Vector3(-6.7 + index * 0.32, 2.12, 6.1), 0.12, "wash_band")
	visual(islands, "SealKitA", Vector3(0.52, 0.22, 0.38), Vector3(-7.5, 1.87, -9.1), "service_blue")
	visual(islands, "SealKitB", Vector3(0.40, 0.18, 0.30), Vector3(-6.9, 1.85, -8.9), "hazard_trim").rotation.y = 0.4


## B-02: an access-control counter abandoned mid-shift, on the same axis as the
## gate reader and the live gate state. Reuses the old crate envelope and collision.
func security_checkpoint(parent: Node3D) -> void:
	var post := solid(parent, "CheckpointCounter", Vector3(1.0, 1.0, 1.5), Vector3(1.4, 0.5, 25.0), "")
	system_model(post, "Counter", "checkpoint_counter", Vector3(0, -0.5, 0), -90.0)
	var desk := group(parent, "ShiftLeftOpen")
	var glass := visual(desk, "CheckScreen", Vector3(0.012, 0.56, 1.42), Vector3(1.35, 1.33, 25.0), "inspection_glass")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual(desk, "LogCover", Vector3(0.34, 0.012, 0.50), Vector3(1.55, 1.017, 24.55), "frame").rotation.y = 0.12
	for page: int in 2:
		visual(desk, "LogPage%d" % page, Vector3(0.30, 0.004, 0.22), Vector3(1.55, 1.026, 24.43 + page * 0.24), "paper").rotation.y = 0.12
	visual(desk, "Pen", Vector3(0.012, 0.012, 0.14), Vector3(1.47, 1.033, 24.62), "frame").rotation.y = 0.9
	visual(desk, "BadgeTray", Vector3(0.32, 0.023, 0.27), Vector3(1.20, 1.025, 25.34), "steel")
	for index: int in 4:
		visual(desk, "HeldBadge%d" % index, Vector3(0.09, 0.006, 0.055),
			Vector3(1.12 + index * 0.05, 1.05 + index * 0.004, 25.30 + index * 0.03),
			"paper" if index % 2 == 0 else "service_blue").rotation.y = 0.2 * index
	tubing(desk, "Mug", Vector3(1.75, 1.01, 25.55), Vector3(1.75, 1.11, 25.55), 0.045, "ceramic")
	visual(desk, "Scanner", Vector3(0.07, 0.04, 0.20), Vector3(1.62, 1.03, 25.2), "gasket").rotation.y = -0.5
	var monitor := kit(desk, "instrument_display", "IdMonitor", Vector3(1.72, 1.24, 24.55), -60.0)
	monitor.scale = Vector3.ONE * 0.36
	var phosphor: MeshInstance3D = monitor.get_node("Phosphor")
	var id_trace: ShaderMaterial = phosphor.mesh.material.duplicate()
	id_trace.set_shader_parameter("sweep_speed", 0.0)
	id_trace.set_shader_parameter("channel", 0.8)
	phosphor.material_override = id_trace
	# The radio handset hangs off the edge by its cord; the stool fell toward the gate.
	tubing(desk, "HandsetCord", Vector3(0.93, 1.0, 24.42), Vector3(0.86, 0.62, 24.36), 0.008, "gasket")
	visual(desk, "Handset", Vector3(0.05, 0.20, 0.06), Vector3(0.86, 0.52, 24.36), "gasket").rotation.z = 0.25
	var stool := group(desk, "FallenStool")
	stool.position = Vector3(1.55, 0.18, 26.35)
	stool.rotation = Vector3(0.0, 0.6, 1.45)
	tubing(stool, "Seat", Vector3(0, 0.30, 0), Vector3(0, 0.34, 0), 0.17, "gasket")
	tubing(stool, "Post", Vector3(0, -0.20, 0), Vector3(0, 0.30, 0), 0.025, "pipe")
	tubing(stool, "FootRing", Vector3(0, -0.22, 0), Vector3(0, -0.19, 0), 0.19, "pipe")
	for index: int in 3:
		visual(desk, "DroppedBadge%d" % index, Vector3(0.09, 0.004, 0.055),
			Vector3(0.62 + index * 0.21, 0.006, 25.9 + index * 0.17), "paper").rotation.y = 1.1 * index
	station_sign(desk, "CheckpointSign", "ACCESS CONTROL", Vector3(1.957, 1.98, 25.5), -90, 1.4, 0.24)
	visual(desk, "DeskLamp", Vector3(0.10, 0.03, 0.30), Vector3(1.70, 1.60, 25.0), "light_emissive")
	# Waiting line, then a steel inspection lane up to the reader and the gate.
	visual(desk, "WaitLine", Vector3(3.9, 0.003, 0.12), Vector3(0, 0.004, 22.8), "hazard_trim")
	var wait := sign_label(desk, "WaitStencil", "WAIT FOR CLEARANCE", Vector3(0, 0.007, 22.45), 0, Color(0.75, 0.61, 0.24))
	wait.rotation = Vector3(-PI * 0.5, PI, 0)
	wait.pixel_size = 0.006
	wait.outline_size = 0
	for index: int in 5:
		visual(desk, "InspectionPlate%d" % index, Vector3(1.56, 0.004, 1.16), Vector3(0, 0.004, 23.55 + index * 1.2), "bare_steel")
	for z: float in [17.2, 20.1, 23.0]:
		interior_model(desk, "WestCassette", "wall_cassette", Vector3(-1.96, 0, z), 90.0)
		visual(desk, "WestUpperEnamel%d" % roundi(z * 10), Vector3(0.018, 0.41, 1.73),
			Vector3(-1.974, 1.947, z), "corridor_enamel")
	# Surveillance still watches the waiting line and the gate; the tally lamps stay lit.
	for cam: Array in [[Vector3(-1.98, 2.45, 22.2), 55.0], [Vector3(1.98, 2.45, 28.9), -135.0]]:
		var camera := group(desk, "SecurityCamera%d" % roundi(cam[0].z))
		camera.position = cam[0]
		camera.scale = Vector3.ONE * 0.35
		camera.rotation.y = deg_to_rad(cam[1])
		visual(camera, "WallArm", Vector3(0.05, 0.05, 0.22), Vector3(0, 0, 0.11), "pipe")
		var body := visual(camera, "Housing", Vector3(0.14, 0.13, 0.32), Vector3(0, -0.05, 0.30), "frame")
		body.rotation.x = 0.35
		visual(body, "Lens", Vector3(0.08, 0.08, 0.02), Vector3(0, 0, 0.165), "dark_glass")
		visual(body, "Tally", Vector3(0.025, 0.02, 0.012), Vector3(0.045, 0.05, 0.166), "indicator")
	interior_model(desk, "EastCassette", "wall_cassette", Vector3(1.96, 0, 21.0), -90.0)


## B-04: a freight transfer stopped half way. Loaded racking on the west wall,
## a weigh station still powered, the pallet left at the shaft and a fallen tote.
func lift_interrupted_load(root: Node3D, parent: Node3D) -> void:
	var cargo := group(parent, "InterruptedLoad")
	var rack := solid(cargo, "PalletRack", Vector3(0.62, 2.05, 3.62), Vector3(-6.69, 1.025, 3.0), "")
	system_model(rack, "Rack", "pallet_rack", Vector3(-0.31, -1.025, 0), 90.0)
	for slot: Vector3 in [Vector3(-6.71, 0.21, 2.0), Vector3(-6.71, 0.21, 4.0), Vector3(-6.71, 1.21, 2.0)]:
		system_model(cargo, "RackTote_%d_%d" % [roundi(slot.y * 10), roundi(slot.z * 10)], "feed_container", slot, 90.0)
	# The empty upper bay still has its strap hanging from the beam.
	visual(cargo, "LooseStrap", Vector3(0.04, 0.85, 0.012), Vector3(-6.45, 0.85, 4.4), "hazard_trim").rotation.x = 0.08
	var pallet_body := solid(cargo, "PalletAtShaft", Vector3(1.70, 1.0, 0.80), Vector3(-5.45, 0.5, 13.55), "")
	system_model(pallet_body, "PalletJack", "pallet_jack", Vector3(-0.15, -0.5, 0))
	system_model(cargo, "PalletTote", "feed_container", Vector3(-5.85, 0.21, 13.55))
	var fallen := system_model(cargo, "FallenTote", "feed_container", Vector3(-4.75, 0.30, 13.55))
	fallen.rotation = Vector3(PI * 0.5, 0.25, 0)
	stain(cargo, "FeedSpill", Vector3(-4.6, 0.012, 13.05), Vector2(0.55, 0.30), "track")
	# Loading zone painted around the doorway to the freight gallery.
	visual(cargo, "LoadingZoneSouth", Vector3(4.0, 0.003, 0.08), Vector3(-5.0, 0.004, 9.7), "hazard_trim")
	visual(cargo, "LoadingZoneEast", Vector3(0.08, 0.003, 4.2), Vector3(-3.0, 0.004, 11.8), "hazard_trim")
	var zone := sign_label(cargo, "LoadingStencil", "LOADING ZONE", Vector3(-4.6, 0.007, 10.25), 0, Color(0.75, 0.61, 0.24))
	zone.rotation = Vector3(-PI * 0.5, 0, 0)
	zone.pixel_size = 0.006
	zone.outline_size = 0
	# The weigh station still holds the last reading.
	visual(cargo, "ScalePlate", Vector3(1.40, 0.02, 1.40), Vector3(4.9, 0.01, 8.2), "bare_steel")
	for z: float in [7.48, 8.92]:
		visual(cargo, "ScaleEdge%d" % roundi(z * 100), Vector3(1.44, 0.022, 0.05), Vector3(4.9, 0.011, z), "hazard_trim")
	status_panel(cargo, "ScaleReadout", Vector3(7.0, 1.30, 8.2), -90.0,
		"WEIGH STATION B-04\nLOAD   0 KG\nLAST TRANSFER 1,240 KG HELD", Color(0.55, 0.92, 0.70), "indicator")
	# Straps and labels on the two cover crates: live feed bound for paddock B.
	for crate: Array in [[Vector3(-2.2, 0, 7.5), 0.0], [Vector3(2.6, 0, 3.2), 90.0]]:
		var origin: Vector3 = crate[0]
		var straps := group(cargo, "CrateStraps_%d" % roundi(origin.x * 10))
		straps.position = origin
		straps.rotation.y = deg_to_rad(crate[1])
		for x: float in [-0.42, 0.42]:
			visual(straps, "TopStrap%d" % roundi(x * 100), Vector3(0.05, 0.012, 1.04), Vector3(x, 1.006, 0), "hazard_trim")
			for z: float in [-0.506, 0.506]:
				visual(straps, "SideStrap%d_%d" % [roundi(x * 100), roundi(z * 1000)], Vector3(0.05, 1.0, 0.012), Vector3(x, 0.5, z), "hazard_trim")
		var tag := sign_label(straps, "CargoTag", "LIVE FEED  /  PADDOCK B", Vector3(0, 0.62, 0.515), 0, Color(0.85, 0.83, 0.7))
		tag.pixel_size = 0.0028
	# A second tote waits in the gallery against the north wall.
	var gallery := solid(cargo, "GalleryTote", Vector3(1.0, 0.8, 0.6), Vector3(-10.6, 0.4, 13.68), "")
	system_model(gallery, "Tote", "feed_container", Vector3(0, -0.4, 0))
	# The second jack is parked in its marked bay on the east wall, ready for the next load.
	var parked := solid(cargo, "ParkedJack", Vector3(0.80, 0.45, 1.20), Vector3(6.55, 0.225, 11.6), "")
	system_model(parked, "Jack", "pallet_jack", Vector3(0, -0.225, 0), -90.0)
	for edge: Array in [[Vector3(1.0, 0.003, 0.06), Vector3(6.5, 0.004, 10.85)],
			[Vector3(1.0, 0.003, 0.06), Vector3(6.5, 0.004, 12.85)],
			[Vector3(0.06, 0.003, 2.0), Vector3(6.0, 0.004, 11.85)]]:
		visual(cargo, "JackBay", edge[0], edge[1], "hazard_trim")
	# Loading bays between the pillars: impact wraps, bay plates and floor outlines.
	var bay_number := 1
	for spot: Vector3 in [Vector3(-4, 0, 5), Vector3(-4, 0, 10), Vector3(4, 0, 5), Vector3(4, 0, 10)]:
		var wrap := group(cargo, "PillarGuard_%d_%d" % [roundi(spot.x), roundi(spot.z)])
		wrap.position = spot
		visual(wrap, "Bumper", Vector3(0.58, 0.95, 0.58), Vector3(0, 0.475, 0), "hazard_trim")
		for y: float in [0.22, 0.55, 0.88]:
			visual(wrap, "Band%d" % roundi(y * 100), Vector3(0.59, 0.11, 0.59), Vector3(0, y, 0), "frame")
		station_sign(wrap, "BayPlate", "BAY %02d" % bay_number, Vector3(0, 1.85, -0.30), 180, 0.5, 0.2)
		bay_number += 1
	for x: float in [-5.5, 5.5]:
		visual(cargo, "BayOutlineNorth%d" % roundi(x), Vector3(2.9, 0.003, 0.07), Vector3(x, 0.004, 5.6), "hazard_trim")
		visual(cargo, "BayOutlineSouth%d" % roundi(x), Vector3(2.9, 0.003, 0.07), Vector3(x, 0.004, 9.4), "hazard_trim")
	for bay: Array in [["BAY 01  /  02", Vector3(-5.4, 0.007, 6.1)], ["BAY 03  /  04", Vector3(5.4, 0.007, 6.1)]]:
		var stencil := sign_label(cargo, "BayStencil", bay[0], bay[1], 0, Color(0.75, 0.61, 0.24))
		stencil.rotation = Vector3(-PI * 0.5, PI, 0)
		stencil.pixel_size = 0.005
		stencil.outline_size = 0
	# Empty pallets stacked against the west wall, waiting for the next transfer.
	var stack := solid(cargo, "PalletStack", Vector3(0.80, 0.66, 1.20), Vector3(-6.6, 0.33, 6.6), "")
	for level: int in 3:
		var pallet := group(stack, "Pallet%d" % level)
		pallet.position = Vector3(0, -0.33 + level * 0.22, 0)
		pallet.rotation.y = PI * 0.5 + (0.05 if level == 1 else 0.0)
		for z: float in [-0.33, 0.0, 0.33]:
			visual(pallet, "Stringer%d" % roundi(z * 100), Vector3(1.2, 0.10, 0.10), Vector3(0, 0.07, z), "timber")
		for x: float in [-0.52, -0.26, 0.0, 0.26, 0.52]:
			visual(pallet, "Deck%d" % roundi(x * 100), Vector3(0.14, 0.022, 0.80), Vector3(x, 0.131, 0), "timber")
	# Chevrons in the walking lane point at the car.
	for index: int in 3:
		var z: float = 11.2 + index * 0.75
		for side: float in [-1.0, 1.0]:
			var arm := visual(cargo, "Chevron%d_%d" % [index, roundi(side)], Vector3(0.62, 0.003, 0.09),
				Vector3(side * 0.22, 0.004, z), "hazard_trim")
			arm.rotation.y = side * 0.62
	# The shaft inspection light is failing.
	animate_loop(root, "FreightLightFault", NodePath("Lights/FreightInspectionLight:light_energy"),
		[0.0, 3.4, 3.46, 3.55, 3.62, 3.9, 6.2], [1.12, 1.12, 0.25, 0.95, 0.35, 1.12, 1.12])


# The disused extract chase is separate from the liquid manifolds, cable
# trunking and live shaft extractor. Where it rises, it continues above the soffit.
func extract_run(parent: Node3D, points: PackedVector3Array, open_end: int = -1) -> void:
	for index: int in range(1, points.size()):
		var start := points[index - 1]
		var end := points[index]
		var span := end - start
		var section := group(parent, "ExtractSection%d" % index)
		section.position = (start + end) * 0.5
		section.basis = Basis.looking_at(span.normalized(), Vector3.UP)
		var length := span.length()
		if index == open_end:
			extract_throat(section, length + 0.06)
			continue
		visual(section, "Casing", Vector3(1.05, 0.70, length + 0.06), Vector3.ZERO, "service_blue")
		for end_sign: float in [-1.0, 1.0]:
			visual(section, "Joint", Vector3(1.12, 0.76, 0.09),
				Vector3(0, 0, end_sign * (length * 0.5 - 0.04)), "steel")
		for bracket: int in floori(length / 2.4):
			visual(section, "Hanger", Vector3(1.15, 0.74, 0.045),
				Vector3(0, 0.035, -length * 0.5 + 1.2 + bracket * 2.4), "steel")


func extract_throat(section: Node3D, length: float) -> void:
	for side: float in [-1.0, 1.0]:
		visual(section, "CasingSide", Vector3(0.045, 0.70, length), Vector3(side * 0.5025, 0, 0), "service_blue")
		visual(section, "CasingDeck", Vector3(0.96, 0.045, length), Vector3(0, side * 0.3275, 0), "steel")


func extract_grille(parent: Node3D, id: String, center: Vector3, yaw: float, bent: bool = false, open_bay: bool = false) -> Node3D:
	var access := group(parent, id)
	access.position = center
	access.rotation_degrees.y = yaw
	if open_bay:
		for x: float in [-0.62, 0.62]:
			visual(access, "CollarJamb", Vector3(0.085, 0.92, 0.14), Vector3(x, 0, -0.064), "steel")
		for y: float in [-0.42, 0.42]:
			visual(access, "CollarRail", Vector3(1.16, 0.08, 0.14), Vector3(0, y, -0.064), "steel")
	else:
		visual(access, "Collar", Vector3(1.29, 0.89, 0.14), Vector3(0, 0, -0.064), "steel")
		visual(access, "Recess", Vector3(1.12, 0.72, 0.025), Vector3(0, 0, 0.018), "dark_glass")
	var grille := group(access, "Grille")
	for index: int in 6:
		if open_bay and index in [1, 2, 3, 4]:
			continue
		var bar := visual(grille, "Louver%d" % index, Vector3(1.10, 0.038, 0.08),
			Vector3(0, -0.29 + index * 0.115, 0.063), "pipe")
		bar.rotation.x = 0.32
		if bent and index in [2, 3]:
			bar.position.z += 0.070
			bar.rotation.y = 0.105
	for x: float in [-0.57, 0.57]:
		visual(grille, "SideRail", Vector3(0.036, 0.74, 0.073), Vector3(x, 0, 0.065), "bare_steel")
	if bent:
		for index: int in 3:
			var mark := visual(access, "Score", Vector3(0.12, 0.012, 0.006),
				Vector3(0.53 + index * 0.012, -0.21 + index * 0.085, 0.012), "bare_steel")
			mark.rotation.z = 0.48
		for index: int in 4:
			var quill := visual(access, "CaughtQuill%d" % index, Vector3(0.025, 0.13 + 0.018 * index, 0.012),
				Vector3(-0.48 + index * 0.062, -0.30 + index * 0.012, 0.104), "timber")
			quill.rotation.z = -0.55 + 0.21 * index
	var label := sign_label(access, "AssetId", "EX-07 / " + id, Vector3(0, -0.42, 0.116), 0, SIGN_TEXT)
	label.pixel_size = 0.0031
	return grille


func extract_cue(parent: Node3D, point: Vector3, file: String, volume_db: float = -5.0, unit_size: float = 4.0) -> void:
	var cue := AudioStreamPlayer3D.new()
	cue.name = "Cue%d" % parent.get_child_count()
	cue.position = point
	cue.stream = load("res://arca/audio/troodon/" + file + ".tres")
	cue.attenuation_filter_cutoff_hz = 1800.0
	cue.attenuation_filter_db = -10.0
	cue.volume_db = volume_db
	cue.unit_size = unit_size
	cue.max_distance = 14.0
	parent.add_child(cue)


func maintenance_extract(root: Node3D) -> void:
	var chase := group(root, "ExtractChase")
	extract_run(chase, PackedVector3Array([
		Vector3(-9.40, 2.55, -7.1), Vector3(-9.40, 2.55, -2.75),
		Vector3(-9.40, 2.85, -0.95), Vector3(-9.40, 2.90, 10.8),
		Vector3(-8.70, 2.90, 11.50), Vector3(-1.50, 2.90, 11.50),
		Vector3(-0.80, 2.90, 12.20), Vector3(-0.80, 2.90, 14.4),
	]))
	var v1 := extract_grille(chase, "V1", Vector3(-8.85, 2.43, -3.28), 90, true)
	var loose_edge := visual(v1, "LooseEdge", Vector3(0.52, 0.055, 0.035),
		Vector3(-0.20, -0.32, 0.14), "bare_steel")
	loose_edge.rotation.z = -0.13
	station_sign(chase, "Handoff", "EX-07 / TO SECURITY",
		Vector3(-8.77, 2.43, -2.08), 90, 1.43, 0.18)
	var cues := group(chase, "Cues")
	extract_cue(cues, Vector3(-8.85, 2.43, -3.28), "claw_scrape", -7.0)
	extract_cue(cues, Vector3(-8.85, 2.48, -1.07), "duct_flex", -9.0)
	extract_cue(cues, Vector3(-8.85, 2.57, 1.55), "duct_crawl", -7.0)
	var riser := group(root, "PumpReturn")
	tubing(riser, "ReturnFromPump", Vector3(-10.48, 0.42, -4.14), Vector3(-10.67, 0.42, -4.14), 0.065, "pipe")
	tubing(riser, "ReturnRise", Vector3(-10.67, 0.42, -4.14), Vector3(-10.67, 2.50, -4.14), 0.065, "pipe")
	tubing(riser, "ReturnTee", Vector3(-10.67, 2.50, -4.14), Vector3(-10.50, 2.50, -4.14), 0.065, "pipe")
	flange(riser, "ReturnFlange", Vector3(-10.67, 0.75, -4.14), Vector3.UP, 0.091)
	for z: float in [-5.70, -4.10]:
		for x: float in [-10.68, -10.22]:
			tubing(riser, "SkidBolt", Vector3(x, 0.08, z), Vector3(x, 0.105, z), 0.028, "bare_steel")
	wall_stain(riser, "FlangeRunoff", Vector3(-9.936, 1.67, -4.90), 90, Vector2(0.044, 0.53), "damp")
	lamp(chase, "InspectionSpill", Vector3(-7.42, 2.45, -3.00), NEUTRAL, 0.42, 3.1)
	luminaire(chase, Vector3(-7.42, ROOM_CEILING, -3.00))


func security_extract(root: Node3D) -> void:
	var chase := group(root, "ExtractChase")
	# The trunk stays behind the 2.50 m soffit (casing underside 2.55 m) so the
	# TPS camera never meets it. Only the N2 pocket, the V2 riser and its wall
	# collar break through, each tight to a wall.
	extract_run(chase, PackedVector3Array([
		Vector3(-0.80, 2.90, -0.2), Vector3(-0.80, 2.90, 0.6),
		Vector3(-1.40, 2.90, 1.30), Vector3(-1.40, 2.90, 9.0),
		Vector3(-2.10, 2.90, 9.70), Vector3(-4.40, 2.90, 9.70),
		Vector3(-4.40, 2.90, 12.32), Vector3(-4.40, 2.55, 13.15),
		Vector3(-4.40, 2.55, 13.55),
	]))
	extract_grille(chase, "N2", Vector3(-3.86, 2.48, 13.35), 90, true)
	extract_run(chase, PackedVector3Array([
		Vector3(-1.40, 2.90, 9.0), Vector3(-1.66, 2.90, 26.3),
		Vector3(-1.66, 2.90, 29.0),
		Vector3(-1.40, 2.90, 30.1), Vector3(-1.40, 2.90, 30.9),
	]))
	# V2: a wall collar at reach height, fed by a flush riser out of the soffit.
	var riser := group(chase, "V2Riser")
	visual(riser, "Casing", Vector3(0.07, 0.46, 0.86), Vector3(-1.987, 2.30, 28.24), "service_blue")
	visual(riser, "SoffitCollar", Vector3(0.08, 0.05, 0.94), Vector3(-1.987, 2.475, 28.24), "steel")
	visual(riser, "Joint", Vector3(0.08, 0.06, 0.92), Vector3(-1.987, 2.10, 28.24), "steel")
	extract_grille(chase, "V2", Vector3(-1.93, 1.62, 28.24), 90)
	station_sign(chase, "ToFreight", "EX-07", Vector3(-1.947, 2.30, 28.24), 90, 0.62, 0.15)
	# The concealed trunk stays readable: inspection pans along its line and
	# wall codes pointing toward the gate and B-04.
	for z: float in [3.6, 15.0, 25.0]:
		var pan := group(chase, "InspectionPan%d" % roundi(z * 10))
		pan.position = Vector3(-1.66, CORRIDOR_CEILING - 0.006, z)
		visual(pan, "Frame", Vector3(0.96, 0.012, 0.74), Vector3.ZERO, "steel")
		visual(pan, "Panel", Vector3(0.84, 0.012, 0.62), Vector3.DOWN * 0.003, "service_blue")
	for z: float in [3.0, 6.6, 15.6, 24.4]:
		var code := sign_label(chase, "RouteCode%d" % roundi(z * 10), "<  EX-07", Vector3(-1.985, 2.33, z), 90, SIGN_TEXT)
		code.pixel_size = 0.0028
		code.outline_size = 0
	var cues := group(chase, "Cues")
	extract_cue(cues, Vector3(-1.80, 1.62, 28.24), "duct_crawl", -3.0, 6.0)
	extract_cue(cues, Vector3(-1.43, 2.70, 31.65), "duct_crawl", -6.0, 8.0)


func freight_extract(root: Node3D) -> void:
	var chase := group(root, "ExtractChase")
	extract_run(chase, PackedVector3Array([
		Vector3(-1.40, 2.90, -0.4), Vector3(-1.40, 2.90, 0.75),
		Vector3(-2.10, 2.78, 1.45), Vector3(-5.25, 2.78, 1.45),
		Vector3(-6.38, 2.39, 2.58), Vector3(-6.38, 2.39, 6.60),
		Vector3(-6.38, 2.39, 7.46),
	]), 6)
	extract_run(group(chase, "FreightReturn"), PackedVector3Array([
		Vector3(-6.38, 2.39, 8.94), Vector3(-6.86, 2.39, 9.07), Vector3(-8.05, 2.39, 8.89),
		Vector3(-8.75, 2.39, 9.59), Vector3(-8.75, 2.39, 12.85),
		Vector3(-9.45, 2.39, 13.55), Vector3(-11.55, 2.39, 13.55),
	]), 1)
	freight_roost(chase)
	extract_grille(chase, "N1", Vector3(-11.05, 2.19, 13.01), 180, true)
	var cues := group(chase, "Cues")
	extract_cue(cues, Vector3(-5.83, 2.35, 3.4), "duct_crawl", -7.0)
	extract_cue(cues, Vector3(-5.83, 2.35, 5.9), "duct_crawl", -7.0)
	extract_cue(cues, Vector3(-5.83, 2.30, 8.20), "grille_rattle", -6.0, 6.0)
	# The jack and load stay against the east wall, behind the impact guards.
	system_model(chase, "StagedLoad", "feed_container", Vector3(6.55, 0.18, 11.62), 90)
	visual(chase, "ReleasedStrap", Vector3(0.035, 0.56, 0.019),
		Vector3(6.22, 0.30, 11.76), "hazard_trim").rotation.z = -0.24
	station_sign(chase, "FreightConnection", "EX-07 / FREIGHT EXTRACT",
		Vector3(-6.00, 2.35, 1.35), 180, 1.74, 0.22)


func freight_roost(chase: Node3D) -> void:
	var grille := extract_grille(chase, "V3", Vector3(-5.83, 2.30, 8.20), 90, true, true)
	var bay := grille.get_parent() as Node3D
	# The recess is hollow. Both open side ends meet the adjoining extract runs.
	# The hall wall remains behind the back of this overhead pocket.
	visual(bay, "NestShelf", Vector3(1.48, 0.08, 1.06), Vector3(0, -0.42, -0.53), "steel")
	visual(bay, "NestRoof", Vector3(1.48, 0.07, 1.06), Vector3(0, 0.42, -0.53), "service_blue")
	visual(bay, "NestBack", Vector3(1.48, 0.82, 0.06), Vector3(0, 0, -1.06), "service_blue")
	# A turn behind the rim leaves a sheltered pocket and mouths at each end.
	visual(bay, "ReturnLip", Vector3(0.20, 0.78, 0.06), Vector3(-0.66, 0.01, -0.12), "steel")
	visual(bay, "TrafficPolish", Vector3(0.78, 0.009, 0.24), Vector3(0, -0.376, -0.14), "bare_steel")
	visual(grille, "PriedLowerRail", Vector3(0.61, 0.042, 0.10),
		Vector3(-0.24, -0.33, 0.12), "bare_steel").rotation.z = -0.16
	for index: int in 11:
		var fiber := visual(bay, "NestFiber%d" % index, Vector3(0.17 + index * 0.008, 0.012, 0.018),
			Vector3(-0.42 + (index % 5) * 0.12, -0.363 + index * 0.002, -0.57 - (index % 3) * 0.11),
			"paper" if index % 3 == 0 else "timber")
		fiber.rotation.y = 0.7 * index


# --- shared service fittings (tools/blender/build_station_fittings.py) ------

func fitting(parent: Node3D, node_name: String, model: String, point: Vector3,
		yaw_degrees: float = 0.0) -> Node3D:
	var instance: Node3D = load(FITTINGS + model + ".glb").instantiate()
	instance.name = node_name
	instance.position = point
	instance.rotation.y = deg_to_rad(yaw_degrees)
	parent.add_child(instance)
	return instance


## Ladder tray bays along a wall. `yaw` points the tray out of the wall; bays are
## 2.0 m long and the run is centred between `start` and `end`.
func cable_run(parent: Node3D, node_name: String, start: Vector3, end: Vector3, yaw_degrees: float) -> Node3D:
	var run_node := group(parent, node_name)
	var span := end - start
	var count := maxi(roundi(span.length() / 2.0), 1)
	for index: int in count:
		var point := start + span * ((index + 0.5) / count)
		fitting(run_node, "Bay%d" % index, "cable_tray", point, yaw_degrees)
	return run_node


## Small emissive egress plate; the arrival circuits keep these alive.
func egress_sign(parent: Node3D, node_name: String, text: String, point: Vector3, yaw_degrees: float) -> void:
	var plate := group(parent, node_name)
	plate.position = point
	plate.rotation.y = deg_to_rad(yaw_degrees)
	visual(plate, "Housing", Vector3(0.46, 0.17, 0.06), Vector3.ZERO, "frame")
	visual(plate, "Lens", Vector3(0.42, 0.13, 0.012), Vector3(0, 0, 0.034), "egress")
	var label := sign_label(plate, "Legend", text, Vector3(0, 0, 0.042), 0, Color(0.92, 1.0, 0.94))
	label.pixel_size = 0.38 / (text.length() * 24.0)
	label.outline_size = 0


## B-01 service corridor and screened fuse store (x 6.0-10.6, z -5.4-10.8).
## Electrical services run along the lining wall, water services along the
## partition, and one board stands open where the sector fuse was pulled.
func fuse_service_corridor(root: Node3D) -> void:
	var services := group(root, "FuseServiceCorridor")
	cable_run(services, "LiningTray", Vector3(10.6, TRAY_HEIGHT, -5.2), Vector3(10.6, TRAY_HEIGHT, 10.6), -90.0)
	var boards := [[-2.4, "distribution_board", "DB-B1/1  LIGHTING"], [0.6, "distribution_board_open", "DB-B1/2  SECTOR B FEED"],
		[3.6, "distribution_board", "DB-B1/3  PUMPS"]]
	for board: Array in boards:
		var z: float = board[0]
		fitting(services, "Board%d" % roundi(z * 10), board[1], Vector3(10.6, 0.92, z), -90.0)
		tubing(services, "BoardFeed%d" % roundi(z * 10), Vector3(10.51, 2.09, z), Vector3(10.51, TRAY_HEIGHT, z), 0.034, "pipe")
		var tag := sign_label(services, "BoardTag%d" % roundi(z * 10), board[2], Vector3(10.345, 1.92, z), -90, SIGN_TEXT)
		tag.pixel_size = 0.0019
		tag.outline_size = 0
	# The open board is where the sector fuse came from: tool bag, meter and
	# the removed cover plate are still on the floor below it.
	visual(services, "ToolBag", Vector3(0.42, 0.24, 0.24), Vector3(10.15, 0.12, 1.45), "gasket").rotation.y = 0.3
	visual(services, "Multimeter", Vector3(0.09, 0.035, 0.17), Vector3(10.0, 0.018, 0.95), "hazard_trim").rotation.y = -0.7
	visual(services, "BoardCoverPlate", Vector3(0.70, 0.012, 0.42), Vector3(10.2, 0.006, -0.25), "service_blue").rotation.y = 0.12
	stain(services, "KneelScuff", Vector3(9.95, 0.011, 0.6), Vector2(0.62, 0.38), "track")
	# Water services on the partition: supply and return with one isolation valve.
	for pipe: Array in [["Supply", 2.34, 0.05], ["Return", 2.14, 0.045]]:
		tubing(services, pipe[0] + "Pipe", Vector3(6.15, pipe[1], -5.2), Vector3(6.15, pipe[1], 5.6), pipe[2], "pipe")
		for z: float in [-5.2, 5.6]:
			flange(services, pipe[0] + "Collar%d" % roundi(z * 10), Vector3(6.15, pipe[1], z + (0.03 if z < 0 else -0.03)),
				Vector3.BACK, pipe[2] + 0.04)
	for index: int in 6:
		var z: float = -4.4 + 1.9 * index
		visual(services, "PipeBracket%d" % index, Vector3(0.2, 0.32, 0.04), Vector3(6.1, 2.24, z), "steel")
	fitting(services, "IsolationValve", "gate_valve", Vector3(6.15, 2.14, 2.2), 90.0)
	fitting(services, "FirePoint", "fire_point", Vector3(6.0, 0.95, -3.0), 90.0)
	var fire := sign_label(services, "FirePointTag", "FIRE POINT  B1-04", Vector3(6.02, 1.95, -3.0), 90, Color(0.95, 0.88, 0.8))
	fire.pixel_size = 0.0024
	# Egress and the one diagnostic lamp stay on the arrival circuit.
	egress_sign(services, "EgressToMaintenance", "EXIT  <  B-01", Vector3(10.2, 2.18, -5.13), 0.0)
	visual(services, "BatteryLamp", Vector3(0.34, 0.11, 0.09), Vector3(10.55, 2.05, 5.0), "frame")
	visual(services, "BatteryLampLens", Vector3(0.30, 0.06, 0.012), Vector3(10.50, 2.05, 5.0), "light_emissive")
	# Floor drain on the low side of the corridor with a damp margin.
	var drain := group(services, "FloorDrain")
	drain.position = Vector3(8.0, 0.0, 3.4)
	visual(drain, "Frame", Vector3(0.62, 0.012, 0.62), Vector3(0, 0.006, 0), "bare_steel")
	for index: int in 5:
		visual(drain, "Slot%d" % index, Vector3(0.5, 0.004, 0.05), Vector3(0, 0.0125, -0.2 + index * 0.1), "dark_glass")
	wet_resin(services, "DrainDamp", Vector3(8.0, 0.003, 3.4), Vector2(1.1, 0.8))
	wall_stain(services, "LiningSplash", Vector3(10.59, 0.28, 3.8), -90, Vector2(0.9, 0.18), "damp")
	# Screened fuse store: labelled spares rack on the end wall.
	var store := group(root, "FuseStore")
	station_sign(store, "StoreSign", "FUSE STORE  /  SECTOR B", Vector3(7.2, 2.05, 6.245), 0, 1.9, 0.22)
	for x: float in [6.3, 7.9]:
		visual(store, "RackUpright%d" % roundi(x * 10), Vector3(0.05, 1.9, 0.40), Vector3(x, 0.95, 10.38), "steel")
	for level: int in 4:
		var y: float = 0.25 + level * 0.52
		visual(store, "RackShelf%d" % level, Vector3(1.65, 0.03, 0.40), Vector3(7.1, y, 10.38), "steel")
		for slot: int in 5:
			if level == 2 and slot == 1:
				continue # The empty slot the fuse was taken from.
			var carton := visual(store, "Carton%d_%d" % [level, slot], Vector3(0.24, 0.18, 0.30),
				Vector3(6.55 + slot * 0.3, y + 0.105, 10.4), "paper" if slot % 2 == 0 else "service_blue")
			carton.rotation.y = 0.04 * (slot - 2)
	var empty := sign_label(store, "EmptySlotTag", "F-125A  0 / 4", Vector3(6.85, 1.33, 10.19), 180, SIGN_TEXT)
	empty.pixel_size = 0.0018
	empty.outline_size = 0
	cable_run(store, "StoreTray", Vector3(6.0, TRAY_HEIGHT, 6.4), Vector3(6.0, TRAY_HEIGHT, 10.4), 90.0)


## Paired jack-wheel marks: short dark strips that follow a gentle arc from
## `start` toward `end`, as left where pallet jacks turn under load.
func tyre_marks(parent: Node3D, node_name: String, start: Vector3, end: Vector3, bend: float) -> void:
	var marks := group(parent, node_name)
	var span := end - start
	var side := Vector3(-span.z, 0, span.x).normalized()
	var steps := maxi(roundi(span.length() / 0.6), 2)
	for index: int in steps:
		var t0 := float(index) / steps
		var t1 := float(index + 1) / steps
		var a := start + span * t0 + side * sin(t0 * PI) * bend
		var b := start + span * t1 + side * sin(t1 * PI) * bend
		var direction := b - a
		for offset: float in [-0.27, 0.27]:
			var strip := visual(marks, "Strip%d_%d" % [index, roundi(offset * 100)],
				Vector3(0.032, 0.002, direction.length() + 0.02), (a + b) * 0.5 + side * offset + Vector3.UP * 0.0045, "tyre")
			strip.rotation.y = atan2(direction.x, direction.z)
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## B-04 material handling: a side loading pocket with a parked flatbed cart,
## guard rails rubbed bare along trolley travel and wheel marks where jacks
## turned toward the shaft and the bays.
func freight_handling(parent: Node3D) -> void:
	var handling := group(parent, "MaterialHandling")
	var pocket := group(handling, "SideLoadingPocket")
	for edge: Array in [[Vector3(1.3, 0.003, 0.06), Vector3(6.6, 0.004, 2.75)],
			[Vector3(1.3, 0.003, 0.06), Vector3(6.6, 0.004, 4.45)],
			[Vector3(0.06, 0.003, 1.76), Vector3(5.95, 0.004, 3.6)]]:
		visual(pocket, "Outline%d" % roundi(edge[1].z * 100), edge[0], edge[1], "hazard_trim")
	var cart := solid(pocket, "FlatbedCart", Vector3(0.64, 1.0, 1.24), Vector3(6.5, 0.5, 3.6), "")
	fitting(cart, "Cart", "flatbed_cart", Vector3(0, -0.5, 0), 90.0)
	visual(cart, "LooseStrap", Vector3(0.04, 0.012, 0.95), Vector3(0.08, -0.262, 0.05), "hazard_trim").rotation.y = 0.18
	visual(cart, "StrapTail", Vector3(0.04, 0.25, 0.012), Vector3(0.33, -0.39, 0.42), "hazard_trim").rotation.z = 0.3
	for rail: Array in [["PocketGuard", Vector3(6.9, 0, 3.6)], ["CabinGuard", Vector3(6.9, 0, 13.0)],
			["ScaleGuard", Vector3(6.9, 0, 6.2)]]:
		var guard := solid(handling, rail[0], Vector3(0.14, 1.05, 2.0), rail[1] + Vector3.UP * 0.525, "")
		fitting(guard, "Rail", "guard_rail", Vector3(0, -0.525, 0), -90.0)
	tyre_marks(handling, "ShaftTurn", Vector3(-1.2, 0, 7.8), Vector3(-4.6, 0, 12.6), 0.9)
	tyre_marks(handling, "ScaleTurn", Vector3(1.4, 0, 10.6), Vector3(4.6, 0, 8.4), -0.6)
	tyre_marks(handling, "PocketTurn", Vector3(2.0, 0, 1.6), Vector3(5.8, 0, 3.6), 0.5)
	cable_run(handling, "EastTray", Vector3(7.0, TRAY_HEIGHT, 0.4), Vector3(7.0, TRAY_HEIGHT, 12.4), -90.0)
	fitting(handling, "FirePoint", "fire_point", Vector3(7.0, 0.95, 0.9), -90.0)
	egress_sign(handling, "EgressToLift", "EXIT  >  L1 LIFT", Vector3(3.2, 2.2, 13.96), 180.0)


## B-01 perimeter services: trays on the end walls, a fire point and the
## partition's board, so the room reads as one serviced plant hall.
func maintenance_perimeter(root: Node3D) -> void:
	var services := group(root, "PerimeterServices")
	cable_run(services, "NorthTrayWest", Vector3(-10.6, TRAY_HEIGHT, 10.6), Vector3(-2.0, TRAY_HEIGHT, 10.6), 180.0)
	cable_run(services, "NorthTrayEast", Vector3(2.0, TRAY_HEIGHT, 10.6), Vector3(5.4, TRAY_HEIGHT, 10.6), 180.0)
	cable_run(services, "SouthTray", Vector3(0.0, TRAY_HEIGHT, -13.8), Vector3(10.6, TRAY_HEIGHT, -13.8), 0.0)
	fitting(services, "PartitionBoard", "distribution_board", Vector3(5.6, 0.92, -1.0), -90.0)
	tubing(services, "PartitionFeed", Vector3(5.51, 2.09, -1.0), Vector3(5.51, ROOM_CEILING, -1.0), 0.034, "pipe")
	var tag := sign_label(services, "PartitionTag", "DB-B1/4  ISLANDS", Vector3(5.345, 1.92, -1.0), -90, SIGN_TEXT)
	tag.pixel_size = 0.0019
	tag.outline_size = 0
	fitting(services, "FirePoint", "fire_point", Vector3(-6.0, 0.95, 10.6), 180.0)
	egress_sign(services, "EgressToSecurity", "EXIT  >  B-02", Vector3(-2.3, 2.2, 10.56), 180.0)
	tyre_marks(services, "TrolleyTurn", Vector3(-6.2, 0, -1.0), Vector3(-1.5, 0, 4.5), 0.8)
