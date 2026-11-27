extends "res://arca/tools/build_areas.gd"
## Offline scene builder. All plan coordinates are world metres with +Z north.

const OUT := "res://arca/station/"
const CONTROL := preload("res://arca/station/station_control.gd")
const DOOR := preload("res://arca/station/station_door.gd")
const LIFT := preload("res://arca/station/station_lift.gd")
const OCCLUDERS := preload("res://arca/tools/bake_station_occluders.gd")
const SHELL_OVERRIDES := preload("res://arca/station/sector_b_parts.gd")

var plan: Dictionary
var station: Node3D
var interiors: Dictionary = {}


func run() -> void:
	load_materials()
	plan = JSON.parse_string(FileAccess.get_file_as_string(OUT + "layout.json"))
	station = Node3D.new()
	station.name = "Station"
	var operations := group(station, "Operations")
	var plant := group(station, "Plant")
	var surface := group(station, "Surface")
	var services := group(station, "Services")
	for id: String in plan.rooms:
		var data: Array = plan.rooms[id]
		var is_plant := id.begins_with("T-") or id in ["S2-RETURN", "S2-LANDING", "S3-LOW"]
		var room := group(plant if is_plant else operations, id)
		room.position.y = -5.4 if is_plant else 0.0
		interiors[id] = room
		var bounds := Rect2(data[0], data[2], data[1] - data[0], data[3] - data[2])
		enclosure(room, id, bounds, data[4])
	rooms_built(operations, plant, surface, services)
	bake_occlusion(operations, plant)
	_own(station, station)
	var packed := PackedScene.new()
	var result := packed.pack(station)
	if result == OK:
		result = ResourceSaver.save(packed, OUT + "station.tscn")
	station.free()
	print("FULL STATION BUILD: ", error_string(result))
	quit(0 if result == OK else 1)



func bake_occlusion(operations: Node3D, plant: Node3D) -> void:
	var collection := OCCLUDERS.new()
	collection.include(operations)
	collection.include(plant)
	var base := (load("res://arca/mission_room.tscn") as PackedScene).instantiate() as Node3D
	for replaced: String in SHELL_OVERRIDES.REPLACED_PARTS:
		base.get_node(replaced).free()
	for path: String in ["ExitLift/Shell", "SecurityCorridor/Shell", "ControlOffice/Shell",
			"MaintenanceDressing", "Floor", "WallLeft", "WallRight", "WallBack", "WallFront"]:
		var section := base.get_node_or_null(path) as Node3D
		if section == null:
			continue
		var parent_transform := Transform3D.IDENTITY
		var parent := section.get_parent() as Node3D
		while parent != base and parent != null:
			parent_transform = parent.transform * parent_transform
			parent = parent.get_parent() as Node3D
		collection.include(section, parent_transform)
	base.free()
	collection.add_to(station)

func enclosure(room: Node3D, id: String, bounds: Rect2, height: float) -> void:
	var shell := group(room, "Shell")
	floor_slab(shell, "Deck", bounds.position.x, bounds.end.x, bounds.position.y, bounds.end.y)
	# A structural lid and a separate visible underside keep shots and the TPS camera inside.
	var apertures := {
		"D1": Rect2(7.35, 38.32, 1.7, 1.52),
		"Q-03": Rect2(-18.85, 50.15, 1.7, 1.7),
		"Q-STAFF": Rect2(-18.85, 44.35, 1.7, 1.7),
	}
	if apertures.has(id):
		var opening: Rect2 = apertures[id]
		for slab: Rect2 in [Rect2(bounds.position.x, bounds.position.y,
				opening.position.x - bounds.position.x, bounds.size.y),
				Rect2(opening.end.x, bounds.position.y, bounds.end.x - opening.end.x, bounds.size.y),
				Rect2(opening.position.x, bounds.position.y, opening.size.x,
					opening.position.y - bounds.position.y),
				Rect2(opening.position.x, opening.end.y, opening.size.x, bounds.end.y - opening.end.y)]:
			if slab.size.y > 0.04:
				structural_lid(shell, slab, height)
	else:
		structural_lid(shell, bounds, height)
	for axis: String in ["x", "z"]:
		var low := bounds.position.x if axis == "x" else bounds.position.y
		var high := bounds.end.x if axis == "x" else bounds.end.y
		var start := bounds.position.y if axis == "x" else bounds.position.x
		var end := bounds.end.y if axis == "x" else bounds.end.x
		for edge: float in [low, high]:
			var openings: Array[Vector2] = []
			for door: Array in plan.doors.values():
				if id in [door[0], door[1]] and door[2] == axis and is_equal_approx(edge, door[3]):
					openings.append(Vector2(door[4] - door[5] / 2.0, door[4] + door[5] / 2.0))
			var glass_opening := Vector2(-28.45, -27.05)
			var observation := id in ["Q-02", "Q-STAFF"] and axis == "z" and is_equal_approx(edge, 47.0)
			if observation:
				openings.append(glass_opening)
			openings.sort()
			var normal := 1.0 if edge == low else -1.0
			wall_edge(shell, axis, edge + normal * 0.105, start, end, height, openings)
			if observation:
				var glass_center := (glass_opening.x + glass_opening.y) / 2.0
				solid(shell, "ObservationSill", Vector3(1.40, 0.92, 0.215),
					Vector3(glass_center, 0.46, edge + normal * 0.105), "wash_band")
				if id == "Q-02":
					solid(shell, "ObservationGlass", Vector3(1.39, 1.52, 0.035),
						Vector3(glass_center, 1.68, edge), "inspection_glass")
					for y: float in [0.925, 2.442]:
						visual(shell, "ObservationRebate", Vector3(1.41, 0.06, 0.29),
							Vector3(glass_center, y, edge), "steel")
			for opening: Vector2 in openings:
				if observation and opening == glass_opening:
					continue
				var point := Vector3(edge + normal * 0.20, 0, (opening.x + opening.y) / 2.0) if axis == "x" \
					else Vector3((opening.x + opening.y) / 2.0, 0, edge + normal * 0.20)
				opening_frame(shell, "Threshold_" + str(shell.get_child_count()), point,
					90.0 if axis == "x" else 0.0, opening.y - opening.x, 0.20)



func structural_lid(shell: Node3D, bounds: Rect2, height: float) -> void:
	solid(shell, "Roof_%d" % shell.get_child_count(), Vector3(bounds.size.x, 0.22, bounds.size.y),
		Vector3(bounds.get_center().x, height + 0.11, bounds.get_center().y), "ceiling_soffit")

func wall_edge(parent: Node3D, axis: String, edge: float, start: float, end: float,
		height: float, openings: Array[Vector2]) -> void:
	var cursor := start
	for opening: Vector2 in openings:
		wall_panel(parent, axis, edge, cursor, opening.x, 0.0, height)
		wall_panel(parent, axis, edge, opening.x, opening.y, 2.47, height)
		cursor = opening.y
	wall_panel(parent, axis, edge, cursor, end, 0.0, height)


func wall_panel(parent: Node3D, axis: String, edge: float, start: float, end: float,
		bottom: float, top: float) -> void:
	if end - start < 0.025:
		return
	var along_z := axis == "x"
	var center := (start + end) / 2.0
	var size := Vector3(0.21, top - bottom, end - start) if along_z else Vector3(end - start, top - bottom, 0.21)
	var point := Vector3(edge, (bottom + top) / 2.0, center) if along_z else Vector3(center, (bottom + top) / 2.0, edge)
	var panel_body := solid(parent, "Wall_%d" % parent.get_child_count(), size, point, "wall_panel")
	if bottom > 0.0:
		return
	var trim := Vector3(0.225, 0.75, end - start) if along_z else Vector3(end - start, 0.75, 0.225)
	visual(panel_body, "WashBand", trim, Vector3.UP * (0.53 - point.y), "wash_band")
	trim.y = 0.16
	visual(panel_body, "Skirting", trim * Vector3(1.015, 1, 1.015),
		Vector3.UP * (0.08 - point.y), "steel")


