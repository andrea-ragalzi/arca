extends Node3D
## Split leaves slide into the wall on each side of the opening.

@export var travel: float = 1.55
@export var locked_label := "LOCKED"
@export var open_label := "CLEARED"
var is_open := false
var moving := false
var motion: Tween


func set_open(value: bool, immediate: bool = false) -> void:
	if is_instance_valid(motion):
		motion.kill()
	is_open = value
	moving = not immediate
	var panel_shifts := [-travel, travel] if value else [0.0, 0.0]
	if immediate:
		$Left.position.x = panel_shifts[0]
		$Right.position.x = panel_shifts[1]
		_mark_arrival()
		$Left.reset_physics_interpolation()
		$Right.reset_physics_interpolation()
		return
	$Servo.play()
	motion = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motion.tween_property($Left, "position:x", panel_shifts[0], 0.45).set_trans(Tween.TRANS_SINE)
	motion.tween_property($Right, "position:x", panel_shifts[1], 0.45).set_trans(Tween.TRANS_SINE)
	motion.finished.connect(_mark_arrival)


func _mark_arrival() -> void:
	moving = false
	var color := Color("#8ddfb3") if is_open else Color("#d87861")
	for label: Label3D in [$StatusFront, $StatusBack]:
		label.text = open_label if is_open else locked_label
		label.modulate = color


func freeze_motion() -> void:
	if is_instance_valid(motion):
		motion.kill()
