extends "res://arca/tests/route_test.gd"
## Run in a rendered process. Usage after --: ABSOLUTE_OUTPUT_DIR route|captures|sample|paced|office-sweep [RUNS]

const CAPTURE_POSES := {
	# Player position, yaw (forward is +Z), additional camera pitch.
	"threshold": [Vector3(0.35, 0.05, 12.25), 0.03, -0.09],
	"office": [Vector3(-8.75, 0.05, 22.85), -1.01, -0.03],
	"office-entry": [Vector3(-6.7, 0.05, 25.2), -PI * 0.5, -0.07],
	"office-records": [Vector3(-10.3, 0.05, 22.9), 0.64, 0.01],
	"office-aim": [Vector3(-12.85, 0.05, 30.4), -2.04, -0.02],
	"office-ceiling": [Vector3(-11.4, 0.05, 25.8), -PI * 0.5, -0.64],
	"lift": [Vector3(0.42, 0.05, 54.65), -0.27, -0.03],
	"pumps": [Vector3(-8.35, 0.05, -3.15), -1.93, -0.20],
}
const ROUTE_STOPS := [Vector3(0, 0.05, 9.9), Vector3(0, 0.05, CORRIDOR_Z + 3),
	Vector3(0, 0.05, 46.5)]

var output: String
var stage := "T0-spawn"
var samples := PackedInt64Array()
var stages := PackedStringArray()
var previous_frame := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [2, 3] or args[1] not in ["route", "captures", "sample", "paced", "office-sweep"] \
			or DisplayServer.get_name() == "headless" \
			or (args.size() == 3 and (args[1] != "route" or not args[2].is_valid_int() or int(args[2]) < 1)):
		printerr("Pass an absolute output directory and route, captures, sample, paced or office-sweep after --. Route accepts an optional run count.")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		quit(2)
		return

	var mode := args[1]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.scaling_3d_scale = 1.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if mode == "paced" else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60 if mode == "paced" else 0
	await process_frame
	print("STATION DEVICE: ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(),
		" | viewport ", root.get_texture().get_size(), " | scale ", root.scaling_3d_scale,
		" | VSync ", DisplayServer.window_get_vsync_mode(), " | cap ", Engine.max_fps,
		" | refresh ", DisplayServer.screen_get_refresh_rate(root.current_screen))
	check(root.get_texture().get_size() == Vector2(1920, 1080), "Native 1080p viewport")
	var run_count := int(args[2]) if args.size() == 3 else 1
	for run_number in range(1, run_count + 1):
		output = args[0].path_join("run-%d" % run_number) if run_count > 1 else args[0]
		if DirAccess.make_dir_recursive_absolute(output) != OK:
			quit(2)
			return
		await review_run(mode)
		if failures > 0:
			break
	print("STATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func review_run(mode: String) -> void:
	stage = "T0-spawn"
	samples.clear()
	stages.clear()
	previous_frame = 0
	change_scene_to_file("res://arca/ui/title_screen.tscn")
	await scene_changed
	await RenderingServer.frame_post_draw
	var timed := mode in ["route", "paced"]
	if timed:
		RenderingServer.frame_post_draw.connect(record_frame)
	current_scene.get_node("%NewGame").pressed.emit()
	await scene_changed
	room = current_scene
	check(room.scene_file_path == "res://arca/mission_room.tscn", "New Game opens the mission")
	await wait_for_render_warmup()
	await frames(15)
	if timed:
		await walk_route(room.get_node("ControlOffice"))
		RenderingServer.frame_post_draw.disconnect(record_frame)
		save_samples()
	else:
		room.stop_all_predators()
		room.hud.hide()
		room.door.open()
		await frames(75)
		if mode == "office-sweep":
			apply_office_trial()
			await office_sweep()
		for label: String in CAPTURE_POSES:
			if mode == "office-sweep" and not label.begins_with("office"):
				continue
			if mode == "sample" and label not in ["threshold", "pumps"]:
				continue
			await capture(label, CAPTURE_POSES[label])
		await cross_threshold()
	paused = false
	room.stop_audio()
	current_scene = null
	room.queue_free()
	await process_frame
	await create_timer(0.2).timeout


## Optional one-variable trials for the same release build and capture poses.
func apply_office_trial() -> void:
	var trial := OS.get_environment("ARCA_OFFICE_TRIAL")
	if trial.is_empty():
		return
	if trial == "probe":
		var probe := ReflectionProbe.new()
		probe.position = Vector3(0, 1.34, 5.26)
		probe.size = Vector3(12.0, 2.70, 9.54)
		probe.blend_distance = 0.8
		probe.box_projection = true
		probe.interior = true
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.intensity = 0.6
		room.get_node("ControlOffice").add_child(probe)
		return
	var camera := root.get_camera_3d()
	var world_environment := room.get_node("WorldEnvironment") as WorldEnvironment
	var environment: Environment = world_environment.environment.duplicate()
	match trial:
		"ssao":
			environment.ssao_enabled = true
			environment.ssao_radius = 0.8
			environment.ssao_intensity = 1.25
		"post":
			environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			environment.tonemap_exposure = 1.12
			environment.glow_enabled = true
			environment.glow_intensity = 0.24
			environment.adjustment_enabled = true
			environment.adjustment_saturation = 0.9
		_:
			check(false, "Unknown B-03 trial " + trial)
			return
	camera.environment = environment


func office_sweep() -> void:
	var input: Node = room.player.player_input
	await move_player(CAPTURE_POSES["office"][0])
	await create_timer(0.5).timeout
	stage = "B-03-sweep"
	RenderingServer.frame_post_draw.connect(record_frame)
	var timer := create_timer(5.0)
	while timer.time_left > 0.0:
		input.camera_base.rotation.y = -1.3 + sin(timer.time_left * TAU / 5.0) * 0.9
		input.camera_rot.rotation.x = -0.10 + cos(timer.time_left * TAU / 5.0) * 0.12
		await process_frame
	RenderingServer.frame_post_draw.disconnect(record_frame)
	save_samples()
	print("STATION MEMORY: textures ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		" | total ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))


