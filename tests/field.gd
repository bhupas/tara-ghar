extends Node
## Farms like a person: walks along the field with the key held down, digs, plants two kinds, waters, waits and picks.
## Run: bash tools/test.sh field          (bash tools/shot.sh run=res://tests/field.tscn shots makes pictures)

var main: Main
var wrong := 0

func _ready() -> void:
	Game.save_path = "user://field_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	for i in 2: main.ui.closed.emit()          # his letter, then the one from the cat
	await _wait(0.5); main.ui.mode = "play"; main.player.get_off()
	Game.flags.step = "winter"          # nobody speaks in this one
	for flag: String in ["door_fell", "stove_lit", "met_maya", "has_seeds", "knows_walk", "knows_use", "knows_book"]: Game.flags[flag] = true
	Game.hour = 9.0; Game.clock_runs = false; Game.loaded.emit(); Game.give("seed_radish", 12); Game.give("seed_pumpkin", 11)
	await _row(3); _true(Field.squares().size() >= 10, "walking with the key held digs a row (%d squares)" % Field.squares().size()); await _row(5)
	await _shot("dug")
	await _press("bell"); var first := Bed.seed_in_pocket(); await _row(3); await _press("bell"); await _row(5)
	var crops := {}; for s: Dictionary in Field.squares().values(): crops[s.crop] = crops.get(s.crop, 0) + 1
	_true(crops.get("radish", 0) >= 9 and crops.get("pumpkin", 0) >= 9, "a row of each kind, first %s: %s" % [first, crops]); await _shot("planted")
	await _row(3); await _row(5); _true(Field.well_kept() >= 18, "and watered (%d)" % Field.well_kept()); await _shot("watered")
	for i: int in Field.squares(): Game.flags.field[i].grown = [0.4, 0.7, 1.0][i % 3]
	Game.loaded.emit(); await _shot("grown")
	for i: int in Field.squares(): Game.flags.field[i].grown = 1.0
	Game.loaded.emit(); await _shot("ripe"); await _row(3); _true(Game.count("radish") + Game.count("pumpkin") >= 9, "picked: %s" % Game.items)
	var many := {}
	for i in 120: many[i] = {"crop": Bed.FARM.crops.keys()[(i / 6) % 12], "grown": 1.0 if i % 5 else 0.6, "at": Bed.now(), "wet": Bed.now() + (1.0 if i % 24 < 12 else -1.0)}
	Game.set_flag("field", many); Game.loaded.emit(); main.player.put(Vector3(309.5, Ground.height(309.5, 104.5) + 0.2, 104.5), 0.0); main.player.yaw = -0.75; main.player.pitch = -0.2; await _shot("all")
	print("FIELD ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute("user://field_save" + ending)
	get_tree().quit(1 if wrong else 0)

## Along one row from west to east, looking at the ground ahead, with the key held.
func _row(row: int) -> void:
	var player := main.player; var z := Field.CORNER.y + row + 0.5; var x := Field.CORNER.x - 1.6
	player.put(Vector3(x, Ground.height(x, z) + 0.2, z), 0.0); player.yaw = -PI / 2.0; player.pitch = -0.85; await _wait(0.3)
	Input.action_press("use"); _event("use", true); Input.action_press("forward", 0.8)
	await _wait(11.3 / (0.8 * Player.WALK))          # to the end of the row
	Input.action_release("forward"); _event("use", false); Input.action_release("use"); await _wait(0.2)

func _event(action: String, down: bool) -> void: var e := InputEventAction.new(); e.action = action; e.pressed = down; Input.parse_input_event(e)
func _press(action: String) -> void:
	main.player.put(Vector3(312.5, Ground.height(312.5, 95.5) + 0.2, 95.5), 0.0); main.player.yaw = -PI / 2.0; main.player.pitch = -0.85; await _wait(0.4)
	_event(action, true); await _wait(0.1); _event(action, false); await _wait(0.1)
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
func _true(ok: bool, what: String) -> void:
	if ok: print("ok    ", what)
	else: wrong += 1; print("WRONG ", what)
func _shot(what: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await _wait(0.6); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/field_%s.png" % what)
