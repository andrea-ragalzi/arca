extends "res://arca/tests/route_test.gd"
## Ordinary-input station and Sector B release walkthroughs, based on the S2-15 driver.
## Run after -- with an output directory and optionally --historic, --capture or --runs=N.

## Skirt the sleeper on the north side of the B-03 bore (it wakes within 2.5 m).
const RECESS_EAST := Vector3(-2.0, 0, 26.25)
const RECESS_WEST := Vector3(-7.1, 0, 26.25)

var out: String
func reader_text() -> String:
	return room.get_node("SecurityCorridor/Dressing/LiftGateReader/ReaderState").text

var sleeper_state := -1

func log_cue() -> void:
	var sleeper: ArcaRaptor = room.get_node("SecurityCorridor/SleepingRaptor")
	if sleeper.state != sleeper_state:
		sleeper_state = sleeper.state
		print("SLEEPER state=", ArcaRaptor.State.keys()[sleeper.state], " at ", sleeper.global_position,
			" player=", room.player.global_position, " d=", sleeper.global_position.distance_to(room.player.global_position))
	var index: int = room.extract_active
	if index < 0:
		last_step = -1
	elif room.extract_next != last_step:
		last_step = room.extract_next
		print("EX-07 V", index + 1, " step=", last_step, " audio_t=", Time.get_ticks_msec(),
			" pos=", room.player.position)

