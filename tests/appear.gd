extends Node
## How much of the picture grows or changes shape only because you come nearer. The world stands still at places along the roads,
## the distance rules of one part move two metres, and the spots that differ between the two pictures are what you would see appear.
## Run: bash tools/shot.sh run=res://tests/appear.tscn size=1920x1080 [quality=0,1] [season=autumn] [each=1]

const STEP := 2.0                         ## metres
const SEEN := 8.0                         ## of 255: a spot (24 x 24 dots of a 1920 x 1080 screen) that changes more than this in two metres catches the eye; an outline that shifts by a dot does not
const LIMIT := 12.0                       ## such spots, of 3600, on average for each part
var main: Main
var _last: Image

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var o := {"quality": "0,1", "season": "autumn", "each": "0", "phone": "0"}
	for pair in OS.get_cmdline_user_args(): o[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Settings.phone = o.phone == "1"; Game.save_path = "user://shot_save"; Settings.path = "user://shot_settings.cfg"
	Settings.put("quality", 1, get_tree())
	main = load("res://scenes/main.tscn").instantiate(); main.process_mode = PROCESS_MODE_PAUSABLE; add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame          # the start is over when the letter lies on the screen
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	main.ui.mode = "play"; main.ui.visible = false
	Game.lamps = range(1, 60); Game.day = 9; Game.set_flag("season", o.season); Game.flags.story_sky = ["clear", 9]; Game.weather = "clear"; Game.hour = 11.0; Game.loaded.emit()
	var camera := Camera3D.new(); camera.fov = 70.0; camera.far = 4000.0; add_child(camera); camera.make_current()
	for what: String in ["People", "Player", "Bike", "World/Water", "World/Butterflies", "Moments"]: main.get_node(what).visible = false          # they move by themselves
	var bad := 0; var places := []
	for road: Array in Ground.world.roads.values():
		for i in range(4, road.size() - 6, maxi(road.size() / 6, 1)): places.append([road, i])
	for q: String in o.quality.split(","):
		Settings.values.quality = int(q); Settings.apply(get_tree())
		print("Picture: ", ["Fast", "Normal", "Beautiful"][int(q)])
		var sums := {}; var most := {}
		for place: Array in places:
			get_tree().paused = false
			camera.position = _at(place[0], place[1]); camera.look_at(_at(place[0], place[1] + 5))
			RenderingServer.global_shader_parameter_set("player_pos", camera.position)
			await get_tree().create_timer(0.7).timeout          # a lamp looks twice a second whether you are near
			get_tree().paused = true; RenderingServer.global_shader_parameter_set("wind", 0.0)
			var line := ""
			for part: String in ["nothing", "Trees", "Stones", "Shadows", "Things", "Ground"] + main.get_node("World/Plants").get_children().map(func(one: Node) -> String: return one.name):
				var before := await _picture(); var was := _last          # a new one each time: the clouds go on
				_nearer(part, STEP); var now := await _picture(); _nearer(part, -STEP)
				var spots := 0; var worst := 0
				for n in range(0, before.size(), 3):
					var change := maxi(maxi(absi(before[n] - now[n]), absi(before[n + 1] - now[n + 1])), absi(before[n + 2] - now[n + 2]))
					spots += int(change > SEEN); worst = maxi(worst, change)
				sums[part] = sums.get(part, Vector2.ZERO) + Vector2(float(spots) / places.size(), 0.0); sums[part].y = maxf(sums[part].y, worst)
				line += "  %s %d" % [part, spots]
				if spots > most.get(part, 0):                                          # keep the worst place: left before, right two metres nearer
					most[part] = spots; var both := Image.create(1920, 540, false, Image.FORMAT_RGB8)
					for k in 2:
						var half := ([was, _last][k] as Image).duplicate() as Image; half.resize(960, 540); both.blit_rect(half, Rect2i(0, 0, 960, 540), Vector2i(960 * k, 0))
					both.save_png("res://build/shots/appear_%s%s_%s.png" % [o.phone, q, part])
			if o.each == "1": print("  ", place[1], camera.position.round(), line)
		for part: String in sums:
			var over: bool = sums[part].x > LIMIT; bad += int(over)
			print("  %-10s spots %6.1f   strongest %3d%s" % [part, sums[part].x, sums[part].y, "   FAILED: you see it appear" if over else ""])
	print("APPEAR %s" % ("passed" if bad == 0 else "failed")); get_tree().quit(bad)

func _picture() -> PackedByteArray:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image(); image.convert(Image.FORMAT_RGB8)
	_last = image.duplicate(); image.resize(80, 45, Image.INTERPOLATE_LANCZOS)
	return image.get_data()

func _process(_delta: float) -> void: Settings._since = 0.0

## As if everything of this part stood so many metres nearer.
func _nearer(part: String, metres: float) -> void:
	if part in ["Trees", "Stones"]:
		for level: ShaderMaterial in main.get_node("World/" + part).levels:
			for end: String in ["from", "melt", "to", "melted"]:
				var at: Variant = level.get_shader_parameter(end)
				if at and at > 0.0 and at < 1e5: level.set_shader_parameter(end, at + metres)
			var thins: Variant = level.get_shader_parameter("thins")
			if thins: level.set_shader_parameter("thins", thins + Vector2(metres, metres))
	elif part == "Shadows":
		var ghost: ShaderMaterial = main.get_node("World/Trees").shadow; ghost.set_shader_parameter("to", ghost.get_shader_parameter("to") + metres)
	elif part == "Things":
		for one: GeometryInstance3D in main.find_children("*", "GeometryInstance3D", true, false):
			if one.visibility_range_end > 0.0: one.visibility_range_end += metres
			if one.visibility_range_begin > 0.0: one.visibility_range_begin += metres
	elif part == "Ground":
		var paint: ShaderMaterial = main.get_node("World/Ground").material; paint.set_shader_parameter("reach", paint.get_shader_parameter("reach") + metres)
	elif part != "nothing":
		var plant := main.get_node("World/Plants/" + part); plant._far += metres * 2.0; plant._at = Vector2i(1 << 30, 0); plant._process(0.0)          # a plant half as far as the last one: one metre
		plant.material.set_shader_parameter("reach", plant._far)

func _at(road: Array, i: int) -> Vector3:
	var p: Array = road[mini(i, road.size() - 1)]
	return Vector3(p[0], Ground.height(p[0], p[2]) + 1.7, p[2])