func rooms_built(operations: Node3D, plant: Node3D, surface: Node3D, services: Node3D) -> void:
	var seam := group(operations, "B02Join")
	wall_edge(seam, "x", 2.25, 14.2, 44.7, 3.1, [Vector2(39.2, 42.4)])
	opening_frame(seam, "D1Frame", Vector3(2.25, 0, 40.8), 90.0, 3.2, 0.48)
	stair(surface, "S1", Vector3(33, 0, 55.5), Vector3(33, 5.4, 68), 4.4)
	stair(plant, "S2", Vector3(11.25, 0, 49.5), Vector3(11.25, -5.4, 62.5), 4.25)
	stair(surface, "S3", Vector3(-25, -5.4, 2), Vector3(-25, 2.7, 21.5), 5.0)
	var terrace := deck(surface, "EXT-TERRACE", Rect2(-5, 68, 41, 6), 5.4, [Vector2(0, 68), Vector2(33, 68), Vector2(-5, 71)])
	deck(terrace, "Lobby", Rect2(-2.5, 62.7, 5, 5.3), 5.4, [Vector2(0, 62.7), Vector2(0, 68)])
	var yard := deck(surface, "EXT-YARD", Rect2(-49, 64, 33, 10), 2.7, [Vector2(-16, 71), Vector2(-46, 64), Vector2(-34.5, 64)])
	deck(yard, "L2Landing", Rect2(-37, 61.5, 5, 2.5), 2.7, [Vector2(-34.5, 61.5), Vector2(-34.5, 64)])
	stair(surface, "SUP-01", Vector3(-16, 2.7, 71), Vector3(-5, 5.4, 71), 4.5)
	deck(surface, "EXT-S3", Rect2(-28, 21.5, 6, 6.5), 2.7, [Vector2(-25, 21.5), Vector2(-25, 28)])
	deck(surface, "SUP-02", Rect2(-49, 28, 27, 5), 2.7, [Vector2(-25, 28), Vector2(-46, 33)])
	deck(surface, "YardServiceWalk", Rect2(-49, 33, 6, 31), 2.7,
		[Vector2(-46, 33), Vector2(-46, 64)])
	lift(services, "L1", Vector3(0, 0, 59.2), 3.5, 5.4)
	lift(services, "L2", Vector3(-34.5, 0, 57.5), 4.0, 2.7)
	mission_doors(services)
	dress_interiors()
	dress_surface(surface)
	extraction(services)


func deck(parent: Node3D, id: String, bounds: Rect2, y: float, connections: Array[Vector2]) -> Node3D:
	var section := group(parent, id)
	section.position.y = y - parent.position.y
	floor_slab(section, "Slab", bounds.position.x, bounds.end.x, bounds.position.y, bounds.end.y)
	for axis: String in ["x", "z"]:
		var low := bounds.position.x if axis == "x" else bounds.position.y
		var high := bounds.end.x if axis == "x" else bounds.end.y
		var start := bounds.position.y if axis == "x" else bounds.position.x
		var end := bounds.end.y if axis == "x" else bounds.end.x
		for edge: float in [low, high]:
			var gaps: Array[Vector2] = []
			for item: Vector2 in connections:
				if is_equal_approx(item.x if axis == "x" else item.y, edge):
					var center := item.y if axis == "x" else item.x
					gaps.append(Vector2(center - 2.25, center + 2.25))
			gaps.sort()
			var cursor := start
			for gap: Vector2 in gaps:
				guard(section, axis, edge, cursor, gap.x)
				cursor = gap.y
			guard(section, axis, edge, cursor, end)
	return section


func guard(parent: Node3D, axis: String, edge: float, start: float, end: float) -> void:
	if end - start <= 0.03:
		return
	var axis_x := axis == "z"
	var length := end - start
	var point := Vector3((start + end) / 2.0, 0, edge) if axis_x else Vector3(edge, 0, (start + end) / 2.0)
	var rail := group(parent, "Guard_%d" % parent.get_child_count())
	rail.position = point
	rail.rotation.y = 0.0 if axis_x else PI / 2.0
	solid(rail, "Proxy", Vector3(length, 1.20, 0.18), Vector3.UP * 0.60, "")
	for y: float in [0.12, 0.67, 1.12]:
		visual(rail, "Rail_%d" % roundi(y * 100), Vector3(length, 0.075, 0.09), Vector3.UP * y, "steel")
	var count := maxi(1, ceili(length / 2.4))
	for i: int in count + 1:
		visual(rail, "Post_%d" % i, Vector3(0.075, 1.18, 0.12),
			Vector3(lerpf(-length / 2.0 + 0.04, length / 2.0 - 0.04, float(i) / count), 0.59, 0), "frame")


func stair(parent: Node3D, id: String, start: Vector3, end: Vector3, width: float) -> void:
	var flight := group(parent, id)
	flight.position = start
	var span := end - start
	var run_length := Vector2(span.x, span.z).length()
	flight.rotation.y = atan2(span.x, span.z)
	var sloped := solid(flight, "WalkingSurface", Vector3(width, 0.23, span.length()),
		Vector3(0, span.y / 2.0 - 0.12, run_length / 2.0), "")
	sloped.rotation.x = -atan2(span.y, run_length)
	var steps := ceili(absf(span.y) / 0.18)
	for i: int in steps:
		var step_length := run_length / steps
		var height := span.y / steps
		var edge_y := minf(height * i, height * (i + 1))
		var point := Vector3(0, edge_y - 0.08, step_length * (i + 0.5))
		visual(flight, "Tread_%d" % i, Vector3(width, 0.16, step_length + 0.01), point, "steel")
		visual(flight, "Nosing_%d" % i, Vector3(width, 0.025, 0.035),
			point + Vector3(0, 0.083, -signf(height) * step_length * 0.44), "hazard_trim")
	for side: float in [-1.0, 1.0]:
		var guide := solid(flight, "Side_%d" % int(side), Vector3(0.20, 1.26, span.length()),
			Vector3(side * width / 2.0, span.y / 2.0 + 0.56, run_length / 2.0), "frame")
		guide.rotation.x = sloped.rotation.x
		var handrail := visual(guide, "Handrail", Vector3(0.10, 0.08, span.length()),
			Vector3(-side * 0.14, 0.48, 0), "bare_steel")
		handrail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id == "S2":
		for side: float in [-1.0, 1.0]:
			solid(flight, "Enclosure_%d" % int(side), Vector3(0.23, 3.3, span.length()),
				Vector3(side * width / 2.0, span.y / 2.0 + 1.56, run_length / 2.0),
				"ceiling_soffit").rotation.x = sloped.rotation.x
		solid(flight, "RakedRoof", Vector3(width, 0.22, span.length()),
			Vector3(0, span.y / 2.0 + 3.35, run_length / 2.0), "ceiling_soffit").rotation.x = sloped.rotation.x


func control(parent: Node3D, id: String, command: String, point: Vector3, yaw: float,
		prompt: String, refusal: String, setting: int = 0, panel_mesh: bool = true) -> void:
	var button := Area3D.new()
	button.name = id
	button.set_script(CONTROL)
	button.command = StringName(command)
	button.setting = setting
	button.action_text = prompt
	button.refusal_text = refusal
	button.collision_layer = 0
	button.collision_mask = 2
	button.position = point
	button.rotation.y = deg_to_rad(yaw)
	parent.add_child(button)
	var collider := CollisionShape3D.new()
	collider.name = "Reach"
	var reach := SphereShape3D.new()
	reach.radius = 1.58
	collider.shape = reach
	button.add_child(collider)
	if panel_mesh:
		visual(button, "Reader", Vector3(0.26, 0.38, 0.09), Vector3.ZERO, "frame")
		visual(button, "Key", Vector3(0.13, 0.075, 0.03), Vector3(0, 0.02, 0.06), "light_emissive")


