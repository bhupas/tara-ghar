class_name Settings
## What the player chose in the settings menu. Kept in its own file, so a new game does not lose it.

const FILE := "user://settings.cfg"
static var values := {"look": 1.0, "invert": false, "fov": 75.0, "head_bob": true, "minimap": true, "text": 1.0, "quality": 1, "fullscreen": true, "Master": 1.0, "Music": 0.8, "World": 1.0, "Effects": 1.0}

static func read() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) == OK:
		for key: String in values:
			var value: Variant = file.get_value("settings", key, values[key])
			if typeof(value) == typeof(values[key]): values[key] = value

static func put(key: String, value: Variant, tree: SceneTree) -> void:
	values[key] = value
	var file := ConfigFile.new()
	for k: String in values: file.set_value("settings", k, values[k])
	file.save(FILE)
	apply(tree)

static func apply(tree: SceneTree) -> void:
	for bus: String in ["Master", "Music", "World", "Effects"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0: AudioServer.set_bus_volume_linear(i, values[bus])
	var window := tree.root
	if not OS.has_feature("editor"):
		window.mode = Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
	window.scaling_3d_scale = [0.67, 0.85, 1.0][values.quality]
	window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values.quality]
	tree.call_group("quality", "set_quality", values.quality)
