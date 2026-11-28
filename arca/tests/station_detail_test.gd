extends SceneTree
## The Sector B detail layer stays out of the walked routes and main-path lanes,
## keeps its light, shadow and ambience budget and uses the shared finishes.

const WingRoutes := preload("res://arca/station/wing_routes.gd")
const SCENES := {
	"MaintenanceDressing/MaintenanceDetail": "b01_maintenance_detail",
	"SecurityCorridor/SecurityDetail": "b02_security_detail",
	"ControlOffice/OfficeDetail": "b03_office_detail",
	"ExitLift/LogisticsDetail": "b04_logistics_detail",
}
## World XZ polylines walked by the route test and the full-station walkthrough.
const ROUTES := [
	[Vector2(0, -9), Vector2(9.4, -9.5), Vector2(9.4, 8.8), Vector2(8, 8.8)],
	[Vector2(9.4, -9.5), Vector2(1, -9.5), Vector2(-8.8, -6), Vector2(-8.8, 5.1), Vector2(-8.8, 7.6),
		Vector2(-1, 7.6), Vector2(0, 9.9), Vector2(0, 42.6)],
	[Vector2(0, 25.2), Vector2(-7.1, 25.2), Vector2(-7.1, 30.4), Vector2(-12.85, 30.4)],
	[Vector2(0, 42.6), Vector2(0, 51.7), Vector2(-2.8, 56.2), Vector2(-8.2, 56.3)],
	[Vector2(0, 51.7), Vector2(0, 60.0)],
]
const ROUTE_CLEARANCE := 0.5
## Main-path lanes from areas_test.gd, in world XZ.
const LANES := [Rect2(-0.8, -9, 1.6, 23.2), Rect2(8.7, -5.4, 1.6, 14.4), Rect2(-0.8, 14.2, 1.6, 30.5),
	Rect2(-5.0, 24.4, 5.0, 1.6), Rect2(-8.5, 24.4, 3.0, 1.6), Rect2(-0.8, 44.7, 1.6, 17.0)]
const OVERHEAD_CLEARANCE := 2.30
## The TPS camera rides at about 2.4 m and passes through visual meshes, so the
## band from 1.9 m to the soffit stays empty near the walked routes.
const CAMERA_BAND := Vector2(1.9, 2.65)
const CAMERA_CLEARANCE := 0.9

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		printerr("FAIL: ", description)


func run() -> void:
	var room: Node3D = load("res://arca/mission_room.tscn").instantiate()
	get_root().add_child(room)
	await process_frame
	for path: String in SCENES:
		var detail := room.get_node_or_null(path) as Node3D
		check(detail != null and detail.scene_file_path.ends_with(SCENES[path] + ".tscn"),
			"%s is instanced in the mission" % SCENES[path])
		if detail != null:
			check_detail(detail, SCENES[path])
	room.stop_audio()
	room.queue_free()
	await process_frame
	await wing_checks()
	await process_frame
	OS.delay_msec(200)
	print("STATION DETAIL RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func check_detail(detail: Node3D, label: String) -> void:
	var lights := detail.find_children("*", "Light3D", true, false)
	check(lights.size() <= 1, "%s adds at most one light (%d)" % [label, lights.size()])
	for light: Light3D in lights:
		check(not light.shadow_enabled, "%s light %s casts no shadow" % [label, light.name])
	var sounds := detail.find_children("*", "AudioStreamPlayer3D", true, false)
	check(sounds.size() <= 1, "%s adds at most one ambience" % label)
	var bodies := detail.find_children("*", "StaticBody3D", true, false)
	var blocked := []
	for body: StaticBody3D in bodies:
		if body.collision_layer != 1:
			blocked.append(str(body.name) + " layer")
			continue
		for shape: CollisionShape3D in body.find_children("*", "CollisionShape3D", false, false):
			var box := shape.shape as BoxShape3D
			var bounds: AABB = shape.global_transform * AABB(-box.size * 0.5, box.size)
			var footprint := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
			if bounds.position.y > 1.8:
				continue
			for lane: Rect2 in LANES:
				if lane.intersects(footprint):
					blocked.append("%s in lane %s" % [body.name, lane])
			for route: Array in ROUTES:
				for index in route.size() - 1:
					if segment_hits(route[index], route[index + 1], footprint.grow(ROUTE_CLEARANCE)):
						blocked.append("%s on route %s-%s" % [body.name, route[index], route[index + 1]])
	check(blocked.is_empty(), "%s keeps %d colliders off the routes and lanes %s" % [label, bodies.size(), blocked])
	var low := []
	var remapped := 0
	var flat := []
	for mesh: MeshInstance3D in detail.find_children("*", "MeshInstance3D", true, false):
		var bounds: AABB = mesh.global_transform * mesh.get_aabb()
		if bounds.position.y > 1.0 and bounds.position.y < OVERHEAD_CLEARANCE - 0.001:
			for lane: Rect2 in LANES:
				if lane.intersects(Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)):
					low.append(mesh.get_path())
		if mesh.mesh is ArrayMesh and mesh.get_parent().scene_file_path.contains("/detail/"):
			for surface in mesh.mesh.get_surface_count():
				var path := mesh.mesh.surface_get_material(surface).resource_path
				if path.contains("/finishes/") or path.ends_with("oxidation.tres") or path.ends_with("ceramic.tres"):
					remapped += 1
				else:
					flat.append(path)
	check(low.is_empty(), "%s hangs nothing below %.2f m over a lane %s" % [label, OVERHEAD_CLEARANCE, low])
	var camera := []
	for mesh: MeshInstance3D in detail.find_children("*", "MeshInstance3D", true, false):
		var bounds: AABB = mesh.global_transform * mesh.get_aabb()
		if bounds.position.y < CAMERA_BAND.x or bounds.position.y > CAMERA_BAND.y:
			continue
		var footprint := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z).grow(CAMERA_CLEARANCE)
		for route: Array in ROUTES:
			for index in route.size() - 1:
				if segment_hits(route[index], route[index + 1], footprint):
					camera.append(mesh.get_path())
	check(camera.is_empty(), "%s keeps the camera band clear along the routes %s" % [label, camera])
	check(flat.is_empty() and remapped > 0,
		"%s detail models use the shared finishes (%d surfaces) %s" % [label, remapped, flat])