func capture(label: String, pose: Array) -> void:
	var input: Node = room.player.player_input
	input.camera_base.rotation.y = pose[1]
	input.camera_rot.rotation.x = pose[2]
	await move_player(pose[0])
	if label == "office-aim":
		Input.action_press("aim")
		# Let the TPS camera reach its aiming transform and clear the tap toggle.
		await create_timer(0.55).timeout
	else:
		await frames(12)
	var camera: Camera3D = input.camera_camera
	print("STATION POSE %s: player %s | eye %s | angles %s | FOV %.2f" %
		[label, room.player.global_position, camera.global_position, camera.global_rotation, camera.fov])
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label + ".png")) == OK,
		"Captured " + label)
	if label == "office-aim":
		Input.action_release("aim")
		await create_timer(0.25).timeout


func cross_threshold() -> void:
	await move_player(Vector3(0, 0.05, 12.25))
	await super.walk_to(Vector3(0, 0.05, 17.2))
	Input.action_press("aim")
	var input: Node = room.player.player_input
	var camera: Camera3D = input.camera_camera
	var space := room.get_world_3d().direct_space_state
	for yaw: float in [0.0, PI * 0.5, PI, -PI * 0.5]:
		input.camera_base.rotation.y = yaw
		await frames(12)
		var ray := PhysicsRayQueryParameters3D.create(camera.get_parent().global_position,
			camera.global_position, 1, [room.player.get_rid()])
		check(space.intersect_ray(ray).is_empty(), "Aiming clears the threshold at yaw %.2f" % yaw)
	Input.action_release("aim")
	await super.walk_to(Vector3(0, 0.05, 12.25))



func walk_to(target: Vector3, max_frames: int = 600) -> int:
	if target.is_equal_approx(ROUTE_STOPS[0]):
		stage = "T2-threshold"
	elif target.is_equal_approx(ROUTE_STOPS[1]):
		stage = "T2-security"
	elif target.is_equal_approx(Vector3(0, 0.05, CORRIDOR_Z + 11)):
		stage = "T3-office"
	elif target.is_equal_approx(ROUTE_STOPS[2]):
		stage = "T4-lift"
	elif stage == "T0-spawn":
		stage = "T1-maintenance"

	var walked := await super.walk_to(target, max_frames)
	if target.is_equal_approx(ROUTE_STOPS[2]):
		await freight_pressure()
	return walked


func freight_pressure() -> void:
	# Enter the encounter from a repeatable position, with normal perception and
	# movement. Restore the route position after the short encounter sample.
	var approach: Vector3 = room.player.global_position
	var raptor: ArcaRaptor = room.get_node("ExitLift/FinalRaptor")
	stage = "T4-freight-setup"
	await move_player(Vector3(-4.75, 0.05, 56.2))
	room.player.player_input.camera_base.rotation.y = -PI / 2.0
	raptor.utility.rng.seed = 1729
	raptor.combat_enabled = true
	stage = "T4-freight-active"
	await frames(180)
	check(raptor.position.x > -6.8, "The freight raptor emerges through the wrecked shutter")
	raptor.stop_combat()
	stage = "T4-lift"
	await move_player(approach)


func record_frame() -> void:
	var now := Time.get_ticks_usec()
	if previous_frame > 0:
		samples.append(now - previous_frame)
		stages.append(stage)
	previous_frame = now


func save_samples() -> void:
	var file := FileAccess.open(output.path_join("frames.csv"), FileAccess.WRITE)
	check(file != null, "Opened per-frame log")
	if file == null:
		return
	file.store_line("stage,interval_us")
	for index: int in samples.size():
		file.store_csv_line(PackedStringArray([stages[index], str(samples[index])]))
