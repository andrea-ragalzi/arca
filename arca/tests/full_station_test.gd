extends "res://arca/tests/mission_test.gd"


func run() -> void:
	change_scene_to_file("res://arca/ui/title_screen.tscn")
	await frames(6)
	var station := current_scene.find_child("FullStation") as Button
	check(station != null, "Title exposes the full mission alongside New Game")
	if station != null:
		station.pressed.emit()
		await frames(12)
		room = current_scene
		check(room.scene_file_path == "res://arca/full_station.tscn", "Full Station loads the continuous mission")
		check(room.get_node_or_null("Station") != null, "Full Station contains the new wings")
		check(not room.has_node("ExitLift/Dressing/EvacuationCarriage"),
			"The working L1 replaces the static carriage that blocks the TPS view")
		check(not room.power_restored and not room.lift_gate.slider.is_open,
			"Full Station begins at the cold Sector B entry")
		await lifecycle()
		await animal_routes()
		room.stop_audio()
		room.queue_free()
		room = null
		await frames(3)
	await process_frame
	OS.delay_msec(200)
	print("FULL STATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func lifecycle() -> void:
	room.stop_all_predators()
	await move_player(Vector3(0.96, 0.0, 41.4))
	await press_e()
	check(not room.habitation_open and not room.wings_cleared(), "Cold D1 refuses to open")
	await move_player(Vector3(0.91, 0.0, 60.94))
	await press_e()
	check(room.l1.stop == 0 and not room.l1.moving, "L1 cannot bypass the cold progression")
	await move_player(Vector3(-8.8, 0, -3.8))
	await frames(75)
	check(room.extract_played[0], "V1 triggers in the pump recess")
	await approach_fuse()
	await press_e()
	await move_player(Vector3(-8.8, 0, 5.1))
	await press_e()
	await frames(70)
	await move_player(Vector3(0, 0, 41.4))
	await frames(80)
	await open_lift_for_exit_fixture()
	await move_player(Vector3(0, 0, 50.9))
	await frames(80)
	check(room.wings_cleared() and not room.plant_online and not room.refuge_open,
		"Sector B and EX-07 clear the wings, leaving independent systems in standby")
	await move_player(Vector3(-15.2, 0, 56.7))
	var space: PhysicsDirectSpaceState3D = room.get_world_3d().direct_space_state
	var front := PhysicsRayQueryParameters3D.create(Vector3(-11.6, 1.15, 56.7), Vector3(-14.0, 1.15, 56.7), 1)
	var rear := PhysicsRayQueryParameters3D.create(front.to, front.from, 1)
	check(space.intersect_ray(front).get("collider") == room.get_node("ExitLift/Shell/FreightBulkhead"),
		"The original B-04 collider blocks the front of D2 after the fuse")
	check(not space.intersect_ray(rear).is_empty(), "D2 is still structural from the Q transfer side")
	await move_player(Vector3(-14.3, 0, 56.7))
	await press_e()
	check(room.hud.get_node("Frame/Notice").text.contains("Faulted and sealed"), "The rear D2 panel reports the fault")
	await move_player(Vector3(0.96, 0.0, 41.4))
	await press_e()
	await frames(38)
	check(room.habitation_open and room.services.get_node("HabitationInner").is_open,
		"D1 opens both leaves from the ordinary interaction")
	await move_player(Vector3(-8, -5.4, 34.9))
	await press_e()
	check(not room.portal_open, "T-02 refuses isolation release on standby")
	await move_player(Vector3(23.97, -5.4, 38))
	await press_e()
	check(room.plant_online, "The plant distribution command reactivates the auxiliary feed")
	await move_player(Vector3(-8, -5.4, 34.9))
	await press_e()
	await frames(38)
	check(room.portal_open and room.services.get_node("PortalReturn").is_open,
		"The T-02 command releases both physical routes into T-04")
	await move_player(Vector3(34.6, 0.0, 34.8))
	await press_e()
	await frames(38)
	check(room.refuge_open and room.services.get_node("Refuge").is_open, "The H-01 panel opens P-01")
	await move_player(Vector3(8.2, 0.0, 40.8))
	await frames(30)
	check(room.v4_played, "V4 begins after auxiliary reactivation on the public approach")
	room.set_paused(true)
	var cue_time: float = room.v4_elapsed
	await frames(30)
	check(is_equal_approx(room.v4_elapsed, cue_time), "Pause freezes the V4 cue")
	room.set_paused(false)
	await frames(320)
	var runner: CharacterBody3D = room.extractor.get_node("Troodon")
	check(not runner.is_physics_processing() and not runner.blocked, "V4 moves the real duct actor out and back")
	await move_player(Vector3(-17.45, 0.0, 45.7))
	await press_e()
	await frames(36)
	check(&"Q-03" in room.released_pens and room.services.get_node("Gate-Q-03").is_open,
		"The staff reader releases the physical pen gate")
	await move_player(Vector3(0.9, 0.0, 59.35))
	check(not room.l1.request(room.player, 1), "An occupied threshold refuses the lift command")
	await move_player(Vector3(0.91, 0.0, 60.94))
	await press_e()
	await move_player(Vector3(0.9, 0.0, 59.39))
	await frames(55)
	check(room.l1.stop == 0 and not room.l1.moving and room.l1.doors[0].is_open,
		"A body entering during closure reopens the landing doors")

	await move_player(Vector3(0.91, 0.0, 60.94))
	await press_e()
	check(room.l1.moving and not room.mission_complete, "L1 boards without ending the full mission")
	await frames(80)
	room.set_paused(true)
	var car_height: float = room.l1.car.position.y
	await frames(35)
	check(is_equal_approx(room.l1.car.position.y, car_height), "Pause freezes the lift journey")
	room.set_paused(false)
	await frames(200)
	check(room.l1.stop == 1 and absf(room.player.global_position.y - 5.4) < 0.14,
		"Regina rides the physical platform to +5.40 m")
	var camera: Camera3D = room.player.player_input.camera_camera
	check((camera.cull_mask & room.INTERIOR_DRESSING_LAYER) == 0,
		"The L1 upper cab preserves the surface render mask")
	await press_e()
	await frames(280)
	check(room.l1.stop == 0 and (camera.cull_mask & room.INTERIOR_DRESSING_LAYER) != 0,
		"L1 restores the indoor dressing at the low arrival")
	await press_e()
	await frames(280)
	await move_player(Vector3(13.95, -5.4, 42.5))
	await press_e()
	check(ArcaCheckpoint.snapshot.has("station"), "The plant checkpoint stores station state")
	room.player.health_component.take_damage(100)
	await frames(4)
	room.retry_from_checkpoint()
	await frames(16)
	room = current_scene
	check(room.habitation_open and room.plant_online and room.portal_open and room.refuge_open,
		"Retry restores the four access and power states")
	check(&"Q-03" in room.released_pens and room.services.get_node("Gate-Q-03").is_open,
		"Retry restores the staff gate release")
	check(room.l1.stop == 1 and room.l2.stop == 0 and room.v4_played and room.v4_elapsed < 0,
		"Retry restores both cabs and does not replay the completed V4 cue")
	check(absf(room.player.global_position.y + 5.4) < 0.14 and room.player.health_component.current > 0,
		"Retry arrives on the saved plant floor alive")


func animal_routes() -> void:
	var troodon: CharacterBody3D = room.extractor.get_node("Troodon")
	troodon.speed = 8.0
	for id: String in ["Trunk", "N2", "N1-STAFF", "V4"]:
		var waypoints: PackedVector3Array = room.animal_route(id)
		var reverse := waypoints.duplicate()
		reverse.reverse()
		reverse.remove_at(0)
		waypoints.append_array(reverse)
		troodon.follow(waypoints)
		for frame: int in 1800:
			if not troodon.is_physics_processing():
				break
			await frames(1)
		check(not troodon.blocked and not troodon.is_physics_processing()
			and troodon.global_position.distance_to(waypoints[0]) < 0.03,
			"Troodon body clears %s in both directions and turns at the end (%s)" % [id, troodon.global_position])
