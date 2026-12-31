class_name Settings
## What the player chose in the settings menu. Kept in its own file, so a new game does not lose it.

static var path := "user://settings.cfg"
const SHARP := [0.67, 0.85, 1.0, 0.67]           ## how much of the screen the valley is drawn at, by level()
static var phone := OS.has_feature("mobile")
static var values := {"Master": 1.0, "Music": 0.8, "look": 1.0, "quality": 1, "minimap": true, "things": true, "vibration": true}

static func read() -> void:
	var file := ConfigFile.new()
	if file.load(path) == OK:
		for key: String in values:
			var value: Variant = file.get_value("settings", key, values[key])
			if typeof(value) == typeof(values[key]): values[key] = value

static func put(key: String, value: Variant, tree: SceneTree) -> void:
	values[key] = value
	if key == "quality": _pace = 60; _weak = 0
	var file := ConfigFile.new()
	for k: String in values: file.set_value("settings", k, values[k])
	file.save(path)
	apply(tree)

## How much is drawn: 0, 1 and 2 are Fast, Normal and Beautiful on a computer. A phone gets one less for the same word,
## so Fast is -1 there. Lists by level keep that one at their end, where -1 finds it.
static func level() -> int: return values.quality - int(phone)

## The sharpest the valley may be drawn. On a small screen nobody sees more than 1080 lines.
static func most(lines: int) -> float: return SHARP[level()] * (minf(1.0, 1080.0 / lines) if phone else 1.0)

static func apply(tree: SceneTree) -> void:
	for bus: String in ["Master", "Music"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0: AudioServer.set_bus_volume_linear(i, values[bus])
	AudioServer.set_bus_effect_enabled(0, 0, phone)          # a small speaker has no low notes: what lies above them comes forward
	if phone: Engine.max_fps = _pace          # more only makes the phone hot
	var window := tree.root
	window.scaling_3d_scale = most(window.size.y)
	window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_DISABLED][level()]
	window.positional_shadow_atlas_size = [0, 1024, 2048, 0][level()]          # 0: lamps throw no shadows
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048, 1024][level()], true)
	RenderingServer.viewport_set_measure_render_time(window.get_viewport_rid(), true)
	tree.call_group("quality", "set_quality", level())

# ---- 60 frames a second on every computer, without asking the player anything

## The very first time, look how long this computer needs for one picture of the valley, and choose for it.
static func choose(tree: SceneTree) -> void:
	if FileAccess.file_exists(path) or DisplayServer.get_name() == "headless": return
	var sync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)          # a chip that waits for the screen runs slowly and looks weak
	await tree.create_timer(1.0).timeout             # the first pictures are slow on every computer
	var times := []
	for i in 40:
		await tree.process_frame
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(tree.root.get_viewport_rid()))
	times.sort()
	DisplayServer.window_set_vsync_mode(sync)
	put("quality", int(times[20] > 0.0 and times[20] < 5.0) if phone else suits(times[20]), tree)          # a phone that does not say how long it took gets Fast
	print("One picture takes %.1f ms here: %s" % [times[20], ["Fast", "Normal", "Beautiful"][values.quality]])

## Milliseconds of graphics work for one Normal picture -> the setting that keeps 60 frames a second everywhere.
static func suits(ms: float) -> int: return 2 if ms < 4.5 else 1 if ms < 9.5 else 0

static var _since := 0.0
static var _frames := 0
## Call it every frame. Once a second it makes the valley a little less sharp if the graphics chip cannot keep up. Words stay sharp.
static func keep_pace(delta: float, window: Window) -> void:
	_since += delta; _frames += 1
	if _since < 1.0: return
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(window.get_viewport_rid()); var fps := _frames / _since
	if phone:
		if Engine.max_fps != _pace: _since = 0.0; _frames = 0; return          # a page is open
		if _pace == 60: _pace = steady(_pace, fps, window.scaling_3d_scale, ms); Engine.max_fps = _pace
		if _pace == 30: fps *= 2.0; ms /= 2.0          # twice the time for every picture: often it may be sharper again
	var now := sharper(window.scaling_3d_scale, most(window.size.y), fps, ms)
	if not is_equal_approx(now, window.scaling_3d_scale): window.scaling_3d_scale = now
	_since = 0.0; _frames = 0

static var _pace := 60
static var _weak := 0
## A steady 30 pictures a second look smoother than 40 that come unevenly. A phone goes there after five seconds in which nothing else helps.
static func steady(now: int, fps: float, sharp: float, ms := 0.0) -> int:
	_weak = _weak + 1 if fps < 47.0 and (sharp <= 0.5 or ms > 0.0 and ms < 10.0) else maxi(_weak - 2, 0)
	return 30 if _weak >= 5 else now

## Letters, pages and menus stand still: half the pictures, and the phone stays cool.
static func rest(still: bool) -> void: if phone: Engine.max_fps = 30 if still else _pace

static func sharper(now: float, most: float, fps: float, ms: float) -> float:
	if ms <= 0.0: ms = 11.0 if fps < 50.0 else 9.5          # a chip that does not tell: only what you see counts
	if fps < 57.0 and ms > 10.0: return maxf(now - 0.08, 0.5)
	return minf(now + 0.04, most) if ms < 9.0 else now
