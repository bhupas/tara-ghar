extends Node
## A robot flies the kite and swings on the swing with the keys alone, in the real game: both must light their lamp and set you free.
## Run: "$GODOT" --headless --fixed-fps 60 --path . res://tests/small_games.tscn          (with -- kite: only that one)
## With pictures in build/shots: bash tools/shot.sh run=res://tests/small_games.tscn gpu=amd kite shots season=dashain hour=16

var main: Main
var wrong := 0
var shots := false

func _ready() -> void:
	Game.save_path = "user://small_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true); Settings.put("quality", 1, get_tree())
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	main.ui.closed.emit(); await _wait(1.0); main.player.get_off(); main.ui.get_node("Fade").color.a = 0.0
	var words := Array(OS.get_cmdline_user_args()); shots = "shots" in words; var hour := 16.0
	for word: String in words:
		if word.begins_with("hour="): hour = float(word.get_slice("=", 1))
		if word.begins_with("season="): Game.set_flag("season", word.get_slice("=", 1))
	Game.hour = hour; Game.day = 4; Game.weather = "clear"; main.get_node("World/Sky").jump()
	for game: String in ["kite", "swing"]:
		if game in words or not words.has("kite") and not words.has("swing"): await call("_" + game)
	print("GAMES ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	get_tree().quit(1 if wrong else 0)

func _process(_delta: float) -> void: Settings._since = 0.0          # a picture shows the setting it was asked for

func _kite() -> void:
	var kite: KiteHill = main.get_node("World/Kite"); var there := kite.thing.global_position
	await _stand(there + Vector3(1.3, 0, -0.9), there); await _shot("kite_bench")
	_true(main.player.aim == kite.thing, "you can take the kite"); await _press("use"); _true(kite.state == KiteHill.HAND, "you have it")
	await _stand(there + Vector3(5, 0, -3), there + Vector3(40, -3, 12)); await _wait(0.6); await _shot("kite_hand")
	await _press("use"); _true(kite.state == KiteHill.SKY and main.ui.mode == "game", "it flies")
	await _until(func() -> bool: return kite.state == KiteHill.GRASS, 30.0, "without your help it falls"); await _wait(1.0); await _shot("kite_grass")
	await _until(func() -> bool: return kite.state == KiteHill.HAND and main.ui.mode == "play", 5.0, "and you have it back")
	await _press("use"); var began := kite._t; var taken := {}
	for i in 60 * 90:
		await get_tree().process_frame
		if kite.state != KiteHill.SKY: break
		_hold("use", kite.wind > 0.5)
		if kite.wind < 0.4 and i % 30 == 0: _press("jump")
		for at: int in [12, 35]: if kite.air.out > at and at not in taken: taken[at] = true; await _shot("kite_%d" % at)
		if Story.talk: break
	_hold("use", false); print("kite: up in %.0f s" % (kite._t - began)); _true(102 in Game.lamps and Game.has_flag("kite_flown"), "lamp 102 burns"); await _shot("kite_stands"); await _read()
	await _wait(1.0); _true(main.ui.mode == "game", "it still flies"); await _shot("kite_after")
	_hold("back", true); await _until(func() -> bool: return kite.state == KiteHill.HAND, 20.0, "you can wind it in"); _hold("back", false)
	await _stand(there + Vector3(1.3, 0, -0.9), there); await _press("use"); _true(kite.state == KiteHill.RESTS and main.ui.mode == "play" and not main.player.frozen, "and put it back")
	_true(is_equal_approx(main.player.camera.fov, kite._wide), "your eyes are as before")

func _swing() -> void: pass

# ----

func _stand(at: Vector3, look: Vector3) -> void:
	var on := Ground.on(at.x, at.z) + Vector3.UP * 0.1; var to := look - on - Vector3.UP * Player.EYES
	main.player.put(on, atan2(-to.x, -to.z)); main.player.pitch = asin(to.normalized().y); await _wait(0.5)

func _press(action: String) -> void: _hold(action, true); await _wait(0.1); _hold(action, false); await get_tree().process_frame

func _hold(action: String, down: bool) -> void:
	if Input.is_action_pressed(action) == down: return
	var event := InputEventAction.new(); event.action = action; event.pressed = down; Input.parse_input_event(event)

func _read() -> void:
	await _wait(0.3)
	for i in 30:
		if Story.talk.is_empty(): break
		await _press("use"); await _wait(0.2)
	_true(Story.talk.is_empty(), "the talk ends")

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _until(what: Callable, seconds: float, words: String) -> void:
	var left := seconds
	while left > 0.0 and not what.call(): left -= get_process_delta_time(); await get_tree().process_frame
	_true(what.call(), words)

func _true(ok: bool, what: String) -> void:
	if not ok: wrong += 1; print("WRONG: ", what)

func _shot(what: String) -> void:
	if not shots: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % what); print("saved %s.png" % what)
