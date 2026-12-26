extends Node
## Plays the first day (1) or chapter 2, part one (2) in the real game: stands by each thing, looks at it, presses E, and clicks through what people say.
## Walking there is not tested here (see ride.tscn and house_walk.tscn), only that everything can be found, reached with the eyes and used.
## Run: "$GODOT" --headless --fixed-fps 60 --path . res://tests/play.tscn -- 1

var main: Main
var player: Player
var wrong := 0
var _first := 0
var _sparked := {}          ## steps in which the golden spark was over what is used here

func _ready() -> void:
	Game.save_path = "user://play_save" + "".join(OS.get_cmdline_user_args())      # both parts may run at once
	Settings.path = Game.save_path + ".cfg"
	Main.fresh = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await _until(func() -> bool: return main.ui.mode == "letter", 10.0, "the letter")
	for i in 2: await _wait(1.5); await _press()          # his letter, then the one from the cat
	await _until(func() -> bool: return main.ui.mode == "play", 6.0, "the letter goes away")
	player.get_off()
	if "2" in OS.get_cmdline_user_args(): await _sixteen_dinners()
	else: await _first_day()
	var last: int = Story.steps.find(Story.step)
	for step: Dictionary in Story.steps.slice(_first, last): if "find" in step: _true(step.id in _sparked, "the spark showed the way in step " + step.id)
	print("PLAY ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(Game.save_path + ending)
	DirAccess.remove_absolute(Settings.path)
	get_tree().quit(1 if wrong else 0)

func _first_day() -> void:
	_true(main.ui._seen.get_pixel(32, 32).r == 0.0, "the map shows only where you have been")
	await _use("talk_hajurba"); await _check("met_hajurba")
	await _use("front_door"); await _listen(); await _until(func() -> bool: return Game.has_flag("door_fell"), 8.0, "the door falls")
	await _wait(3.0); await _listen()
	for i in [1, 2, 3]: await _use("log_%d" % i)
	await _use("stove"); await _listen(); _lamp(1)
	await _use("cat_bed"); await _check("saw_bed")
	await _use("star_seat"); await _until(func() -> bool: return main.get_node("People/Kitler").visible, 8.0, "Kitler appears on the stone")
	await _until(func() -> bool: return Game.has_flag("saw_cat") or main.ui.mode == "talk", 25.0, "the view comes back"); await _listen(); await _check("saw_cat")
	_true(player.camera.global_position.distance_to(_v(Ground.world.star_seat)) < 0.5, "sitting on top of the roof"); _true(main.ui.get_node("Hud").modulate.a > 0.0, "the map comes back")
	await _press(); await _wait(4.0); _true(player.seat == null and player.camera.global_position.distance_to(player.global_position) < 2.0, "down the ladder again")
	await _use("home_clear_BedSheet"); await _wait(0.8)
	await _use("my_bed"); await _until(func() -> bool: return Game.day == 2, 10.0, "the night passes")
	await _wait(5.0); await _listen(); await _check("room_bedroom")

	await _use("talk_maya"); await _check("met_maya")
	for i in [1, 2, 3]: await _use("log_%d" % i)
	await _use("maya_wood"); await _listen(); _lamp(2)
	await _use("seed_sack"); await _check("has_seeds")
	for bed in ["bed_1", "bed_2", "bed_3"]:
		for i in 6:
			var s: Variant = Game.flags.get(bed)
			if s is Dictionary and s.crop != "" and s.watered: break
			await _use(bed)
	await _wait(1.0); await _listen(); _lamp(3)
	for i in 6: await _use("path_stone_%d" % (i + 1))
	await _wait(1.0); await _listen(); _lamp(4)
	Game.give("radish", 5); Game.hour = 15.0
	await _wait(2.0)
	await _use("market_sell"); await _pick("radish"); await _listen(); _true(Game.count("rupees") > 0, "sold the radishes for %d rupees" % Game.count("rupees"))
	await _use("market_seeds"); await _pick("Bag of rice"); await _pick("Bag of lentils"); await _listen()
	_true(Game.count("rice") > 0 and Game.count("lentils") > 0, "bought dinner")
	await _wait(1.0); await _listen()
	await _use("kitchen_hearth"); await _until(func() -> bool: return Game.has_flag("cooked"), 10.0, "dinner is ready")
	await _wait(2.0); await _listen(); _lamp(5)
	await _use("talk_hajurba"); await _check("heard_story")
	await _use("my_bed"); await _until(func() -> bool: return Game.day == 3, 10.0, "the second night")
	await _wait(5.0); await _listen()
	await _use("doorstep"); await _check("saw_gift")
	_true(Story.step.id == "home", "the first part is finished, at step " + Story.step.id)

func _sixteen_dinners() -> void:
	for flag: String in ["door_fell", "met_hajurba", "stove_lit", "room_living", "saw_bed", "saw_cat", "room_bedroom", "met_maya", "met_asha", "maya_has_wood", "has_seeds", "path_open", "path_done", "cooked", "room_kitchen", "heard_story", "gift_1", "saw_gift"]: Game.flags[flag] = true
	_first = Story.steps.find_custom(func(step: Dictionary) -> bool: return step.id == "home"); Game.flags.step = "home"; Game.lamps = [1, 2, 3, 4, 5]; Game.day = 3; await _at(9.5)
	for who: String in ["maya", "hari", "dolma", "bir", "sarita", "hajurba"]: await _use("talk_" + who); await _check("name_" + who)
	await _step("forge"); await _use("talk_bir")
	for i in [1, 2, 3]: await _use("log_%d" % i)
	await _use("forge_fire"); await _step("door", 71)
	await _use("hang_door"); await _step("upper", 30)
	for i in 6: await _use("upper_stone_%d" % (i + 1))
	await _step("harvest", 57); Game.give("radish", 3); await _use("talk_maya"); await _step("asha", 23)
	await _use("talk_asha"); await _use("talk_asha"); await _step("paws")
	for i in 5: await _use("paw_%d" % (i + 1))
	await _step("page"); await _use("talk_asha"); await _step("nook", 34)
	await _use("wake_nook"); _true(not Game.has_flag("room_nook"), "a dusty nook takes no cushion"); await _tidy("nook"); await _use("wake_nook"); await _step("school", 8); await _at(10.0)
	for i in 4: await _use("slate_%d" % (i + 1))
	await _use("school_ladder"); await _step("library", 66)
	_quickly("library"); await _use("wake_library"); await _step("wall", 12); await _at(14.0)
	for who: String in ["hari", "dolma", "hari", "dolma"]: await _use("talk_" + who)
	await _step("gate"); await _use("wall_gate"); await _step("rooms", 58)
	_quickly("guest"); _quickly("art"); await _use("wake_guest"); await _use("wake_art"); await _step("visit", 56)
	for gift: Array in [["log", 2, "bathroom", 24], ["seed_mustard", 2, "prayer", 10], ["chilli", 3, "balcony", 9], ["seed_radish", 3, "terrace", 11]]:
		_quickly(gift[2]); Game.give(gift[0], gift[1]); await _use("wake_" + gift[2]); await _listen(); _lamp(gift[3])
	player.put(_v(Ground.world.house) + Vector3(0, 0.6, 14.0), 0.0); await _at(18.5); var cat: Kitler = main.get_node("People/Kitler")
	await _until(func() -> bool: return cat.visible, 5.0, "Kitler sits on the garden wall")
	player.put(_floor(cat.global_position + (player.global_position - cat.global_position).normalized() * 9.0), 0.0)
	for i in 600:
		var to := player.camera.global_position.direction_to(cat.global_position); player.yaw = atan2(-to.x, -to.z); player.pitch = asin(to.y)
		await get_tree().process_frame
		if main.ui.mode == "talk": break
	await _check("saw_cat_wall"); await _use("doorstep"); await _step("bell"); _true(Game.lamps.size() == 22, "22 lamps: %s" % [Game.lamps])
	await _at(9.0); await _use("talk_ram"); await _check("name_ram"); await _use("talk_ram"); await _use("great_bell"); await _step("tiger", 73); _lamp(46)
	await _tigers_and_goats(); await _step("rod", 48); _true(Game.lamps.size() == 25, "25 lamps: %s" % [Game.lamps])

## A game with the real keys and the mouse. It is cut short after six goats: how games end is in test_logic.gd.
func _tigers_and_goats() -> void:
	await _use("talk_hajurba"); await _pick("I take the goats")
	var board: BoardGame = main.get_node("Baghchal")
	await _until(func() -> bool: return board._turn, 12.0, "the board is out")
	for i in 2: await _press("pause")
	_true(main.ui.mode == "game" and not get_tree().paused, "back from the menu to the board")
	var was := board._here; var mouse := InputEventMouseMotion.new(); mouse.relative = Vector2(400, 0); Input.parse_input_event(mouse)
	await _wait(0.1); _true(board._here % 5 > was % 5, "the mouse moves the ring")
	was = board._here; await _press("left"); _true(board._here % 5 == was % 5 - 1, "and so do the keys")
	for i in 6:
		await _until(func() -> bool: return board._turn, 12.0, "goat %d" % (i + 1))
		var spot := board.game.think(2).y; board._pointer = Vector2(spot % 5, spot / 5); board._look()
		if i == 5: board.game.taken = BaghChal.ENOUGH
		await _press()
	await _until(func() -> bool: return main.ui.mode == "talk", 20.0, "he has something to say")
	await _check("bagh_played"); _true(Game.flags.get("bagh_lost", 0) == 1 and Game.clock_runs and not player.seat, "one game lost, and up again")

## The clock at once, as after sleeping.
func _at(hour: float) -> void: await _listen(); Game.hour = hour; Game.loaded.emit(); await _wait(1.0)
func _step(id: String, lamp := 1) -> void: await _listen(); _true(Story.step.id == id and lamp in Game.lamps, "step %s, lamp %d (now %s)" % [id, lamp, Story.step.id])

func _true(ok: bool, what: String) -> void:
	if ok: print("ok    ", what)
	else: wrong += 1; print("WRONG ", what)
func _check(flag: String) -> void:
	await _listen()
	_true(Game.has_flag(flag), flag)
func _v(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])
func _lamp(id: int) -> void: _true(id in Game.lamps, "lamp %d" % id)
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _until(done: Callable, seconds: float, what: String) -> void:
	for i in int(seconds * 60.0):
		if done.call(): break
		await get_tree().process_frame
	_true(done.call(), what)

