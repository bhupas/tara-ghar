class_name Settings
## What the player chose in the settings menu. Kept in its own file, so a new game does not lose it.

static var path := "user://settings.cfg"
static var values := {"Master": 1.0, "Music": 0.8, "look": 1.0, "quality": 1, "minimap": true}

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
	var window := tree.root
	window.scaling_3d_scale = [0.67, 0.85, 1.0][values.quality]
	window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values.quality]
	tree.call_group("quality", "set_quality", values.quality)
