extends "res://arca/tools/build_areas.gd"
## Generate the Sector B detail layer: the furniture, equipment, consumables,
## services, markings and signs that make each area read as a workplace that
## people used every day before the evacuation.
## Run: godot --headless --path . -s res://arca/tools/build_station_detail.gd
##
## Each scene is authored in its area's local frame and is instanced as a
## child of that area in the mission, so the generated area shells, their
## collision and their regression checks stay untouched. Floor props carry
## simple box collision on world layer 1; the mission navigation bake then
## routes the predators around them. Main-path lanes stay clear (see
## arca/tests/station_detail_test.gd). Every area adds at most one narrative
## light and one positional ambience.

const DETAIL: String = STATION + "detail/"
const FINISHES: String = STATION + "finishes/"
const DETAIL_DIR: String = "detail/"
const PAINT_YELLOW := Color(0.86, 0.66, 0.18)
const WARM := Color(1.0, 0.86, 0.66)

var finishes: Dictionary[String, Material] = {}


func run() -> void:
	load_materials()
	for name: String in ["safety_enamel", "paper", "lamp_green", "rubber", "warm_enamel"]:
		finishes[name] = load(FINISHES + name + ".tres")
	var ok := true
	ok = save(build_b01(), DETAIL_DIR + "b01_maintenance_detail") and ok
	ok = save(build_b02(), DETAIL_DIR + "b02_security_detail") and ok
	ok = save(build_b03(), DETAIL_DIR + "b03_office_detail") and ok
	ok = save(build_b04(), DETAIL_DIR + "b04_logistics_detail") and ok
	print("DETAIL BUILD: ", "ok" if ok else "FAILED")
	quit(0 if ok else 1)


# --- helpers ------------------------------------------------------------------

func prop(parent: Node3D, node_name: String, model: String, point: Vector3, yaw_degrees: float = 0.0) -> Node3D:
	var instance: Node3D = load(DETAIL + model + ".glb").instantiate()
	instance.name = node_name
	instance.position = point
	instance.rotation.y = deg_to_rad(yaw_degrees)
	parent.add_child(instance)
	return instance


