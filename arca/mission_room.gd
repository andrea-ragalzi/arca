extends "res://arca/raptor_room.gd"
## Mission flow: minimal inventory, objectives and signal connections.

signal ambush_started

enum AmbushPhase { IDLE, WARNING, OPENING, EMERGING, ACTIVE, CANCELLED }

const HATCH_OPEN_DURATION: float = 1.0
const HATCH_LIFT: float = 3.3
const VELOCIRAPTOR_BEHAVIOR := preload("res://arca/enemies/velociraptor_behavior.tres")
const MISSION_AUDIO := preload("res://arca/audio/mission_audio.tscn")
const CHECKPOINT_SCENE := preload("res://arca/interactables/checkpoint.tscn")
const Checkpoint := preload("res://arca/interactables/checkpoint.gd")
## PERF-01: eye points along the Sector B route for the loading shader warmup.
const WARMUP_PROBES: PackedVector3Array = [
	Vector3(0, 0, -9), Vector3(3, 0, -9.5), Vector3(4.5, 0, -9.5), Vector3(9.4, 0, -9.5), Vector3(9.4, 0, 0),
	Vector3(8.8, 0, 8.8), Vector3(-3, 0, -2), Vector3(-8.6, 0, -3.5), Vector3(-8.8, 0, 5.1),
	Vector3(0.35, 0, 12.25), Vector3(0, 0, 20), Vector3(0, 0, 32), Vector3(-8.75, 0, 22.85),
	Vector3(-11.5, 0, 28.5), Vector3(0, 0, 46.5), Vector3(0.4, 0, 54.6), Vector3(-4.75, 0, 56.2),
]

@export var ambush_delay: float = 1.4
@onready var fuse: ArcaInteractionPoint = $FusePickup
@onready var panel: ArcaInteractionPoint = $PowerPanel
@onready var ammo_pickup: ArcaInteractionPoint = $AmmoPickup
@onready var medkit_pickup: ArcaInteractionPoint = $MedkitPickup
@onready var door: Node3D = $ExitDoor
@onready var lift_gate: ArcaInteractionPoint = $SecurityCorridor/LiftGate
@onready var security_corridor: Node3D = $SecurityCorridor
@onready var hatch: AnimatableBody3D = $ServiceHatch/Leaf
var mission_audio: Node
var key_items: Array[StringName] = []
var collected_paths: Array[NodePath] = []
var removed_predators: int = 0
var has_fuse: bool:
	get:
		return has_key_item(&"fuse")
var power_restored: bool = false
var reached_security: bool = false
var mission_complete: bool = false
var interaction_target: ArcaInteractionPoint
var _last_interaction_frame: int = -1
var notice_remaining: float = 0.0
var ambush_remaining: float = -1.0
var ambush_triggered: bool = false
var ambush_phase: AmbushPhase = AmbushPhase.IDLE
var hatch_elapsed: float = 0.0
var hatch_closed_y: float
var mission_seconds: float = 0.0
var contained_snort_played: bool = false
var shots_fired: int = 0
var damage_taken: int = 0
var predators_killed: int = 0

@onready var extract_chases: Array[Node3D] = [
	$MaintenanceDressing/ExtractChase, $SecurityCorridor/ExtractChase, $ExitLift/ExtractChase,
]
var extract_played: Array[bool] = [false, false, false]
var extract_active := -1
var extract_elapsed := 0.0
var extract_next := 0
var extract_grille: Node3D
var extract_shake_at := -1.0
var _warmup_alarm: Array[bool] = []


