extends Node
## The same seven places in all six seasons, into build/shots/season_<place>_<season>.png, and how long each change takes.
## Run: bash tools/shot.sh run=res://tests/seasons.tscn gpu=amd size=1280x720 [seasons=winter,spring] [views=house,pass] [hour=10] [weather=clear] [quality=1]

const VIEWS := {                          # eye, what it looks at: heights under 30 are metres above the ground there
	"house": [Vector3(304, 1.7, 122), Vector3(330, 5, 109)],
	"village": [Vector3(-108, 2.4, 58), Vector3(-124, 6, 14)],
	"terraces": [Vector3(-296, 7, 300), Vector3(-190, 2, 350)],
	"road": [Vector3(676, 2.3, 358.5), Vector3(600, 146, 402)],
	"pass": [Vector3(-404, 2.2, -748), Vector3(-505, 5, -816)],
	"pasture": [Vector3(-204, 2.6, -772), Vector3(-184, 1, -798)],
	"crater": [Vector3(562, 2.2, -748), Vector3(512, 3, -812)]}

func _ready() -> void:
	var o := {"seasons": ",".join(Season.rows.keys().slice(1)), "views": ",".join(VIEWS.keys()), "hour": "10", "weather": "clear", "quality": "1"}
	for pair in OS.get_cmdline_user_args(): o[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Game.save_path = "user://shot_save"; Settings.path = "user://shot_settings.cfg"
	Settings.put("quality", int(o.quality), get_tree())
	var main: Main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame          # the start is over when the letter lies on the screen
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	main.ui.mode = "play"; main.ui.get_node("Letter").visible = false; main.ui.get_node("Fade").color.a = 0.0; main.ui.get_node("Hud").visible = false
	Game.lamps = range(1, 40); Game.day = 9; Game.hour = float(o.hour); Game.loaded.emit()
	var camera := Camera3D.new(); camera.fov = 70.0; camera.far = 4000.0; camera.near = 0.05; add_child(camera); camera.make_current()
	for season: String in o.seasons.split(","):
		var began := Time.get_ticks_msec()
		Game.set_flag("season", season); Game.flags.story_sky = [o.weather, Game.day]; Game.weather = o.weather; main.get_node("World/Sky").jump()
		for i in 4: await get_tree().process_frame
		print("%s: %d ms" % [season, Time.get_ticks_msec() - began])
		for view: String in o.views.split(","):
			camera.position = _spot(VIEWS[view][0]); camera.look_at(_spot(VIEWS[view][1])); main.player.global_position = camera.position + Vector3.UP * 3.0
			RenderingServer.global_shader_parameter_set("player_pos", camera.position)
			await get_tree().create_timer(1.6 if view == "pass" else 0.6).timeout
			Game.hour = float(o.hour); main.get_node("World/Sky").jump()
			for i in 20: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://build/shots/season_%s_%s.jpg" % [view, season], 0.92)
	get_tree().quit()

func _process(_delta: float) -> void: Settings._since = 0.0

func _spot(p: Vector3) -> Vector3: return p if p.y > 30.0 else Vector3(p.x, Ground.height(p.x, p.z) + p.y, p.z)
