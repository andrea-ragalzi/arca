extends Node3D

@export var rise: float
@export var depth: float
var stop: int = 0
var moving := false
var departing := false
var motion: Tween

@onready var car: AnimatableBody3D = $Car
@onready var doors: Array[Node3D] = [$LowDoor, $HighDoor]


func _ready() -> void:
	restore_stop(0)


func restore_stop(floor_index: int) -> void:
	stop = floor_index
	moving = false
	departing = false
	car.position.y = rise * stop
	car.reset_physics_interpolation()
	doors[0].set_open(stop == 0, true)
	doors[1].set_open(stop == 1, true)
	_update_display()


func request(player: Node3D, destination: int) -> bool:
	if moving or _threshold_occupied():
		return false
	var inside := to_local(player.global_position)
	if destination == -1:
		if absf(inside.x) > 1.55 or inside.z < 0.85 or inside.z > depth - 0.85:
			return false
		destination = 1 - stop
	if stop == destination:
		return false
	moving = true
	departing = true
	doors[stop].set_open(false)
	_update_display()
	motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motion.tween_interval(0.50)
	motion.tween_callback(_begin_travel)
	motion.tween_property(car, "position:y", rise * destination, 1.1 + rise * 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_callback(_arrive.bind(destination))
	return true



func _physics_process(_delta: float) -> void:
	if departing and _threshold_occupied():
		motion.kill()
		_arrive(stop)


func _begin_travel() -> void:
	departing = false
	$Car/Motor.play()


func _threshold_occupied() -> bool:
	var gate_z := 0.10 if stop == 0 else depth - 0.10
	var check := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.35, 2.35, 0.80)
	check.shape = shape
	check.transform = Transform3D(global_basis, to_global(Vector3(0, rise * stop + 1.19, gate_z)))
	check.collision_mask = 1 | 2
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(check, 32):
		if hit.collider is CharacterBody3D:
			return true
	return false


func _arrive(destination: int) -> void:
	stop = destination
	departing = false
	doors[stop].set_open(true)
	motion = create_tween()
	motion.tween_interval(0.5)
	motion.tween_callback(func() -> void:
		moving = false
		_update_display()
	)


func _update_display() -> void:
	var text := "IN TRANSIT" if moving else ("LEVEL 00" if stop == 0 else "SURFACE")
	$LowDisplay.text = text
	$HighDisplay.text = text


func freeze_motion() -> void:
	departing = false
	if is_instance_valid(motion):
		motion.kill()
	for door: Node3D in doors:
		door.freeze_motion()
	$Car/Motor.stop()