func sliding(parent: Node3D, id: String, point: Vector3, yaw: float, width: float,
		locked: String, opened: String, material: String = "frame") -> Node3D:
	var gate := group(parent, id)
	gate.set_script(DOOR)
	gate.position = point
	gate.rotation.y = deg_to_rad(yaw)
	gate.travel = width / 2.0 + 0.05
	gate.locked_label = locked
	gate.open_label = opened
	for side: int in [-1, 1]:
		var leaf := AnimatableBody3D.new()
		leaf.name = "Left" if side == -1 else "Right"
		leaf.collision_mask = 0
		gate.add_child(leaf)
		var size := Vector3(width / 2.0 + 0.018, 2.32, 0.16)
		var point_in_leaf := Vector3(side * width / 4.0, 1.17, 0)
		visual(leaf, "Panel", size, point_in_leaf, material)
		visual(leaf, "KickPlate", Vector3(size.x, 0.24, 0.17),
			Vector3(point_in_leaf.x, 0.16, 0), "steel")
		add_box_shape(leaf, "Collision", point_in_leaf, size)
	for side: int in [-1, 1]:
		sign_label(gate, "StatusFront" if side == 1 else "StatusBack", locked,
			Vector3(0, 2.39, side * 0.20), 0 if side == 1 else 180, Color("#d87861")).pixel_size = 0.0042
	station_sound(gate, "Servo", "res://arca/audio/door/servo_open_01.wav", Vector3.UP * 2.3, -8, 8)
	return gate


func add_box_shape(body: PhysicsBody3D, id: String, point: Vector3, size: Vector3) -> void:
	var collision := CollisionShape3D.new()
	collision.name = id
	collision.position = point
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)


func lift(parent: Node3D, id: String, origin: Vector3, depth: float, rise: float) -> void:
	var node := group(parent, id)
	node.set_script(LIFT)
	node.rise = rise
	node.depth = depth
	node.position = origin
	var gate_width := 3.25
	for side: int in [-1, 1]:
		solid(node, "ShaftSide_%d" % side, Vector3(0.45, rise + 2.9, depth),
			Vector3(side * 2.275, (rise + 2.9) / 2.0, depth / 2.0), "ceiling_soffit")
	# The shaft rear wall closes off whichever end has no landing at that level.
	solid(node, "HeadWall", Vector3(5, rise + 0.53, 0.20),
		Vector3(0, 2.37 + (rise + 0.53) / 2, 0.10), "ceiling_soffit")
	solid(node, "SillWall", Vector3(5, rise, 0.20), Vector3(0, rise / 2, depth - 0.10), "ceiling_soffit")
	solid(node, "Top", Vector3(5, 0.2, depth), Vector3(0, rise + 2.85, depth / 2.0), "ceiling_soffit")
	var car := AnimatableBody3D.new()
	car.name = "Car"
	car.collision_mask = 0
	node.add_child(car)
	var car_size := Vector3(4.00, 0.22, depth - 0.05)
	var car_bottom := Vector3(0, -0.108, depth / 2.0)
	visual(car, "Deck", car_size, car_bottom, "steel")
	add_box_shape(car, "Platform", car_bottom, car_size)
	for side: int in [-1, 1]:
		var side_size := Vector3(0.09, 2.37, depth - 0.30)
		var side_center := Vector3(side * 1.95, 1.185, depth / 2.0)
		visual(car, "Side_%d" % side, side_size, side_center, "wash_band")
		add_box_shape(car, "SideCollision_%d" % side, side_center, side_size)
		visual(car, "GrabRail_%d" % side, Vector3(0.065, 0.07, depth - 0.67),
			Vector3(side * 1.87, 1.06, depth / 2.0), "steel")
	visual(car, "Head", Vector3(4, 0.11, depth - 0.42), Vector3(0, 2.41, depth / 2.0), "ceiling_pan")
	luminaire(car, Vector3(0, 2.34, depth / 2.0), 90)
	lamp(car, "ServiceLight", Vector3(0, 2.15, depth / 2.0), COOL, 1.15, 4)
	var car_reader := Vector3(1.76, 1.05, depth / 2.0)
	control(car, "Travel", id, car_reader, -90, "Send " + id + " to other landing", "Stand clear of lift doors", -1)
	control(node, "CallLow", id, Vector3(1.1, 1.10, -0.45), 180, "Call " + id + " to level 00", id + " / LEVEL 00", 0, false)
	control(node, "CallHigh", id, Vector3(1.1, rise + 1.10, depth + 0.45), 0, "Call " + id + " to surface", id + " / SURFACE", 1, false)
	for side: int in [0, 1]:
		var z := 0.10 if side == 0 else depth - 0.10
		var y := rise * side
		for x_side: int in [-1, 1]:
			solid(node, "Jamb_%d_%d" % [side, x_side], Vector3((5 - gate_width) / 2.0, 2.37, 0.23),
				Vector3(x_side * (gate_width + (5 - gate_width) / 2.0) / 2.0, y + 1.18, z), "frame")
		sliding(node, "LowDoor" if side == 0 else "HighDoor", Vector3(0, y, z), 0, gate_width,
			"WAIT FOR CAB", "BOARD  /  " + id)
		sign_label(node, "LowDisplay" if side == 0 else "HighDisplay", "LEVEL 00",
			Vector3(0, y + 2.57, z + (-0.24 if side == 0 else 0.24)),
			180 if side == 0 else 0, COOL).pixel_size = 0.0045
		visual(node, "Button_%d" % side, Vector3(0.19, 0.32, 0.08),
			Vector3(1.79, y + 1.15, z + (-0.18 if side == 0 else 0.18)), "light_emissive")
	station_sound(car, "Motor", "res://arca/audio/door/servo_open_01.wav", Vector3(0, 2.1, depth / 2.0), -9, 9)
	# Lift controller starts the sound on the car, which is carried between decks.
	node.get_node("Car/Motor").unit_size = 3.0


func mission_doors(services: Node3D) -> void:
	sliding(services, "HabitationOuter", Vector3(2.38, 0, 40.8), 90, 3.2, "D1 / SECURITY HOLD", "D1 / HABITATION")
	sliding(services, "HabitationInner", Vector3(13, 0, 40.8), 90, 3.2, "D1 / STAFF", "D1 / STAFF")
	control(services, "HabitationReader", "D1", Vector3(1.69, 1.14, 41.6), -90,
		"Unlock D1", "D1 / Await Sector B clearance")
	control(services, "HabitationReaderRear", "D1", Vector3(13.67, 1.14, 41.6), 90,
		"Unlock D1 from habitation", "D1 / Await Sector B clearance")
	sliding(services, "Refuge", Vector3(36, 0, 33), 90, 3.2, "H-01 / ISOLATION", "P-01 / CARE ACCESS", "wash_band")
	control(services, "RefugeRelease", "P-ACCESS", Vector3(35.4, 1.10, 34.8), -90,
		"Release refuge door", "Refuge / life support on independent supply")
	sliding(services, "Isolation", Vector3(-5, -5.4, 37), 0, 3.65, "T-04 / ISOLATED", "PORTAL CHAMBER / INSPECTION")
	sliding(services, "PortalReturn", Vector3(9, -5.4, 45.8), 90, 3.55, "T-CAT / ISOLATED", "RETURN CATWALK")
	control(services, "Reactivate", "PLANT", Vector3(24.9, -4.30, 38.0), -90,
		"Rearm the plant distribution relay", "Plant relay / auxiliary feed online")
	control(services, "Convert", "T-CAT", Vector3(-8.0, -4.30, 35.9), 180,
		"Release chamber isolation", "Isolation requires auxiliary feed")
	for pen: Array in [["Q-02", -25.0], ["Q-03", -18.75]]:
		var id: String = pen[0]
		var x: float = pen[1]
		var gate := sliding(services, "Gate-" + id, Vector3(x, 0, 47), 0, 2.84,
			id + "  /  HELD", id + "  /  RELEASED", "frame")
		for side: int in [-1, 1]:
			var leaf: Node3D = gate.get_node("Left" if side == -1 else "Right")
			leaf.get_node("Panel").free()
			var center := float(side) * 0.71
			visual(leaf, "BasePanel", Vector3(1.43, 0.74, 0.15), Vector3(center, 0.39, 0), "frame")
			visual(leaf, "Header", Vector3(1.43, 0.14, 0.15), Vector3(center, 2.25, 0), "frame")
			visual(leaf, "Crossbar", Vector3(1.43, 0.09, 0.145), Vector3(center, 1.36, 0), "steel")
			for i: int in 8:
				visual(leaf, "Rod_%d" % i, Vector3(0.046, 1.62, 0.055),
					Vector3(center - 0.64 + i * 0.18, 1.48, 0), "bare_steel")
		control(services, "Release-" + id, id, Vector3(x + 1.51, 1.12, 46.66), 180,
			"Release " + id + " staff gate", "Pen gate available from the staff lane")

	control(services, "FreightFaultRear", "D2", Vector3(-13.4, 1.12, 56.7), -90,
		"D2 / Freight shutter fault", "D2 / Sealed. Return via L2.")
	station_sign(services, "AuxFeedPlate", "T-05  /  AUXILIARY FEED", Vector3(25.78, -3.58, 38.0), -90, 2.7)
	station_sign(services, "IsolationPlate", "T-02  /  ISOLATION", Vector3(-8.0, -3.58, 36.78), 180, 2.7)
	station_sign(services, "RefugePlate", "QUIET CARE  /  INDEPENDENT SUPPLY", Vector3(35.78, 1.75, 34.8), -90, 3.0)
	station_sign(services, "FreightFaultPlate", "D2  /  CLOSED  /  USE L2", Vector3(-13.04, 1.73, 56.7), -90, 3.15)


