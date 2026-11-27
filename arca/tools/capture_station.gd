extends "station_walkthrough.gd"
## Sample real-time frames from Godot's viewport without Movie Maker mode.

const CAPTURE_FPS := 30
var sink: FileAccess
var encoder: Dictionary
var recording_start_usec: int
var first_visible_usec := 0
var written := 0
var actor_states := {}


func run() -> void:
	var movie := OS.get_cmdline_user_args()[0].path_join("frames.mkv")
	encoder = OS.execute_with_pipe("/usr/bin/ffmpeg", ["-nostdin", "-v", "error", "-y",
		"-f", "rawvideo", "-pixel_format", "rgb24", "-video_size", "1920x1080", "-framerate", str(CAPTURE_FPS),
		"-i", "pipe:0", "-c:v", "libx264", "-threads", "4", "-preset", "ultrafast", "-crf", "17",
		"-pix_fmt", "yuv420p", movie], true)
	sink = encoder.get("stdio")
	if sink == null:
		printerr("Could not open framebuffer stream")
		quit(2)
		return
	recording_start_usec = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(capture_frame)
	await super.run()


func capture_frame() -> void:
	if current_scene == null:
		return
	var now := Time.get_ticks_usec()
	if first_visible_usec == 0:
		first_visible_usec = now
		print("CAPTURE AUDIO OFFSET USEC: ", first_visible_usec - recording_start_usec)
		print("CAPTURE FIRST FRAME USEC: ", first_visible_usec)
	var next := (now - first_visible_usec) * CAPTURE_FPS / 1000000 + 1
	if next <= written:
		return
	var image := root.get_texture().get_image()
	if image.get_size() != Vector2i(1920, 1080):
		printerr("Unexpected viewport size: ", image.get_size())
		quit(2)
		return
	image.convert(Image.FORMAT_RGB8)
	var pixels := image.get_data()
	for frame: int in range(written, next):
		sink.store_buffer(pixels)
	written = next


func log_cue() -> void:
	super.log_cue()
	for predator: ArcaRaptor in room.get_predators():
		if actor_states.get(predator.name, -1) != predator.state:
			actor_states[predator.name] = predator.state
			print("PREDATOR ", predator.name, " ", ArcaRaptor.State.keys()[predator.state],
				" combat=", predator.combat_enabled, " t=", Time.get_ticks_msec())


func flush_evidence() -> void:
	RenderingServer.frame_post_draw.disconnect(capture_frame)
	sink.close()
	print("CAPTURE FRAMES: ", written, " at ", CAPTURE_FPS, " fps")
	super.flush_evidence()
