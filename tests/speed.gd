extends Node
## Frame times of the whole game from the places you spend time in, for each Picture setting.
## Run: bash tools/shot.sh run=res://tests/speed.tscn gpu=amd size=1920x1080 [quality=0,1,2] [views=yard,living] [season=winter]
## phone=1 quality=0 draws what a phone draws on Fast.
## With asleep=1 the house is as you find it: dusty and broken. With strip=1 it stays in the first view and takes the parts of the game away one by one, to show what each costs.

const HOUSE := Vector3(324.5, 80.91, 116.5)
const LIMIT := [7.0, 11.0, 16.0, 5.5]          ## ms of graphics work on the laptop's built-in chip. Fast leaves room for a chip half as strong.
const VIEWS := {                          # eye, what it looks at (height as metres above the ground there when it is under 20), hour
	"arrival": [Vector3(819.5, 1.7, 374.2), Vector3(792.3, 1.2, 387.6), 17.4],
	"yard": [Vector3(304, 1.7, 122), Vector3(330, 5, 109), 17.4],
	"living": [HOUSE + Vector3(1.0, 2.1, -11.5), HOUSE + Vector3(4.6, 1.3, -5.5), 19.0],
	"kitchen": [HOUSE + Vector3(4.4, 7.8, -11.8), HOUSE + Vector3(1.5, 7.0, -7.0), 10.0],
	"nook": [HOUSE + Vector3(4.4, 4.95, -8.2), HOUSE + Vector3(0.6, 4.2, -5.5), 10.0],
	"art": [HOUSE + Vector3(4.4, 4.95, -9.6), HOUSE + Vector3(1.0, 4.4, -12.3), 10.0],
	"roof": [HOUSE + Vector3(0.95, 12.75, -9.5), Vector3(-60, 1, 60), 20.0],
	"lane": [Vector3(-112, 1.7, 62), Vector3(-123, 3, 18), 9.0],
	"market": [Vector3(-84, 1.7, 134), Vector3(-62, 1.5, 118), 10.0],
	"village": [Vector3(-150, 14, 70), Vector3(-60, 5, 20), 8.0],
	"bridge": [Vector3(66, 1.7, 62), Vector3(-20, 3, 40), 15.0],
	"farmstead": [Vector3(621.4, 1.7, -292.8), Vector3(628.8, 2, -303.2), 10.0],
	"pass": [Vector3(-404, 2.2, -748), Vector3(-505, 5, -816), 10.0],
	"pasture": [Vector3(-204, 2.6, -772), Vector3(-184, 1, -798), 10.0],
	"crater": [Vector3(562, 2.2, -748), Vector3(512, 3, -812), 10.0],
	"air": [Vector3(-330, 215, 90), Vector3(-100, 80, 90), 14.0],
	"night": [Vector3(304, 1.7, 122), Vector3(330, 5, 109), 21.0]}
const PARTS := ["Moments", "shadows", "World/Plants/Grass", "World/Plants", "World/Trees", "World/Stones", "World/Water", "Village", "Farm", "People", "UI", "House", "World/Sky/Dome", "World/Ground", "World", "Player", "Bike", "."]

var main: Main
var camera := Camera3D.new()

func _ready() -> void:
	var o := {"quality": "0,1,2", "views": ",".join(VIEWS.keys()), "strip": "0", "lamps": "108", "season": "autumn", "asleep": "0", "phone": "0"}
	for pair in OS.get_cmdline_user_args(): o[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Game.save_path = "user://shot_save"; Settings.phone = o.phone == "1"
	Settings.path = "user://shot_settings.cfg"
	Settings.put("quality", 1, get_tree())
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame          # the start is over when the letter lies on the screen
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	main.ui.mode = "play"; main.ui.get_node("Letter").visible = false; main.ui.get_node("Fade").color.a = 0.0
	for flag: String in ["door_fell", "door_hung", "stove_lit", "forge_lit", "school_roof", "wall_open"]: Game.flags[flag] = true          # after the letter: a new story starts with nothing
	if o.asleep == "0": for room: String in ["living", "bedroom", "kitchen", "nook", "library", "guest", "art", "bathroom", "prayer", "balcony", "terrace"]: Game.flags["room_" + room] = true
	Game.lamps = range(1, int(o.lamps) + 1); Game.day = 9; Game.set_flag("season", o.season); Game.flags.story_sky = ["rain" if o.season == "monsoon" else "clear", 9]; Game.weather = Game.flags.story_sky[0]; Game.loaded.emit()
	camera.fov = 70.0; camera.far = 4000.0; camera.near = 0.05
	add_child(camera); camera.make_current()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("%s, %s, %d lamps lit, %s" % [RenderingServer.get_video_adapter_name(), get_viewport().size, Game.lamps.size(), o.season])
	var slow := 0
	for q: String in o.quality.split(","):
		Settings.values.quality = int(q); Settings.apply(get_tree()); Engine.max_fps = 0          # a chip with time to spare slows itself down and looks weak
		print("Picture: ", ["Fast", "Normal", "Beautiful"][int(q)], " on a phone" if Settings.phone else "", ", limit %.1f ms" % LIMIT[Settings.level()])
		for view: String in o.views.split(","):
			_go(VIEWS[view])
			var ms := await _measure(view)
			if ms.x > LIMIT[Settings.level()]: slow += 1
			if o.strip == "1":
				await _strip(ms)
				return
	print("SPEED ", "PASS" if slow == 0 else "FAIL: %d views over the limit" % slow)
	get_tree().quit(1 if slow else 0)

func _go(view: Array) -> void:
	Game.hour = view[2]; Game.loaded.emit()
	camera.position = _spot(view[0]); camera.look_at(_spot(view[1]))
	RenderingServer.global_shader_parameter_set("player_pos", camera.position)

## The game may not make the picture less sharp while it is measured.
func _process(_delta: float) -> void: Settings._since = 0.0

func _spot(p: Vector3) -> Vector3: return p if p.y > 20.0 else Vector3(p.x, Ground.height(p.x, p.z) + p.y, p.z)

## The middle frame of sixty, so one hiccup of the computer does not count.
func _measure(what: String) -> Vector3:
	var view := get_viewport().get_viewport_rid()
	for i in 40: await get_tree().process_frame
	var gpu := []; var cpu := []; var whole := []
	for i in 60:
		var before := Time.get_ticks_usec()
		await get_tree().process_frame
		whole.append((Time.get_ticks_usec() - before) / 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu())
	for list: Array in [gpu, cpu, whole]: list.sort()
	assert(is_equal_approx(get_viewport().scaling_3d_scale, Settings.most(get_window().size.y)))
	print("  %-22s graphics %5.1f ms   processor %4.1f ms   frame %5.1f ms   %7d triangles %5d draws" % [what, gpu[30], cpu[30], whole[30],
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	return Vector3(gpu[30], cpu[30], whole[30])

func _strip(before: Vector3) -> void:
	for part: String in PARTS:
		if part == "shadows":
			for light: Light3D in main.find_children("*", "Light3D", true, false): light.shadow_enabled = false
		elif part == ".": main.free()
		else: main.get_node(part).free()
		var now := await _measure("without " + part)
		print("     %s cost: graphics %.1f, processor %.1f, frame %.1f ms" % [part, before.x - now.x, before.y - now.y, before.z - now.z])
		before = now
	get_tree().quit()