func _press(what := "use") -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new(); e.action = what; e.pressed = down
		Input.parse_input_event(e)
		for i in 3: await get_tree().process_frame

## Clicks until nobody speaks any more.
func _listen() -> void:
	for i in 60:
		await _wait(0.2)
		if main.ui.mode != "talk": return
		if main.ui.answers.get_child_count(): main.ui._choose(-1)          # the last answer always ends the talk
		await _press()

## In a shop: takes the answer with these words in it.
func _pick(words: String) -> void:
	var heard := []
	for i in 40:
		await _wait(0.2)
		if main.ui.line.visible_ratio < 1.0: continue
		heard = main.ui.answers.get_children().map(func(answer: KeyLine) -> String: return answer.get_meta("text"))
		if heard.is_empty(): await _press(); continue          # more to say before the question
		for n in heard.size():
			if words in heard[n]:
				main.ui._choose(n)
				await _press()
				return
	_true(false, "nobody offers '%s', only %s" % [words, heard])

## Stands near a thing on real floor, looks at it, and presses E when the game offers it.
## Clears a room and sweeps its floor with the real broom, or only by the rules.
func _tidy(room: String) -> void:
	await _use("home_broom")
	for id: String in Home.todo(room):
		if not id.begins_with("home_floor_"): await _use(id); await _wait(0.7); continue
		var floor: DustyFloor = main.find_children("*", "Interactable", true, false).filter(func(one: Interactable) -> bool: return one.id == id)[0]; var middle: Vector3 = floor.get_node("Shape").global_position; var began := Time.get_ticks_msec()
		player.put(middle, 0.0); player.pitch = -1.1; await _wait(0.3); _true(player.aim == floor, "the floor asks for the broom (%s)" % player.aim_prompt); Input.action_press("use"); var press := InputEventAction.new(); press.action = "use"; press.pressed = true; Input.parse_input_event(press)
		for i in 900:
			if Game.has_flag("swept_" + floor.room): break
			player.yaw += 0.05; player.pitch = -1.1 + 0.45 * sin(i * 0.021); player.global_position = middle + Vector3(sin(i * 0.013), 0, cos(i * 0.017)); await get_tree().process_frame
		Input.action_release("use"); _true(Game.has_flag("swept_" + floor.room), "swept: %.2f" % floor.swept())
	_true(not Home.dirty(room), room + " is clean")