func _ready() -> void:
	super._ready()
	for predator: ArcaRaptor in get_predators():
		predator.behavior = VELOCIRAPTOR_BEHAVIOR
	mission_audio = MISSION_AUDIO.instantiate()
	add_child(mission_audio)
	player.player_input.camera_base.rotation.y = 1.1
	enemy.position = $AmbushSpawn.position
	enemy.prepare_ambush()
	hatch_closed_y = hatch.position.y
	fuse.collected.connect(_on_fuse_pickup_collected)
	panel.powered.connect(_on_panel_powered)
	$ExitZone.body_entered.connect(_on_exit_entered)
	door.opened.connect(_on_door_opened)
	lift_gate.slider.opened.connect(_update_objective)
	lift_gate.slider.opened.connect(_sync_lift_reader)
	_sync_lift_reader()
	_sync_security_power()
	add_child(ArcaRenderWarmup.new())
	player.shot_fired.connect(func(): shots_fired += 1)
	player.health_component.damaged.connect(func(amount: int): damage_taken += amount)
	hud.get_node("Frame/Subtitle").text = "CONTINUITY STATION   /   POWER RESTORATION"
	hud.get_node("Frame/Tag").text = "SECTOR B  /  TRANSFER & EVACUATION"
	hud.get_node("Frame/Controls").text = "WASD  move    /    MOUSE  camera\nRMB  aim    /    LMB  fire    /    SPACE  jump\nE  interact    /    R  reload    /    Q  dodge or break free\nBACKSPACE  restart    /    ESC  pause"
	var anchor: Marker3D = $ControlOffice/Markers/Checkpoint
	var terminal: Node3D = CHECKPOINT_SCENE.instantiate()
	terminal.transform = anchor.transform
	$ControlOffice.add_child(terminal)
	hud.retry_requested.connect(retry_from_checkpoint)
	if Checkpoint.retry_pending:
		Checkpoint.retry_pending = false
		_restore_checkpoint(Checkpoint.snapshot)
	else:
		Checkpoint.snapshot.clear()
		_update_objective()
		_notify("Find the marked service corridor. Search inside for the fuse.")

func _physics_process(delta: float) -> void:
	if mission_complete or player.health_component.current <= 0:
		return
	mission_seconds += delta
	if not power_restored and not contained_snort_played and mission_seconds > 3.0 \
			and player.global_position.distance_squared_to($ServiceHatch/ContainedSnort.global_position) <= 144.0:
		contained_snort_played = true
		$ServiceHatch/ContainedSnort.play()
	if power_restored and not reached_security and security_corridor.to_local(player.global_position).z > 1.0:
		reached_security = true
		_update_objective()
	_advance_ambush(delta)
	_advance_extract(delta)
	interaction_target = _find_interaction_target()
	var text: String = ""
	if player.is_downed():
		text = "[ Q ]  Break free"
	elif player.can_use_weapon() and is_instance_valid(interaction_target):
		text = "[ E ]  " + interaction_target.get_prompt(self)
	hud.set_interaction(text)
	if notice_remaining > 0.0:
		notice_remaining -= delta
		if notice_remaining <= 0.0:
			hud.set_notice("")

func _advance_ambush(delta: float) -> void:
	match ambush_phase:
		AmbushPhase.WARNING:
			ambush_remaining = maxf(ambush_remaining - delta, 0.0)
			$AlarmLight.light_energy = 1.8 + sin(Time.get_ticks_msec() * 0.012) * 1.2
			if ambush_remaining == 0.0:
				ambush_remaining = -1.0
				ambush_phase = AmbushPhase.OPENING
				_notify("SERVICE HATCH OPENING - stand clear! Fight or head for the powered door.")
		AmbushPhase.OPENING:
			hatch_elapsed = minf(hatch_elapsed + delta, HATCH_OPEN_DURATION)
			var progress: float = smoothstep(0.0, HATCH_OPEN_DURATION, hatch_elapsed)
			hatch.position.y = hatch_closed_y + HATCH_LIFT * progress
			if hatch_elapsed >= HATCH_OPEN_DURATION:
				_start_ambush()
		AmbushPhase.EMERGING:
			if enemy.state != ArcaRaptor.State.EMERGE:
				ambush_phase = AmbushPhase.ACTIVE
				mission_audio.get_node("Alarm").stop()

func _cancel_ambush() -> void:
	ambush_remaining = -1.0
	ambush_phase = AmbushPhase.CANCELLED
	mission_audio.get_node("Alarm").stop()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		if try_interact():
			get_viewport().set_input_as_handled()

