class_name ArcaRenderWarmup
extends Node
## Draw the whole level once, from above and behind a black cover, as soon as
## a mission loads. The Compatibility renderer builds each material's shader
## variant for a light combination on first use. Without this pass those
## compiles land in the middle of play (the first turn into the B-01 fuse
## corridor measured 147-199 ms). The cover keeps the pass out of sight and
## the scene's own camera becomes current again afterwards.

## World-space XZ bounds to frame and the frames to hold the cover.
@export var bounds := Rect2(-15.0, -16.0, 28.0, 82.0)
@export var hold_frames: int = 3

var _camera: Camera3D
var _previous: Camera3D
var _cover: CanvasLayer
var _frames := 0


func _ready() -> void:
	# Headless runs draw nothing, so there is nothing to compile.
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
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
	add_child(_cover)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.size = bounds.size.y
	_camera.near = 0.05
	_camera.far = 40.0
	add_child(_camera)
	# Look straight down with +Z up the screen so the long route fits the height.
	var centre := bounds.get_center()
	_camera.global_transform = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP),
		Vector3(centre.x, 20.0, centre.y))
	_camera.current = true


## Count drawn frames without a coroutine, so freeing the scene mid-pass
## leaves nothing suspended.
func _process(_delta: float) -> void:
	_frames += 1
	if _frames <= hold_frames:
		return
	set_process(false)
	if is_instance_valid(_previous):
		_previous.current = true
	queue_free()
