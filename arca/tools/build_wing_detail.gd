extends "res://arca/tools/build_station_detail.gd"
## Dress the operations, quarantine and plant wings of the full station.
## Run after build_full_station.gd: godot --headless --path . -s res://arca/tools/build_wing_detail.gd
##
## Every room in arca/station/layout.json gets a working programme (clinical,
## quarters, washroom, corridor, air handling, plant, freight, pens, stairs).
## The builder measures what the generated station already holds, then fills
## the free wall segments with modules from the station detail family. Doors,
## existing equipment and controls, and the walkthrough routes stay clear.
## Footprints come from each model's bounds, so new modules need no table.
## Writes arca/station/wing_detail.tscn, instanced by arca/full_station.tscn.

const WingRoutes := preload("res://arca/station/wing_routes.gd")
const EXPANSION: String = STATION + "expansion/"
const WALL_FACE := 0.21
const DOOR_MARGIN := 0.55
const ROUTE_CLEARANCE := 0.6

## Modules per programme in placement order, then the target share of free wall.
const PROGRAMMES := {
	"clinical": [["detail/first_aid_cabinet", "expansion/supply_cabinet", "expansion/clinical_sink",
		"detail/archive_shelf", "detail/notice_board", "detail/waste_bin", "expansion/supply_cabinet",
		"detail/evacuation_board", "detail/water_cooler", "detail/key_cabinet", "detail/conduit_drop"], 0.55],
	"lab": [["expansion/lab_counter", "detail/first_aid_cabinet", "expansion/supply_cabinet", "detail/archive_shelf",
		"expansion/clinical_sink", "detail/notice_board", "detail/waste_bin", "detail/cylinder_cage"], 0.6],
	"quarters": [["detail/locker_bank", "detail/locker_bank", "detail/notice_board", "detail/water_cooler",
		"detail/archive_shelf", "detail/waste_bin", "detail/locker_bank", "detail/carton_stack",
		"detail/first_aid_cabinet"], 0.6],
	"washroom": [["detail/locker_bank", "detail/waste_bin", "detail/first_aid_cabinet", "detail/notice_board",
		"detail/locker_bank"], 0.45],
	"corridor": [["detail/evacuation_board", "detail/first_aid_cabinet", "detail/notice_board",
		"detail/emergency_phone", "detail/conduit_drop", "fittings/fire_point"], 0.16],
	"air": [["detail/switchboard", "detail/parts_shelving", "detail/cylinder_cage", "detail/drum_station",
		"detail/conduit_drop", "detail/notice_board", "detail/tool_chest", "detail/eyewash_point"], 0.6],
	"plant": [["detail/switchboard", "detail/parts_shelving", "detail/pipe_manifold", "detail/drum_station",
		"detail/cylinder_cage", "detail/spares_crate", "detail/tool_chest", "detail/eyewash_point",
		"detail/notice_board", "detail/diagnostic_cart", "detail/evacuation_board", "detail/parts_shelving",
		"detail/conduit_drop"], 0.62],
	"freight": [["detail/pallet_wrapped", "detail/roll_cage", "detail/parts_shelving", "detail/ppe_station",
		"detail/pallet_sacks", "detail/charging_point", "detail/impact_rail", "detail/pallet_drums",
		"detail/carton_stack", "detail/emergency_phone", "detail/roll_cage", "detail/sack_truck"], 0.6],
	"pens": [["systems/feed_container", "detail/eyewash_point", "detail/pallet_sacks", "systems/feed_container"], 0.3],
	"stairs": [["detail/evacuation_board", "detail/emergency_phone", "detail/first_aid_cabinet"], 0.3],
}
const ROOM_PROGRAMME := {
	"D1": "corridor", "H-00": "corridor", "H-01": "clinical", "H-02": "quarters", "H-03": "clinical",
	"H-04": "clinical", "H-05": "air", "H-06": "washroom", "H-07": "lab", "P-01": "clinical",
	"S1-LOW": "stairs", "S2-LOW": "stairs", "S3-LOW": "stairs", "S2-LANDING": "stairs", "S2-RETURN": "corridor",
	"Q-01": "freight", "Q-TRANSFER": "corridor", "Q-STAFF": "corridor", "Q-02": "pens", "Q-03": "pens",
	"Q-04": "freight", "Q-RETURN": "corridor", "T-SPINE": "corridor", "T-01": "plant", "T-02": "plant",
	"T-03": "plant", "T-04": "plant", "T-05": "plant", "T-06": "air", "T-07": "air",
}
## Floor modules that carry a box collider; wall fixtures stay visual.
const SOLID := ["locker_bank", "parts_shelving", "archive_shelf", "switchboard", "cylinder_cage",
	"drum_station", "spares_crate", "tool_chest", "diagnostic_cart", "pallet_wrapped", "pallet_sacks",
	"pallet_drums", "roll_cage", "carton_stack", "water_cooler", "waste_bin", "supply_cabinet",
	"lab_counter", "clinical_sink", "feed_container", "inventory_station"]

var plan: Dictionary
var occupied: Array[AABB] = []
var footprints: Dictionary[String, AABB] = {}
var rng := RandomNumberGenerator.new()