func _find_interaction_target() -> ArcaInteractionPoint:
	# Any ArcaInteractionPoint under this room is a candidate; no hard-coded list.
	var nearest: ArcaInteractionPoint = null
	var nearest_distance: float = INF
	for node in get_tree().get_nodes_in_group(ArcaInteractionPoint.GROUP):
		var point := node as ArcaInteractionPoint
		if point == null or point.is_queued_for_deletion() or not is_ancestor_of(point):
			continue
		if not point.is_available_to(player):
			continue
		var distance: float = point.global_position.distance_squared_to(player.global_position)
		if distance < nearest_distance:
			nearest = point
			nearest_distance = distance
	return nearest

func try_interact() -> bool:
	if get_tree().paused or mission_complete or not player.can_use_weapon():
		return false
	# One action per press: a second press delivered in the same frame is ignored.
	var frame: int = Engine.get_process_frames()
	if frame == _last_interaction_frame:
		return false
	interaction_target = _find_interaction_target()
	if not is_instance_valid(interaction_target):
		return false
	_last_interaction_frame = frame
	interaction_target.interact(self)
	return true

func _collect_supply(pickup: ArcaInteractionPoint, message: String) -> void:
	collected_paths.append(get_path_to(pickup))
	pickup.enabled = false
	pickup.queue_free()
	$PickupSound.play()
	hud.set_interaction("")
	_notify(message)

func has_key_item(item_id: StringName) -> bool:
	return key_items.has(item_id)

func add_key_item(item_id: StringName) -> bool:
	if item_id.is_empty() or has_key_item(item_id):
		return false
	key_items.append(item_id)
	_update_objective()
	return true

func consume_key_item(item_id: StringName) -> void:
	key_items.erase(item_id)
	_update_objective()

func _on_fuse_pickup_collected() -> void:
	collected_paths.append(get_path_to(fuse))
	add_key_item(&"fuse")
	$PickupSound.play()
	hud.set_interaction("")
	_notify("FUSE COLLECTED - retrace the corridor to the main room and power panel.")
	print("Fuse collected: inventory updated")

func _on_panel_powered() -> void:
	if power_restored or mission_complete or player.health_component.current <= 0:
		return
	power_restored = true
	_sync_security_power()
	$ServiceHatch/ContainedSnort.stop()
	consume_key_item(&"fuse")
	$PowerSound.play()
	mission_audio.get_node("Alarm").play()
	for predator: ArcaRaptor in get_predators():
		predator.hear_noise(global_position + Vector3(2.0, 0, 8.55), 8.0, false)
	door.open()
	hud.set_interaction("")
	ambush_remaining = maxf(ambush_delay, 0.0)
	ambush_phase = AmbushPhase.WARNING
	$AlarmLight.show()
	$BreachWarning.show()
	_notify("POWER RESTORED - containment failure! Watch the marked service hatch.")

func _on_door_opened() -> void:
	if ambush_phase == AmbushPhase.IDLE:
		_notify("Door open. Enter the security corridor.")

func _start_ambush() -> void:
	if ambush_phase != AmbushPhase.OPENING or hatch_elapsed < HATCH_OPEN_DURATION:
		return
	if ambush_triggered or mission_complete or player.health_component.current <= 0:
		return
	if enemy.emerge_from_hatch($HatchClearance.global_position):
		ambush_triggered = true
		ambush_phase = AmbushPhase.EMERGING
		_update_objective()
		_notify("PREDATOR EMERGING - fight or head for the powered door!")
		ambush_started.emit()

func _update_objective() -> void:
	if power_restored:
		if lift_gate.slider.is_open:
			hud.set_status("06 / Reach the lift. Fight or evade the predators.")
		elif has_key_item(&"keycard"):
			hud.set_status("05 / Return to the far corridor door. Unlock it with the keycard.")
		elif reached_security:
			hud.set_status("04 / Find the keycard in the control office.")
		else:
			hud.set_status("03 / Go through the powered door. Fight or evade the predator.")
		hud.set_inventory("FUSE  /  INSTALLED", key_items)
	elif has_fuse:
		hud.set_status("02 / Return through the corridor to the power panel on the left.")
		hud.set_inventory("FUSE  /  CARRIED", key_items)
	else:
		hud.set_status("01 / Explore the marked service corridor. Find the fuse and press E.")
		hud.set_inventory("FUSE  /  MISSING", key_items)

