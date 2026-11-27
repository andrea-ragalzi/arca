extends "res://arca/tests/first_playable_test.gd"

const LAB := "res://arca/sandbox/lab/visual_lab.tscn"


func run() -> void:
	change_scene_to_file(LAB)
	await scene_changed
	room = current_scene
	room.enemy.stop_combat()
	await frames(20)

	check(room.player.is_on_floor(), "Regina lands on the service corridor floor")
	check(room.enemy is ArcaRaptor, "The laboratory uses the existing animated predator")
	var navigation: NavigationRegion3D = room.get_node("NavigationRegion3D")
	check(navigation.navigation_mesh.get_polygon_count() > 0, "Lab collision produces a navigation mesh")
	var old_floor: StaticBody3D = room.get_node("Floor")
	check(old_floor.collision_layer == 0 and not old_floor.visible, "Inherited bay floor is hidden and non-solid")
	var shell := room.geometry.find_child("LabShell", true, false) as MeshInstance3D
	check(shell != null and shell.get_surface_override_material(0) is BaseMaterial3D,
		"Exported shell surfaces resolve to runtime materials")

	var start: Vector3 = room.player.position
	Input.action_press("move_forward")
	await frames(238)
	Input.action_release("move_forward")
	await frames(10)
	check(room.player.position.z > 0.1 and room.player.is_on_floor(),
		"TPS motion traverses the corridor and enters the laboratory")
	check(room.player.position.distance_to(start) > 14.0, "Traversal uses the existing root motion")
	var camera: Camera3D = room.player.player_input.camera_camera
	var view := -camera.global_basis.z
	check(view.z > 0.5, "Initial TPS view faces the laboratory")
	var original_camera := camera.global_transform
	var original_player: Transform3D = room.player.global_transform
	check(not room.indirect_light.replacements.is_empty(), "Intact lightmaps resolve for opaque surfaces")
	room.set_indirect_light(true)
	check(room.indirect_light.enabled, "The indirect lighting preview can be enabled")
	check(room.player.global_transform == original_player and camera.global_transform == original_camera,
		"Switching indirect light preserves the player and camera transforms")
	room.set_indirect_light(false)
	check(not room.indirect_light.enabled and shell.get_surface_override_material(0) is BaseMaterial3D,
		"Returning to baseline restores the original materials")
	room.set_paused(true)
	var paused_at: Vector3 = room.player.position
	Input.action_press("move_forward")
	await frames(20)
	Input.action_release("move_forward")
	check(room.player.position.is_equal_approx(paused_at), "Inherited pause freezes traversal")
	room.set_paused(false)

	room.restart_room()
	await frames(30)
	room = current_scene
	check(room.scene_file_path == LAB and room.player.position.distance_to(start) < 0.1,
		"Inherited restart reloads the lab at the corridor spawn")
	room.stop_audio()
	current_scene = null
	room.queue_free()
	await process_frame
	OS.delay_msec(200)
	print("VISUAL SANDBOX RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
