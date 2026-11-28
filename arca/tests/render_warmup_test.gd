extends "res://arca/tests/mission_test.gd"
## PERF-01: the loading shader warmup must leave the mission exactly as it found it.

func run() -> void:
	await reset_mission()
	var probes: PackedVector3Array = room.render_warmup_probes()
	check(probes.size() >= 16, "The mission declares Sector B warmup probes")
	probes.append(Vector3.ONE)
	check(room.render_warmup_probes().size() == probes.size() - 1,
		"Changing a returned probe list leaves the mission constant untouched")
	var actors: Array[Node3D] = room.render_warmup_actors()
	check(actors.has(room.player) and actors.size() == room.get_predators().size() + 1,
		"Regina and every live predator join the warmup")
	await state_restore_checks()
	await sequence_checks(false)
	await sequence_checks(true)
	await full_station_checks()
	print("RENDER WARMUP RESULT: %d checks, %d failures" % [checks, failures])
	room.stop_audio()
	current_scene = null
	room.queue_free()
	await process_frame
	OS.delay_msec(200)
	quit(0 if failures == 0 else 1)


func powered_fixtures_visible() -> Array[bool]:
	var result: Array[bool] = []
	for fixture: Node in get_nodes_in_group(&"arca_sector_b_powered"):
		if room.is_ancestor_of(fixture):
			result.append(fixture.visible)
	return result


func state_restore_checks() -> void:
	var before := powered_fixtures_visible()
	check(not before.is_empty() and not before.has(true), "Sector B starts on the unpowered circuit")
	room._warmup_powered_look(true)
	check(not powered_fixtures_visible().has(false) and room.get_node("AlarmLight").visible,
		"The powered warmup look shows the restored circuit and alarm")
	room._warmup_powered_look(false)
	check(powered_fixtures_visible() == before and not room.get_node("AlarmLight").visible
		and not room.get_node("BreachWarning").visible and not room.power_restored,
		"Restoring the warmup look returns the arrival circuit without restoring power")


## Run the real view sequence in this headless process and check that the
## camera, actors, pause and power state come back. With pause_midway the
## player opens the pause menu while the cover is up.
func sequence_checks(pause_midway: bool) -> void:
	await reset_mission()
	await move_player(Vector3(-2.0, 0.05, -4.0))
	var camera: Camera3D = get_root().get_viewport().get_camera_3d()
	var player_start: Transform3D = room.player.global_transform
	var predator: ArcaRaptor = room.get_predators()[0]
	var predator_start: Transform3D = predator.global_transform
	var clock: float = room.mission_seconds
	var warmup := ArcaRenderWarmup.new()
	warmup.run_headless = true
	room.add_child(warmup)
	var views := warmup.view_count()
	check(views > 16 * 8, "The warmup sweeps every probe in each power state (%d views)" % views)
	check(paused and get_root().get_viewport().get_camera_3d() != camera, "The cover pauses the tree and swaps the camera")
	var covered_clock := clock
	var covered_frames := 0
	for frame in 20:
		await process_frame
		covered_frames += 1
	check(not room.player.global_transform.is_equal_approx(player_start), "Regina is staged in front of a probe")
	if pause_midway:
		room.set_paused(true)
	while is_instance_valid(warmup) and not warmup.is_queued_for_deletion():
		if paused:
			covered_clock = room.mission_seconds
			covered_frames += 1
		await process_frame
	check(covered_frames >= views - 1 and covered_clock == clock,
		"The mission clock does not advance under the cover (%d covered frames)" % covered_frames)
	check(room.player.global_transform.is_equal_approx(player_start)
		and predator.global_transform.is_equal_approx(predator_start), "Regina and the predators return to their transforms")
	check(get_root().get_viewport().get_camera_3d() == camera, "The TPS camera is current again")
	check(not powered_fixtures_visible().has(true) and not room.power_restored, "The arrival circuit is restored")
	if pause_midway:
		check(paused and room.paused, "A pause requested under the cover survives the warmup")
		room.set_paused(false)
	else:
		check(not paused, "The tree resumes after the warmup")


func full_station_checks() -> void:
	room.stop_audio()
	room.queue_free()
	await process_frame
	var station: Node = load("res://arca/full_station.tscn").instantiate()
	get_root().add_child(station)
	room = station
	current_scene = station
	await frames(10)
	check(station.render_warmup_wide_probes().size() >= 40, "The full station adds wing probes")
	var states: Array = station.render_warmup_states()
	check(states.size() == 2, "The full station adds the late plant look after the Sector B look")
	var late: Array[bool] = []
	states[1].apply.call(true)
	for fixture: Node in get_nodes_in_group(&"arca_plant_late"):
		if station.is_ancestor_of(fixture):
			late.append(fixture.visible)
	states[1].apply.call(false)
	var restored := true
	for fixture: Node in get_nodes_in_group(&"arca_plant_late"):
		if station.is_ancestor_of(fixture):
			restored = restored and not fixture.visible
	check(not late.is_empty() and not late.has(false) and restored and not station.plant_online,
		"The late plant look is shown for the warmup and returned to the offline plant")