func _notify(message: String) -> void:
	notice_remaining = 4.5
	hud.set_notice(message)

func _on_enemy_destroyed() -> void:
	predators_killed += 1
	_cancel_ambush()
	$AlarmLight.hide()
	$BreachWarning.hide()
	_notify("PREDATOR DOWN - continue to the exit.")

func _on_predator_destroyed() -> void:
	# Secondary predators never affect the hatch ambush, which belongs to `enemy`.
	predators_killed += 1
	if not mission_complete and player.health_component.current > 0:
		_notify("PREDATOR DOWN")


func get_mission_summary() -> Dictionary:
	var predator: String = "STILL ALIVE"
	if not is_instance_valid(enemy) or enemy.dead:
		predator = "KILLED"
	elif mission_complete:
		predator = "EVADED"
	return {
		"seconds": mission_seconds, "shots": shots_fired, "damage": damage_taken, "predator": predator,
		"kills": predators_killed, "predators_total": get_predators().size() + removed_predators,
	}

func play_note_feedback() -> void:
	mission_audio.get_node("Note").play()


func _on_player_died() -> void:
	_cancel_extract()
	_cancel_ambush()
	super._on_player_died()
	# Keep the death animation running while quieting the live world.
	for sound: Node in find_children("*", "AudioStreamPlayer", true, false):
		sound.stop()
	for sound: Node in find_children("*", "AudioStreamPlayer3D", true, false):
		sound.stop()
	hud.offer_checkpoint_retry(not Checkpoint.snapshot.is_empty())
	$EndSound.pitch_scale = 0.72
	$EndSound.play()
	hud.set_interaction("")
	hud.set_notice("")

func _on_exit_entered(body: Node3D) -> void:
	if body != player or not power_restored or not door.is_open or not lift_gate.slider.is_open or mission_complete:
		return
	if player.health_component.current <= 0:
		return
	mission_complete = true
	_cancel_extract()
	player.ammo_component.cancel_reload()
	_cancel_ambush()
	stop_all_predators()
	stop_audio()
	hud.set_interaction("")
	hud.set_notice("")
	hud.set_status("SECTOR RESTORED / Exit reached.")
	hud.show_success(get_mission_summary())
	$EndSound.play()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func restart_room() -> void:
	_cancel_extract()
	if not Checkpoint.retry_pending:
		Checkpoint.snapshot.clear()
	_cancel_ambush()
	stop_all_predators()
	super.restart_room()

func set_paused(value: bool) -> void:
	if not mission_complete:
		super.set_paused(value)


func save_checkpoint(spawn: Transform3D) -> bool:
	if not power_restored or not door.is_open or lift_gate.slider.is_opening:
		_notify("Checkpoint unavailable while access is changing.")
		return false
	var saved_predators: Dictionary[NodePath, Dictionary] = {}
	for predator: ArcaRaptor in get_predators():
		saved_predators[get_path_to(predator)] = {
			"dead": predator.dead, "sleeping": predator.state == ArcaRaptor.State.SLEEP,
			"transform": predator.transform,
		}
	Checkpoint.snapshot = {
		"spawn": spawn,
		"health": player.health_component.current,
		"weapons": player.capture_ammo_state(),
		"keys": key_items.duplicate(),
		"pickups": collected_paths.duplicate(),
		"predators": saved_predators,
		"primary_removed": not is_instance_valid(enemy),
		"removed_predators": removed_predators,
		"lift_open": lift_gate.slider.is_open,
		"seconds": mission_seconds,
		"shots": shots_fired,
		"damage": damage_taken,
		"kills": predators_killed,
	}
	_notify("CHECKPOINT SAVED")
	return true