func station_sound(parent: Node3D, id: String, path: String, point: Vector3, volume: float,
		reach: float) -> AudioStreamPlayer3D:
	var emitter := AudioStreamPlayer3D.new()
	emitter.name = id
	emitter.stream = load(path)
	emitter.position = point
	emitter.volume_db = volume
	emitter.max_distance = reach
	emitter.unit_size = 3.0
	parent.add_child(emitter)
	return emitter


func equipment(parent: Node3D, id: String, model: String, point: Vector3, yaw: float,
		size: Vector3 = Vector3.ZERO) -> Node3D:
	var mount := group(parent, id)
	mount.position = point
	mount.rotation.y = deg_to_rad(yaw)
	var model_scene := load(STATION + "expansion/" + model + ".glb") as PackedScene
	var asset := model_scene.instantiate() as Node3D
	mount.add_child(asset)
	if size != Vector3.ZERO:
		solid(mount, "Footprint", size, Vector3(0, size.y / 2.0, size.z / 2.0), "")
	return mount


func group(parent: Node3D, node_name: String) -> Node3D:
	var container := Node3D.new()
	container.name = node_name
	parent.add_child(container, true)
	return container


func room_label(room: Node3D, text: String, point: Vector3, yaw: float = 0.0,
		width: float = 2.9) -> void:
	station_sign(room, "Plate_%d" % room.get_child_count(), text, point, yaw, width)


func task_card(room: Node3D, text: String, point: Vector3, yaw: float = 0.0) -> void:
	var board := group(room, "WorkCard_%d" % room.get_child_count())
	board.position = point
	board.rotation.y = deg_to_rad(yaw)
	visual(board, "Sleeve", Vector3(0.82, 0.35, 0.028), Vector3.ZERO, "steel")
	visual(board, "Paper", Vector3(0.76, 0.29, 0.012), Vector3(0, 0, 0.018), "paper")
	var label := sign_label(board, "Ink", text, Vector3(0, 0, 0.027), 0, Color("#252b2d"))
	label.pixel_size = 0.0021
	label.outline_size = 0


func light_bay(room: Node3D, point: Vector3, shade: Color, circuit: String = "") -> void:
	luminaire(room, point, 90.0)
	var id := "Pool_%d" % room.get_child_count()
	lamp(room, id, point - Vector3.UP * 0.25, shade, 1.52 if circuit.is_empty() else 2.0, 8.8)
	if not circuit.is_empty():
		var light: Light3D = room.get_node(id)
		light.add_to_group(StringName(circuit), true)
		light.visible = false
		room.get_child(room.get_child_count() - 2).add_to_group(StringName(circuit), true)
		room.get_child(room.get_child_count() - 2).visible = false


func dress_interiors() -> void:
	for id: String in interiors:
		var room: Node3D = interiors[id]
		var row: Array = plan.rooms[id]
		var center := Vector3((row[0] + row[1]) / 2.0, row[4], (row[2] + row[3]) / 2.0)
		var north := float(row[3]) - 0.26
		var is_clinical := id.begins_with("H-") or id == "D1"
		var is_plant := id.begins_with("T-")
		var hue := Color("#ddebe0") if is_clinical else (Color("#c5d6df") if is_plant else NEUTRAL)
		var bays := maxi(1, ceili((row[3] - row[2]) / 8.5))
		var across := maxi(1, ceili((row[1] - row[0]) / 10.0))
		for x: int in across:
			for z: int in bays:
				var point := Vector3(lerpf(row[0], row[1], (float(x) + 0.5) / across),
					center.y, lerpf(row[2], row[3], (float(z) + 0.5) / bays))
				light_bay(room, point, hue)
		room_label(room, id + "  /  " + str(row[5]).to_upper(), Vector3(center.x, 2.73, north), 180, 4.4)
	# Work-facing signs on each open threshold route the player at shoulder height.
	for id: String in plan.doors:
		var door: Array = plan.doors[id]
		for i: int in [0, 1]:
			if not interiors.has(door[i]):
				continue
			var room: Node3D = interiors[door[i]]
			var r: Array = plan.rooms[door[i]]
			var is_east_west: bool = door[2] == "x"
			var near_edge: bool = is_equal_approx(door[3], r[0] if is_east_west else r[2])
			var shift := 0.235 if near_edge else -0.235
			var xz: Vector3 = Vector3(door[3] + shift, 2.61, door[4]) if is_east_west else Vector3(door[4], 2.61, door[3] + shift)
			var yaw := (90.0 if near_edge else -90.0) if is_east_west else (0.0 if near_edge else 180.0)
			room_label(room, str(door[1 - i]), xz, yaw, minf(door[5], 3.0))
	dress_clinic()
	dress_quarantine()
	dress_plant()


