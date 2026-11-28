extends "res://arca/tools/review_station_lighting.gd"
## PERF-01 profiler for the first turn into the B-01 fuse corridor.
## Rendered process only. Usage after --:
##   ABSOLUTE_OUTPUT_DIR mission|full RUNS warmup|nowarmup
## Every frame of the maintenance leg is written to frames-<run>.csv with the
## interval, the viewport CPU/GPU render time, the draw and object counts, the
## script process/physics time and the resource/texture counters. Intervals over
## 20 ms are also printed with their position and camera yaw.

const SPIKE_US := 20000
const FUSE_TURN := Vector3(9.4, 0.05, -9.5)

var scene_mode := "mission"
var keep_warmup := true
var rows: PackedStringArray = []
var warmup_draws: PackedInt32Array = []
var viewport_rid: RID
var warmup_start := 0
var warmup_frames := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4 or args[1] not in ["mission", "full"] or not args[2].is_valid_int() \
			or args[3] not in ["warmup", "nowarmup"] or DisplayServer.get_name() == "headless":
		printerr("Pass OUTPUT_DIR mission|full RUNS warmup|nowarmup after -- in a rendered process.")
		quit(2)
		return
	output = args[0]
	scene_mode = args[1]
	keep_warmup = args[3] == "warmup"
	DirAccess.make_dir_recursive_absolute(output)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.scaling_3d_scale = 1.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	viewport_rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
	await process_frame
	print("PERF01 DEVICE: ", RenderingServer.get_current_rendering_method(), " | ",
		RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_video_adapter_api_version(),
		" | viewport ", root.get_texture().get_size(), " | scene ", scene_mode, " | warmup ", keep_warmup)
	for run_number in range(1, int(args[2]) + 1):
		await profile_run(run_number)
	print("STATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func profile_run(run_number: int) -> void:
	stage = "T0-spawn"
	rows.clear()
	warmup_draws.clear()
	previous_frame = 0
	change_scene_to_file("res://arca/ui/title_screen.tscn")
	await scene_changed
	await RenderingServer.frame_post_draw
	RenderingServer.frame_post_draw.connect(record_frame)
	var load_start := Time.get_ticks_usec()
	var button := "%FullStation" if scene_mode == "full" else "%NewGame"
	current_scene.get_node(button).pressed.emit()
	await scene_changed
	room = current_scene
	print("PERF01 RUN %d: scene %s loaded in %.1f ms" % [run_number, room.scene_file_path,
		(Time.get_ticks_usec() - load_start) / 1000.0])
	if not keep_warmup:
		for node: Node in room.get_children():
			if node is ArcaRenderWarmup:
				node.free()
		room.player.player_input.camera_camera.current = true
	await wait_for_render_warmup()
	await frames(15)
	room.stop_all_predators()
	stage = "T1-maintenance"
	await walk_leg([FUSE_TURN, Vector3(9.4, 0.05, 4.5), Vector3(9.4, 0.05, 8.8), FUSE_APPROACH])
	await press_e()
	await walk_leg([Vector3(9.4, 0.05, 8.8), Vector3(9.4, 0.05, 4.5), FUSE_TURN,
		Vector3(1, 0.05, -9.5), Vector3(-8.8, 0.05, -6), Vector3(-8.8, 0.05, 5.1)])
	if OS.get_environment("PERF01_SPLIT") == "1":
		await split_power_restore()
	await press_e()
	check(room.power_restored, "Power restored in run %d" % run_number)
	RenderingServer.frame_post_draw.disconnect(record_frame)
	var file := FileAccess.open(output.path_join("frames-%d.csv" % run_number), FileAccess.WRITE)
	file.store_line("stage,interval_us,cpu_ms,gpu_ms,setup_ms,draws,objects,primitives,process_ms,physics_ms,"
		+ "resources,objects_total,texture_mb,buffer_mb,x,z,yaw,warmup")
	for row: String in rows:
		file.store_line(row)
	file.close()
	print("PERF01 RUN %d: warmup %d frames" % [run_number, warmup_draws.size()])
	paused = false
	room.stop_audio()
	current_scene = null
	room.queue_free()
	await process_frame
	await create_timer(0.3).timeout


func record_frame() -> void:
	var now := Time.get_ticks_usec()
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var in_warmup := false
	if is_instance_valid(room) and room.is_inside_tree():
		for node: Node in room.get_children():
			if node is ArcaRenderWarmup and not node.is_queued_for_deletion():
				warmup_draws.append(draws)
				in_warmup = true
	if previous_frame > 0 and is_instance_valid(room) and room.is_inside_tree() and room.player != null:
		var interval := now - previous_frame
		var pos: Vector3 = room.player.global_position
		var yaw: float = room.player.player_input.camera_base.global_rotation.y
		rows.append(("%s,%d,%.3f,%.3f,%.3f,%d,%d,%d,%.3f,%.3f,%d,%d,%.1f,%.1f,%.2f,%.2f,%.3f" % [stage, interval,
			RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid),
			RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid),
			RenderingServer.get_frame_setup_time_cpu(), draws,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
			int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
			pos.x, pos.z, yaw]) + (",1" if in_warmup else ",0"))
		if interval > SPIKE_US and not in_warmup:
			print("PERF01 SPIKE stage=%s frame_ms=%.2f gpu_ms=%.2f cpu_ms=%.2f draws=%d pos=(%.2f, %.2f) yaw=%.2f" % [
				stage, interval / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid),
				RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid), draws, pos.x, pos.z, yaw])
	previous_frame = now


## Apply the visible parts of power restoration one at a time before the real
## panel press, and print the longest interval after each step.
func split_power_restore() -> void:
	var steps := {
		"hud-notice": func(): room._notify("POWER RESTORED - containment failure! Watch the marked service hatch."),
		"door-open": func(): room.door.open(),
		"powered-look": func(): room._warmup_powered_look(true),
		"alarm-sound": func(): room.mission_audio.get_node("Alarm").play(),
	}
	for label: String in steps:
		var before := rows.size()
		steps[label].call()
		await frames(40)
		var worst := 0
		for index in range(before, rows.size()):
			worst = maxi(worst, int(rows[index].get_slice(",", 1)))
		print("PERF01 SPLIT %s worst_ms=%.2f" % [label, worst / 1000.0])