func key_event(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func key(code: Key) -> void:
	key_event(code, true)
	await frames(2)
	key_event(code, false)
	await frames(2)


func click_button(button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.global_position = event.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	Input.parse_input_event(event)
	await frames(3)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	await frames(3)

func look(yaw: float) -> void:
	var motion := InputEventMouseMotion.new()
	var current: float = room.player.player_input.camera_base.rotation.y
	motion.screen_relative = Vector2(-angle_difference(current, yaw) / 0.001, 0)
	Input.parse_input_event(motion)
	Input.flush_buffered_events()

func leg(points: Array[Vector3]) -> void:
	for target: Vector3 in points:
		key_event(KEY_W, true)
		for tick: int in range(740):
			var offset: Vector3 = target - room.player.position
			offset.y = 0
			if offset.length() < 0.32 or room.mission_complete or room.player.health_component.current <= 0:
				break
			look(atan2(offset.x, offset.z))
			await physics_frame
		key_event(KEY_W, false)
		await frames(4)
		assert_waypoint(target)
		print("TPS waypoint ", target, " actual=", room.player.position, " HP=", room.player.health_component.current)
## Turn the camera through a full circle with mouse motion, about 3 s.
func sweep() -> void:
	for frame: int in 180:
		var motion := InputEventMouseMotion.new()
		motion.screen_relative = Vector2(TAU / 180.0 / 0.001, 0)
		Input.parse_input_event(motion)
		await physics_frame
	await frames(20)

var recorder: AudioEffectRecord
var last_step := -1
var run_index := 0
var active_stage := 0
var stages := PackedStringArray(["T0"])
var labels := PackedInt32Array()
var intervals := PackedInt32Array()
var previous_usec := 0
var start_usec := 0
var capture := false
var historic := false
var geometry_only := false


func run() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		printerr("Pass an output directory after --.")
		quit(2)
		return
	out = arguments[0]
	DirAccess.make_dir_recursive_absolute(out)
	historic = "--historic" in arguments
	capture = "--capture" in arguments
	geometry_only = "--geometry" in arguments
	var runs := 1
	for argument: String in arguments:
		if argument.begins_with("--runs="):
			runs = maxi(int(argument.get_slice("=", 1)), 1)
	ArcaPerformanceOverlay.apply_command_line()
	start_usec = Time.get_ticks_usec()
	print("DEVICE ", RenderingServer.get_video_adapter_name(), " / ", RenderingServer.get_video_adapter_api_version(),
		" viewport=", root.size, " cap=", Engine.max_fps, " start_usec=", start_usec)
	if capture:
		start_capture()
	RenderingServer.frame_post_draw.connect(record_interval)
	for index: int in runs:
		run_index = index
		set_stage("T0")
		change_scene_to_file("res://arca/ui/title_screen.tscn")
		await scene_changed
		await frames(16 if not capture else 180)
		var title := current_scene
		var action := title.find_child("NewGame" if historic else "FullStation") as Button
		if not historic:
			await key(KEY_DOWN)
		if not action.has_focus():
			# Exercise the real button using translated viewport coordinates if
			# the host window manager suppresses keyboard focus traversal.
			await click_button(action)
		else:
			await key(KEY_ENTER)
		for wait_frame: int in 120:
			if current_scene != title and current_scene != null:
				break
			await frames(1)
		room = current_scene
		var path := "" if room == null else room.scene_file_path
		check(path.ends_with("mission_room.tscn" if historic else "full_station.tscn"),
			"Input starts the selected mission through the real title (%s)" % path)
		if failures:
			break
		await wait_for_render_warmup()
		await frames(60)
		physics_frame.connect(log_cue)
		if geometry_only:
			room.stop_all_predators()
		await sector_b()
		if not historic:
			await full_route()
		physics_frame.disconnect(log_cue)
		print("ROUTE END run=", index + 1, " HP=", room.player.health_component.current,
			" shots=", room.shots_fired, " kills=", room.predators_killed)
		room.stop_audio()
		paused = false
		if not capture:
			write_intervals()
			previous_usec = 0
		if failures:
			break
	await flush_evidence()


func sector_b() -> void:
	set_stage("B-01")
	await still("B-01", 1.10)
	await leg([Vector3(0, 0, 8), Vector3(0, 0, 10.0)])
	await key(KEY_E)
	check(not room.power_restored and not room.door.is_open, "B-01-B-02 denies entry before the fuse")
	await still("B-AIRLOCK-cold", 0)
	await leg([Vector3(1, 0, -9.5)])
	set_stage("B-01-FUSE")
	await leg([Vector3(9.4, 0, -9.5), Vector3(9.4, 0, 8.8), FUSE_APPROACH])
	await still("B-01-FUSE", -PI / 2)
	await key(KEY_E)
	check(room.has_fuse, "E collects the concealed fuse")
	await leg([Vector3(9.4, 0, 8.8), Vector3(9.4, 0, -9.5), Vector3(1, 0, -9.5)])
	set_stage("B-01")
	await leg([Vector3(-8.8, 0, -6)])
	await still("V1", 0, 0.14)
	await leg([Vector3(-8.8, 0, 5.1)])
	await key(KEY_E)
	check(room.power_restored and not room.has_fuse, "E returns and installs the fuse")
	await still("B-01-panel", -PI / 2)
	await leg([Vector3(-8.8, 0, 7.6), Vector3(-1, 0, 7.6), Vector3(0, 0, 9.9),Vector3(0, 0, 17.2)])
	check(room.door.is_open, "The powered vestibule physically opens")
	await still("B-01-B-02", 0)
	set_stage("B-02")
	var office: Node3D = room.get_node("ControlOffice")
	var entry := Vector3(0, 0, 25.2)
	var reader := Vector3(0, 0, 42.6)
	var desk := office.to_global(Vector3(5.2, 0, 7.35))
	var office_corner := office.to_global(Vector3(5.2, 0, 1.6))
	# Enter the office before the reader run to break line of sight to the hatch.
	await leg([entry, RECESS_EAST])
	await still("N2", -1.02, 0.23)
	set_stage("B-03")
	await leg([RECESS_WEST, office_corner, desk])
	await still("B-03", -PI / 2)
	await key(KEY_E)
	check(room.has_key_item(&"keycard"), "E obtains the keycard from B-03")
	await leg([office_corner, RECESS_WEST, RECESS_EAST])
	set_stage("B-02")
	await leg([entry, reader])
	check(not room.lift_gate.slider.is_open and reader_text() == "LOCKED", "The reader requires badge presentation")
	await still("B-02", 0)
	await still("V2", -1.61)
	await key(KEY_E)
	set_stage("B-04")
	await leg([Vector3(0, 0, 46.5),Vector3(0, 0, 51.7)])
	check(room.extract_played == [true,true,true], "V1 through V3 fire on the ordinary route")
	await still("B-04", 0)
	await still("V3", -1.27, 0.11)
	check(not room.get_node("ExitLift/Shell/FreightBulkhead/Collision").disabled, "D2 remains physically sealed")
	if historic:
		await still("B-04-MERCI", -1.15)
		await leg([EXIT_APPROACH])
		check(room.mission_complete and room.hud.modal_title.text == "DEMO COMPLETE", "Historical cabin completes Sector B")
		await still("DEMO-COMPLETE", 0)
		return
	await leg([Vector3(-2.8, 0, 56.2)])
	await still("B-04-MERCI", -PI / 2)
	if geometry_only:
		await leg([Vector3(-5.7, 0, 56.2), Vector3(-8.2, 0, 56.3), Vector3(-5.7, 0, 56.2), Vector3(-2.8, 0, 56.2)])
	await leg([Vector3(0, 0, 51.7),Vector3(0, 0, 43.9),Vector3(0.95, 0, 41.45)])


func full_route() -> void:
	set_stage("H")
	await key(KEY_E)
	check(room.habitation_open, "E unlocks the two D1 doors after Sector B")
	await frames(38)
	await leg([Vector3(0.9, 0, 40.8),Vector3(8.2, 0, 40.8)])
	await still("D1", PI / 2)
	await leg([Vector3(15, 0, 40.8), Vector3(15, 0, 33)])
	await still("H-00", PI / 2)
	await leg([Vector3(19.3, 0, 33)])
	await still("H-01", PI / 2)
	await leg([Vector3(34.6, 0, 33),Vector3(34.65, 0, 34.75)])
	await still("H-01-action", PI / 2)
	await key(KEY_E)
	check(room.refuge_open, "The ward command releases P-01")
	await frames(38)
	set_stage("P-01")
	await leg([Vector3(34.55, 0, 33),Vector3(38, 0, 33),Vector3(43, 0, 34.5)])
	await still("P-01", 0)
	await still("P-01-inspection", 2.62)
	await leg([Vector3(38, 0, 33),Vector3(34.5, 0, 33),Vector3(15, 0, 33)])
	set_stage("H")
	await leg([Vector3(15, 0, 23),Vector3(19, 0, 23)])
	await still("H-03", PI / 2)
	await leg([Vector3(38.2, 0, 23),Vector3(43.8, 0, 23)])
	await still("H-07", 0)
	await leg([Vector3(38, 0, 23),Vector3(15, 0, 23),Vector3(15, 0, 15),Vector3(19.3, 0, 15)])
	await still("H-04", PI / 4)
	await leg([Vector3(24.5, 0, 14.5),Vector3(29.4, 0, 14.5)])
	await still("H-06", 0)
	await leg([Vector3(24.3, 0, 14.5),Vector3(19, 0, 15),Vector3(15, 0, 15), Vector3(15, 0, 6.5),Vector3(20.5, 0, 6.5)])
	await still("H-05", PI / 2)
	await leg([Vector3(15, 0, 6.5),Vector3(15, 0, 45),Vector3(21, 0, 45)])
	await still("H-02", PI / 4)
	await leg([Vector3(15, 0, 45),Vector3(15, 0, 47.3),Vector3(11.25, 0, 47.3)])
	set_stage("S2")
	await still("S2", 0)
	await leg([Vector3(11.25, -5.4, 64.4), Vector3(11.25, 0, 47.3)])
	await still("S2-return", 0)
	await leg([Vector3(11.25, -5.4, 64.4),Vector3(15.5, -5.4, 64.4),
		Vector3(15.5, -5.4, 46.8),Vector3(11.2, -5.4, 46.8)])
	set_stage("T")
	await leg([Vector3(11.2, -5.4, 40),Vector3(16, -5.4, 40)])
	await still("T-05", PI / 2)
	await leg([Vector3(23.9, -5.4, 38)])
	await key(KEY_E)
	check(room.plant_online, "The real T-05 relay switches plant and late clinic power")
	await still("T-05-action", PI / 2)
	await leg([Vector3(16, -5.4, 40),Vector3(11.2, -5.4, 40),Vector3(11.2, -5.4, 30.5),Vector3(6.6, -5.4, 30.5)])
	await still("T-02", -PI / 2)
	await leg([Vector3(6.1, -5.4, 29.2), Vector3(-8, -5.4, 29.2), Vector3(-8, -5.4, 34.95)])
	await key(KEY_E)
	check(room.portal_open, "T-02 releases portal isolation after the relay")
	await frames(38)
	await leg([Vector3(-5, -5.4, 35.9),Vector3(-5, -5.4, 39.4),Vector3(5.35, -5.4, 45.8),Vector3(5.35, -5.4, 48.6)])
	await still("T-04", -PI / 2)
	await leg([Vector3(-20.9, -5.10, 48.6)])
	await still("T-CAT", PI / 2)
	await leg([Vector3(5.35, -5.4, 48.6),Vector3(5.35, -5.4, 45.8),Vector3(11.2, -5.4, 45.8),
		Vector3(11.2, -5.4, 28),Vector3(18.3, -5.4, 28)])
	await still("T-06", PI / 2)
	await leg([Vector3(11.2, -5.4, 28),Vector3(11.2, -5.4, 15),Vector3(18.3, -5.4, 15)])
	await still("T-07", PI / 2)
	await leg([Vector3(11.2, -5.4, 15),Vector3(11.2, -5.4, 16),Vector3(5.9, -5.4, 16)])
	await still("T-01", -PI / 2)
	await leg([Vector3(11.2, -5.4, 16),Vector3(11.2, -5.4, 1.5),Vector3(5.8, -5.4, 1.5)])
	await still("T-03", -PI / 2)
	await leg([Vector3(4.2, -5.4, -1.2),Vector3(-17, -5.4, -1.2),Vector3(-23.9, -5.4, 0),Vector3(-25, -5.4, 0.7)])
	set_stage("S3")
	await still("S3", 0)
	await leg([Vector3(-25, 2.7, 23.9)])
	await still("EXT-S3", 0)
	await leg([Vector3(-25, -5.4, 0.7), Vector3(-25, 2.7, 23.9)])
	set_stage("Surface")
	await leg([Vector3(-25, 2.7, 30.5),Vector3(-46, 2.7, 30.5),Vector3(-46, 2.7, 66.5),Vector3(-34.5, 2.7, 67)])
	await still("EXT-YARD", PI)
	set_stage("L2")
	await leg([Vector3(-33.5, 2.7, 62.15)])
	await key(KEY_E)
	await frames(220)
	check(room.l2.stop == 1, "L2 responds to the independent yard call")
	await leg([Vector3(-34.5, 2.7, 60.1),Vector3(-33.52, 2.7, 59.5)])
	await still("L2-high", PI)
	await key(KEY_E)
	await frames(220)
	check(room.l2.stop == 0 and absf(room.player.position.y) < 0.14, "The L2 platform carries Regina to operations")
	await leg([Vector3(-34.5, 0, 58.6),Vector3(-34.5, 0, 56.0)])
	set_stage("Q")
	await still("Q-01", PI)
	await leg([Vector3(-34.5, 0, 55.7),Vector3(-26, 0, 55.7),Vector3(-15.5, 0, 56.65)])
	await still("Q-TRANSFER", PI / 2)
	await leg([Vector3(-14.3, 0, 56.7)])
	await key(KEY_E)
	await still("D2-rear", PI / 2)
	await leg([Vector3(-14.625, 0, 51),Vector3(-14.625, 0, 44.45)])
	await still("Q-STAFF", -PI / 2)
	await still("N1-STAFF", -1.38, 0.30)
	await leg([Vector3(-17.45, 0, 45.7)])
	await key(KEY_E)
	check(&"Q-03" in room.released_pens, "Staff panel opens pen two")
	await frames(34)
	await leg([Vector3(-18.75, 0, 45.7),Vector3(-18.75, 0, 49.2)])
	await still("Q-03", 0)
	await still("N1", 0.07, 0.31)
	await leg([Vector3(-18.75, 0, 44.45),Vector3(-23.49, 0, 45.7)])
	await key(KEY_E)
	check(&"Q-02" in room.released_pens, "Staff panel opens pen one")
	await frames(34)
	await leg([Vector3(-25, 0, 45.7),Vector3(-25, 0, 49.4)])
	await still("Q-02", 0)
	await leg([Vector3(-25, 0, 44.45),Vector3(-33.8, 0, 44.45)])
	await still("Q-04", PI)
	await leg([Vector3(-34.5, 0, 45.7),Vector3(-34.5, 0, 55.7),Vector3(-34.5, 0, 58.8),Vector3(-33.52, 0, 59.5)])
	set_stage("L2")
	await still("L2-low", 0)
	await key(KEY_E)
	await frames(220)
	check(room.l2.stop == 1 and absf(room.player.position.y - 2.7) < 0.14, "L2 returns to the yard")
	await leg([Vector3(-34.5, 2.7, 60.7),Vector3(-34.5, 2.7, 70.9)])
	set_stage("Surface")
	await leg([Vector3(-16.8, 2.7, 71),Vector3(-4.2, 5.4, 71),Vector3(0, 5.4, 71)])
	await still("EXT-TERRACE", PI)
	await leg([Vector3(33, 5.4, 71),Vector3(33, 0, 53.1)])
	set_stage("S1")
	await still("S1", PI)
	await leg([Vector3(33, 5.4, 70.5), Vector3(33, 0, 53.1), Vector3(33, 0, 48.8),Vector3(33, 0, 45),Vector3(15, 0, 45),Vector3(15, 0, 40.8),Vector3(8.2, 0, 40.8)])
	check(room.v4_played, "Late V4 triggers after returning to the clinic approach")
	await still("V4", PI, 0.34)
	await leg([Vector3(0.0, 0, 40.8),Vector3(0, 0, 51.6),Vector3(0, 0, 58.8),Vector3(0.92, 0, 60.94)])
	set_stage("L1")
	await still("L1-CAB", PI)
	await key(KEY_E)
	await frames(275)
	check(room.l1.stop == 1 and absf(room.player.position.y - 5.4) < 0.14 and not room.mission_complete,
		"L1 physically transports Regina without ending full-station mode")
	await leg([Vector3(0, 5.4, 61.7),Vector3(0, 5.4, 64.7)])
	await still("L1-lobby", PI)
	await leg([Vector3(0, 5.4, 62.95),Vector3(0.92, 5.4, 60.94)])
	await key(KEY_E)
	await frames(275)
	check(room.l1.stop == 0 and absf(room.player.position.y) < 0.14, "L1 returns to Sector B")
	await leg([Vector3(0, 0, 60),Vector3(0, 0, 58.75)])


func assert_waypoint(target: Vector3) -> void:
	if room.mission_complete and historic:
		return
	var actual: Vector3 = room.player.position
	if Vector2(target.x - actual.x, target.z - actual.z).length() < 0.85 and absf(target.y - actual.y) < 0.58:
		return
	check(false, "Blocked waypoint %s (actual %s)" % [target, actual])
	print("STATION WALKTHROUGH RESULT: %d checks, %d failures" % [checks, failures])
	quit(1)


func set_stage(id: String) -> void:
	var stage := "%d:%s" % [run_index + 1, id]
	if not stages.has(stage):
		stages.append(stage)
	active_stage = stages.find(stage)


func record_interval() -> void:
	var now := Time.get_ticks_usec()
	if previous_usec > 0:
		intervals.append(now - previous_usec)
		labels.append(active_stage)
	previous_usec = now


func still(id: String, yaw: float, pitch: float = 0.0) -> void:
	print("VIEW ", id, " usec=", Time.get_ticks_usec() - start_usec, " xyz=", room.player.global_position)
	if not capture:
		return
	look(yaw)
	pitch_camera(pitch)
	await frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id + ".png"))
	pitch_camera(0.0)



func pitch_camera(angle: float) -> void:
	var camera_rotation: Node3D = room.player.player_input.camera_rot
	var event := InputEventMouseMotion.new()
	event.screen_relative = Vector2(0, (angle - camera_rotation.rotation.x) / 0.001)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func start_capture() -> void:
	recorder = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)


func flush_evidence() -> void:
	if recorder != null and recorder.is_recording_active():
		recorder.set_recording_active(false)
		var audio := recorder.get_recording()
		if audio != null:
			audio.save_to_wav(out.path_join("full-mix.wav"))
	write_intervals()
	if is_instance_valid(room):
		if room.has_method("stop_audio"):
			room.stop_audio()
		room.queue_free()
		room = null
	paused = false
	await frames(3)
	print("STATION WALKTHROUGH RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func write_intervals() -> void:
	var csv := FileAccess.open(out.path_join("frames.csv"), FileAccess.WRITE)
	if csv != null:
		csv.store_line("run:stage,interval_usec")
		for index: int in intervals.size():
			csv.store_line("%s,%d" % [stages[labels[index]], intervals[index]])
		csv.close()