func retry_from_checkpoint() -> void:
	if restart_pending or player.health_component.current > 0 or Checkpoint.snapshot.is_empty():
		return
	Checkpoint.retry_pending = true
	restart_room()


func _restore_checkpoint(saved: Dictionary) -> void:
	key_items.assign(saved["keys"])
	collected_paths.assign(saved["pickups"])
	for path: NodePath in collected_paths:
		var pickup := get_node_or_null(path) as ArcaInteractionPoint
		if pickup != null:
			pickup.enabled = false
			pickup.queue_free()

	power_restored = true
	_sync_security_power()
	reached_security = true
	panel.restore_powered()
	door.restore_open()
	if saved["lift_open"]:
		lift_gate.enabled = false
		lift_gate.slider.restore_open()
		_sync_lift_reader()
	ambush_triggered = true
	_cancel_ambush()
	hatch.position.y = hatch_closed_y + HATCH_LIFT
	hatch.reset_physics_interpolation()

	removed_predators = int(saved["removed_predators"])
	if saved["primary_removed"]:
		enemy.queue_free()
	for path: NodePath in saved["predators"]:
		var state: Dictionary = saved["predators"][path]
		var predator := get_node_or_null(path) as ArcaRaptor
		if predator == null:
			continue
		if state["dead"]:
			removed_predators += 1
			predator.queue_free()
			continue
		predator.transform = state["transform"]
		predator.reset_physics_interpolation()
		if predator == enemy:
			predator.activate_ambush()
		if not state["sleeping"]:
			predator._change_state(ArcaRaptor.State.WAIT)

	var spawn: Transform3D = saved["spawn"]
	player.global_transform = spawn
	player.global_position += Vector3.UP * 0.05
	player.player_input.camera_base.rotation.y = spawn.basis.get_euler().y
	player.reset_physics_interpolation()
	player.health_component.current = saved["health"]
	player.health_component.changed.emit(player.health_component.current, player.health_component.max_health)
	player.restore_ammo_state(saved.get("weapons", {"primary": [saved.get("magazine", 12), saved.get("reserve", 12)]}))

	mission_seconds = saved["seconds"]
	shots_fired = saved["shots"]
	damage_taken = saved["damage"]
	predators_killed = saved["kills"]
	_update_objective()
	_notify("CHECKPOINT RESTORED")


