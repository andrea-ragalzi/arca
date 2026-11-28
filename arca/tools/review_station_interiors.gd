extends "res://arca/tools/review_station_lighting.gd"
## Matched interior review for the whole Continuity Station route.
## Run in a rendered process:
##   godot --path . --rendering-method gl_compatibility --display-driver x11 \
##     --resolution 1920x1080 -s res://arca/tools/review_station_interiors.gd -- ABSOLUTE_DIR plan|poses [FILTER]
## `plan` renders orthographic floor plans below the soffits. `poses` walks the
## title flow, then captures every interior pose in its mission power state.
## FILTER keeps only poses whose label contains the given text.

## Player position, camera yaw (forward is +Z), extra pitch and power state.
## "standby" is the arrival state, "powered" follows the fuse and "cleared"
## follows the keycard gate.
const INTERIOR_POSES := [
	# B-01 Transfer Maintenance
	["b01-spawn", Vector3(0.0, 0.05, -2.0), PI, -0.10, "standby"],
	["b01-spawn-reverse", Vector3(0.0, 0.05, -8.0), 0.0, -0.08, "standby"],
	["b01-pumps", Vector3(-8.35, 0.05, -3.15), -1.93, -0.20, "standby"],
	["b01-bench", Vector3(-5.6, 0.05, -7.6), -2.35, -0.16, "standby"],
	["b01-v1", Vector3(-6.5, 0.05, -6.5), -2.6, 0.18, "standby"],
	["b01-diagnostics", Vector3(4.0, 0.05, -3.0), 1.2, -0.10, "standby"],
	["b01-fuse-corridor", Vector3(8.0, 0.05, -9.4), PI * 0.5, -0.06, "standby"],
	["b01-fuse-corridor-north", Vector3(9.4, 0.05, -6.0), 0.0, -0.06, "standby"],
	["b01-fuse-alcove", Vector3(9.4, 0.05, 6.2), 0.0, -0.12, "standby"],
	["b01-panel", Vector3(-7.4, 0.05, 3.2), -0.6, -0.12, "standby"],
	["b01-airlock-standby", Vector3(-1.0, 0.05, 6.2), 0.0, -0.08, "standby"],
	["b01-airlock-powered", Vector3(-1.0, 0.05, 6.2), 0.0, -0.08, "powered"],
	["b01-switchboard", Vector3(1.6, 0.05, -10.6), PI, -0.06, "standby"],
	["b01-fuse-stores", Vector3(8.6, 0.05, -1.0), -PI * 0.5, -0.06, "standby"],
	["b01-southeast-stores", Vector3(8.0, 0.05, -10.2), PI * 0.85, -0.08, "standby"],
	# B-02 Security corridor
	["b02-threshold", Vector3(0.35, 0.05, 12.25), 0.03, -0.09, "powered"],
	["b02-entry", Vector3(0.0, 0.05, 16.6), 0.0, -0.06, "powered"],
	["b02-checkpoint", Vector3(-0.6, 0.05, 22.0), 0.35, -0.10, "powered"],
	["b02-recess", Vector3(0.4, 0.05, 23.6), -1.45, 0.04, "powered"],
	["b02-crate-bay", Vector3(0.0, 0.05, 31.0), 0.0, 0.02, "powered"],
	["b02-reader", Vector3(0.0, 0.05, 41.4), 0.12, -0.06, "powered"],
	["b02-reverse", Vector3(0.0, 0.05, 40.0), PI, -0.06, "powered"],
	["b02-gate-cleared", Vector3(0.0, 0.05, 41.4), 0.0, -0.06, "cleared"],
	["b02-security-post", Vector3(-3.2, 0.05, 25.0), PI, -0.12, "powered"],
	["b02-security-stores", Vector3(-3.4, 0.05, 25.4), 0.0, -0.04, "powered"],
	# B-03 Habitat control (reference room)
	["b03-entry", Vector3(-6.7, 0.05, 25.2), -PI * 0.5, -0.07, "powered"],
	["b03-office", Vector3(-8.75, 0.05, 22.85), -1.01, -0.03, "powered"],
	["b03-records", Vector3(-10.3, 0.05, 22.9), 0.64, 0.01, "powered"],
	["b03-card", Vector3(-12.85, 0.05, 30.4), -2.04, -0.02, "powered"],
	["b03-exit", Vector3(-12.0, 0.05, 26.0), PI * 0.5, -0.06, "powered"],
	# B-04 Evacuation lift and freight
	["b04-entry", Vector3(0.0, 0.05, 47.2), 0.0, -0.04, "cleared"],
	["b04-hall", Vector3(0.42, 0.05, 54.65), -0.27, -0.03, "cleared"],
	["b04-freight", Vector3(-1.5, 0.05, 55.5), -PI * 0.5, -0.03, "cleared"],
	["b04-freight-and-cabin", Vector3(1.6, 0.05, 50.5), -0.55, -0.05, "cleared"],
	["b04-racking", Vector3(2.2, 0.05, 52.0), -1.2, -0.08, "cleared"],
	["b04-cabin", Vector3(0.0, 0.05, 58.4), 0.0, -0.04, "cleared"],
	["b04-reverse", Vector3(0.0, 0.05, 59.0), PI, -0.05, "cleared"],
	["b04-weigh-station", Vector3(2.4, 0.05, 50.6), PI * 0.5, -0.06, "cleared"],
	["b04-charging-bay", Vector3(-2.2, 0.05, 48.8), -PI * 0.62, -0.06, "cleared"],
	["b04-staging", Vector3(-1.6, 0.05, 50.4), PI * 0.9, -0.08, "cleared"],
]

