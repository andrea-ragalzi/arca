class_name ArcaRenderWarmup
extends Node
## Draw the level behind a black cover as soon as a mission loads, so the
## Compatibility renderer compiles its shader variants before play.
##
## OpenGL drivers compile a material variant the first time it is drawn with a
## given light and shadow combination. PERF-01 traced the stalls in the B-01
## fuse corridor (97-1,460 ms) and at power restoration (up to 2.25 s on a cold
## driver cache) to those compiles: GPU and render CPU time stayed near 1 ms.
## A single overhead view missed two cases, so the pass now has three parts:
##
## 1. An orthographic overhead view of [member bounds].
## 2. Perspective sweeps at eye height from the parent's probe points, using
##    the player camera's projection, environment and cull mask.
## 3. Both views again for every alternate render state the parent declares,
##    for example the powered Sector B fixtures. The real state is restored.
##
## Skinned actors need the same light passes as the static set. PERF-01 traced
## the remaining 376 ms power-restoration stall to Regina standing under the
## newly powered fixtures, so the actors are placed in front of each probe view
## and returned to their exact transforms afterwards.
##
## The parent may implement [code]render_warmup_probes() -> PackedVector3Array[/code]
## (swept with [member yaw_steps]), [code]render_warmup_wide_probes()[/code]
## (swept with [member wide_yaw_steps]),
## [code]render_warmup_actors() -> Array[Node3D][/code]
## and [code]render_warmup_states() -> Array[/code]. Each state is a Callable,
## or a Dictionary with [code]apply[/code] (Callable) and optional
## [code]probes[/code] or [code]wide_probes[/code] (PackedVector3Array) to limit
## the sweep to the affected area. The callable takes [code]true[/code] to apply the alternate look and
## [code]false[/code] to restore the gameplay state. The tree stays paused while the cover is up, so
## clocks, timers, predators and input do not advance. Freeing the scene
## mid-pass leaves nothing suspended.

## World-space XZ bounds for the overhead view.
@export var bounds := Rect2(-15.0, -16.0, 28.0, 82.0)
## Frames to hold each overhead view.
@export var hold_frames: int = 3
## Perspective directions per probe.
@export var yaw_steps: int = 8
## Directions for wide probes. Four 90-degree steps cover the horizon with the
## 107-degree horizontal field of view of the 75-degree TPS camera at 16:9.
@export var wide_yaw_steps: int = 4
## Probe eye height above the given point.
@export var eye_height: float = 1.55
## Run the view sequence in headless processes too. Regression tests use this
## to check the state, actor and pause bookkeeping without a GPU.
var run_headless := false

var _camera: Camera3D
var _previous: Camera3D
var _cover: CanvasLayer
var _views: Array[Dictionary] = []
var _states: Array[Callable] = []
var _state_probes: Array[PackedVector3Array] = []
var _state_wide_probes: Array[PackedVector3Array] = []
var _index := 0
var _active_state := -1
var _tree_was_paused := false
var _probes := PackedVector3Array()
var _wide_probes := PackedVector3Array()
var _actors: Array[Node3D] = []
var _actor_transforms: Array[Transform3D] = []


func _ready() -> void:
	# Headless runs draw nothing, so there is nothing to compile.
	if DisplayServer.get_name() == "headless" and not run_headless:
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parent := get_parent()
	if parent.has_method(&"render_warmup_probes"):
		_probes = parent.render_warmup_probes()
	if parent.has_method(&"render_warmup_wide_probes"):
		_wide_probes = parent.render_warmup_wide_probes()
	if parent.has_method(&"render_warmup_actors"):
		_actors.assign(parent.render_warmup_actors())
	if parent.has_method(&"render_warmup_states"):
		for state: Variant in parent.render_warmup_states():
			if state is Dictionary:
				_states.append(state.apply)
				_state_probes.append(state.get("probes", PackedVector3Array()))
				_state_wide_probes.append(state.get("wide_probes", PackedVector3Array()))
			else:
				_states.append(state)
				_state_probes.append(_probes)
				_state_wide_probes.append(_wide_probes)
	var viewport := get_viewport()
	_previous = viewport.get_camera_3d()
	_cover = CanvasLayer.new()
	# Leave the performance overlay (layer 90) visible over the loading cover.
	_cover.layer = 80
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(black)
	var label := Label.new()
	label.text = "PREPARING STATION"
	label.modulate = Color(0.78, 0.8, 0.76, 0.75)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 48)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cover.add_child(label)
	add_child(_cover)
	_camera = Camera3D.new()
	add_child(_camera)
	_build_views()
	_tree_was_paused = get_tree().paused
	get_tree().paused = true
	_apply_view(0)
	_camera.current = true


