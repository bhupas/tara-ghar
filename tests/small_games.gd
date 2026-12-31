extends Node
## A robot flies the kite, swings on the swing and hangs under the wing with the keys alone, in the real game: each must do its work and set you free.
## Run: "$GODOT" --headless --fixed-fps 60 --path . res://tests/small_games.tscn          (with -- kite: only that one)
## With pictures in build/shots: bash tools/shot.sh run=res://tests/small_games.tscn gpu=amd kite shots season=dashain hour=16          (wing low shots: how it lands)

var main: Main
var wrong := 0
var shots := false

func _ready() -> void:
	Game.save_path = "user://small_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true); Settings.put("quality", 1, get_tree())
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	for i in 2: main.ui.closed.emit()          # his letter, then the one from the cat
	await _wait(1.0); main.player.get_off(); main.ui.get_node("Fade").color.a = 0.0
	var words := Array(OS.get_cmdline_user_args()); shots = "shots" in words; var hour := 16.0
	for word: String in words:
		if word.begins_with("hour="): hour = float(word.get_slice("=", 1))
		if word.begins_with("season="): Game.set_flag("season", word.get_slice("=", 1))
	Game.hour = hour; Game.day = 4; Game.weather = "clear"; main.get_node("World/Sky").jump()
	var games := ["kite", "swing", "wing"]; var asked := games.filter(func(game: String) -> bool: return game in words)
	for game: String in asked if asked else games: await call("_" + game)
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

func _swing() -> void:
	var swing: Swing = main.get_node("World/Swing"); var seat: Interactable = get_tree().get_nodes_in_group("seats").filter(func(one: Node) -> bool: return one is Interactable and one.id == "swing_seat")[0]; var at := seat.global_position
	await _stand(at + Vector3(-5, 0, 6.5), at + Vector3(0, 2.2, 0)); await _shot("swing_side"); await _stand(at + Vector3(-1.7, 0, 0.4), at)
	_true(main.player.aim == seat, "you can sit on the swing"); await _press("use"); await _wait(0.3); _true(swing.player == main.player and main.ui.mode == "game", "you sit")
	var seconds := 0.0; var high := 0.0; var shown := {}
	while seconds < 90.0 and not Story.talk:
		await get_tree().process_frame; seconds += get_process_delta_time(); high = maxf(high, swing.angle)
		if swing.still() > 0.6 and not swing._pushed and absf(swing.angle) > 0.05: _press("use")
		if swing.angle > Swing.FULL - 0.1 and absf(swing.speed) < 0.08 and "top" not in shown: shown.top = true; await _shot("swing_top")
		if swing.angle < -Swing.FULL + 0.2 and absf(swing.speed) < 0.08 and "back" not in shown: shown.back = true; await _shot("swing_back")
		if shown.has("top") and absf(swing.angle) < 0.05 and "low" not in shown: shown.low = true; await _shot("swing_low")
	print("swing: %.0f s, %.2f radians" % [seconds, high]); _true(high <= Swing.FULL + 0.06, "never over the beam"); _true(103 in Game.lamps and Game.has_flag("swung"), "lamp 103 burns"); await _read()
	await _wait(1.0); _true(main.ui.mode == "game" and swing.player != null, "you still swing"); await _press("jump")
	await _until(func() -> bool: return swing.player == null, 12.0, "it comes to rest"); _true(main.ui.mode == "play" and not main.player.frozen and main.player.seat == null, "and you stand on the earth")
	await _wait(0.4); _true(main.player.rig.global_position.distance_to(main.player.global_position) < 2.0, "with your eyes on your body"); await _until(func() -> bool: return not swing.is_processing(), 60.0, "and the swing hangs still")

