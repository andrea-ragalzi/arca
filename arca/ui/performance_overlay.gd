class_name ArcaPerformanceOverlay
extends CanvasLayer
## Always-visible frame counter: FPS, mean frame time, the worst frame of the
## last second and the active frame limit. F4 cycles the limit.
##
## Command-line user arguments (after --) select the starting limit:
##   --arca-fps-limit=N   cap at N FPS (0 = uncapped)
##   --arca-vsync=on|off  enable or disable VSync
## Without them the project defaults stay in effect.

const LIMITS: Array[int] = [0, 120, 60]
const REFRESH_SECONDS: float = 0.5

var label: Label
var _previous_usec: int = 0
var _window_usec: int = 0
var _window_frames: int = 0
var _window_worst: int = 0
var _second_usec: int = 0
var _second_worst: int = 0
var _shown_worst: int = 0
static var _arguments_applied := false


static func apply_command_line() -> void:
	if _arguments_applied:
		return
	_arguments_applied = true
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--arca-fps-limit="):
			Engine.max_fps = maxi(int(argument.get_slice("=", 1)), 0)
		elif argument == "--arca-vsync=off":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		elif argument == "--arca-vsync=on":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


func _ready() -> void:
	name = "PerformanceOverlay"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Top centre stays clear of the HUD brand, objective and sector tag.
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -230.0
	panel.offset_right = 230.0
	panel.offset_top = 14.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.035, 0.72)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", style)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	label = Label.new()
	label.name = "Readout"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(0.86, 0.93, 0.86))
	label.text = "FPS --   -- ms\n%s" % limit_text()
	panel.add_child(label)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _previous_usec > 0:
		var interval := now - _previous_usec
		_window_usec += interval
		_window_frames += 1
		_window_worst = maxi(_window_worst, interval)
		_second_usec += interval
		_second_worst = maxi(_second_worst, interval)
		if _second_usec >= 1000000:
			_shown_worst = _second_worst
			_second_usec = 0
			_second_worst = 0
	_previous_usec = now
	if _window_usec >= int(REFRESH_SECONDS * 1000000.0) and _window_frames > 0:
		var mean_ms := _window_usec / 1000.0 / _window_frames
		label.text = "%d FPS   %.2f ms   max %.1f ms\n%s" % [roundi(1000.0 / mean_ms), mean_ms,
			maxi(_shown_worst, _window_worst) / 1000.0, limit_text()]
		_window_usec = 0
		_window_frames = 0
		_window_worst = 0


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_F4:
		return
	var next := (LIMITS.find(Engine.max_fps) + 1) % LIMITS.size()
	Engine.max_fps = LIMITS[next]
	get_viewport().set_input_as_handled()


static func limit_text() -> String:
	var vsync := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	var refresh := DisplayServer.screen_get_refresh_rate()
	var cap := "uncapped" if Engine.max_fps == 0 else "cap %d" % Engine.max_fps
	var sync := ("VSync %.0f Hz" % refresh) if vsync and refresh > 0.0 else ("VSync on" if vsync else "VSync off")
	return "Limit: %s · %s · F4" % [cap, sync]