func dress_clinic() -> void:
	var hab: Node3D = interiors["H-00"]
	var ward: Node3D = interiors["H-01"]
	for x: float in [24.0, 30.5]:
		for z: float in [27.34, 38.66]:
			var yaw := 0.0 if z < 33 else 180.0
			equipment(ward, "TreatmentBed", "treatment_bed", Vector3(x, 0, z), yaw, Vector3(1.04, 0.94, 2.13))
			equipment(ward, "Headwall", "headwall", Vector3(x, 1.35, z), yaw)
			tubing(ward, "CurtainTrack", Vector3(x + 0.93, 2.77, z),
				Vector3(x + 0.93, 2.77, lerpf(z, 33, 0.49)), 0.019, "steel")
			for i: int in 8:
				var off := float(i) * 0.077
				visual(ward, "GatheredCurtain", Vector3(0.075, 1.7, 0.092),
					Vector3(x + 0.93, 1.89, z + off * (1 if yaw == 0.0 else -1)), "wash_band")
	equipment(ward, "PreparedCart", "lab_counter", Vector3(34.4, 0, 37.8), -90, Vector3(1.86, 0.96, 0.74))
	task_card(ward, "QUIET CARE\nISOLATION RELEASE  /  EAST WALL", Vector3(35.78, 1.33, 35.06), -90)
	for z: float in [9.9, 18.5, 27.2, 37.2, 41.4]:
		equipment(hab, "WallCassette", "wall_cassette", Vector3(16.78, 0, z), -90)
	for x: float in [18.5, 21.4, 32.7]:
		equipment(ward, "WashableServiceCassette", "wall_cassette", Vector3(x, 0, 27.22), 0)

	light_bay(hab, Vector3(15.1, 3.097, 34), Color("#ace1d7"), "arca_clinic_late")
	light_bay(ward, Vector3(34.55, 3.597, 32.7), Color("#ace1d7"), "arca_clinic_late")
	var quarters: Node3D = interiors["H-02"]
	for x: float in [21, 25, 29]:
		equipment(quarters, "Bunk", "treatment_bed", Vector3(x, 0, 39.24), 0, Vector3(1.04, 0.94, 2.13))
		equipment(quarters, "Locker", "supply_cabinet", Vector3(x, 0, 50.76), 180, Vector3(1.45, 2, 0.8))
		visual(quarters, "BunkLightHousing", Vector3(0.40, 0.09, 0.15), Vector3(x, 1.43, 39.36), "frame")
		visual(quarters, "BunkLightLens", Vector3(0.34, 0.024, 0.12), Vector3(x, 1.38, 39.37), "light_emissive")
		lamp(quarters, "BunkReadingLight", Vector3(x, 1.30, 39.60), Color("#e3d6ba"), 0.47, 2.0)
		task_card(quarters, ["M. LANE", "E. WARD", "STAFF LOAN"][roundi((x - 21) / 4)],
			Vector3(x, 1.46, 49.97), 180)
	task_card(quarters, "S1  /  FOREST MUSTER\nKEEP THE NORTH LANDING CLEAR", Vector3(34.95, 1.53, 50.77), 180)
	equipment(quarters, "SharedDutyDesk", "lab_counter", Vector3(35.68, 0, 42.1), -90,
		Vector3(1.86, 0.92, 0.74))
	task_card(quarters, "S1 MUSTER ROUTE\nMARKED BY THE NIGHT SHIFT", Vector3(35.73, 1.42, 42.1), -90)
	checkpoint(quarters, Vector3(35.25, 0, 45), -90)
	var triage: Node3D = interiors["H-03"]
	equipment(triage, "WashStation", "clinical_sink", Vector3(22.5, 0, 19.23), 0, Vector3(1.42, 1, 0.65))
	equipment(triage, "CleanTrolley", "lab_counter", Vector3(30.0, 0, 26.77), 180, Vector3(1.86, 0.92, 0.74))
	task_card(triage, "INTAKE CHECK\n1 WASH  /  2 LABEL  /  3 PASS THROUGH", Vector3(22.5, 1.62, 19.24))
	visual(triage, "CleanLine", Vector3(0.08, 0.008, 5.4), Vector3(26, 0.005, 23), "third_energy")
	var pharmacy: Node3D = interiors["H-04"]
	equipment(pharmacy, "Inventory", "supply_cabinet", Vector3(22.5, 0, 18.76), 180, Vector3(1.45, 2, 0.8))
	equipment(pharmacy, "Dispense", "lab_counter", Vector3(23.0, 0, 10.24), 0, Vector3(1.86, 0.92, 0.74))
	task_card(pharmacy, "FIELD DRESSINGS\nLAST ISSUE  /  4 REMAIN", Vector3(22.5, 2.24, 18.76), 180)
	var wash: Node3D = interiors["H-06"]
	for x: float in [30, 33]:
		solid(wash, "StallDivider", Vector3(0.09, 1.9, 2.15), Vector3(x, 0.95, 11.30), "wash_band")
		equipment(wash, "Basin", "clinical_sink", Vector3(x, 0, 18.76), 180, Vector3(1.42, 1, 0.65))
	equipment(wash, "FloorDrain", "drain_channel", Vector3(31.5, 0, 13.1), 0)
	task_card(wash, "HANDWASH ONLY\nCLINICAL WASTE  /  RETURN TO TRIAGE", Vector3(34.5, 1.55, 18.76), 180)
	var lab: Node3D = interiors["H-07"]
	for x: float in [41, 44]:
		equipment(lab, "SampleBench", "lab_counter", Vector3(x, 0, 26.76), 180, Vector3(1.86, 0.92, 0.74))
	equipment(lab, "WashUp", "clinical_sink", Vector3(47.8, 0, 19.23), 0, Vector3(1.42, 1, 0.65))
	task_card(lab, "SAMPLE TRANSFER\nTRAY 04  /  LABEL CHECK PENDING", Vector3(44, 1.60, 26.77), 180)
	var air: Node3D = interiors["H-05"]
	equipment(air, "WardAirHandler", "air_handler", Vector3(27, 0, 3.25), 0, Vector3(2.15, 2.20, 1.17))
	task_card(air, "H-AHU  /  FILTER CHANGE\nWARD SUPPLY ONLY", Vector3(29, 1.68, 3.23))
	var ducts := group(air, "WardSupplyAndReturn")
	for x: float in [26.45, 27.55]:
		tubing(ducts, "Riser", Vector3(x, 2.18, 3.79), Vector3(x, 2.73, 3.79), 0.24, "frame")
		tubing(ducts, "Header", Vector3(x, 2.73, 3.79), Vector3(x, 2.73, 9.72), 0.24, "frame")
		interior_model(air, "BranchGrille", "air_intake", Vector3(x, 2.30, 9.75), 180)
	station_sound(air, "IndependentAir", "res://arca/audio/env/equipment_hum.wav",
		Vector3(27, 1.2, 4.1), -17, 8).autoplay = true
	var refuge: Node3D = interiors["P-01"]
	for x: float in [39.6, 43.0, 46.4]:
		equipment(refuge, "Capsule", "care_capsule", Vector3(x, 0, 38.7), 180, Vector3(1.45, 1.13, 2.48))
		tubing(refuge, "Lifeline", Vector3(x, 1.10, 38.45), Vector3(x, 2.69, 38.45), 0.035, "third_energy")
	tubing(refuge, "LifeSupportBus", Vector3(39.6, 2.69, 38.45), Vector3(47.3, 2.69, 38.45), 0.049, "third_energy")
	equipment(refuge, "CareConsole", "lab_counter", Vector3(47.3, 0, 38.72), 180, Vector3(1.86, 0.92, 0.74))
	task_card(refuge, "CAPSULES 1–3  /  STABLE\nINDEPENDENT SUPPLY", Vector3(47.3, 1.67, 38.76), 180)
	child_drawing(refuge, Vector3(42.9, 1.63, 27.23))
	task_card(refuge, "I DREW THE TREES TODAY\nCAN WE GO OUTSIDE SOON?", Vector3(44.2, 1.63, 27.23))
	visual(refuge, "MendedToyBody", Vector3(0.16, 0.11, 0.12), Vector3(47.42, 0.99, 38.3), "wash_band")
	visual(refuge, "MendedToyPatch", Vector3(0.078, 0.014, 0.071), Vector3(47.42, 1.05, 38.3), "paper")
	station_sound(refuge, "LifeSupportHum", "res://arca/audio/env/equipment_hum.wav",
		Vector3(47.3, 1.0, 38), -23, 8).autoplay = true



func child_drawing(parent: Node3D, origin: Vector3) -> void:
	var drawing := group(parent, "ChildDrawing")
	drawing.position = origin
	visual(drawing, "Paper", Vector3(0.46, 0.34, 0.006), Vector3.ZERO, "paper")
	for x: float in [-0.13, 0, 0.11]:
		visual(drawing, "Trunk", Vector3(0.012, 0.09, 0.004), Vector3(x, -0.07, 0.005), "oxidized_steel")
		tubing(drawing, "LeftBranch", Vector3(x, 0.11, 0.007),
			Vector3(x - 0.047, -0.028, 0.007), 0.0035, "egress")
		tubing(drawing, "RightBranch", Vector3(x, 0.11, 0.007),
			Vector3(x + 0.048, -0.028, 0.007), 0.0035, "egress")
		tubing(drawing, "LowerBranch", Vector3(x - 0.047, -0.028, 0.007),
			Vector3(x + 0.048, -0.028, 0.007), 0.0035, "egress")

func checkpoint(room: Node3D, point: Vector3, yaw: float) -> void:
	var terminal := (load("res://arca/interactables/checkpoint.tscn") as PackedScene).instantiate() as Node3D
	terminal.name = "StationCheckpoint"
	terminal.position = point
	terminal.rotation.y = deg_to_rad(yaw)
	room.add_child(terminal)