## A prop with a box collider. `size` and `center` are in the prop's frame.
func prop_solid(parent: Node3D, node_name: String, model: String, point: Vector3, yaw_degrees: float,
		size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = point
	body.rotation.y = deg_to_rad(yaw_degrees)
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	prop(body, "Model", model, Vector3.ZERO)
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return body


## Flat floor paint as one mesh per material. Rects are local XZ: x, z, width, depth.
func floor_paint(parent: Node3D, node_name: String, rects: Array[Rect2], material: Material, y: float = 0.004) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for rect: Rect2 in rects:
		var a := Vector3(rect.position.x, y, rect.position.y)
		var b := Vector3(rect.end.x, y, rect.position.y)
		var c := Vector3(rect.end.x, y, rect.end.y)
		var d := Vector3(rect.position.x, y, rect.end.y)
		for vertex: Vector3 in [a, b, c, a, c, d]:
			tool.set_uv(Vector2(vertex.x, vertex.z))
			tool.add_vertex(vertex)
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = tool.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


## Outline of a rectangular bay as four painted strips of `width`.
func bay_outline(rect: Rect2, width: float = 0.07) -> Array[Rect2]:
	return [Rect2(rect.position.x, rect.position.y, rect.size.x, width),
		Rect2(rect.position.x, rect.end.y - width, rect.size.x, width),
		Rect2(rect.position.x, rect.position.y, width, rect.size.y),
		Rect2(rect.end.x - width, rect.position.y, width, rect.size.y)]


## Stencilled floor text that takes the room lighting.
func floor_text(parent: Node3D, node_name: String, text: String, point: Vector3, yaw_degrees: float,
		pixel: float = 0.006, color: Color = PAINT_YELLOW) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = point + Vector3.UP * 0.006
	label.rotation = Vector3(-PI * 0.5, deg_to_rad(yaw_degrees), 0)
	label.rotation_order = EULER_ORDER_YXZ
	label.font_size = 72
	label.pixel_size = pixel
	label.modulate = Color(color, 0.82)
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	return label


## Printed label on a wall or a document, lit by the room.
func print_label(parent: Node3D, node_name: String, text: String, point: Vector3, yaw_degrees: float,
		pixel: float, color: Color, size: int = 40) -> Label3D:
	var label := sign_label(parent, node_name, text, point, yaw_degrees, color)
	label.font_size = size
	label.pixel_size = pixel
	label.outline_size = 0
	label.shaded = true
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	return label


## Overhead service run of 2.00 m modules hung from the soffit at `height`.
## The TPS camera rides at about 2.4 m under a 2.65 m soffit and has no
## collision with these visual runs, so keep them within 0.45 m of a wall.
func overhead_run(parent: Node3D, node_name: String, start: Vector3, end: Vector3, height: float) -> void:
	var run_node := group(parent, node_name)
	var direction := (end - start)
	var count := maxi(1, roundi(direction.length() / 2.0))
	var yaw := rad_to_deg(atan2(-direction.z, direction.x))
	for index in count:
		var t := (index + 0.5) / count
		prop(run_node, "Module%d" % index, "overhead_services", start.lerp(end, t) + Vector3.UP * height, yaw)


func audio(parent: Node3D, node_name: String, file: String, point: Vector3, volume: float, distance: float) -> void:
	local_sound(parent, node_name, file, point, volume, distance)
	var player := parent.get_node(node_name) as AudioStreamPlayer3D
	player.unit_size = 2.0
	player.attenuation_filter_cutoff_hz = 6000.0


# --- B-01 transfer maintenance (world frame) -------------------------------

## Room interior: x -10.85..5.60, z -13.85..10.60. The spawn lane, the hatch
## ambush approach (north-east), the power panel bay (west, z 4-8) and the
## centre stay clear; equipment lives on the perimeter.
func build_b01() -> Node3D:
	var root := Node3D.new()
	root.name = "MaintenanceDetail"
	var services := group(root, "Services")
	# Coolant manifold above the pump group, feeding each pump and entering the wall.
	for index in 5:
		prop(services, "Manifold%d" % index, "pipe_manifold", Vector3(-10.85, 0, -8.6 + index * 2.0), 90)
	overhead_run(services, "SouthRun", Vector3(-1.6, 0, -13.4), Vector3(5.2, 0, -13.4), ROOM_CEILING)
	# The east partition only runs from z -5.3 to 6.2; south of it the room opens
	# into the south-east corner.
	for z: float in [2.6, 4.6]:
		prop(services, "ConduitDrop%d" % roundi(z * 10), "conduit_drop", Vector3(5.6, 0, z), -90)

	prop(services, "SwitchboardConduit", "conduit_drop", Vector3(-0.6, 0, -13.85), 0)

	var electrical := group(root, "Electrical")
	prop_solid(electrical, "Switchboard", "switchboard", Vector3(1.4, 0, -13.85), 0,
		Vector3(1.8, 2.1, 0.46), Vector3(0, 1.05, 0.23))
	print_label(electrical, "SwitchboardTag", "MCC-B01  /  TRANSFER PUMPS  /  400 V", Vector3(1.4, 2.32, -13.6), 0, 0.0032, SIGN_TEXT)
	print_label(electrical, "SwitchboardWarning", "ISOLATE BEFORE SERVICE", Vector3(1.4, 0.62, -13.385), 0, 0.0026, Color(0.12, 0.1, 0.06))
	audio(electrical, "SwitchboardHum", "equipment_hum", Vector3(1.4, 1.4, -13.4), -26.0, 7.0)

	var storage := group(root, "Storage")
	prop_solid(storage, "PartsShelvingA", "parts_shelving", Vector3(3.3, 0, -13.85), 0,
		Vector3(1.2, 2.0, 0.5), Vector3(0, 1.0, 0.25))
	prop_solid(storage, "PartsShelvingB", "parts_shelving", Vector3(4.6, 0, -13.85), 0,
		Vector3(1.2, 2.0, 0.5), Vector3(0, 1.0, 0.25))
	print_label(storage, "ShelfTag", "SPARES  /  SEALS  FILTERS  FIXINGS", Vector3(3.95, 2.12, -13.55), 0, 0.003, SIGN_TEXT)
	prop_solid(storage, "SparesCrate", "spares_crate", Vector3(-9.7, 0, -13.1), 0,
		Vector3(1.0, 0.65, 0.62), Vector3(0, 0.32, 0))
	prop_solid(storage, "Cartons", "carton_stack", Vector3(-8.2, 0, -13.3), 15,
		Vector3(0.8, 0.62, 0.5), Vector3(0.15, 0.31, 0))
	prop_solid(storage, "LockersA", "locker_bank", Vector3(-9.6, 0, 10.6), 180,
		Vector3(0.92, 1.95, 0.5), Vector3(0, 0.97, 0.25))
	prop_solid(storage, "LockersB", "locker_bank", Vector3(-8.62, 0, 10.6), 180,
		Vector3(0.92, 1.95, 0.5), Vector3(0, 0.97, 0.25))
	print_label(storage, "LockerTag", "B-01 SHIFT LOCKERS", Vector3(-9.1, 2.12, 10.35), 180, 0.003, SIGN_TEXT)
	prop_solid(storage, "WasteBin", "waste_bin", Vector3(-7.7, 0, 10.15), 0,
		Vector3(0.42, 0.56, 0.42), Vector3(0, 0.28, 0))

	var hazmat := group(root, "Hazmat")
	prop_solid(hazmat, "DrumStation", "drum_station", Vector3(-10.1, 0, 1.0), 90,
		Vector3(1.25, 1.2, 1.25), Vector3(0, 0.6, 0))
	prop_solid(hazmat, "CylinderCage", "cylinder_cage", Vector3(-10.85, 0, 2.55), 90,
		Vector3(0.92, 1.55, 0.42), Vector3(0, 0.77, 0.21))
	prop(hazmat, "Eyewash", "eyewash_point", Vector3(-10.85, 0, 9.2), 90)
	print_label(hazmat, "OilTag", "LUBRICANTS  /  SPILL KIT", Vector3(-10.8, 1.95, 1.0), 90, 0.003, SIGN_TEXT)

	var job := group(root, "InterruptedJob")
	# The repair in progress at the coolant pump: tools left where the job stopped.
	# Both stand against the pump faces, clear of the walked x = -8.8 return.
	prop_solid(job, "ToolChest", "tool_chest", Vector3(-9.72, 0, -6.35), 90,
		Vector3(0.80, 1.45, 0.50), Vector3(0.04, 0.72, 0))
	prop_solid(job, "DiagnosticCart", "diagnostic_cart", Vector3(-9.72, 0, -2.0), 90,
		Vector3(0.78, 1.0, 0.5), Vector3(0, 0.5, 0))

	var notices := group(root, "Notices")
	prop(notices, "NoticeBoard", "notice_board", Vector3(-4.0, 0, 10.6), 180)
	print_label(notices, "NoticeHeader", "PERMITS TO WORK  /  ROTA  /  ISOLATIONS", Vector3(-4.0, 2.08, 10.56), 180, 0.003, SIGN_TEXT)
	prop(notices, "Clock", "wall_clock", Vector3(-2.4, 2.08, 10.6), 180)
	prop(notices, "Phone", "emergency_phone", Vector3(5.6, 0, 0.4), -90)
	prop(notices, "FirstAid", "first_aid_cabinet", Vector3(5.6, 0, -2.9), -90)
	prop(notices, "Evacuation", "evacuation_board", Vector3(5.6, 0, -4.3), -90)
	print_label(notices, "EvacuationTitle", "EVACUATION  /  B-01 TO B-02 AIRLOCK", Vector3(5.57, 1.82, -4.3), -90, 0.0022, Color(0.95, 0.98, 0.95))

	# Fuse service corridor: auxiliary distribution and stores on the free west
	# wall (x 6.0); the walked lane x 8.7-10.3 stays open.
	var fuse := group(root, "FuseCorridor")
	prop_solid(fuse, "AuxSwitchboard", "switchboard", Vector3(6.0, 0, 0.9), 90,
		Vector3(1.8, 2.1, 0.46), Vector3(0, 1.05, 0.23))
	print_label(fuse, "AuxTag", "DB-B01-AUX  /  LIGHTING AND DOORS", Vector3(6.25, 2.32, 0.9), 90, 0.003, SIGN_TEXT)
	prop_solid(fuse, "FuseStores", "parts_shelving", Vector3(6.0, 0, -2.0), 90,
		Vector3(1.2, 2.0, 0.5), Vector3(0, 1.0, 0.25))
	prop_solid(fuse, "CorridorCylinders", "cylinder_cage", Vector3(6.0, 0, 4.2), 90,
		Vector3(0.92, 1.55, 0.42), Vector3(0, 0.77, 0.21))
	overhead_run(fuse, "CorridorRun", Vector3(6.45, 0, -5.0), Vector3(6.45, 0, 7.0), ROOM_CEILING)

	# South-east stores, south of the walked z -9.5 return.
	var stores := group(root, "SouthEastStores")
	prop_solid(stores, "ShelvingC", "parts_shelving", Vector3(7.0, 0, -13.85), 0,
		Vector3(1.2, 2.0, 0.5), Vector3(0, 1.0, 0.25))
	prop_solid(stores, "ShelvingD", "parts_shelving", Vector3(8.3, 0, -13.85), 0,
		Vector3(1.2, 2.0, 0.5), Vector3(0, 1.0, 0.25))
	prop_solid(stores, "InboundSpares", "pallet_wrapped", Vector3(9.9, 0, -12.9), 90,
		Vector3(1.22, 1.0, 0.82), Vector3(0, 0.5, 0))
	prop_solid(stores, "SpareCylinders", "cylinder_cage", Vector3(10.6, 0, -11.2), -90,
		Vector3(0.92, 1.55, 0.42), Vector3(0, 0.77, 0.21))
	overhead_run(stores, "StoresRun", Vector3(6.2, 0, -13.4), Vector3(10.2, 0, -13.4), ROOM_CEILING)

	var paint := group(root, "FloorPaint")
	var hatch: Array[Rect2] = []
	for x in [1.0, 3.3, 4.6]:
		hatch.append_array(bay_outline(Rect2(x - 0.95 if x == 1.0 else x - 0.62, -13.85, 1.9 if x == 1.0 else 1.24, 1.15)))
	hatch.append_array(bay_outline(Rect2(-10.85, 0.3, 1.5, 1.45)))
	floor_paint(paint, "KeepClear", hatch, finishes["safety_enamel"])
	floor_text(paint, "KeepClearText", "KEEP CLEAR", Vector3(1.4, 0, -12.5), 0, 0.005)
	return root


# --- B-02 security corridor (corridor frame, origin at world z 14.20) ------

## Corridor x -2..2 for 30 m with the office recess x -5.5..-2, z 8..14. The
## lane x -0.8..0.8 and the branch z 10.2..11.8 stay clear.
func build_b02() -> Node3D:
	var root := Node3D.new()
	root.name = "SecurityDetail"
	var post := group(root, "OperatorPost")
	prop_solid(post, "SurveillanceConsole", "cctv_console", Vector3(-3.7, 0, 8.05), 0,
		Vector3(2.4, 0.8, 0.82), Vector3(0, 0.4, 0.41))
	var chair: Node3D = load(OFFICE + "operator_chair.glb").instantiate()
	chair.name = "OperatorChair"
	chair.position = Vector3(-3.15, 0, 9.55)
	chair.rotation.y = deg_to_rad(155)
	post.add_child(chair)
	station_sign(post, "SignControl", "B-02   /   SECURITY CONTROL", Vector3(-3.7, 2.2, 8.07), 0, 2.4)
	print_label(post, "CameraIndex", "CAM 01 AIRLOCK   02 CORRIDOR   03 CHECKPOINT\nCAM 04 LIFT HALL   05 FREIGHT   06 OFFLINE",
		Vector3(-3.7, 1.66, 8.1), 0, 0.0018, Color(0.75, 0.9, 0.86))
	lamp(post, "DeskLamp", Vector3(-4.68, 1.05, 8.72), WARM, 0.55, 2.4)
	audio(post, "MonitorHum", "equipment_hum", Vector3(-3.7, 1.2, 8.3), -30.0, 5.0)
	prop_solid(post, "EquipmentLocker", "equipment_locker", Vector3(-4.3, 0, 13.97), 180,
		Vector3(1.0, 1.95, 0.5), Vector3(0, 0.97, 0.25))
	prop_solid(post, "ArchiveShelf", "archive_shelf", Vector3(-2.95, 0, 13.97), 180,
		Vector3(1.0, 2.0, 0.38), Vector3(0, 1.0, 0.19))
	print_label(post, "ArchiveTag", "INCIDENT LOGS  /  ACCESS REGISTERS", Vector3(-2.95, 2.13, 13.72), 180, 0.0027, SIGN_TEXT)
	prop(post, "KeyCabinet", "key_cabinet", Vector3(-5.5, 0, 13.3), 90)
	print_label(post, "KeyTag", "KEY PRESS  /  SIGN OUT", Vector3(-5.46, 1.92, 13.3), 90, 0.0024, SIGN_TEXT)

	var corridor := group(root, "Corridor")
	prop(corridor, "EvacuationBoard", "evacuation_board", Vector3(2.0, 0, 7.2), -90)
	print_label(corridor, "EvacuationTitle", "EVACUATION  /  SECTOR B", Vector3(1.97, 1.82, 7.2), -90, 0.0024, Color(0.95, 0.98, 0.95))
	prop(corridor, "ProcedureBoard", "evacuation_board", Vector3(-2.0, 0, 2.4), 90)
	print_label(corridor, "ProcedureTitle", "LOCKDOWN PROCEDURE", Vector3(-1.97, 1.82, 2.4), 90, 0.0024, Color(0.95, 0.98, 0.95))
	print_label(corridor, "ProcedureSteps", "1  SEAL B-01 AIRLOCK\n2  CONFIRM HEADCOUNT\n3  BADGE OUT AT B-04\n4  LIFT TO SURFACE",
		Vector3(-1.965, 1.5, 2.55), 90, 0.0019, Color(0.12, 0.13, 0.12))
	prop(corridor, "FirstAid", "first_aid_cabinet", Vector3(2.0, 0, 19.3), -90)
	prop_solid(corridor, "WaterCooler", "water_cooler", Vector3(-1.78, 0, 6.6), 90,
		Vector3(0.34, 1.5, 0.36), Vector3(0, 0.75, 0))
	prop(corridor, "MonitorWall", "monitor_wall", Vector3(2.0, 0, 27.2), -90)
	prop(corridor, "Phone", "emergency_phone", Vector3(-2.0, 0, 28.8), 90)
	prop(corridor, "KeyCabinet", "key_cabinet", Vector3(-2.0, 0, 27.5), 90)
	for spec: Array in [[Vector3(1.96, 2.38, 0.9), -150.0], [Vector3(-1.96, 2.38, 29.2), 30.0],
			[Vector3(-1.96, 2.38, 7.9), 140.0], [Vector3(1.96, 2.38, 23.9), -40.0]]:
		prop(corridor, "Camera%d" % roundi(spec[0].z * 10), "cctv_camera", spec[0], spec[1])
	prop(corridor, "Clock", "wall_clock", Vector3(-2.0, 2.05, 18.6), 90)
	for index in 4:
		prop(corridor, "ConduitDrop%d" % index, "conduit_drop", Vector3(2.0, 0, 9.0 + index * 6.0), -90)
	# Services run along the east wall, outside the lane, and skip the raised crate bay.
	overhead_run(corridor, "EastRunNear", Vector3(1.55, 0, 0.6), Vector3(1.55, 0, 16.4), CORRIDOR_CEILING)
	overhead_run(corridor, "EastRunFar", Vector3(1.55, 0, 22.6), Vector3(1.55, 0, 29.6), CORRIDOR_CEILING)
	# Match the service meshes so the TPS spring arm retracts before them.
	solid(corridor, "EastRunNearCollision", Vector3(0.56, 0.33, 15.825), Vector3(1.55, 2.335, 8.5), "")
	solid(corridor, "EastRunFarCollision", Vector3(0.56, 0.33, 7.25), Vector3(1.55, 2.335, 26.1), "")
	print_label(corridor, "CheckpointHeader", "CHECKPOINT  /  PRESENT BADGE", Vector3(1.97, 2.12, 25.0), -90, 0.0034, SIGN_TEXT)

	var paint := group(root, "FloorPaint")
	floor_paint(paint, "WaitLine", [Rect2(-2.0, 22.6, 1.2, 0.08), Rect2(0.8, 22.6, 1.2, 0.08)], finishes["safety_enamel"])
	floor_text(paint, "Wait", "WAIT HERE", Vector3(-1.4, 0, 22.2), 180, 0.0045)
	return root


# --- B-03 habitat control (office frame, origin at world -5.50, 0, 25.20) ---

## The office is rotated -90 degrees in the mission: local +Z is world -X.
## The reference room keeps its composition. The pass adds the details an
## operator would have left on the walls.
func build_b03() -> Node3D:
	var root := Node3D.new()
	root.name = "OfficeDetail"
	# Entry wall inner face at local z 0.53; the portal spans x -1.67..1.67.
	prop(root, "Clock", "wall_clock", Vector3(-3.4, 2.1, 0.53), 0)
	prop(root, "FirstAid", "first_aid_cabinet", Vector3(4.6, 0, 0.53), 0)
	prop(root, "Camera", "cctv_camera", Vector3(-5.9, 2.42, 0.6), 35)
	prop_solid(root, "WasteBin", "waste_bin", Vector3(-2.3, 0, 1.0), 0, Vector3(0.42, 0.56, 0.42), Vector3(0, 0.28, 0))
	return root


# --- B-04 evacuation lift and freight (hall frame, origin at world z 44.70) --

## Hall x -7..7, z 0.5..14 with pillars at x ±4, z 5 and 10. The nave around
## the lane x -0.8..0.8 stays open; the freight raptor's run from the west
## doorway (z 10-13) stays clear.
func build_b04() -> Node3D:
	var root := Node3D.new()
	root.name = "LogisticsDetail"

	# Goods-in weigh station in the east aisle: the focal working point of the hall.
	var weigh := group(root, "WeighStation")
	solid(weigh, "FloorScale", Vector3(1.32, 0.08, 1.32), Vector3(5.6, 0.04, 7.4), "steel")
	visual(weigh, "ScaleEdge", Vector3(1.42, 0.02, 1.42), Vector3(5.6, 0.01, 7.4), "hazard_trim")
	prop_solid(weigh, "WeighedLoad", "pallet_wrapped", Vector3(5.6, 0.08, 7.4), 90,
		Vector3(1.22, 1.0, 0.82), Vector3(0, 0.5, 0))
	prop_solid(weigh, "Inventory", "inventory_station", Vector3(5.2, 0, 10.2), -90,
		Vector3(1.2, 1.1, 0.62), Vector3(0, 0.55, 0))
	prop(weigh, "SackTruck", "sack_truck", Vector3(6.72, 0, 9.3), -90)
	prop(weigh, "ImpactRailScale", "impact_rail", Vector3(7.0, 0, 9.9), -90)
	station_sign(weigh, "SignWeigh", "GOODS IN   /   WEIGH STATION", Vector3(6.95, 2.2, 7.4), -90, 2.4)
	print_label(weigh, "ScaleCard", "MAX 2000 kg\nTARE BEFORE LOADING", Vector3(6.98, 1.82, 8.2), -90, 0.0022, SIGN_TEXT)
	lamp(weigh, "TaskLight", Vector3(5.4, 2.3, 8.6), WARM, 0.75, 3.6)
	audio(weigh, "TerminalHum", "equipment_hum", Vector3(5.2, 1.0, 10.2), -32.0, 4.0)

	# Truck charging bay in the west aisle.
	var charging := group(root, "ChargingBay")
	prop_solid(charging, "Forklift", "forklift", Vector3(-5.35, 0, 6.55), 0,
		Vector3(1.05, 2.1, 2.75), Vector3(0, 1.05, 0.16))
	prop(charging, "Charger", "charging_point", Vector3(-7.0, 0, 5.4), 90)
	print_label(charging, "ChargeTag", "TRUCK 2  /  CHARGING\nNO NAKED FLAMES", Vector3(-6.98, 1.92, 5.4), 90, 0.0024, SIGN_TEXT)

	# Marked staging bays with differentiated loads near the entrance.
	var staging := group(root, "Staging")
	prop_solid(staging, "BayA1", "pallet_wrapped", Vector3(-3.0, 0, 1.35), 0, Vector3(1.22, 1.0, 0.82), Vector3(0, 0.5, 0))
	prop_solid(staging, "BayA2", "pallet_sacks", Vector3(-3.0, 0, 2.75), 0, Vector3(1.22, 0.75, 0.82), Vector3(0, 0.37, 0))
	prop_solid(staging, "BayA3", "pallet_drums", Vector3(-4.9, 0, 1.35), 0, Vector3(1.22, 0.8, 0.82), Vector3(0, 0.4, 0))
	prop_solid(staging, "BayA4", "carton_stack", Vector3(-4.9, 0, 2.75), 10, Vector3(0.8, 0.62, 0.5), Vector3(0.15, 0.31, 0))
	prop_solid(staging, "RollCageA", "roll_cage", Vector3(4.3, 0, 1.3), 4, Vector3(0.74, 1.75, 0.84), Vector3(0, 0.87, 0))
	prop_solid(staging, "RollCageB", "roll_cage", Vector3(5.25, 0, 1.25), -6, Vector3(0.74, 1.75, 0.84), Vector3(0, 0.87, 0))
	prop(staging, "PPE", "ppe_station", Vector3(-4.6, 0, 0.5), 0)
	prop(staging, "ImpactRailEntryEast", "impact_rail", Vector3(7.0, 0, 1.6), -90)
	prop(staging, "Phone", "emergency_phone", Vector3(3.2, 0, 0.5), 0)
	prop(staging, "Clock", "wall_clock", Vector3(2.3, 2.12, 0.5), 0)
	print_label(staging, "StagingTag", "OUTBOUND STAGING  /  A1-A4", Vector3(-3.95, 2.1, 0.53), 0, 0.0032, SIGN_TEXT)

	var services := group(root, "Services")
	overhead_run(services, "WestRun", Vector3(-6.55, 0, 0.6), Vector3(-6.55, 0, 9.6), ROOM_CEILING)
	overhead_run(services, "LiftWallRun", Vector3(-6.0, 0, 13.55), Vector3(-2.0, 0, 13.55), ROOM_CEILING)
	for spec: Array in [[Vector3(-6.96, 2.4, 0.9), 135.0], [Vector3(6.96, 2.4, 13.6), -45.0], [Vector3(6.96, 2.4, 0.9), -135.0]]:
		prop(services, "Camera%d" % roundi(spec[0].x * 10), "cctv_camera", spec[0], spec[1])

	var paint := group(root, "FloorPaint")
	var bays: Array[Rect2] = []
	for rect: Rect2 in [Rect2(-3.7, 0.8, 1.4, 1.1), Rect2(-3.7, 2.2, 1.4, 1.1), Rect2(-5.6, 0.8, 1.4, 1.1),
			Rect2(-5.6, 2.2, 1.4, 1.1), Rect2(-6.1, 5.0, 1.5, 3.2), Rect2(4.75, 6.55, 1.7, 1.7)]:
		bays.append_array(bay_outline(rect))
	# Pedestrian crossing at the lift approach and a walkway edge along the nave.
	for index in 8:
		bays.append(Rect2(-0.75 + index * 0.2, 12.1, 0.1, 0.6))
	floor_paint(paint, "BayLines", bays, finishes["safety_enamel"])
	for spec: Array in [["A1", Vector3(-3.0, 0, 1.35)], ["A2", Vector3(-3.0, 0, 2.75)],
			["A3", Vector3(-4.9, 0, 1.35)], ["A4", Vector3(-4.9, 0, 2.75)]]:
		floor_text(paint, "Bay" + spec[0], spec[0], spec[1] + Vector3(0.55, 0, 0.0), 90, 0.005)
	floor_text(paint, "ChargeText", "CHARGING", Vector3(-6.4, 0, 6.6), 90, 0.0055)
	floor_text(paint, "LiftText", "EVACUATION LIFT  /  KEEP CLEAR", Vector3(0, 0, 11.6), 180, 0.0026)
	return root