func run() -> void:
	load_materials()
	for name: String in ["safety_enamel", "paper", "lamp_green", "rubber", "warm_enamel"]:
		finishes[name] = load(FINISHES + name + ".tres")
	rng.seed = 2000
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://arca/station/layout.json"))
	var station: Node3D = load("res://arca/station/station.tscn").instantiate()
	get_root().add_child(station)
	await process_frame
	measure_station(station)
	station.queue_free()
	await process_frame
	var root := Node3D.new()
	root.name = "WingDetail"
	var placed := 0
	for id: String in plan.rooms:
		placed += dress_room(root, id)
	print("WING DETAIL: %d modules in %d rooms" % [placed, plan.rooms.size()])
	var ok := save_to(root, "res://arca/station/wing_detail.tscn")
	print("WING BUILD: ", "ok" if ok else "FAILED")
	quit(0 if ok else 1)


func save_to(root: Node3D, path: String) -> bool:
	_own(root, root)
	var packed := PackedScene.new()
	var ok := packed.pack(root) == OK and ResourceSaver.save(packed, path) == OK
	root.free()
	return ok


## Record every existing collider and low model in the station except the
## room shells, as world AABBs.
func measure_station(station: Node3D) -> void:
	for node: Node in station.find_children("*", "", true, false):
		if is_shell(node, station):
			continue
		if node is CollisionShape3D and node.shape is BoxShape3D:
			var size: Vector3 = node.shape.size
			occupied.append(node.global_transform * AABB(-size * 0.5, size))
		elif node is CollisionShape3D and node.shape != null:
			occupied.append(AABB(node.global_position - Vector3.ONE * 0.6, Vector3.ONE * 1.2))
		elif node is MeshInstance3D and node.mesh != null:
			var bounds: AABB = node.global_transform * node.get_aabb()
			if bounds.size.y > 0.12 and bounds.size.x < 8.0 and bounds.size.z < 8.0:
				occupied.append(bounds)
		elif node is Label3D:
			occupied.append(AABB(node.global_position - Vector3(0.6, 0.4, 0.6), Vector3(1.2, 0.8, 1.2)))


func is_shell(node: Node, station: Node) -> bool:
	var cursor := node
	while cursor != station:
		if cursor.name == &"Shell" or cursor.name == &"StructuralOcclusion":
			return true
		cursor = cursor.get_parent()
	return false


func footprint(module: String) -> AABB:
	if footprints.has(module):
		return footprints[module]
	var instance: Node3D = load(STATION + module + ".glb").instantiate()
	var bounds := AABB()
	var first := true
	for mesh: Node in instance.find_children("*", "MeshInstance3D", true, false):
		var local: AABB = (mesh as MeshInstance3D).transform * mesh.get_aabb()
		bounds = local if first else bounds.merge(local)
		first = false
	instance.free()
	footprints[module] = bounds
	return bounds


func dress_room(root: Node3D, id: String) -> int:
	var row: Array = plan.rooms[id]
	var programme: String = ROOM_PROGRAMME.get(id, "corridor")
	var modules: Array = PROGRAMMES[programme][0]
	var share: float = PROGRAMMES[programme][1]
	var floor_y := -5.4 if id.begins_with("T-") or id in ["S2-RETURN", "S2-LANDING", "S3-LOW"] else 0.0
	var inner := Rect2(row[0] + WALL_FACE, row[2] + WALL_FACE, row[1] - row[0] - WALL_FACE * 2.0,
		row[3] - row[2] - WALL_FACE * 2.0)
	var room := group(root, id.replace("-", ""))
	# Wall edges: start point, direction along the wall, inward normal and yaw.
	var walls := [
		[Vector3(inner.position.x, floor_y, inner.position.y), Vector3.RIGHT, Vector3.BACK, 0.0, "z", row[2]],
		[Vector3(inner.end.x, floor_y, inner.end.y), Vector3.LEFT, Vector3.FORWARD, 180.0, "z", row[3]],
		[Vector3(inner.position.x, floor_y, inner.end.y), Vector3.FORWARD, Vector3.RIGHT, 90.0, "x", row[0]],
		[Vector3(inner.end.x, floor_y, inner.position.y), Vector3.BACK, Vector3.LEFT, -90.0, "x", row[1]],
	]
	var lengths := [inner.size.x, inner.size.x, inner.size.y, inner.size.y]
	var cursor := rng.randi() % modules.size()
	var placed := 0
	var used := 0.0
	var budget := (inner.size.x + inner.size.y) * 2.0 * share
	for wall_index in 4:
		var wall: Array = walls[wall_index]
		var t := 0.35 + rng.randf() * 0.4
		var length: float = lengths[wall_index]
		var misses := 0
		while t < length - 0.35 and used < budget and misses < modules.size():
			var module: String = modules[cursor % modules.size()]
			var fitted := try_place(room, id, module, wall, t, floor_y, length)
			if fitted > 0.0:
				placed += 1
				used += fitted
				t += fitted + rng.randf_range(0.25, 0.9)
				cursor += 1
				misses = 0
			else:
				cursor += 1
				misses += 1
				if misses >= modules.size():
					t += 0.4
					misses = 0 if t < length - 0.35 else modules.size()
	if programme in ["plant", "air", "freight"] and row[4] >= 3.0:
		services_run(room, inner, floor_y + row[4])
	return placed