func dress_quarantine() -> void:
	var receiving: Node3D = interiors["Q-01"]
	equipment(receiving, "Scale", "weighbridge", Vector3(-36.75, 0, 49.0), 0)
	fitting(receiving, "ParkedFlatbed", "flatbed_cart", Vector3(-38.5, 0, 51.4), 90)
	task_card(receiving, "LIVE CARGO  /  WEIGH BEFORE ENTRY\nRETURN EMPTY CARTS TO L2", Vector3(-39.76, 1.67, 53.1), 90)
	checkpoint(receiving, Vector3(-39.45, 0, 55.6), 90)
	var transfer: Node3D = interiors["Q-TRANSFER"]
	for x: float in [-25.8, -20.8, -17.9]:
		visual(transfer, "TrafficLine", Vector3(3.0, 0.01, 0.07), Vector3(x, 0.006, 56.4), "hazard_trim")
	task_card(transfer, "D2 FAULT  /  USE STAFF RETURN\nL2 IS ON A SEPARATE FEED", Vector3(-19.2, 1.76, 58.76), 180)
	for id: String in ["Q-02", "Q-03"]:
		var pen: Node3D = interiors[id]
		var x := -26.7 if id == "Q-02" else -19.25
		equipment(pen, "Drain", "drain_channel", Vector3(x, 0, 49.45), 0)
		stain(pen, "WashRunoff", Vector3(x, 0.005, 49.15), Vector2(0.75, 0.38), "water")
		system_model(pen, "FeedContainer", "feed_container", Vector3(x - 0.70, 0, 52.9), 180)
		task_card(pen, "ISOLATE FROM STAFF SIDE\nRINSE TO CHANNEL AFTER FEED", Vector3(x, 1.45, 53.76), 180)
		for z: float in [49.5, 51.2, 52.9]:
			visual(pen, "KickBoard", Vector3(0.095, 0.21, 1.62), Vector3(x + 2.8, 0.27, z), "steel")
	var wash: Node3D = interiors["Q-04"]
	for x: float in [-36.8, -35.3, -33.8, -32.3]:
		equipment(wash, "Trench", "drain_channel", Vector3(x, 0, 43.3), 0)
	tubing(wash, "WaterLine", Vector3(-39.5, 2.45, 43.22), Vector3(-31, 2.45, 43.22), 0.048, "pipe")
	tubing(wash, "HoseDrop", Vector3(-39.5, 2.45, 43.22), Vector3(-39.5, 0.75, 43.22), 0.06, "pipe")
	fitting(wash, "IsolationWheel", "gate_valve", Vector3(-39.5, 1.40, 43.22), 90)
	for x: float in [-37.0, -34.5, -32]:
		stain(wash, "WetMargin", Vector3(x, 0.006, 43.05), Vector2(1.1, 0.48), "water")
	task_card(wash, "WASHDOWN\nDRAIN BEFORE LEAVING THE BAY", Vector3(-32, 1.7, 42.25))
	var staff: Node3D = interiors["Q-STAFF"]
	room_label(staff, "PENS 01 / 02    |    RETURN TO TRANSFER", Vector3(-20.8, 1.92, 42.25))
	for x: float in [-25.0, -18.75]:
		fitting(staff, "PenControl", "distribution_board", Vector3(x + 1.55, 0.75, 46.75), 180)


func dress_plant() -> void:
	var reserve: Node3D = interiors["T-01"]
	for x: float in [-18.5, -13.5, -8.5, -3.5, 1.5]:
		equipment(reserve, "Accumulator", "energy_reserve", Vector3(x, 0, 21.5), 180, Vector3(1.55, 1.95, 1.3))
		equipment(reserve, "Accumulator", "energy_reserve", Vector3(x, 0, 9.4), 0, Vector3(1.55, 1.95, 1.3))
		tubing(reserve, "FeederDrop", Vector3(x, 1.90, 20.88), Vector3(x, 2.90, 20.88), 0.049, "frame")
		energized_run(reserve, Vector3(x, 2.90, 20.88), Vector3(x, 2.90, 23.68))
	energized_run(reserve, Vector3(-20.0, 2.90, 23.69), Vector3(1.5, 2.90, 23.69))
	task_card(reserve, "BANK 06 / ISOLATED\nKEEP THE BLEED LEAD GROUNDED", Vector3(4.4, 1.61, 23.75), 180)
	fitting(reserve, "OpenServiceBoard", "distribution_board_open", Vector3(4.4, 0.39, 23.76), 180)
	var conversion: Node3D = interiors["T-02"]
	for x: float in [-16, -11, 2.5]:
		equipment(conversion, "IsolationConverter", "converter", Vector3(x, 0, 32.5), 180, Vector3(2.72, 2.08, 1.67))
		energized_run(conversion, Vector3(x, 2.05, 31.5), Vector3(x, 3.10, 31.5))
		energized_run(conversion, Vector3(x, 3.10, 31.5), Vector3(x, 3.10, 35.7))
	energized_run(conversion, Vector3(-20, 3.10, 35.7), Vector3(2.5, 3.10, 35.7))
	energized_run(conversion, Vector3(-20, 3.10, 24.2), Vector3(-20, 3.10, 36.8))
	tubing(conversion, "OverheadLiftBeam", Vector3(-17, 3.48, 29.4), Vector3(4.2, 3.48, 29.4), 0.09, "steel")
	task_card(conversion, "ISOLATION ORDER\nVERIFY AUX FEED AT T-05 FIRST", Vector3(-10.4, 1.65, 36.75), 180)
	var sump: Node3D = interiors["T-03"]
	var sump_shape := Vector3(12.0, 0.25, 5.0)
	visual(sump, "SumpWell", sump_shape, Vector3(-4.5, 0.11, 3.3), "water")
	for z: float in [0.79, 5.81]:
		guard(sump, "z", z, -10.5, 1.5)
	for x: float in [-10.5, 1.5]:
		guard(sump, "x", x, 0.8, 5.8)
	for x: float in [-16.5, -13.5]:
		system_model(sump, "DrainPump", "transfer_pump", Vector3(x, 0, 6.7), 180)
		tubing(sump, "Discharge", Vector3(x, 0.9, 6.5), Vector3(x, 2.81, 6.5), 0.13, "pipe")
	tubing(sump, "SharedHeader", Vector3(-16.5, 2.81, 6.5), Vector3(3, 2.81, 6.5), 0.15, "pipe")
	tubing(sump, "OverflowReturn", Vector3(3, 2.81, 6.5), Vector3(3, 0.11, 6.5), 0.11, "pipe")
	stain(sump, "OverflowMark", Vector3(3, 0.004, 6.4), Vector2(1.9, 0.47), "water")
	station_sound(sump, "FlangeDrip", "res://arca/audio/env/condensate.wav",
		Vector3(3, 0.25, 6.5), -15, 9).autoplay = true
	task_card(sump, "S3 / KEEP AROUND THE WELL\nCHECK FLANGE AT NEXT STOP", Vector3(-14, 1.56, 7.76), 180)
	var portal: Node3D = interiors["T-04"]
	equipment(portal, "Node", "portal_node", Vector3(-13.3, 0, 53.65), 180, Vector3(5.6, 0.28, 1.55))
	equipment(portal, "InspectionTable", "lab_counter", Vector3(-18.3, 0, 54.8), 180, Vector3(1.86, 0.92, 0.74))
	task_card(portal, "PORTAL NODE / LOCAL INSPECTION\nDESTINATION LINK ISOLATED", Vector3(-13.4, 2.22, 57.75), 180)
	deck(portal, "T-CAT-DECK", Rect2(-18.8, 47.0, 19.8, 3.2), 0.72 - 5.4,
		[Vector2(-18.8, 48.6), Vector2(1, 48.6)])
	stair(portal, "T-CAT-APPROACH", Vector3(3.8, 0, 48.6), Vector3(1, 0.72, 48.6), 3.2)
	stair(portal, "T-CAT-RETURN", Vector3(-21.6, 0, 48.6), Vector3(-18.8, 0.72, 48.6), 3.2)
	energized_run(portal, Vector3(-20, 3.10, 37.2), Vector3(-20, 3.10, 53.20))
	energized_run(portal, Vector3(-20, 3.10, 53.20), Vector3(-13.3, 3.10, 53.20))
	energized_run(portal, Vector3(-13.3, 3.10, 53.20), Vector3(-13.3, 0.29, 53.20))
	light_bay(portal, Vector3(-13.3, 4.39, 53.2), Color("#65c4cc"), "arca_plant_late")
	var board: Node3D = interiors["T-05"]
	for z: float in [35.6, 38.0, 40.4, 42.8]:
		fitting(board, "Switchgear", "distribution_board_open" if z == 38.0 else "distribution_board",
			Vector3(25.73, 0.64, z), -90)
		tubing(board, "Riser", Vector3(25.57, 1.79, z), Vector3(25.57, 2.73, z), 0.036, "frame")
	energized_run(board, Vector3(25.57, 2.73, 35.6), Vector3(25.57, 2.73, 42.8))
	task_card(board, "AUXILIARY FEED\nVERIFY ISOLATION BEFORE ENTRY", Vector3(25.75, 1.38, 39.3), -90)
	equipment(board, "ShiftBench", "lab_counter", Vector3(17, 0, 43.74), 180, Vector3(1.86, 0.92, 0.74))
	checkpoint(board, Vector3(13.95, 0, 42.5), 90)
	var chase: Node3D = interiors["T-06"]
	for z: float in [22.8, 25.0, 27.2, 29.4, 31.6]:
		fitting(chase, "Tray", "cable_tray", Vector3(25.76, 2.2, z), -90).scale.x = 1.10
	energized_run(chase, Vector3(25.3, 2.24, 21.25), Vector3(25.3, 2.24, 33.75))
	energized_run(chase, Vector3(25.3, 2.24, 33.75), Vector3(25.57, 2.73, 35.60))
	energized_run(chase, Vector3(25.3, 2.24, 21.25), Vector3(25.08, 2.70, 18.84))
	for z: float in [20.73, 21.27, 33.75, 34.25]:
		visual(chase, "FeedThroughSeal", Vector3(0.24, 0.23, 0.075),
			Vector3(25.23 if z < 22 else 25.41, 2.29 if z < 22 else 2.37, z), "frame")
	fitting(chase, "EndBox", "distribution_board", Vector3(25.74, 0.88, 33.4), -90)
	task_card(chase, "CONTINUITY TEST / FEEDER 04\nHANDOVER TO T-05 DISTRIBUTION", Vector3(25.76, 1.70, 28), -90)
	var ventilation: Node3D = interiors["T-07"]
	for z: float in [12, 17.8]:
		equipment(ventilation, "PlantAHU", "air_handler", Vector3(25.72, 0, z), -90, Vector3(2.15, 2.20, 1.17))
		tubing(ventilation, "Sweep", Vector3(25.08, 2.15, z), Vector3(25.08, 2.90, z), 0.22, "frame")
		tubing(ventilation, "Branch", Vector3(25.08, 2.90, z), Vector3(13.78, 2.90, z), 0.22, "frame")
		interior_model(ventilation, "PlantBranchGrille", "air_intake", Vector3(13.78, 2.32, z), 90)
	task_card(ventilation, "PLANT AHU ONLY\nREJECTED FILTER / REPLACE GASKET", Vector3(25.74, 1.52, 14.8), -90)
	visual(ventilation, "DiscardedFilter", Vector3(0.54, 0.065, 0.70), Vector3(24.8, 0.04, 14.8), "wash_band")
	var plant_air := station_sound(ventilation, "PlantVentilation", "res://arca/audio/env/equipment_hum.wav",
		Vector3(25.08, 1.5, 17.8), -16, 9)
	plant_air.add_to_group("arca_plant_audio", true)
	light_bay(ventilation, Vector3(24.06, 3.29, 17.8), Color("#8ac9cc"), "arca_plant_late")


