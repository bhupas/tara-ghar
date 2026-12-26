extends Node
## How much of the picture grows or changes shape only because you come nearer. The world stands still at places along the roads,
## the distance rules of one part move one metre, and what differs between the two pictures is what you would see appear.
## Run: bash tools/shot.sh run=res://tests/appear.tscn size=1920x1080 [quality=0,1] [season=autumn] [each=1]

const PLACES := [["arrival", 8], ["arrival", 40], ["arrival", 75], ["arrival", -60], ["arrival", -30], ["ring", 0], ["ring", 45], ["ring", 110], ["ring", 170], ["ring", 220], ["ring", 280], ["ring", 330]]
const LIMIT := {"Trees": 3.2}             ## strong change for one metre. Version 0.11, where you saw the valley being built, had 7.5 for the trees and 1.9 for the grass
const LIMIT_OTHERS := 1.5
var main: Main

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var o := {"quality": "0,1", "season": "autumn", "each": "0"}
	for pair in OS.get_cmdline_user_args(): o[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Game.save_path = "user://shot_save"; Settings.path = "user://shot_settings.cfg"
	Settings.put("quality", 1, get_tree())
	main = load("res://scenes/main.tscn").instantiate(); main.process_mode = PROCESS_MODE_PAUSABLE; add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame          # the start is over when the letter lies on the screen
	main.ui.mode = "play"; main.ui.visible = false
	Game.lamps = range(1, 60); Game.day = 9; Game.set_flag("season", o.season); Game.flags.story_sky = ["clear", 9]; Game.weather = "clear"; Game.hour = 11.0; Game.loaded.emit()
	var camera := Camera3D.new(); camera.fov = 70.0; camera.far = 4000.0; add_child(camera); camera.make_current()
	for what: String in ["People", "Player", "Bike", "World/Water", "World/Sky/Dome", "Moments"]: main.get_node(what).visible = false          # they move by themselves
	var bad := 0
	for q: String in o.quality.split(","):
		Settings.values.quality = int(q); Settings.apply(get_tree())
		print("Picture: ", ["Fast", "Normal", "Beautiful"][int(q)])
		var sums := {}
		for place: Array in PLACES:
			get_tree().paused = false
			var road: Array = Ground.world.roads[place[0]]; var i: int = posmod(place[1], road.size())
			camera.position = _at(road, i); camera.look_at(_at(road, i + 5))
			RenderingServer.global_shader_parameter_set("player_pos", camera.position)
			for k in 30: await get_tree().process_frame
			get_tree().paused = true; RenderingServer.global_shader_parameter_set("wind", 0.0)
			var before := await _picture(); var line := ""
			for part: String in ["nothing", "Trees", "Stones", "Shadows", "Things"] + main.get_node("World/Plants").get_children().map(func(one: Node) -> String: return one.name):
				_nearer(part, 1.0); var now := await _picture(); _nearer(part, -1.0)
				var seen: Dictionary = before.compute_image_metrics(now, false)
				sums[part] = sums.get(part, Vector2.ZERO) + Vector2(seen.mean, seen.root_mean_squared) / PLACES.size()
				line += "  %s %.2f" % [part, seen.root_mean_squared]
			if o.each == "1": print("  ", place, line)
		for part: String in sums:
			var over: bool = sums[part].y > LIMIT.get(part, LIMIT_OTHERS); bad += int(over)
			print("  %-10s mean %.3f   strong %.2f%s" % [part, sums[part].x, sums[part].y, "   FAILED: you see it appear" if over else ""])
	print("APPEAR %s" % ("passed" if bad == 0 else "failed")); get_tree().quit(bad)

func _picture() -> Image:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image(); image.convert(Image.FORMAT_RGB8)
	return image

func _process(_delta: float) -> void: Settings._since = 0.0

## As if everything of this part stood so many metres nearer.
func _nearer(part: String, metres: float) -> void:
	if part in ["Trees", "Stones"]:
		for level: ShaderMaterial in main.get_node("World/" + part).levels:
			for end: String in ["from", "melt", "to"]:
				var at: Variant = level.get_shader_parameter(end)
				if at and at > 0.0 and at < 1e5: level.set_shader_parameter(end, at + metres)
	elif part == "Shadows":
		var ghost: ShaderMaterial = main.get_node("World/Trees").shadow; ghost.set_shader_parameter("to", ghost.get_shader_parameter("to") + metres)
	elif part == "Things":
		for one: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
			if one.visibility_range_end > 0.0: one.visibility_range_end += metres
			if one.visibility_range_begin > 0.0: one.visibility_range_begin += metres
	elif part != "nothing":
		var plant := main.get_node("World/Plants/" + part); plant._far += metres * 2.0; plant._at = Vector2i(1 << 30, 0); plant._process(0.0)          # a plant half as far as the last one: one metre
		plant.material.set_shader_parameter("reach", plant._far)

func _at(road: Array, i: int) -> Vector3:
	var p: Array = road[mini(i, road.size() - 1)]
	return Vector3(p[0], Ground.height(p[0], p[2]) + 1.7, p[2])