func _wing() -> void:
	var wing: Paraglider = main.get_node("World/Paraglider"); var at := wing.thing.global_position; var player := main.player
	await _stand(at + Vector3(2.6, 0, 1.0), at); _true(player.aim == null and not wing.get_node("Wing").visible, "before the kites there is no wing")
	Story.step = Story.steps.filter(func(step: Dictionary) -> bool: return step.id == "kites")[0]; Story.step_changed.emit(Story.step); await _wait(0.3); await _shot("wing_grass")
	_true(player.aim == wing.thing, "it lies in the grass"); await _press("use"); await _read(); await _press("use"); _true(wing.state == Paraglider.RUNS and main.ui.mode == "game", "you take it")
	await _wait(1.2); await _shot("wing_rises"); await _wait(1.3); player.pitch = 1.1; wing._looked = 0.0; await _wait(0.1); await _shot("wing_over_you"); player.pitch = 0.0
	await _press("use"); _true(wing.state == Paraglider.LIES and main.ui.mode == "play" and player.is_physics_processing(), "and leave it again"); await _wait(2.2); await _shot("wing_left")
	await _stand(at + Vector3(2.6, 0, 1.0), at); wing._home(); await _wait(0.3); await _press("use"); await _wait(2.5)
	_hold("forward", true); await _until(func() -> bool: return wing.state == Paraglider.FLIES, 8.0, "you run, and the hill is gone"); await _shot("wing_up"); await _wait(3.0); _hold("forward", false)
	var from := player.global_position; var high := 0.0; var seconds := 0.0; var taken := {}
	var low := "low" in OS.get_cmdline_user_args()          # pictures of the landing: a run with a window has no time for the whole way down
	if low: wing.air.at = Ground.on(-200, 130) + Vector3.UP * 11.0
	for one: Array in [["left", 4.0], ["right", 7.0], ["left", 3.0]] if not low else [["left", 1.0]]: _hold(one[0], true); await _wait(one[1]); await _shot("wing_" + one[0]); _hold(one[0], false); await _wait(2.0)
	_true(player.rig.global_position.distance_to(wing.air.at) < 2.0 and player.global_position.distance_to(from) > 30.0, "you are where the wing is"); _true(low or "land" in wing.get_node("Words/Keys").text, "and it says how to come down")
	while seconds < 400.0 and wing.state == Paraglider.FLIES:
		await get_tree().process_frame; seconds += get_process_delta_time(); high = maxf(high, player.global_position.y - Ground.height(player.global_position.x, player.global_position.z))
		_hold("back", low or seconds > 60.0)
		for second: int in [1, 5, 10, 30]: if seconds > second and second not in taken: taken[second] = true; await _shot("wing_air_%d" % second)
		if wing.air and wing.air.goal and "goal" not in taken: taken.goal = true; await _shot("wing_low")
	_hold("back", false); print("wing: %.0f s, %.0f m over the ground, down at %s" % [seconds, high, player.global_position])
	await _wait(0.3); _true(wing.state == Paraglider.LIES and main.ui.mode == "play" and not player.frozen and player.is_physics_processing() and not player.get_node("Shape").disabled, "you stand on your own legs")
	await _wait(2.0); await _shot("wing_down"); _true(absf(player.global_position.y - Ground.height(player.global_position.x, player.global_position.z)) < 0.5 and Ground.water_depth(player.global_position.x, player.global_position.z) == 0.0, "on dry ground")
	await _stand(wing.thing.global_position + wing.air.way() * 2.5, wing.thing.global_position); await _shot("wing_behind"); _true(player.aim == wing.thing, "it lies behind you"); await _press("use")
	await _wait(0.2); _true(wing.state == Paraglider.RESTS and wing.thing.global_position.distance_to(at) < 0.5, "and goes home"); _never_hangs(wing)

## Straight on from these places the wind held you still in the air over a wood, for ever: it lets nobody fly into a hill, and she was too high to be set down.
func _never_hangs(wing: Paraglider) -> void:
	for one: Array in [[Vector3(588, 174, 487), 0.0], [Vector3(456, 144, 304), 5.1], [Vector3(199, 113, -48), 3.4]]:
		var air := Flying.new(); air.tops = wing._top; air.fly(one[0], one[1]); var t := 0.0
		for warm: Node3D in wing.get_node("Warm").get_children(): air.warm.append(Vector2(warm.global_position.x, warm.global_position.z))
		while t < 300.0 and air.step(1.0 / 30.0, 0.0, -1.0) != "down": t += 1.0 / 30.0
		_true(t < 300.0, "who only brakes comes down: from %s she hangs at %s" % [one[0], air.at])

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
