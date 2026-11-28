extends "res://arca/mission_room.gd"
## The continuous mission inherits the original fuse, badge, hatch, pack and TPS flow.

const SECTOR_B := preload("res://arca/station/sector_b_parts.gd")
const INTERIOR_DRESSING_LAYER := 1 << 18
## PERF-01: eye points in the operations, plant and surface wings for the
## loading shader warmup, generated from layout.json room bounds (one per
## eleven metres along the long axis). The JSON is not exported with the game.
const WING_PROBES: PackedVector3Array = [
	Vector3(7.625, 0, 40.8), Vector3(15, 0, 9), Vector3(15, 0, 21), Vector3(15, 0, 33),
	Vector3(15, 0, 45), Vector3(21.75, 0, 33), Vector3(31.25, 0, 33), Vector3(21.75, 0, 45),
	Vector3(31.25, 0, 45), Vector3(21.75, 0, 23), Vector3(31.25, 0, 23), Vector3(22, 0, 14.5),
	Vector3(21.75, 0, 6.5), Vector3(31.25, 0, 6.5), Vector3(31.5, 0, 14.5), Vector3(42.5, 0, 23),
	Vector3(42.5, 0, 33), Vector3(33, 0, 53.25), Vector3(11, 0, 47.5), Vector3(-34.5, 0, 52.75),
	Vector3(-20.875, 0, 56.5), Vector3(-20.875, 0, 44.5), Vector3(-25, 0, 50.5),
	Vector3(-18.75, 0, 50.5), Vector3(-34.5, 0, 45), Vector3(-14.625, 0, 50.5),
	Vector3(11.25, -5.4, 3.15), Vector3(11.25, -5.4, 13.45), Vector3(11.25, -5.4, 23.75),
	Vector3(11.25, -5.4, 34.05), Vector3(11.25, -5.4, 44.35), Vector3(-16.8333, -5.4, 16),
	Vector3(-6.5, -5.4, 16), Vector3(3.83333, -5.4, 16), Vector3(-16.8333, -5.4, 30.5),
	Vector3(-6.5, -5.4, 30.5), Vector3(3.83333, -5.4, 30.5), Vector3(-16.8333, -5.4, 1),
	Vector3(-6.5, -5.4, 1), Vector3(3.83333, -5.4, 1), Vector3(-16.8333, -5.4, 47.5),
	Vector3(-6.5, -5.4, 47.5), Vector3(3.83333, -5.4, 47.5), Vector3(19.75, -5.4, 39),
	Vector3(19.75, -5.4, 27.5), Vector3(19.75, -5.4, 15), Vector3(-25, -5.4, 0),
	Vector3(13.25, -5.4, 64.75), Vector3(15.5, -5.4, 48.625), Vector3(15.5, -5.4, 57.875),
	Vector3(0, 5.4, 65), Vector3(0, 5.4, 70), Vector3(16, 5.4, 70), Vector3(33, 5.4, 70),
	Vector3(-30, 2.7, 30), Vector3(-30, 2.7, 45), Vector3(-34.5, 2.7, 62),
]
## Rooms lit by the late plant and clinic fixtures after T-05.
const LATE_PROBES: PackedVector3Array = [
	Vector3(15, 0, 9), Vector3(15, 0, 21), Vector3(15, 0, 33), Vector3(15, 0, 45),
	Vector3(21.75, 0, 33), Vector3(31.25, 0, 33), Vector3(11.25, -5.4, 3.15),
	Vector3(11.25, -5.4, 13.45), Vector3(11.25, -5.4, 23.75), Vector3(11.25, -5.4, 34.05),
	Vector3(11.25, -5.4, 44.35), Vector3(-16.8333, -5.4, 16), Vector3(-6.5, -5.4, 16),
	Vector3(3.83333, -5.4, 16), Vector3(-16.8333, -5.4, 30.5), Vector3(-6.5, -5.4, 30.5),
	Vector3(3.83333, -5.4, 30.5), Vector3(-16.8333, -5.4, 1), Vector3(-6.5, -5.4, 1),
	Vector3(3.83333, -5.4, 1), Vector3(-16.8333, -5.4, 47.5), Vector3(-6.5, -5.4, 47.5),
	Vector3(3.83333, -5.4, 47.5), Vector3(19.75, -5.4, 39), Vector3(19.75, -5.4, 27.5),
	Vector3(19.75, -5.4, 15), Vector3(-25, -5.4, 0), Vector3(13.25, -5.4, 64.75),
	Vector3(15.5, -5.4, 48.625), Vector3(15.5, -5.4, 57.875),
]

