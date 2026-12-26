class_name Settings
## What the player chose in the settings menu. Kept in its own file, so a new game does not lose it.

static var path := "user://settings.cfg"
const SHARP := [0.67, 0.85, 1.0]           ## how much of the screen the valley is drawn at, for Fast, Normal and Beautiful
static var values := {"Master": 1.0, "Music": 0.8, "look": 1.0, "quality": 1, "minimap": true, "vibration": true}

static func read() -> void:
	var file := ConfigFile.new()
	if file.load(path) == OK:
		for key: String in values:
			var value: Variant = file.get_value("settings", key, values[key])
			if typeof(value) == typeof(values[key]): values[key] = value

static func put(key: String, value: Variant, tree: SceneTree) -> void:
	values[key] = value
	var file := ConfigFile.new()
	for k: String in values: file.set_value("settings", k, values[k])
	file.save(path)
	apply(tree)

static func apply(tree: SceneTree) -> void:
	for bus: String in ["Master", "Music"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0: AudioServer.set_bus_volume_linear(i, values[bus])
	if OS.has_feature("mobile"): Engine.max_fps = 60          # more only makes the phone hot
	var window := tree.root
	window.scaling_3d_scale = SHARP[values.quality]
	window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values.quality]
	window.positional_shadow_atlas_size = [0, 1024, 2048][values.quality]          # 0: lamps throw no shadows
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048][values.quality], true)
	RenderingServer.viewport_set_measure_render_time(window.get_viewport_rid(), true)
	tree.call_group("quality", "set_quality", values.quality)

# ---- 60 frames a second on every computer, without asking the player anything

## The very first time, look how long this computer needs for one picture of the valley, and choose for it.
static func choose(tree: SceneTree) -> void:
	if FileAccess.file_exists(path) or DisplayServer.get_name() == "headless": return
	if OS.has_feature("mobile"): return put("quality", 0, tree)          # many phones do not say how long a picture took
	var sync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)          # a chip that waits for the screen runs slowly and looks weak
	await tree.create_timer(1.0).timeout             # the first pictures are slow on every computer
	var times := []
	for i in 40:
		await tree.process_frame
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(tree.root.get_viewport_rid()))
	times.sort()
	DisplayServer.window_set_vsync_mode(sync)
	put("quality", suits(times[20]), tree)
	print("One picture takes %.1f ms here: %s" % [times[20], ["Fast", "Normal", "Beautiful"][values.quality]])

## Milliseconds of graphics work for one Normal picture -> the setting that keeps 60 frames a second everywhere.
static func suits(ms: float) -> int: return 2 if ms < 4.5 else 1 if ms < 9.5 else 0

static var _since := 0.0
static var _frames := 0
## Call it every frame. Once a second it makes the valley a little less sharp if the graphics chip cannot keep up. Words stay sharp.
static func keep_pace(delta: float, window: Window) -> void:
	_since += delta; _frames += 1
	if _since < 1.0: return
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(window.get_viewport_rid())
	var now := sharper(window.scaling_3d_scale, SHARP[values.quality], _frames / _since, ms)
	if not is_equal_approx(now, window.scaling_3d_scale): window.scaling_3d_scale = now
	_since = 0.0; _frames = 0

static func sharper(now: float, most: float, fps: float, ms: float) -> float:
	if ms <= 0.0: ms = 11.0 if fps < 50.0 else 9.5          # a chip that does not tell: only what you see counts
	if fps < 57.0 and ms > 10.0: return maxf(now - 0.08, 0.5)
	return minf(now + 0.04, most) if ms < 9.0 else now
