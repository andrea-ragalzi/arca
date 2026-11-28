extends "res://arca/tests/mission_test.gd"


func run() -> void:
	await reset_mission()
	check(not entry_strip_active(), "The security entry strip starts on the unpowered circuit")
	await move_player(Vector3(-8.6, 0.05, -3.75))
	await frames(4)
	check(room.extract_active == 0 and room.extract_next == 1, "Approaching P-02 starts at the V1 grille")
	room.set_paused(true)
	var timer: float = room.extract_elapsed
	await frames(24)
	check(room.extract_elapsed == timer and room.extract_next == 1, "Pause freezes the extract cue sequence")
	room.set_paused(false)
	await frames(75)
	check(room.extract_active == -1 and room.extract_played[0], "The V1 sequence finishes and stays quiet in range")
	await extract_lifecycle_checks()
	var terminal := room.get_node_or_null("ControlOffice/CheckpointTerminal") as Node3D
	check(terminal != null, "The office contains a working checkpoint terminal")
	if terminal != null:
		await retry_checks(terminal)
	print("CHECKPOINT RESULT: %d checks, %d failures" % [checks, failures])
	room.stop_audio()
	current_scene = null
	room.queue_free()
	await process_frame
	OS.delay_msec(200)
	quit(0 if failures == 0 else 1)


func extract_lifecycle_checks() -> void:
	await reset_mission()
	await move_player(Vector3(-8.6, 0.05, -3.75))
	var cues: Node = room.extract_chases[0].get_node("Cues")
	var first := cues.get_child(0) as AudioStreamPlayer3D
	check(room.extract_next == 1 and first.playing, "V1 has a pending second cue when Regina dies")
	room.player.take_damage(1000)
	await frames(40)
	check(room.extract_active == -1 and room.extract_next == 1
		and cues.get_children().all(func(cue: AudioStreamPlayer3D) -> bool: return not cue.playing),
		"Death stops the active sound and cancels pending EX-07 cues")

	await reset_mission()
	await move_player(Vector3(-8.6, 0.05, -3.75))
	check(room.extract_next == 1, "V1 can trigger again after a restart")
	await reset_mission()
	check(room.extract_active == -1 and room.extract_next == 0 and not room.extract_played.has(true),
		"Restart during V1 clears the pending cues and all one-shot flags")


func retry_checks(terminal: Node3D) -> void:
	await approach_fuse()
	await press_e()
	await move_player(Vector3(-8.8, 0.05, 5.1))
	await press_e()
	await frames(90)
	check(entry_strip_active(), "Restoring Sector B powers the security entry fixture")
	check(reader_state() == "LOCKED", "The B-02 reader shows LOCKED before the keycard")
	await move_player(Vector3(0, 0.05, 40.0))
	await frames(33)
	check(room.extract_active == 1 and room.extract_next == 2, "The security cue crosses above the locked gate")
	await open_lift_for_exit_fixture()
	check(reader_state() == "CLEARED", "The B-02 reader shows CLEARED once the gate opens")
	room.enemy.health_component.current = 1
	room.enemy.hit()
	room.player.take_damage(80)
	var medkit := room.get_node("ControlOffice/MedkitPickup") as Node3D
	await move_player(medkit.global_position + Vector3(-1, -0.05, 0))
	await press_e()
	check(room.player.health_component.current == 60 and not is_instance_valid(medkit),
		"The office medkit heals Regina by 40 HP before saving")
	room.player.ammo_component.magazine = 7
	room.player.ammo_component.reserve = 9
	room.add_key_item(&"override_card")
	var checkpoint_position := terminal.global_position
	await move_player(checkpoint_position + Vector3(1, 0.05, 0))
	await press_e()
	check(room.hud.get_node("Frame/Notice").text.contains("CHECKPOINT SAVED"), "E records the checkpoint")
	var saved_clock: float = room.mission_seconds
	room.player.ammo_component.magazine = 2
	room.player.ammo_component.reserve = 1
	room.consume_key_item(&"override_card")
	await frames(60)
	room.player.take_damage(1000)
	var retry := room.hud.get_node("Frame/Modal/Center/Panel/Margin/VBox/Retry") as Button
	check(retry.visible, "The death modal offers a checkpoint retry")
	retry.pressed.emit()
	await frames(12)
	room = current_scene
	check(room.player.global_position.distance_to(checkpoint_position) < 0.3,
		"Retry places Regina at the checkpoint")
	check(room.player.health_component.current == 60 and room.player.ammo_component.magazine == 7
		and room.player.ammo_component.reserve == 9, "Retry restores health and ammunition")
	check(room.has_key_item(&"override_card") and not room.has_fuse and room.power_restored and room.panel.is_powered,
		"Retry restores the captured inventory and panel state")
	var gate_ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 42.6), Vector3(0, 1, 45), 1)
	var space: PhysicsDirectSpaceState3D = room.get_world_3d().direct_space_state
	check(room.door.is_open and room.lift_gate.slider.is_open and room.ambush_phase == room.AmbushPhase.CANCELLED
		and gate_hit().is_empty() and space.intersect_ray(gate_ray).is_empty(),
		"Retry restores both open doors, their collision and the completed hatch")
	check(entry_strip_active(), "Retry restores the switched security circuit")
	check(reader_state() == "CLEARED", "Retry restores the cleared B-02 reader with the open gate")
	check(not is_instance_valid(room.fuse) and not is_instance_valid(room.enemy) and room.get_mission_summary()["kills"] == 1,
		"Consumed pickups and killed predators are absent after retry")
	check(not room.has_node("ControlOffice/MedkitPickup"), "Retry does not restore the used office medkit")
	check(room.mission_seconds >= saved_clock - 0.1 and room.mission_seconds < saved_clock + 0.5,
		"Retry continues the mission clock from the saved time")
	await frames(60)
	room.player.take_damage(1000)
	check(room.hud.get_node("Frame/Modal/Center/Panel/Margin/VBox/Retry").visible
		and room.hud.modal_title.text == "SIGNAL LOST",
		"The same checkpoint remains available on a later death, even after the primary predator is gone")
	await reset_mission()
	check(not room.power_restored and not room.door.is_open and not room.lift_gate.slider.is_open
		and is_instance_valid(room.fuse) and is_instance_valid(room.enemy) and room.key_items.is_empty(),
		"Full restart reloads a pristine mission")
	check(reader_state() == "LOCKED", "Full restart relocks the B-02 reader")
	room.player.take_damage(1000)
	check(not room.hud.get_node("Frame/Modal/Center/Panel/Margin/VBox/Retry").visible,
		"Full restart discards the previous checkpoint")


func reader_state() -> String:
	return (room.get_node("SecurityCorridor/Dressing/LiftGateReader/ReaderState") as Label3D).text


func entry_strip_active() -> bool:
	var strip: bool = room.get_node("SecurityCorridor/Dressing/PoweredEntryStrip").visible
	var airlock: bool = room.get_node("MaintenanceDressing/MaintenanceWorkLights/AirlockPowered").visible
	var standby: bool = room.get_node("MaintenanceDressing/MaintenanceWorkLights/AirlockStandby").visible
	check(strip == airlock and airlock != standby, "Sector B airlock and security fixtures share one circuit state")
	return strip