var filter := ""


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [2, 3] or args[1] not in ["plan", "poses"] or DisplayServer.get_name() == "headless":
		printerr("Pass an absolute output directory and plan or poses after --, plus an optional label filter.")
		quit(2)
		return
	output = args[0]
	filter = args[2] if args.size() == 3 else ""
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	if args[1] == "plan":
		await render_plan()
	else:
		await render_poses()
	room.stop_audio()
	room.queue_free()
	await process_frame
	print("INTERIOR REVIEW RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func render_plan() -> void:
	change_scene_to_file("res://arca/mission_room.tscn")
	await scene_changed
	room = current_scene
	# Let the mission restore its player camera after the covered warm-up.
	await wait_for_render_warmup()
	for drawn_frame: int in range(5):
		await RenderingServer.frame_post_draw
	room.stop_all_predators()
	hide_review_hud()
	room.door.open()
	room.power_restored = true
	room._sync_security_power()
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-PI * 0.5, 0, 0)
	sun.light_energy = 0.6
	room.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.05
	camera.far = 20.0
	room.add_child(camera)
	camera.current = true
	# Match Sheet 02: north (+Z) up and -X to the left. The camera looks down
	# with -X to the right, so the saved image is mirrored horizontally.
	for tile: Array in [["plan-south", 4.0], ["plan-north", 44.0]]:
		camera.size = 38.0
		camera.global_transform = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP),
			Vector3(-6.0, 2.35, tile[1]))
		await frames(8)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.flip_x()
		check(image.save_png(output.path_join(tile[0] + ".png")) == OK, "Rendered " + tile[0])


func render_poses() -> void:
	change_scene_to_file("res://arca/ui/title_screen.tscn")
	await scene_changed
	await RenderingServer.frame_post_draw
	current_scene.get_node("%NewGame").pressed.emit()
	await scene_changed
	room = current_scene
	check(room.scene_file_path == "res://arca/mission_room.tscn", "New Game opens the mission")
	await wait_for_render_warmup()
	await frames(15)
	room.stop_all_predators()
	# Scripted poses are independent of physical mouse motion during capture.
	room.player.player_input.set_process_input(false)
	hide_review_hud()
	await frames(30)
	var state := "standby"
	for pose: Array in INTERIOR_POSES:
		if not filter.is_empty() and not String(pose[0]).contains(filter):
			continue
		if pose[4] != state:
			state = await set_power_state(pose[4])
		await capture_interior(pose)


func hide_review_hud() -> void:
	room.hud.hide()
	# The frame counter has an independent canvas layer and is absent at 61f32d1.
	var overlay := room.hud.get_node_or_null("PerformanceOverlay") as CanvasLayer
	if overlay != null:
		overlay.hide()


## Move the mission forward through its real state changes.
func set_power_state(target: String) -> String:
	if target in ["powered", "cleared"] and not room.power_restored:
		room.add_key_item(&"fuse")
		check(room.panel.interact(room), "Fuse powers the Sector B fixtures")
		await create_timer(2.5).timeout
		check(room.power_restored and room.door.is_open, "Powered airlock is open")
	if target == "cleared" and not room.lift_gate.slider.is_open:
		room.add_key_item(&"keycard")
		check(room.lift_gate.interact(room), "Keycard clears the lift gate")
		await create_timer(2.5).timeout
		check(room.lift_gate.slider.is_open, "Cleared lift gate is open")
	return target


func capture_interior(pose: Array) -> void:
	var input: Node = room.player.player_input
	input.camera_base.rotation.y = pose[2]
	input.camera_rot.rotation.x = pose[3]
	await move_player(pose[1])
	await frames(14)
	var camera: Camera3D = input.camera_camera
	print("INTERIOR POSE %s: player %s | eye %s | angles %s | FOV %.2f | power %s" %
		[pose[0], room.player.global_position, camera.global_position, camera.global_rotation, camera.fov, pose[4]])
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(String(pose[0]) + ".png")) == OK,
		"Captured " + String(pose[0]))