## Place `module` with its left edge at distance `t` along `wall`, if the
## footprint is free. Returns the width used along the wall, or 0.
func try_place(room: Node3D, id: String, module: String, wall: Array, t: float, floor_y: float,
		length: float) -> float:
	var bounds := footprint(module)
	var width := bounds.size.x
	if t + width > length - 0.3:
		return 0.0
	var wall_root := bounds.position.z > -0.08
	var depth := bounds.end.z if wall_root else bounds.size.z
	var start: Vector3 = wall[0]
	var along: Vector3 = wall[1]
	var normal: Vector3 = wall[2]
	var centre_along := t + width * 0.5
	# Wall-root modules sit on the wall plane; centred floor modules stand off it.
	var offset := 0.0 if wall_root else depth * 0.5 + 0.06
	var point := start + along * (centre_along - (bounds.position.x + width * 0.5)) + normal * offset
	var corner_a := start + along * t + Vector3.UP * 0.0
	var corner_b := corner_a + along * width + normal * (depth + 0.02)
	var rect := Rect2(Vector2(minf(corner_a.x, corner_b.x), minf(corner_a.z, corner_b.z)),
		Vector2(absf(corner_b.x - corner_a.x), absf(corner_b.z - corner_a.z)))
	var box := AABB(Vector3(rect.position.x, floor_y + bounds.position.y, rect.position.y),
		Vector3(rect.size.x, maxf(bounds.size.y, 0.1), rect.size.y))
	for other: AABB in occupied:
		if other.grow(0.12).intersects(box):
			return 0.0
	if blocks_door(id, wall, t, width, depth) or in_door_approach(id, rect):
		return 0.0
	var name := module.get_file()
	var solid_module := name in SOLID
	var tall := bounds.end.y > 0.4
	if (solid_module or tall) and WingRoutes.blocks(rect, floor_y, ROUTE_CLEARANCE if solid_module else 0.25):
		return 0.0
	var yaw: float = wall[3]
	var node_name := "%s_%d" % [name.to_pascal_case(), room.get_child_count()]
	if solid_module:
		var body := StaticBody3D.new()
		body.name = node_name
		body.position = point
		body.rotation.y = deg_to_rad(yaw)
		body.collision_layer = 1
		body.collision_mask = 0
		room.add_child(body)
		var model: Node3D = load(STATION + module + ".glb").instantiate()
		model.name = "Model"
		body.add_child(model)
		var collision := CollisionShape3D.new()
		collision.name = "Collision"
		collision.position = bounds.get_center()
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		collision.shape = shape
		body.add_child(collision)
	else:
		var model: Node3D = load(STATION + module + ".glb").instantiate()
		model.name = node_name
		model.position = point
		model.rotation.y = deg_to_rad(yaw)
		room.add_child(model)
	occupied.append(box)
	return width


## True when the slot overlaps a door opening on this wall, with a margin.
func blocks_door(id: String, wall: Array, t: float, width: float, depth: float) -> bool:
	var axis: String = wall[4]
	var edge: float = wall[5]
	var start: Vector3 = wall[0]
	var along: Vector3 = wall[1]
	for door: Array in plan.doors.values():
		if not id in [door[0], door[1]] or door[2] != axis or not is_equal_approx(edge, door[3]):
			continue
		var centre: float = door[4]
		var half: float = door[5] * 0.5 + DOOR_MARGIN
		var a := start + along * t
		var b := a + along * width
		var lo := minf(a.z, b.z) if axis == "x" else minf(a.x, b.x)
		var hi := maxf(a.z, b.z) if axis == "x" else maxf(a.x, b.x)
		if hi > centre - half and lo < centre + half:
			return true
	return false


## True when the footprint enters the 0.9 m approach on either side of a door.
func in_door_approach(id: String, rect: Rect2) -> bool:
	for door: Array in plan.doors.values():
		if not id in [door[0], door[1]]:
			continue
		var centre := Vector2(door[3], door[4]) if door[2] == "x" else Vector2(door[4], door[3])
		var half := Vector2(0.95, door[5] * 0.5 + 0.35) if door[2] == "x" else Vector2(door[5] * 0.5 + 0.35, 0.95)
		if Rect2(centre - half, half * 2.0).intersects(rect):
			return true
	return false


## One run of overhead services along the longer wall, 0.45 m off its face.
func services_run(room: Node3D, inner: Rect2, soffit: float) -> void:
	if inner.size.x >= inner.size.y:
		var z := inner.position.y + 0.45
		overhead_run(room, "Services", Vector3(inner.position.x + 0.4, 0, z), Vector3(inner.end.x - 0.4, 0, z), soffit)
	else:
		var x := inner.position.x + 0.45
		overhead_run(room, "Services", Vector3(x, 0, inner.position.y + 0.4), Vector3(x, 0, inner.end.y - 0.4), soffit)