## The B-02 badge reader mirrors the keycard gate: red LOCKED, then green CLEARED.
func _sync_lift_reader() -> void:
	var reader := get_node_or_null("SecurityCorridor/Dressing/LiftGateReader") as Node3D
	if reader == null:
		return
	var open: bool = lift_gate.slider.is_open
	reader.get_node("LockedBar").visible = not open
	reader.get_node("ClearedBar").visible = open
	$SecurityCorridor/Dressing/LiftAlarmFixture.visible = not open
	var state := reader.get_node("ReaderState") as Label3D
	state.text = "CLEARED" if open else "LOCKED"
	state.modulate = Color(0.55, 0.92, 0.70) if open else Color(0.95, 0.42, 0.34)
	var screen := reader.get_node("ReaderScreen") as MeshInstance3D
	var trace := (screen.mesh.surface_get_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
	trace.set_shader_parameter("phosphor", Color(0.48, 0.70, 0.41) if open else Color(0.85, 0.32, 0.25))
	screen.material_override = trace


func _sync_security_power() -> void:
	$SecurityCorridor/Lights/LightEntry.visible = power_restored
	$SecurityCorridor/Dressing/PoweredEntryStrip.visible = power_restored
	$SecurityCorridor/Dressing/StandbyEntryStrip.visible = not power_restored
	# Generated areas tag fixtures on the Sector B circuit (Sheet 07, local restore).
	for fixture: Node in get_tree().get_nodes_in_group(&"arca_sector_b_powered"):
		if is_ancestor_of(fixture):
			fixture.visible = power_restored
	for fixture: Node in get_tree().get_nodes_in_group(&"arca_sector_b_standby"):
		if is_ancestor_of(fixture):
			fixture.visible = not power_restored


## True while the covered loading warmup holds the tree paused.
func is_render_warming() -> bool:
	for child: Node in get_children():
		if child is ArcaRenderWarmup and not child.is_queued_for_deletion():
			return true
	return false


## Probe points for [ArcaRenderWarmup].
func render_warmup_probes() -> PackedVector3Array:
	return WARMUP_PROBES.duplicate()


## Skinned actors for [ArcaRenderWarmup]: Regina and every live predator.
func render_warmup_actors() -> Array[Node3D]:
	var actors: Array[Node3D] = [player]
	for predator: ArcaRaptor in get_predators():
		if is_instance_valid(predator) and predator not in actors:
			actors.append(predator)
	return actors


## Alternate render states for [ArcaRenderWarmup]. Power restoration switches
## the Sector B circuit, the security entry light and the breach alarm.
func render_warmup_states() -> Array:
	return [{"apply": _warmup_powered_look, "probes": WARMUP_PROBES.duplicate()}]


func _warmup_powered_look(enabled: bool) -> void:
	if enabled:
		_warmup_alarm = [$AlarmLight.visible, $BreachWarning.visible]
		$AlarmLight.show()
		$BreachWarning.show()
		$SecurityCorridor/Lights/LightEntry.visible = true
		$SecurityCorridor/Dressing/PoweredEntryStrip.visible = true
		$SecurityCorridor/Dressing/StandbyEntryStrip.visible = false
		for fixture: Node in get_tree().get_nodes_in_group(&"arca_sector_b_powered"):
			if is_ancestor_of(fixture):
				fixture.visible = true
		for fixture: Node in get_tree().get_nodes_in_group(&"arca_sector_b_standby"):
			if is_ancestor_of(fixture):
				fixture.visible = false
		return
	_sync_security_power()
	if _warmup_alarm.size() == 2:
		$AlarmLight.visible = _warmup_alarm[0]
		$BreachWarning.visible = _warmup_alarm[1]


func _advance_extract(delta: float) -> void:
	if extract_active < 0:
		var point: Vector3 = player.global_position
		var corridor_point: Vector3 = security_corridor.to_local(point)
		if not extract_played[0] and point.distance_squared_to(Vector3(-8.6, 0, -3.75)) < 12.25:
			_start_extract(0, "V1")
		elif power_restored and not extract_played[1] \
				and absf(corridor_point.x) < 2.0 and corridor_point.z > 25.0 \
				and corridor_point.z < 29.7:
			_start_extract(1, "V2")
		elif lift_gate.slider.is_open and not extract_played[2]:
			var hall: Vector3 = $ExitLift.to_local(point)
			if hall.z > 5.2 and hall.z < 9.9:
				_start_extract(2, "V3")
	if extract_active < 0:
		return

	var cues := extract_chases[extract_active].get_node("Cues")
	extract_elapsed += delta
	if extract_next < cues.get_child_count() and extract_elapsed >= extract_next * (0.46 if extract_active == 1 else 0.34):
		(cues.get_child(extract_next) as AudioStreamPlayer3D).play()
		var grille_step := cues.get_child_count() - 1 if extract_active == 2 else 0
		if extract_next == grille_step:
			extract_shake_at = extract_elapsed
		extract_next += 1
	var shake_age := extract_elapsed - extract_shake_at
	if extract_shake_at >= 0.0 and shake_age < 0.23:
		extract_grille.position.z = sin(shake_age * 90.0) * (1.0 - shake_age / 0.23) * (0.051 if extract_active == 0 else 0.026)
	else:
		extract_grille.position.z = 0.0
	if extract_elapsed >= 1.12:
		_cancel_extract()


func _start_extract(index: int, access: String) -> void:
	extract_played[index] = true
	extract_active = index
	extract_elapsed = 0.0
	extract_next = 0
	extract_shake_at = -1.0
	extract_grille = extract_chases[index].get_node(access + "/Grille")


func _cancel_extract() -> void:
	if is_instance_valid(extract_grille):
		extract_grille.position.z = 0.0
		extract_grille = null
	extract_active = -1
