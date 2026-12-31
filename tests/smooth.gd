extends Node3D
## Rides a camera along the roads at bicycle speed in real time and catches every slow frame: a hitch you feel, even when the average is fine.
## Run: bash tools/shot.sh run=res://tests/smooth_speed.tscn gpu=amd size=1920x1080 [quality=0] [secs=12] [season=winter]          (wing=1 secs=40: under the wing from Flying hill instead)

const RIDES := {"arrival": ["arrival", 8], "past the house": ["arrival", -45], "village": ["ring", 0], "far side": ["ring", 220]}
var main: Main
var pre := 0          ## when the scripts were done and drawing began
var post := 0         ## when drawing was done
const NEW := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

func _ready() -> void:
	var o := {"quality": "0", "secs": "12", "lamps": "108", "season": "autumn", "wing": "0"}
	for pair in OS.get_cmdline_user_args(): o[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Game.save_path = "user://shot_save"; Settings.path = "user://shot_settings.cfg"
	Settings.put("quality", int(o.quality), get_tree())
	var began := Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	for i in 3: await get_tree().process_frame
	print("%s, loaded in %.1f s, %d nodes, memory %d MB, graphics memory %d MB" % [RenderingServer.get_video_adapter_name(), (Time.get_ticks_msec() - began) / 1000.0, get_tree().get_node_count(),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6])
	while main.ui.mode != "letter": await get_tree().process_frame          # the start is over when the letter lies on the screen
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	main.ui.mode = "play"; main.ui.get_node("Letter").visible = false; main.ui.get_node("Fade").color.a = 0.0
	for flag: String in ["door_fell", "door_hung", "stove_lit", "forge_lit", "school_roof", "wall_open"]: Game.flags[flag] = true          # after the letter: a new story starts with nothing
	for room: String in ["living", "bedroom", "kitchen", "nook", "library", "guest", "art", "bathroom", "prayer", "balcony", "terrace"]: Game.flags["room_" + room] = true
	Game.lamps = range(1, int(o.lamps) + 1); Game.day = 9; Game.set_flag("season", o.season); Game.flags.story_sky = ["rain" if o.season == "monsoon" else "clear", 9]; Game.weather = Game.flags.story_sky[0]; Game.loaded.emit()
	var camera := Camera3D.new(); camera.fov = 70.0; camera.far = 4000.0; add_child(camera); camera.make_current()
	await get_tree().create_timer(2.0).timeout
	RenderingServer.frame_pre_draw.connect(func() -> void: pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: post = Time.get_ticks_usec())
	var bad := 0; var shaders := 0.0
	var flies: bool = o.wing == "1"
	if flies: await _take_off()
	for what: String in RIDES if not flies else ["under the wing"]:
		var ride: Array = RIDES.get(what, RIDES.village); var road: Array = Ground.world.roads[ride[0]]; var i: int = posmod(ride[1], road.size()); var into := 0.0
		var times := []; var scripts := []; var hitches := []; var left := float(o.secs); var before := Time.get_ticks_usec(); began = before
		while left > 0.0:
			await get_tree().process_frame
			var now := Time.get_ticks_usec(); var ms := (now - before) / 1000.0; before = now; left -= ms / 1000.0
			times.append(ms)
			scripts.append((pre - began) / 1000.0)
			var made: float = NEW.reduce(func(sum: float, m: int) -> float: return sum + Performance.get_monitor(m), 0.0)
			if ms > 20.0 and times.size() > 10: hitches.append("%.0f ms at %.0f,%.0f after %.1f s (scripts %.0f, drawing %.0f, rest %.0f, new shaders %d)" % [ms, camera.position.x, camera.position.z, Time.get_ticks_msec() / 1000.0, (pre - began) / 1000.0, (post - pre) / 1000.0, (now - post) / 1000.0, made - shaders])
			began = now; shaders = made
			if flies: camera.position = main.player.global_position; continue
			into += 9.0 * minf(ms / 1000.0, 0.05)
			var a := _at(road, i); var b := _at(road, i + 1)
			while into > a.distance_to(b): into -= a.distance_to(b); i += 1; a = _at(road, i); b = _at(road, i + 1)
			var ahead := _at(road, i + 4); camera.position = camera.position.lerp(a.lerp(b, into / a.distance_to(b)), 0.3) if times.size() > 5 else a
			if camera.position.distance_to(ahead) > 1.0: camera.look_at(ahead)
			RenderingServer.global_shader_parameter_set("player_pos", camera.position); main.player.global_position = camera.position
		var sorted := times.slice(10); sorted.sort(); scripts = scripts.slice(10); scripts.sort()
		bad += hitches.size()
		print("  %-15s middle %.1f ms, slowest 1 in 100 %.1f ms, slowest %.1f ms; scripts middle %.1f, 1 in 100 %.1f, slowest %.1f" % [what, sorted[sorted.size() / 2], sorted[sorted.size() * 99 / 100], sorted[-1], scripts[scripts.size() / 2], scripts[scripts.size() * 99 / 100], scripts[-1]])
		for one: String in hitches.slice(0, 8): print("      ", one)
	print("SMOOTH ", "PASS" if bad == 0 else "FAIL: %d hitches" % bad)
	get_tree().quit(1 if bad else 0)

func _take_off() -> void:
	var wing: Paraglider = main.get_node("World/Paraglider"); Story.step = Story.steps.filter(func(step: Dictionary) -> bool: return step.id == "kites")[0]; Game.set_flag("wing_read"); wing._open()
	main.player.get_off(); main.player.put(wing.thing.global_position, 0.0); main.player.camera.make_current(); await get_tree().create_timer(2.0).timeout
	wing._use(); await get_tree().create_timer(2.5).timeout; Input.action_press("forward")
	while wing.state != Paraglider.FLIES: await get_tree().process_frame
	Input.action_release("forward")

func _at(road: Array, i: int) -> Vector3:
	var p: Array = road[mini(i, road.size() - 1)]
	return Vector3(p[0], Ground.height(p[0], p[2]) + 1.7, p[2])