@onready var services: Node3D = $Station/Services
@onready var l1: Node3D = $Station/Services/L1
@onready var l2: Node3D = $Station/Services/L2
@onready var extractor: Node3D = $"Station/Services/EX-07"

var habitation_open := false
var refuge_open := false
var plant_online := false
var portal_open := false
var released_pens: Array[StringName] = []
var v4_played := false
var v4_elapsed := -1.0
var _exterior_view := false


func _ready() -> void:
	# The historical mission has a static cabin and an uninterrupted east wall.
	for path: String in SECTOR_B.REPLACED_PARTS:
		get_node(path).free()
	super._ready()
	tag_interior_render_layers()
	_update_exterior_view()
	hud.get_node("Frame/Tag").text = "CONTINUITY STATION  /  FULL STATION"


func _on_exit_entered(_body: Node3D) -> void:
	# L1 stays in service as part of the two-way pedestrian route.
	pass


func _update_objective() -> void:
	super._update_objective()
	if lift_gate.slider.is_open:
		if not extract_played[0]:
			hud.set_status("Visit the EX-07 pump grille in B-01 before branching to habitation.")
		elif not extract_played[1]:
			hud.set_status("Check the EX-07 reader recess in B-02.")
		elif not extract_played[2]:
			hud.set_status("Follow the EX-07 noise into B-04 before branching to habitation.")
		elif not habitation_open:
			hud.set_status("SECURITY CLEARED / Return to the D1 habitation reader in B-02.")
		elif not plant_online:
			hud.set_status("Explore habitation and the surface. The plant relay is below S2.")
		else:
			hud.set_status("AUXILIARY FEED ONLINE / Check the ward approach and the T-04 isolation console.")


func _physics_process(delta: float) -> void:
	var cue_count := extract_played.count(true)
	super._physics_process(delta)
	if player.health_component.current <= 0:
		return
	if cue_count != extract_played.count(true):
		_update_objective()
	if plant_online:
		advance_v4(delta)
	_update_exterior_view()



func render_warmup_wide_probes() -> PackedVector3Array:
	return WING_PROBES.duplicate()


## The base mission's powered Sector B look, then every circuit after T-05.
func render_warmup_states() -> Array:
	var states := super.render_warmup_states()
	states.append({"apply": _warmup_plant_look, "wide_probes": LATE_PROBES.duplicate()})
	return states


func _warmup_plant_look(enabled: bool) -> void:
	_warmup_powered_look(enabled)
	for group: StringName in [&"arca_plant_late", &"arca_clinic_late"]:
		for fixture: Node in get_tree().get_nodes_in_group(group):
			if is_ancestor_of(fixture):
				fixture.visible = enabled or plant_online


func tag_interior_render_layers() -> void:
	# The high exterior cameras see the shell roofs and both active landings.
	# The enclosed dressing below those roofs contributes thousands of hidden draws.
	for scope: Node3D in [$Station/Operations, $Station/Plant]:
		for interior: Node3D in scope.get_children():
			if not interior.has_node("Shell"):
				continue
			for child: Node in interior.get_children():
				if child is Node3D and child.name != "Shell":
					tag_interior_meshes(child)
	for path: String in ["SecurityCorridor/Dressing", "ExitLift/Dressing", "ControlOffice/Dressing",
			"SecurityCorridor/ExtractChase", "ExitLift/ExtractChase", "WingDetail",
			"MaintenanceDressing/MaintenanceDetail", "SecurityCorridor/SecurityDetail",
			"ControlOffice/OfficeDetail", "ExitLift/LogisticsDetail"]:
		# The S2-CONSOLIDATION detail layers are enclosed dressing too.
		if has_node(path):
			tag_interior_meshes(get_node(path))