func energized_run(parent: Node3D, start: Vector3, end: Vector3) -> void:
	tubing(parent, "FeederHousing", start, end, 0.057, "steel")
	var strip := tubing(parent, "LiveTrace", start - Vector3.UP * 0.052,
		end - Vector3.UP * 0.052, 0.018, "third_energy")
	strip.add_to_group(&"arca_plant_late", true)
	strip.visible = false


func dress_surface(surface: Node3D) -> void:
	var terrace: Node3D = surface.get_node("EXT-TERRACE")
	var yard: Node3D = surface.get_node("EXT-YARD")
	var shelter: Node3D = surface.get_node("EXT-S3")
	room_label(terrace, "PEDESTRIAN TERRACE  /  +5.40 M", Vector3(0, 1.73, 73.68), 180, 4.6)
	room_label(terrace, "FREIGHT YARD  <     |     S1 / QUARTERS  >", Vector3(15.0, 1.7, 73.68), 180, 4.8)
	room_label(yard, "L2   /   LIVE FREIGHT   /   +2.70 M", Vector3(-34.5, 1.65, 73.68), 180, 4.9)
	room_label(yard, "PROTECTED WALK   /   PLANT S3", Vector3(-46.0, 1.63, 73.68), 180, 3.6)
	room_label(shelter, "S3   /   PLANT ACCESS", Vector3(-25.0, 1.66, 21.83), 0, 3.5)
	for x: float in [-38.4, -30.6]:
		visual(yard, "LoadingLane", Vector3(0.075, 0.008, 7.0), Vector3(x, 0.005, 69.2), "hazard_trim")
	task_card(yard, "HOLD TROLLEYS BEHIND LINE\nCALL LIFT FROM NORTH LANDING", Vector3(-36.85, 1.38, 64.3), 0)
	for section: Node3D in [terrace, yard, shelter]:
		var points: Dictionary = {"EXT-TERRACE": [Vector2(-4,73.6),Vector2(33,73.6)],
			"EXT-YARD": [Vector2(-48.5,73.6),Vector2(-17,73.6)], "EXT-S3": [Vector2(-27.7,22.4)]}
		for p: Vector2 in points[String(section.name)]:
			solid(section, "MusterLightColumn", Vector3(0.15, 2.9, 0.15), Vector3(p.x, 1.45, p.y), "frame")
			luminaire(section, Vector3(p.x, 2.92, p.y - 0.43), 90)
			lamp(section, "MusterLight", Vector3(p.x, 2.70, p.y - 0.43), NEUTRAL, 2.0, 10)
	# Silhouettes of retaining banks beyond each engineered edge.
	for x: float in [-51, 51]:
		solid(surface, "RockCut", Vector3(2.0, 8.4, 52.0), Vector3(x, -0.10, 50), "ceiling_soffit")
	solid(shelter, "Canopy", Vector3(5.7, 0.23, 3.6), Vector3(-25, 3.10, 23.25), "ceiling_soffit")
	for x: float in [-27.65, -22.35]:
		solid(shelter, "CanopyPost", Vector3(0.18, 3.12, 0.18), Vector3(x, 1.56, 24.82), "frame")
	surface_forest(surface)
	var moon := DirectionalLight3D.new()
	moon.name = "SlopeSkylight"
	moon.rotation_degrees = Vector3(-47, -32, 0)
	moon.light_color = Color("#adbed4")
	moon.light_energy = 0.23
	moon.light_cull_mask = 2
	surface.add_child(moon)
	for mesh: Node in surface.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 2



func surface_forest(surface: Node3D) -> void:
	var forest := group(surface, "SlopePines")
	materials["bark"] = shell_material(Color("#352c25"), 0.0, 0.94)
	materials["needle"] = shell_material(Color("#263d35"), 0.0, 0.88)
	materials["rock"] = shell_material(Color("#4e5754"), 0.0, 0.96)
	var generator := RandomNumberGenerator.new()
	generator.seed = 741
	for i: int in 24:
		var x := -49.0 + float(i) * 3.85
		var z := 80.0 + generator.randf_range(-2.8, 9.8)
		var base := generator.randf_range(-2.7, 0.2)
		var height := generator.randf_range(4.0, 10.9)
		var location := Vector3(x, base, z)
		tubing(forest, "Trunk_%d" % i, location, location + Vector3.UP * height, 0.12, "bark")
		for tier: int in 3:
			var needles := CylinderMesh.new()
			needles.radial_segments = 6
			needles.top_radius = 0.08
			needles.bottom_radius = (1.5 - 0.21 * tier) * height / 7.0
			needles.height = height * 0.37
			var crown := MeshInstance3D.new()
			crown.name = "Crown_%d_%d" % [i, tier]
			crown.mesh = needles
			crown.material_override = materials["needle"]
			crown.position = location + Vector3.UP * height * (0.48 + 0.17 * tier)
			crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			forest.add_child(crown)
	for i: int in 10:
		var bank := visual(forest, "RetainingSlope_%d" % i, Vector3(11.0, 4.6, 6.0),
			Vector3(-47.0 + i * 9.5, -0.8, 81.0 + generator.randf_range(-1., 2.)), "rock")
		bank.rotation.x = -0.26
		bank.rotation.z = generator.randf_range(-0.10, 0.10)

