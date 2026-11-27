extends CharacterBody3D
## A Troodon moves through the disused duct on the authored service route.
## The same body and collision shape are used for the duct traversal test.

var route: PackedVector3Array
var next_point := 0
var speed := 3.8
var blocked := false
signal finished


func follow(points: PackedVector3Array) -> void:
	route = points
	next_point = 1
	blocked = false
	global_position = route[0]
	reset_physics_interpolation()
	set_physics_process(true)


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var displacement := route[next_point] - global_position
	if displacement.length() > 0.0001:
		var direction := displacement.normalized()
		rotation.y = atan2(direction.x, direction.z)
		if move_and_collide(direction * minf(displacement.length(), speed * delta)):
			blocked = true
			set_physics_process(false)
			return
	if global_position.distance_squared_to(route[next_point]) > 0.000004:
		return
	next_point += 1
	if next_point >= route.size():
		set_physics_process(false)
		finished.emit()


func halt() -> void:
	set_physics_process(false)