func _build_views() -> void:
	for state in range(-1, _states.size()):
		for frame in hold_frames:
			_views.append({"state": state, "overhead": true})
		_add_sweeps(state, _probes if state < 0 else _state_probes[state], yaw_steps)
		_add_sweeps(state, _wide_probes if state < 0 else _state_wide_probes[state], wide_yaw_steps)


func _add_sweeps(state: int, probes: PackedVector3Array, steps: int) -> void:
	for probe: Vector3 in probes:
		for step in steps:
			_views.append({"state": state, "overhead": false, "eye": probe + Vector3.UP * eye_height,
				"yaw": TAU * step / steps})


func _apply_view(index: int) -> void:
	var view: Dictionary = _views[index]
	if view.state != _active_state:
		if _active_state >= 0:
			_states[_active_state].call(false)
		if view.state >= 0:
			_states[view.state].call(true)
		_active_state = view.state
	if view.overhead:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.size = bounds.size.y
		_camera.near = 0.05
		_camera.far = 40.0
		_camera.cull_mask = 0xFFFFF
		# Look straight down with +Z up the screen so the long route fits the height.
		var centre := bounds.get_center()
		_camera.global_transform = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP),
			Vector3(centre.x, 20.0, centre.y))
		return
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	if is_instance_valid(_previous):
		_camera.fov = _previous.fov
		_camera.near = _previous.near
		_camera.far = _previous.far
		_camera.cull_mask = _previous.cull_mask
		_camera.environment = _previous.environment
		_camera.attributes = _previous.attributes
	_camera.global_transform = Transform3D(Basis(Vector3.UP, view.yaw) * Basis(Vector3.RIGHT, -0.12), view.eye)
	_place_actors(view)


## Stand the actors on the probe floor in front of the camera. The tree is
## paused, so the physics server is inactive and no collision or area runs.
func _place_actors(view: Dictionary) -> void:
	if _actor_transforms.is_empty():
		for actor: Node3D in _actors:
			_actor_transforms.append(actor.global_transform if is_instance_valid(actor) else Transform3D())
	var forward := Basis(Vector3.UP, view.yaw) * Vector3.FORWARD
	var right := Basis(Vector3.UP, view.yaw) * Vector3.RIGHT
	var floor_point: Vector3 = view.eye - Vector3.UP * eye_height
	for index in _actors.size():
		var actor := _actors[index]
		if is_instance_valid(actor):
			var offset := (index - (_actors.size() - 1) * 0.5) * 1.3
			actor.global_position = floor_point + forward * (2.6 + absf(offset) * 0.3) + right * offset


func _restore_actors() -> void:
	for index in _actor_transforms.size():
		var actor := _actors[index]
		if is_instance_valid(actor):
			actor.global_transform = _actor_transforms[index]
			actor.reset_physics_interpolation()
	_actor_transforms.clear()


## Advance one view per drawn frame without a coroutine.
func _process(_delta: float) -> void:
	_index += 1
	if _index < _views.size():
		_apply_view(_index)
		return
	set_process(false)
	finish()


func finish() -> void:
	_restore_actors()
	if _active_state >= 0:
		_states[_active_state].call(false)
		_active_state = -1
	# Keep a pause the player requested from the HUD while the cover was up.
	get_tree().paused = _tree_was_paused or get_parent().get(&"paused") == true
	if is_instance_valid(_previous):
		_previous.current = true
	queue_free()


func view_count() -> int:
	return _views.size()