func extraction(services: Node3D) -> void:
	var extract := group(services, "EX-07")
	var paths := group(extract, "Routes")
	var trunk := PackedVector2Array([
		Vector2(-9.4,-3.28), Vector2(-9.4,11.5), Vector2(-1.4,11.5),
		Vector2(-1.4,42.44), Vector2(-3.45,42.44), Vector2(-3.45,51), Vector2(-6.38,51),
		Vector2(-6.38,52.9), Vector2(-18,52.9), Vector2(-18,51),
	])
	var branches := {
		"Trunk": trunk,
		"N2": PackedVector2Array([Vector2(-1.4,27.55), Vector2(-4.4,27.55)]),
		"N1-STAFF": PackedVector2Array([Vector2(-18,51), Vector2(-18,45.80), Vector2(-18,44.82)]),
		"V4": PackedVector2Array([Vector2(-1.4,39), Vector2(8.2,39)]),
	}
	var volumes: Array[Rect2] = []
	for id: String in branches:
		var waypoints: PackedVector2Array = branches[id]
		var route := group(paths, id)
		for i: int in waypoints.size():
			var point := waypoints[i]
			var sole_y := 4.1
			if id == "N1-STAFF":
				sole_y = [4.1, 4.28, 3.44][i]
			marker(route, "Waypoint_%d" % i, Vector3(point.x, sole_y, point.y))
			if i == 0:
				continue
			var last := waypoints[i - 1]
			var bounds := Rect2(last.min(point), (point - last).abs()).grow(0.91)
			if id == "N1-STAFF":
				if i == 1:
					volumes.append(Rect2(-18.91, 46.15, 1.82, 5.76))
			else:
				volumes.append(bounds)
	# Build the planar union from snapped cell edges so there are no internal
	# side panels at a junction and each route has real floor and enclosure.
	duct_union(extract, volumes)
	stair(extract, "N1StaffDrop", Vector3(-18, 4.00, 46.15), Vector3(-18, 3.34, 44.82), 1.54)
	solid(extract, "StaffLedge", Vector3(1.54, 0.11, 0.61), Vector3(-18, 3.29, 44.53), "steel")
	var runner := CharacterBody3D.new()
	runner.name = "Troodon"
	runner.collision_layer = 0
	runner.collision_mask = 1
	runner.position = Vector3(-1.4, 4.1, 39)
	runner.set_script(load(OUT + "extract_runner.gd"))
	extract.add_child(runner)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 0.74
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.position.y = 0.39
	collision.shape = capsule
	runner.add_child(collision)
	troodon_silhouette(runner)
	var grilles := group(extract, "Inspection")
	for entry: Array in [["V4",8.2,39.0,3.05], ["N1",-18.0,51.0,3.45],
			["N1-STAFF",-18.0,45.2,3.45]]:
		var mouth := group(grilles, entry[0])
		mouth.position = Vector3(entry[1], entry[3], entry[2])
		for side: int in [-1, 1]:
			visual(mouth, "Lip_%d" % side, Vector3(0.065, 0.095, 1.45),
				Vector3(side * 0.66, 0, 0), "steel")
		for i: int in (0 if entry[0] == "N1-STAFF" else 11):
			visual(mouth, "Slat_%d" % i, Vector3(1.32, 0.07, 0.065),
				Vector3(0, -0.02, -0.65 + i * 0.13), "steel")
		var casing_height: float = 4.10 - entry[3]
		for side: float in [-1.0, 1.0]:
			visual(mouth, "RiserSide", Vector3(0.08, casing_height, 1.50),
				Vector3(side * 0.72, casing_height / 2.0, 0), "frame")
			visual(mouth, "RiserEnd", Vector3(1.5, casing_height, 0.08),
				Vector3(0, casing_height / 2.0, side * 0.71), "frame")
		lamp(mouth, "InspectionLight", Vector3(0, 0.20, 0), Color("#68787f"), 0.9, 2.4)
		if entry[0] == "V4":
			room_label(mouth, "EX-07  /  OUTSIDE WARD AIR LOOP", Vector3(0, -0.42, -0.42), 180, 2.75)
		else:
			room_label(mouth, entry[0] + "  /  RETIRED EXTRACT", Vector3(0, -0.38, -0.42), 180, 2.65)
	var cues := group(extract, "V4Cue")
	extract_cue(cues, Vector3(4.6, 3.13, 39), "duct_crawl", -8.0, 5.0)
	extract_cue(cues, Vector3(8.2, 3.04, 39), "grille_rattle", -5.0, 5.0)
	var relay := station_sound(services, "Relay", "res://arca/audio/power.wav",
		Vector3(24.9, -4.22, 38.0), -8, 9)
	relay.unit_size = 2.5
	station_sound(interiors["D1"], "LateExtractor", "res://arca/audio/env/equipment_hum.wav",
		Vector3(12.48, 2.67, 42.95), -17, 8).add_to_group("arca_plant_audio", true)
	light_bay(interiors["D1"], Vector3(8.2, 3.095, 41.92), Color("#cfe6ed"), "arca_clinic_late")


func troodon_silhouette(runner: Node3D) -> void:
	for part: Array in [
			["Torso",Vector3(0,.36,.02),Vector3(.25,.23,.58)],
			["Head",Vector3(0,.58,.28),Vector3(.17,.16,.23)],
			["Muzzle",Vector3(0,.54,.38),Vector3(.13,.084,.14)],
			["Neck",Vector3(0,.46,.19),Vector3(.13,.24,.17)],
			["Tail",Vector3(0,.36,-.30),Vector3(.10,.105,.33)],
		]:
		var mesh := MeshInstance3D.new()
		var ellipsoid := SphereMesh.new()
		ellipsoid.radius = 0.5
		ellipsoid.height = 1.0
		ellipsoid.radial_segments = 7
		ellipsoid.rings = 3
		mesh.mesh = ellipsoid
		mesh.material_override = materials["oxidized_steel"]
		mesh.name = part[0]
		mesh.position = part[1]
		mesh.scale = part[2]
		runner.add_child(mesh)
	for side: int in [-1, 1]:
		tubing(runner, "Hock", Vector3(side * .08,.33,.01), Vector3(side * .10,.18,-.08), .036, "oxidized_steel")
		tubing(runner, "Foot", Vector3(side * .10,.18,-.08), Vector3(side * .10,.065,.03), .020, "oxidized_steel")


func duct_union(parent: Node3D, volumes: Array[Rect2]) -> void:
	var x_edges: Array[float] = []
	var z_edges: Array[float] = []
	for volume: Rect2 in volumes:
		for x: float in [volume.position.x, volume.end.x]:
			if x not in x_edges:
				x_edges.append(x)
		for z: float in [volume.position.y, volume.end.y]:
			if z not in z_edges:
				z_edges.append(z)
	x_edges.sort()
	z_edges.sort()
	var cells: Dictionary = {}
	for i: int in x_edges.size() - 1:
		for j: int in z_edges.size() - 1:
			var cell := Rect2(x_edges[i], z_edges[j], x_edges[i+1] - x_edges[i], z_edges[j+1] - z_edges[j])
			for volume: Rect2 in volumes:
				if volume.has_point(cell.get_center()):
					cells[Vector2i(i,j)] = cell
					break
	for grid: Vector2i in cells:
		var cell: Rect2 = cells[grid]
		var center := cell.get_center()
		var node := group(parent, "Duct_%d_%d" % [grid.x, grid.y])
		var size := Vector3(cell.size.x, 0.10, cell.size.y)
		solid(node, "Sole", size, Vector3(center.x, 4.044, center.y), "steel")
		solid(node, "Cap", size, Vector3(center.x, 5.24, center.y), "frame")
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if cells.has(grid + step):
				continue
			var x := center.x + step.x * cell.size.x * 0.5
			var z := center.y + step.y * cell.size.y * 0.5
			# The staff return ramp starts at this open end of the upper duct.
			if step.y == -1 and is_equal_approx(z, 46.15) and absf(x + 18.0) < 0.91:
				continue
			var dimensions := Vector3(0.10, 1.20, cell.size.y + 0.10) if step.x != 0 \
				else Vector3(cell.size.x + 0.10, 1.20, 0.10)
			solid(node, "Side_%d_%d" % [step.x,step.y], dimensions, Vector3(x,4.64,z), "frame")
