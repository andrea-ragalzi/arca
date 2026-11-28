extends "res://arca/tests/first_playable_test.gd"
## Run in a rendered process with an absolute output directory after --.

const LAB := "res://arca/sandbox/lab/visual_lab.tscn"

var variant := "baseline"
var stage := "corridor"
var previous_frame := 0
var samples: Array[PackedStringArray] = []


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.size() != 1 or not args[0].is_absolute_path():
		printerr("Run a rendered process and pass an absolute output directory after --.")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(args[0]) != OK:
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.scaling_3d_scale = 1.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await RenderingServer.frame_post_draw
	if root.get_texture().get_size() != Vector2(1920, 1080):
		printerr("The sandbox benchmark needs a native 1920×1080 viewport.")
		quit(2)
		return

	print("SANDBOX DEVICE: ", RenderingServer.get_current_rendering_method(), " | ",
		RenderingServer.get_video_adapter_name(), " | ", root.get_texture().get_size(), " | ",
		"VSync mode ", DisplayServer.window_get_vsync_mode())
	change_scene_to_file(LAB)
	await scene_changed
	room = current_scene
	room.enemy.stop_combat()
	room.player.player_input.set_process_input(false)
	await frames(180)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var variants: Array[bool] = [false]
	if not room.indirect_light.replacements.is_empty():
		variants = [false, true, false, true]
	for enabled: bool in variants:
		await _reset_pose()
		room.set_indirect_light(enabled)
		variant = "indirect" if enabled else "baseline"
		await _route()
		if failures > 0:
			break
		await _reset_pose()
		previous_frame = 0
		RenderingServer.frame_post_draw.connect(_record_frame)
		await _route()
		RenderingServer.frame_post_draw.disconnect(_record_frame)
		if failures > 0:
			break
	if failures == 0:
		_write_samples(args[0].path_join("frames.csv"))
		await _capture_pairs(args[0])
	room.stop_audio()
	current_scene = null
	room.queue_free()
	await process_frame
	OS.delay_msec(200)
	print("SANDBOX BENCHMARK RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _route() -> void:
	stage = "corridor"
	Input.action_press("move_forward")
	for tick in 235:
		await physics_frame
		if room.player.position.z >= 0.0:
			stage = "lab_entry"
	Input.action_release("move_forward")
	await frames(14)
	check(room.player.position.z > 0.1, "TPS route reaches the laboratory")
	stage = "lab_sweep"
	var camera_base: Node3D = room.player.player_input.camera_base
	for tick in 300:
		camera_base.rotation.y = TAU * float(tick) / 300.0
		await physics_frame


func _reset_pose() -> void:
	var spawn: Array = room.layout.markers.spawn
	room.player.position = Vector3(spawn[0], spawn[1], spawn[2])
	room.player.reset_physics_interpolation()
	room.player.player_input.camera_base.rotation.y = float(room.layout.markers.spawn_yaw)
	await frames(30)


func _record_frame() -> void:
	var now := Time.get_ticks_usec()
	if previous_frame > 0:
		var viewport := root.get_viewport_rid()
		samples.append(PackedStringArray([
			variant, stage, str(now - previous_frame),
			str(RenderingServer.viewport_get_measured_render_time_cpu(viewport)),
			str(RenderingServer.viewport_get_measured_render_time_gpu(viewport)),
			str(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			str(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			str(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		]))
	previous_frame = now


func _write_samples(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	check(file != null, "Opened sample CSV")
	if file == null:
		return
	file.store_csv_line(PackedStringArray([
		"variant", "stage", "interval_us", "cpu_ms", "gpu_ms", "draw_calls", "primitives", "video_mem",
	]))
	for row: PackedStringArray in samples:
		file.store_csv_line(row)


func _capture_pairs(output: String) -> void:
	if room.indirect_light.replacements.is_empty():
		return
	var input: Node = room.player.player_input
	for label: String in ["corridor", "island", "bay"]:
		var pose: Array = room.layout.markers.poses[label]
		var position: Array = pose[0]
		room.player.position = Vector3(position[0], position[1], position[2])
		room.player.reset_physics_interpolation()
		input.camera_base.rotation.y = float(pose[1])
		input.camera_rot.rotation.x = float(pose[2])
		await frames(25)
		paused = true
		room.set_indirect_light(false)
		await RenderingServer.frame_post_draw
		var baseline := root.get_texture().get_image()
		room.set_indirect_light(true)
		await RenderingServer.frame_post_draw
		var preview := root.get_texture().get_image()
		paused = false
		check(baseline.save_png(output.path_join(label + "_baseline.png")) == OK,
			"Saved baseline of " + label)
		check(preview.save_png(output.path_join(label + "_indirect.png")) == OK,
			"Saved indirect-light preview of " + label)
