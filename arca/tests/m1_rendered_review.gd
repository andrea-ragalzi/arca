extends "res://arca/tools/station_walkthrough.gd"
## Rendered New Game review. Pass OUTPUT_DIR --historic --arca-fps-limit=0 --arca-vsync=off.

var walk_progress: Vector3
var walk_stationary := 0
var walk_longest := 0


func sector_b() -> void:
	check(root.size == Vector2i(1920, 1080), "Native 1080p window")
	await spawn_camera_sweep()
	await super.sector_b()
	if room.mission_complete and historic:
		await save_still("DEMO-COMPLETE")
		var completed_room: int = room.get_instance_id()
		key_event(KEY_BACKSPACE, true)
		for frame: int in 90:
			await process_frame
			if current_scene != null and current_scene.get_instance_id() != completed_room:
				break
		key_event(KEY_BACKSPACE, false)
		room = current_scene
		check(is_instance_valid(room) and room.get_instance_id() != completed_room,
			"Backspace restarts from the completion modal")
		if not is_instance_valid(room):
			return
		await wait_for_render_warmup()
		var ammo: Node = room.player.ammo_component
		check(is_instance_valid(room.fuse) and not room.power_restored
			and room.ambush_phase == room.AmbushPhase.IDLE and is_equal_approx(room.hatch.position.y, 1.5)
			and ammo.magazine == 12 and ammo.reserve == 12, "Restart restores the fuse, closed hatch and starting ammunition")
		await save_still("RESTART")


func log_cue() -> void:
	if is_instance_valid(room):
		super.log_cue()


func spawn_camera_sweep() -> void:
	const TICKS := 180
	var camera: Camera3D = room.player.player_input.camera_camera
	var arm := camera.get_parent() as SpringArm3D
	var sphere := SphereShape3D.new()
	sphere.radius = camera.near + 0.01
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = sphere
	probe.collision_mask = 1
	probe.exclude = [room.player.get_rid()]
	var space := room.get_world_3d().direct_space_state
	var blocked := PackedInt32Array()
	for tick: int in TICKS:
		look(tick * TAU / TICKS)
		await physics_frame
		probe.transform = Transform3D(Basis.IDENTITY, camera.global_position)
		var sight := PhysicsRayQueryParameters3D.create(
			arm.global_position, camera.global_position, 1, probe.exclude)
		if not space.intersect_shape(probe, 1).is_empty() or not space.intersect_ray(sight).is_empty():
			blocked.append(tick)
		if tick % 15 == 0:
			await save_still("B-01-yaw-%03d" % (tick * 2))
	check(blocked.is_empty(), "B-01 camera near plane and spring-arm ray clear at 180 sweep samples: %s" % [blocked])


func save_still(id: String) -> void:
	await RenderingServer.frame_post_draw
	var still_image := root.get_texture().get_image()
	check(still_image.get_size() == Vector2i(1920, 1080)
		and still_image.save_png(out.path_join(id + ".png")) == OK,
		"Saved 1080p rendered evidence %s" % id)


func leg(points: Array[Vector3]) -> void:
	walk_progress = room.player.global_position
	walk_stationary = 0
	walk_longest = 0
	physics_frame.connect(sample_walk)
	await super.leg(points)
	physics_frame.disconnect(sample_walk)
	check(walk_longest <= Engine.physics_ticks_per_second,
		"Regina keeps moving towards the route waypoints (%d stationary ticks)" % walk_longest)


func sample_walk() -> void:
	if not Input.is_action_pressed(&"move_forward") or paused:
		walk_stationary = 0
		return
	var position: Vector3 = room.player.global_position
	if position.distance_to(walk_progress) >= 0.05:
		walk_progress = position
		walk_stationary = 0
	else:
		walk_stationary += 1
		walk_longest = maxi(walk_longest, walk_stationary)