func tag_interior_meshes(scope: Node) -> void:
	if scope is VisualInstance3D and not scope is Light3D:
		scope.layers = INTERIOR_DRESSING_LAYER
	for child: Node in scope.get_children():
		tag_interior_meshes(child)


func _update_exterior_view() -> void:
	var point: Vector3 = player.global_position
	var on_surface := point.y >= 2.45 and (point.z >= 61.52
		or (point.x < -21.95 and point.z >= 21.45)
		or (point.x > 30.60 and point.z > 55.6))
	# Carry the high landing's mask into the enclosed cab. Restore the
	# Sector B dressing when the cab docks, before the low door opens.
	var cabin_point: Vector3 = l1.to_local(point)
	var aboard_l1: bool = absf(cabin_point.x) < 2.0 and cabin_point.z >= 0.2 and cabin_point.z < l1.depth
	var l1_travelling: bool = l1.moving and absf(l1.car.position.y - l1.stop * l1.rise) > 0.018
	var hide_dressing: bool = on_surface or (aboard_l1 and (point.y >= 2.45 or l1_travelling))
	if hide_dressing == _exterior_view:
		return
	_exterior_view = hide_dressing
	var camera: Camera3D = player.player_input.camera_camera
	if hide_dressing:
		camera.cull_mask &= ~INTERIOR_DRESSING_LAYER
	else:
		camera.cull_mask |= INTERIOR_DRESSING_LAYER

func wings_cleared() -> bool:
	# The same clearance controls both D1 and the surface branch via L1.
	return power_restored and lift_gate.slider.is_open and not extract_played.has(false)


func station_command_available(command: StringName, destination: int) -> bool:
	match command:
		&"D1":
			return wings_cleared() and not habitation_open
		&"P-ACCESS":
			return wings_cleared() and not refuge_open
		&"PLANT":
			return wings_cleared() and not plant_online
		&"T-CAT":
			return plant_online and not portal_open
		&"Q-02", &"Q-03":
			return wings_cleared() and command not in released_pens
		&"L1", &"L2":
			var lift_node := l1 if command == &"L1" else l2
			return wings_cleared() and not lift_node.moving and destination != lift_node.stop
	return false


func use_station_command(command: StringName, destination: int) -> bool:
	if not station_command_available(command, destination):
		match command:
			&"D2":
				_notify("D2 / Faulted and sealed. Use L2 at the freight yard.")
			&"D1", &"L1", &"L2":
				if not wings_cleared():
					_notify("Complete fuse, badge and EX-07 checks in Sector B first.")
			&"T-CAT":
				if not plant_online:
					_notify("Isolation locked. Rearm the auxiliary feed at T-05.")
		return false
	match command:
		&"D1":
			habitation_open = true
			services.get_node("HabitationOuter").set_open(true)
			services.get_node("HabitationInner").set_open(true)
			services.get_node("HabitationReader").enabled = false
			services.get_node("HabitationReaderRear").enabled = false
		&"P-ACCESS":
			refuge_open = true
			services.get_node("Refuge").set_open(true)
			services.get_node("RefugeRelease").enabled = false
			_notify("Quiet care access released. Capsule supply remains independent.")
		&"PLANT":
			plant_online = true
			services.get_node("Reactivate").enabled = false
			services.get_node("Relay").play()
			sync_plant_power()
		&"T-CAT":
			portal_open = true
			services.get_node("Isolation").set_open(true)
			services.get_node("PortalReturn").set_open(true)
			services.get_node("Convert").enabled = false
		&"Q-02", &"Q-03":
			released_pens.append(command)
			services.get_node("Gate-" + String(command)).set_open(true)
			services.get_node("Release-" + String(command)).enabled = false
		&"L1", &"L2":
			var lift_node := l1 if command == &"L1" else l2
			if not lift_node.request(player, destination):
				_notify("Stand clear of the threshold before moving the lift.")
				return false
	_update_objective()
	return true