## The full station dresses every wing room and keeps its walkthrough routes,
## doors and camera band clear.
func wing_checks() -> void:
	var station: Node3D = load("res://arca/full_station.tscn").instantiate()
	get_root().add_child(station)
	await process_frame
	var wings := station.get_node_or_null("WingDetail") as Node3D
	check(wings != null, "The full station instances the wing detail layer")
	if wings == null:
		station.queue_free()
		return
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arca/station/layout.json"))
	var dressed := 0
	for id: String in plan.rooms:
		var group := wings.get_node_or_null(id.replace("-", "")) as Node3D
		if group != null and group.get_child_count() >= 2:
			dressed += 1
	check(dressed == plan.rooms.size(), "Every wing room carries at least two detail modules (%d/%d)" % [dressed, plan.rooms.size()])
	var blocked := []
	var bodies := wings.find_children("*", "StaticBody3D", true, false)
	for body: StaticBody3D in bodies:
		var shape := body.get_node("Collision") as CollisionShape3D
		var box := shape.shape as BoxShape3D
		var bounds: AABB = shape.global_transform * AABB(-box.size * 0.5, box.size)
		var footprint := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
		if body.collision_layer != 1 or WingRoutes.blocks(footprint, bounds.position.y, 0.5):
			blocked.append(body.get_path())
		for door: Array in plan.doors.values():
			var centre := Vector2(door[3], door[4]) if door[2] == "x" else Vector2(door[4], door[3])
			var half := Vector2(0.9, door[5] * 0.5 + 0.3) if door[2] == "x" else Vector2(door[5] * 0.5 + 0.3, 0.9)
			if Rect2(centre - half, half * 2.0).intersects(footprint) and absf(bounds.position.y - floor_level(door)) < 1.0:
				blocked.append("%s at door %s" % [body.name, door])
	check(blocked.is_empty(), "%d wing colliders keep routes and doors clear %s" % [bodies.size(), blocked])
	var untagged := 0
	for path: String in ["WingDetail", "ExitLift/LogisticsDetail", "SecurityCorridor/SecurityDetail"]:
		for mesh: VisualInstance3D in station.get_node(path).find_children("*", "VisualInstance3D", true, false):
			if not mesh is Light3D and mesh.layers != station.INTERIOR_DRESSING_LAYER:
				untagged += 1
	check(untagged == 0, "Detail layers sit on the interior dressing layer hidden from exterior views (%d untagged)" % untagged)
	var lights := wings.find_children("*", "Light3D", true, false)
	check(lights.is_empty(), "The wing layer adds no lights to the existing light bays")
	station.stop_audio()
	station.queue_free()
	await process_frame


func floor_level(door: Array) -> float:
	return -5.4 if str(door[0]).begins_with("T-") or str(door[1]).begins_with("T-") else 0.0


## True when the segment a-b crosses the rectangle.
func segment_hits(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var steps := maxi(2, ceili(a.distance_to(b) / 0.1))
	for step in steps + 1:
		if rect.has_point(a.lerp(b, float(step) / steps)):
			return true
	return false
