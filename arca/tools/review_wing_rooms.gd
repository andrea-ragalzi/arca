extends "res://arca/tools/review_station_lighting.gd"
## TPS stills of every full-station room from just inside its first door.
## Rendered process: godot --path . --rendering-method gl_compatibility --display-driver x11 \
##   --resolution 1920x1080 -s res://arca/tools/review_wing_rooms.gd -- ABSOLUTE_DIR [--bare] [FILTER]
## --bare hides the wing detail layer for matched before/after stills.

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Pass an absolute output directory after -- in a rendered process.")
		quit(2)
		return
	output = args[0]
	var bare := "--bare" in args
	args.erase("--bare")
	var filter: String = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(output)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	change_scene_to_file("res://arca/full_station.tscn")
	await scene_changed
	room = current_scene
	await wait_for_render_warmup()
	room.stop_all_predators()
	if bare and room.has_node("WingDetail"):
		room.get_node("WingDetail").hide()
	room.player.player_input.set_process_input(false)
	hide_review_hud()
	room.power_restored = true
	room._sync_security_power()
	room.plant_online = true
	room.sync_plant_power()
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arca/station/layout.json"))
	for id: String in plan.rooms:
		if not filter.is_empty() and not id.contains(filter):
			continue
		var row: Array = plan.rooms[id]
		var floor_y := -5.4 if id.begins_with("T-") or id in ["S2-RETURN", "S2-LANDING", "S3-LOW"] else 0.0
		var centre := Vector3((row[0] + row[1]) * 0.5, floor_y, (row[2] + row[3]) * 0.5)
		var entry := entry_point(plan, id, row, floor_y, centre)
		var to_centre := centre - entry
		var yaw := atan2(to_centre.x, to_centre.z)
		await capture(id, [entry + Vector3.UP * 0.05, yaw, -0.08])
	print("STATION RESULT: %d checks, %d failures" % [checks, failures])
	room.stop_audio()
	quit(0 if failures == 0 else 1)


## 1.4 m inside the room's first door, or a corner of the room without doors.
func entry_point(plan: Dictionary, id: String, row: Array, floor_y: float, centre: Vector3) -> Vector3:
	for door: Array in plan.doors.values():
		if id not in [door[0], door[1]]:
			continue
		var on_low: bool = is_equal_approx(door[3], row[0] if door[2] == "x" else row[2])
		var inward := 1.4 if on_low else -1.4
		if door[2] == "x":
			return Vector3(door[3] + inward, floor_y, door[4])
		return Vector3(door[4], floor_y, door[3] + inward)
	return Vector3(row[0] + 1.2, floor_y, row[2] + 1.2)


func hide_review_hud() -> void:
	room.hud.hide()
	var overlay := room.hud.get_node_or_null("PerformanceOverlay") as CanvasLayer
	if overlay != null:
		overlay.hide()
