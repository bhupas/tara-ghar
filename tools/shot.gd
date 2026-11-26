extends Node
## Takes one picture of a scene. Use tools/shot.sh; see AGENTS.md for the options.

func _ready() -> void:
	var o := {"scene": "res://scenes/main.tscn", "cam": "", "look": "", "hour": "12", "weather": "clear", "fov": "70", "wait": "40", "secs": "0", "out": "shot.png", "flags": "", "lamps": "", "fps": "0", "wet": "", "mode": "", "say": "", "quality": "1", "season": "autumn"}
	for pair in OS.get_cmdline_user_args():
		o[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	Game.save_path = "user://shot_save"
	Settings.path = "user://shot_settings.cfg"          # never the player's own
	Settings.put("quality", int(o.quality), get_tree())
	Game.hour = float(o.hour); Game.weather = o.weather
	if o.wet != "": RenderingServer.global_shader_parameter_set("wet", float(o.wet))
	var scene := load(o.scene) as PackedScene
	if scene == null: return get_tree().quit(1)
	add_child(scene.instantiate())
	var screens := find_children("UI", "CanvasLayer", true, false)
	if screens: while screens[0].mode != "letter": await get_tree().process_frame          # the start is over
	for flag: String in o.flags.split(",", false): Game.set_flag(flag)          # only now: a new story starts with none
	for lamp: String in o.lamps.split(",", false): Game.light(int(lamp))
	Game.set_flag("season", o.season); Game.hour = float(o.hour); Game.weather = o.weather; Game.flags.story_sky = [o.weather, Game.day]; Game.loaded.emit()          # and with its own hour
	if screens and o.mode != "":            # mode=book, letter, menu or play shows that page of the interface
		screens[0].get_node("Fade").color.a = 0.0
		screens[0].mode = o.mode
		if o.say != "": Story.say(o.say)
		if o.mode == "menu": screens[0].get_node("Menu/Options").visible = true
	if o.cam != "":
		var camera := Camera3D.new()
		camera.fov = float(o.fov); camera.far = 4000.0; camera.near = 0.05
		add_child(camera)
		camera.position = _spot(o.cam)
		camera.look_at(_spot(o.look))
		camera.make_current()
		RenderingServer.global_shader_parameter_set("player_pos", camera.position)
	for i in int(o.wait): await get_tree().process_frame
	await get_tree().create_timer(float(o.secs)).timeout          # for things that fade in
	if o.fps == "1":
		var view := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(view, true)
		var gpu := 0.0; var cpu := 0.0; var worst := 0.0; var start := Time.get_ticks_usec()
		for i in 120:
			var before := Time.get_ticks_usec()
			await get_tree().process_frame
			worst = maxf(worst, (Time.get_ticks_usec() - before) / 1000.0)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(view) / 120.0
			cpu += (RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()) / 120.0
		print("frame %.1f ms (worst %.1f), gpu %.1f ms, render cpu %.1f ms, %d triangles, %d draws, %s" % [(Time.get_ticks_usec() - start) / 120000.0, worst, gpu, cpu,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_video_adapter_name()])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/shots/" + o.out)
	print("saved build/shots/", o.out)
	get_tree().quit()

## A picture shows the setting it was asked for, however slow the computer is just now.
func _process(_delta: float) -> void: Settings._since = 0.0

## "x,y,z"; write the height as +1.7 to mean 1.7 m above the ground there.
func _spot(text: String) -> Vector3:
	var p := text.split(",")
	return Vector3(float(p[0]), float(p[1]) + (Ground.height(float(p[0]), float(p[2])) if p[1].begins_with("+") else 0.0), float(p[2]))