func sync_plant_power() -> void:
	for group: StringName in [&"arca_plant_late", &"arca_clinic_late"]:
		for fixture: Node in get_tree().get_nodes_in_group(group):
			if is_ancestor_of(fixture):
				fixture.visible = plant_online
	for equipment: Node in get_tree().get_nodes_in_group(&"arca_plant_audio"):
		if is_ancestor_of(equipment):
			equipment.playing = plant_online


func advance_v4(delta: float) -> void:
	if not v4_played:
		if player.global_position.distance_squared_to(Vector3(8.2, 0, 39.85)) > 10.9:
			return
		v4_played = true
		v4_elapsed = 0.0
		var bypass := animal_route("V4")
		bypass.append(bypass[0])
		extractor.get_node("Troodon").follow(bypass)
		extractor.get_node("V4Cue").get_child(0).play()
	if v4_elapsed < 0.0:
		return
	var previous := v4_elapsed
	v4_elapsed += delta
	if previous < 2.38 and v4_elapsed >= 2.38:
		extractor.get_node("V4Cue").get_child(1).play()
	var grille := extractor.get_node("Inspection/V4") as Node3D
	var shake := v4_elapsed - 2.38
	if shake >= 0.0 and shake < 0.24:
		grille.position.y = 3.05 + sin(shake * 83.0) * (0.24 - shake) * 0.07
	elif v4_elapsed >= 3.0:
		grille.position.y = 3.05
		v4_elapsed = -1.0


func animal_route(id: String) -> PackedVector3Array:
	var waypoints := PackedVector3Array()
	for point: Marker3D in extractor.get_node("Routes/" + id).get_children():
		waypoints.append(point.global_position)
	return waypoints


func save_checkpoint(spawn: Transform3D) -> bool:
	if l1.moving or l2.moving:
		_notify("Wait for the lift to dock before saving.")
		return false
	if not super.save_checkpoint(spawn):
		return false
	Checkpoint.snapshot["station"] = {
		"habitation": habitation_open, "refuge": refuge_open, "plant": plant_online,
		"portal": portal_open, "v4": v4_played, "cues": extract_played.duplicate(),
		"pens": released_pens.duplicate(),
		"l1": l1.stop, "l2": l2.stop,
	}
	return true


func _restore_checkpoint(saved: Dictionary) -> void:
	var state: Dictionary = saved.get("station", {})
	habitation_open = state.get("habitation", false)
	refuge_open = state.get("refuge", false)
	plant_online = state.get("plant", false)
	portal_open = state.get("portal", false)
	v4_played = state.get("v4", false)
	extract_played.assign(state.get("cues", [false, false, false]))
	released_pens.assign(state.get("pens", []))
	super._restore_checkpoint(saved)
	for id: String in ["Q-02", "Q-03"]:
		var released := StringName(id) in released_pens
		services.get_node("Gate-" + id).set_open(released, true)
		services.get_node("Release-" + id).enabled = not released
	services.get_node("HabitationOuter").set_open(habitation_open, true)
	services.get_node("HabitationInner").set_open(habitation_open, true)
	services.get_node("HabitationReader").enabled = not habitation_open
	services.get_node("HabitationReaderRear").enabled = not habitation_open
	services.get_node("Refuge").set_open(refuge_open, true)
	services.get_node("RefugeRelease").enabled = not refuge_open
	services.get_node("Reactivate").enabled = not plant_online
	services.get_node("Isolation").set_open(portal_open, true)
	services.get_node("PortalReturn").set_open(portal_open, true)
	services.get_node("Convert").enabled = not portal_open
	l1.restore_stop(state.get("l1", 0))
	l2.restore_stop(state.get("l2", 0))
	sync_plant_power()


func _on_player_died() -> void:
	l1.freeze_motion()
	l2.freeze_motion()
	for id: String in ["HabitationOuter", "HabitationInner", "Refuge", "Isolation", "PortalReturn", "Gate-Q-02", "Gate-Q-03"]:
		services.get_node(id).freeze_motion()
	extractor.get_node("Troodon").halt()
	extractor.get_node("Inspection/V4").position.y = 3.05
	super._on_player_died()
