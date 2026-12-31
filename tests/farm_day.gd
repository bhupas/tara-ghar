extends Node
## One whole day on the finished farm, with the keys: harvest, bench, hearth, crate, board, tablet, sleep, and the money in the morning.
## Run: bash tools/test.sh farm_day          (bash tools/shot.sh run=res://tests/farm_day.tscn size=1920x1080 makes pictures: build/shots/farm_*.png)

var main: Main
var wrong := 0

func _ready() -> void:
	Game.save_path = "user://farm_day_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	for i in 2: main.ui.closed.emit()          # his letter, then the one from the cat
	await _wait(0.5); main.ui.mode = "play"; main.player.get_off()
	Story.step = Story.steps[-1]; Game.flags.step = "live"; Game.flags.season = "spring"
	for flag: String in ["door_fell", "stove_lit", "met_maya", "has_seeds", "cooked", "saw_cat", "heard_story", "knows_walk", "knows_use", "knows_book", "has_jars", "has_mat", "has_churn", "has_needles"]: Game.flags[flag] = true
	Game.lamps = range(1, 109); Game.day = 40; Game.hour = 9.0; Game.clock_runs = false
	var field := {}; var crops: Array = Farm.data.crops.keys()
	for i in 120: field[i] = {"crop": crops[(i % 12) / 2 + 6 * (i / 60)], "grown": 1.0, "at": Bed.now(), "wet": Bed.now() + (1.0 if i % 12 < 6 else -1.0)}
	Game.flags.field = field; Game.loaded.emit(); Farm.morning()
	for item: String in {"milk": 6, "wool": 3, "egg": 4, "rice": 1, "tomato": 7, "garlic": 6, "radish": 9, "chilli": 9, "mustard": 8, "bean": 9}: Game.give(item, {"milk": 6, "wool": 3, "egg": 4, "rice": 1, "tomato": 7, "garlic": 6, "radish": 9, "chilli": 9, "mustard": 8, "bean": 9}[item])
	main.player.put(Vector3(309.5, Ground.height(309.5, 104.5) + 0.2, 104.5), 0.0); main.player.yaw = -0.75; main.player.pitch = -0.2; await _shot("all")
	for place: String in ["jars", "churn", "mat", "needles"]:
		await _at("farm_" + place); await _shot("at_" + place); await _tap("use"); _true(main.ui.mode == "talk", "the %s asks what you would like" % place); await _read(); await _shot("ask_" + place); await _tap("use"); await _wait(0.3); _true(Game.has_flag("full_" + place), "something is in the " + place)
	await _shot("bench"); await _at("kitchen_hearth"); await _tap("use"); await _read(); await _shot("ask_hearth"); await _tap("use"); _true(Story._so_many("made_") >= 1, "something is cooked")
	await _at("farm_board"); await _shot("at_board"); Game.give(Farm.data.orders[Game.flags.wishes[0][0]].item, 9); await _tap("use"); await _shot("board"); await _read(); await _shot("board_ask"); var had := Game.count("rupees"); await _tap("use"); await _shot("thanks"); _true(Game.count("rupees") > had, "a wish is done, %d rupees" % (Game.count("rupees") - had)); await _close()
	await _at("farm_crate"); await _shot("at_crate"); await _tap("use"); await _read(); await _shot("crate"); await _tap("use"); _true(Farm.value(Farm.crate()) > 200, "worth %d in the crate" % Farm.value(Farm.crate())); await _close(); await _shot("crate_full")
	for place: String in ["farm_compost", "farm_hay", "farm_hives", "farm_trees_1"]: await _at(place); await _shot("at_" + place.trim_prefix("farm_")); await _tap("use")
	_true(Game.count("compost") >= 4 and Game.count("hay") == 5 and Game.count("own_honey") == 2, "compost, hay and honey: %s" % Game.items)
	await _tap("notebook"); await _wait(0.4); await _shot("map"); var tablet := main.ui.tablet; for i in 6: if tablet.app != "farm": await _tap("bell"); await _wait(0.3)
	var farm: Control = tablet.screen.get_node("Farm"); _true(main.ui.mode == "tablet" and farm.visible, "a key turns to the farm on the tablet (%s)" % tablet.app); await _shot("page"); for tab: String in ["Crops", "Animals", "Make"]: farm.find_child(tab, true, false).pressed.emit(); await _wait(0.2); await _shot("farm_" + tab.to_lower())
	await _tap("notebook"); _true(main.ui.mode == "play", "and another puts it away")
	had = Game.count("rupees"); var earned: int = Game.flags.earned; var crate := Farm.value(Farm.crate()); Game.hour = 21.0; await main._sleep(); _true(Game.flags.earned == earned + crate and Game.count("rupees") >= had + crate and crate > 0, "the crate was fetched: %d rupees" % crate); _true(Farm.rule("farm_jars").prompt.begins_with("Take") or Bed.now() < Game.flags.make_jars.ready, "the jars take a day")
	print("FARM ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	get_tree().quit(1 if wrong else 0)

## Stands before a thing where nothing is in the way, and looks at it.
func _at(id: String) -> void:
	var player := main.player; var thing: Interactable
	for one: Interactable in get_tree().get_nodes_in_group("things"): if one.id == id: thing = one
	if thing == null: _true(false, "there is no " + id); return
	var middle: Vector3 = thing.get_node("Shape").global_position
	for far: float in [1.5, 1.2, 1.9]: for turn in 12:
		var at := middle + Vector3(far, 0, 0).rotated(Vector3.UP, turn * TAU / 12.0); var down := PhysicsRayQueryParameters3D.create(Vector3(at.x, middle.y + 0.3, at.z), Vector3(at.x, middle.y - 4.5, at.z), 1); var floor := player.get_world_3d().direct_space_state.intersect_ray(down); var up: float = floor.position.y if floor else Ground.height(at.x, at.z)
		var eye := PhysicsPointQueryParameters3D.new(); eye.position = Vector3(at.x, up + 1.5, at.z); eye.collision_mask = 1
		if player.get_world_3d().direct_space_state.intersect_point(eye): continue          # nobody can stand inside a wall
		player.put(Vector3(at.x, up + 0.15, at.z), 0.0); await _wait(0.12)
		var way := player.camera.global_position.direction_to(middle); player.yaw = atan2(-way.x, -way.z); player.pitch = asin(way.y); await _wait(0.2)
		if player.aim == thing: return
	_true(false, "%s can be reached; you see %s" % [id, player.aim.id if player.aim else "nothing"])

## Reads until the last line, where one may have to choose.
func _read() -> void:
	for i in 12:
		if main.ui.answers.get_child_count(): await _wait(0.3); main.ui.line.visible_ratio = 1.0; return
		await _tap("use")
	_true(false, "nothing to choose")
func _close() -> void:
	for i in 30:
		if main.ui.mode == "play": return
		for n in main.ui.answers.get_child_count(): if main.ui.answers.get_child(n).get_meta("text") == Farm.data.words.done: main.ui.line.visible_ratio = 1.0; main.ui._choose(n)
		await _tap("use")
func _tap(action: String) -> void:
	for down: bool in [true, false]: var e := InputEventAction.new(); e.action = action; e.pressed = down; Input.parse_input_event(e); await _wait(0.2)
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
func _true(ok: bool, what: String) -> void:
	if ok: print("ok    ", what)
	else: wrong += 1; print("WRONG ", what)
func _shot(what: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await _wait(0.6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/farm_%s.png" % what)