func _quickly(room: String) -> void:
	for turn in 2:
		for id: String in (Home.todo(room) if Home.dirty(room) else []):
			if id.begins_with("home_floor_"): Game.set_flag("swept_" + id.trim_prefix("home_floor_"))
			else: Story.run(Story.rule(id).do)

func _use(id: String) -> void:
	await _listen()
	for i in 600:                            # a moment may still be playing
		if main.ui.mode == "play" and not player.frozen: break
		await get_tree().process_frame
	var thing: Interactable
	for other: Interactable in main.find_children("*", "Interactable", true, false):
		if other.id == id and other.is_visible_in_tree(): thing = other
	if thing == null: return _true(false, "%s is nowhere in step %s" % [id, Story.step.id])
	if Story.find(player.global_position) and Story.find(player.global_position).id.rstrip("0123456789") == id.rstrip("0123456789"): _sparked[Story.step.id] = true
	var why := "no place to stand"
	for far: float in [1.3, 1.8, 0.9]:
		for k in 12:
			var middle := _middle(thing)
			var way := Vector3(sin(k * TAU / 12.0), 0, cos(k * TAU / 12.0))
			var floor_at: Variant = _floor(middle + way * far)
			if floor_at == null: continue
			player.put(floor_at, 0.0)
			for i in 4: await get_tree().physics_frame
			for i in 2:
				var to := player.camera.global_position.direction_to(_middle(thing))
				player.yaw = atan2(-to.x, -to.z); player.pitch = asin(to.y)
				await get_tree().process_frame; await get_tree().process_frame
			if player.aim == thing:
				await _press()
				print("used  ", id)
				return
			why = "looking at it from %s offers %s" % [player.global_position.snappedf(0.1), player.aim.id if player.aim else "nothing"]
	_true(false, "%s at %s cannot be used in step %s: %s (prompt '%s')" % [id, thing.global_position.snappedf(0.1), Story.step.id, why, Story.prompt(thing)])

func _middle(thing: Interactable) -> Vector3:
	for shape in thing.find_children("*", "CollisionShape3D", true, false): return shape.global_position
	return thing.global_position

## The floor a person could stand on here, near the height of the thing; null when there is something in the way.
func _floor(at: Vector3) -> Variant:
	var space := main.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at - Vector3.UP * 3.0, 1))
	if hit.is_empty(): return null
	var body := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new(); capsule.radius = 0.22; capsule.height = 1.4
	body.shape = capsule; body.collision_mask = 1; body.transform.origin = hit.position + Vector3.UP * 1.05
	return hit.position + Vector3.UP * 0.02 if space.intersect_shape(body, 1).is_empty() else null
