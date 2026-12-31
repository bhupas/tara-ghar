extends Node
## A robot throws a pot, weaves a cloth and folds momo in the real game, only with the actions and a moving hand. Each must end well and leave something.
## Run: "$GODOT" --headless --fixed-fps 60 --path . res://tests/crafts.tscn          (with -- shots momo: with pictures in build/shots, only that one)

var main: Main
var wrong := 0
var shots := false

func _ready() -> void:
	Game.save_path = "user://crafts_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	for i in 2: main.ui.closed.emit()          # his letter, then the one from the cat
	await _wait(1.0); main.player.get_off(); Game.weather = "clear"
	for flag: String in ["door_fell", "door_hung", "stove_lit", "room_living", "room_kitchen", "met_hari", "met_dolma", "met_pema"]: Game.flags[flag] = true
	Story.step = Story.steps.filter(func(step: Dictionary) -> bool: return step.id == "live")[0]; Game.flags.step = "live"; Game.lamps = [1, 2, 3, 4, 5]; Game.hour = 18.4 if "evening" in OS.get_cmdline_user_args() else 15.0; Game.loaded.emit()
	await _wait(0.5)
	while not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
	var only: Array = Array(OS.get_cmdline_user_args()); shots = "shots" in only
	for craft: String in ["pottery", "weaving", "momo"]:
		if only.any(func(word: String) -> bool: return word in ["pottery", "weaving", "momo"]) and craft not in only: continue
		var node: Craft = main.find_children("*", "Craft", true, false).filter(func(one: Craft) -> bool: return one.id == craft)[0]
		await _until(func() -> bool: return main.ui.mode == "play", 20.0, "free before " + craft)
		var body := {"pottery": Vector3(-143, 69.8, 122), "weaving": Vector3(-162.5, 75.5, 122), "momo": Vector3(326.8, 87.3, 105.6)}[craft] as Vector3
		main.player.put(body, 0.0); await _wait(0.5); var began := Time.get_ticks_msec(); var hour := Game.hour
		Story.moment.emit(craft); await _until(func() -> bool: return node.is_processing() and main.ui.get_node("Fade").color.a < 0.05, 8.0, craft + " begins")
		_true(main.keep() and (Game.where.player as Vector3).distance_to(body) < 1.0, "if the phone takes the game away now, you wake up where you stood, not in the floor below the seat")
		await call("_" + craft, node)
		await _until(func() -> bool: return main.player.pitch > -0.3, 12.0, "you look up at " + node.who); await _wait(0.5); await _shot(craft + "_face")
		await _until(func() -> bool: return Story.talk == Story.talks[node.talk], 12.0, "said: " + node.talk)
		await _until_said(); _true(Game.has_flag({"pottery": "pot_made", "weaving": "woven", "momo": "momo_folded"}[craft]), "the story knows it"); await call("_%s_kept" % craft); _true(main.ui.mode == "play" and not main.player.frozen and main.player.seat == null and not node.visible and not node.is_processing(), craft + " is over and you are free")
		_true(main.player.global_position.distance_to(body) < 1.0 and Game.hour > hour and Game.clock_runs, "you stand where you were, half an hour later")
		if shots: print(craft, " took ", (Time.get_ticks_msec() - began) / 1000.0, " s")
	print("CRAFTS ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute("user://crafts_save" + ending)
	get_tree().quit(1 if wrong else 0)

func _pottery(craft: Pottery) -> void:
	await _shot("pot_a"); var low := craft.tall; var pitch := main.player.pitch
	for i in 20: _hand(Vector2(0, -14)); await _wait(0.05)
	_true(craft.tall > low + 0.02 and is_equal_approx(main.player.pitch, pitch), "a hand that strokes upwards draws the wall up (%.3f), and your head stays still" % craft.tall)
	await _hold("forward", 3.0); await _press("use"); _true(craft.wet > 0.9, "water makes it wet"); await _shot("pot_b"); await _hold("forward", 2.5)
	var before := craft.numbers(); await _hold("back", 0.4); await _hold("left", 0.7); _true(craft.numbers() != before, "the wall follows the hand"); await _shot("pot_c")
	await _hold("back", 0.5); await _hold("right", 0.9); await _press("use"); await _hold("forward", 1.2); await _hold("right", 0.35); await _shot("pot_d")
	await _press("jump")

func _pottery_kept() -> void:
	_true(Game.flags.get("pot", []).size() == 12, "the pot is twelve numbers"); _true(27 in Game.lamps, "lamp 27")
	_true(Pottery.shape(Game.flags.pot).get_aabb().size.y > 0.12, "and those make a pot of %s" % Pottery.shape(Game.flags.pot).get_aabb().size)
	_true(main.find_child("YourPot", true, false).visible, "it stands on your shelf")

func _weaving(craft: Weaving) -> void:
	await _press("right"); await _wait(0.2); _true(craft.colour == 1, "the next colour, not %d" % craft.colour)
	for i in 6: _hand(Vector2(30, 0)); await _wait(0.03)
	_true(craft.colour != 1, "a hand to the right takes another"); await _press("left"); await _shot("cloth_a")
	for i in 14:
		if i % 3 == 2 or i > 10: await _press("right"); await _wait(0.1)
		await _press("use"); if i == 7: await _wait(0.35); await _shot("cloth_b")
		await _until(func() -> bool: return craft.rows.size() > i and not craft._flying, 4.0, "row %d" % (i + 1))
		if not craft.is_processing(): break
	await _shot("cloth_c")

func _weaving_kept() -> void:
	_true(Game.flags.get("cloth", []).size() == 14, "of fourteen rows"); _true(main.find_child("YourCloth", true, false).visible, "it hangs in your living room")

func _momo(craft: MomoCraft) -> void:
	for n in 3:
		await _wait(2.2 if n == 0 else 1.2); if n == 0: await _shot("momo_a")
		await _press("use"); await _until(func() -> bool: return craft._beating, 3.0, "the ring comes")
		for i in 9:
			var late := n == 1 and i % 3 == 0
			await _until(func() -> bool: return craft._beating and (craft._phase > 0.93 if not late else craft._phase > 0.45 and craft._phase < 0.6), 3.0, "the beat"); await _press("use"); await _wait(0.2)
			if n < 2 and i == 5: await _shot("momo_b%d" % n)
		if n < 2: await _until(func() -> bool: return craft.made.size() == n + 1, 3.0, "one more"); _true(craft.made[n].count(0.0) == (6 if n == 1 else 9), "it is as you folded it: %s" % [craft.made[n]])
	await _press("jump"); await _until(func() -> bool: return craft.made.size() == 5, 20.0, "Pema folds the rest"); await _shot("momo_c"); await _wait(2.0); await _shot("momo_d")

func _momo_kept() -> void:
	_true(Game.flags.get("momos", []).size() == 5 and main.find_child("YourMomos", true, false).visible, "five momo on your table")

# ---- its hands

func _hand(by: Vector2) -> void: var move := InputEventMouseMotion.new(); move.relative = by; get_viewport().push_input(move, true)
## as a finger on a button does it (scripts/touch.gd)
func _press(action: String) -> void: _event(action, true); await _wait(0.06); _event(action, false); await _wait(0.03)
func _event(action: String, down: bool) -> void: var event := InputEventAction.new(); event.action = action; event.pressed = down; Input.parse_input_event(event)
func _hold(action: String, seconds: float) -> void: _event(action, true); await _wait(seconds); _event(action, false)
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds, false).timeout
func _true(good: bool, what: String) -> void: print("  ok  " if good else "WRONG: ", what); wrong += int(not good)
func _until(good: Callable, seconds: float, what: String) -> void:
	while seconds > 0.0:
		if good.call(): return
		await get_tree().process_frame; seconds -= get_process_delta_time()
	_true(false, what)
func _until_said() -> void:
	for i in 1500:
		if Story.talk.is_empty(): return
		if i % 25 == 0: await _press("use")
		else: await get_tree().process_frame
	_true(false, "the talk ends: %s in %s" % [Story.talk, main.ui.mode])
func _shot(title: String) -> void:
	if not shots: return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % title)
