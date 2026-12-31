extends Node
## Plays the whole story in the real game, in six parts: stands by each thing, looks at it, presses E, and clicks through what people say.
## Everything has to be found, reached with the eyes and used, from a place she can walk to from the nearest road without a jump (_walk_to). The walking itself: ride.tscn and house_walk.tscn.
## Every part begins with what was saved at the end of the one before (tests/story/part_2.bin and so on), so together they are one long game.
## Run: bash tools/test.sh play          After a change to the story, one after the other with "keep", so that each writes the beginning of the next:
##      for i in 1 2 3 4 5 6; do "$GODOT" --headless --fixed-fps 60 --path . res://tests/play.tscn -- $i keep; done

var main: Main
var player: Player
var wrong := 0
var _first := 0
var _sparked := {}          ## steps in which the golden spark was over what is used here

func _ready() -> void:
	Game.save_path = "user://play_save" + "".join(OS.get_cmdline_user_args())      # both parts may run at once
	Settings.path = Game.save_path + ".cfg"; Photos.album = "user://test_photos/"; Photos.gallery = Photos.album + "gallery/"
	Main.fresh = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await _until(func() -> bool: return main.ui.mode == "letter", 10.0, "the letter")
	for i in 2: await _wait(1.5); await _press()          # his letter, then the one from the cat
	await _until(func() -> bool: return main.ui.mode == "play", 6.0, "the letter goes away")
	player.get_off()
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	var part := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 1; var file := "res://tests/story/part_%d.bin"
	if part > 1: Game.be(FileAccess.open(file % part, FileAccess.READ).get_var()); main.put_back(); _first = Story.steps.find(Story.step); await _wait(1.0)
	for door: Node in main.find_children("*", "Area3D", true, false): if door is Moves and door.prompt == "Open" and not door.name.begins_with("Drawer"): door.use()          # she can open every door herself
	await [_first_day, _sixteen_dinners, _winter_and_spring, _monsoon, _high_pass, _tihar][part - 1].call(); await _listen(); print("day %d, %d lamps, step %s" % [Game.day, Game.lamps.size(), Story.step.id])
	if part < 6 and "keep" in OS.get_cmdline_user_args(): main.keep(); FileAccess.open(file % (part + 1), FileAccess.WRITE).store_var(Game.now())
	elif part < 6: _true(FileAccess.open(file % (part + 1), FileAccess.READ).get_var().flags.step == Story.step.id, "the next part begins where this one ends")
	var last: int = Story.steps.find(Story.step)
	for step: Dictionary in Story.steps.slice(_first, last): if step.get("find", []).any(func(what: String) -> bool: return not "?my_bed" in what): _true(step.id in _sparked, "the spark showed the way in step " + step.id)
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
	await _at(9.5)
	for i in 5: await _use("b_note_%d" % (i + 1)); _true(main.ui.mode == "talk" and Story.talk == Story.talks["note_%d" % (i + 1)], "the note of B. can be read")
	for who: String in ["maya", "hari", "dolma", "bir", "sarita", "hajurba"]: await _use("talk_" + who); await _check("name_" + who)
	await _step("forge"); await _use("talk_bir")
	for i in [1, 2, 3]: await _use("log_%d" % i)
	await _use("forge_fire"); await _step("door", 71)
	await _use("hang_door"); await _step("upper", 30)
	for i in 6: await _use("upper_stone_%d" % (i + 1))
	await _step("harvest", 57); Game.give("radish", 3); await _use("talk_maya"); await _step("asha", 23)
	await _ask("asha", "paw_trail"); await _step("paws")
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

func _winter_and_spring() -> void:
	await _ask("gopal", "has_rod"); await _step("fish")
	Game.give("asala"); await _when("at:gopal:river_bench"); await _use("passenger_stone"); await _listen(); player.put(_v(Ground.world.house) + Vector3(0, 0.6, 14.0), 0.0)          # how one catches it: small_games
	await _until(func() -> bool: return Game.has_flag("fish_taken"), 12.0, "somebody has taken the fish"); await _use("passenger_stone"); await _step("race", 44); _lamp(78)
	await _ask("rajan", "name_rajan"); await _meet("rajan", "Now"); await _race(); await _step("winter", 52)
	await _night(); for lamp: String in Story.jobs: if Game.lamps.size() < 36: await _mend(lamp)
	await _step("spring"); await _night(); await _step("ground"); await _mend("74"); await _step("holi", 74)
	await _at(11.0); await _use("colour_bowl"); for who: String in ["maya", "hari", "dolma", "sarita", "asha", "bir", "hajurba"]: if Story.step.id == "holi": await _meet(who)
	await _step("clouds", 100); await _night(); await _step("rice")

func _monsoon() -> void:
	await _ask("kamala", "rice_open"); await _mend("101"); await _step("mill", 101)
	await _ask("kamala", "mill_open"); for lamp: String in ["63", "64", "65"]: await _mend(lamp)
	await _step("flour", 65); Game.give("maize", 3); await _ask("kamala", "ground"); await _step("bridge", 54)
	await _ask("bir", "bridge_open"); for lamp: String in ["60", "61", "62"]: await _mend(lamp)
	await _step("jungle", 62); await _ask("anju", "map_open"); for i in 3: await _use("map_piece_%d" % (i + 1))
	await _ask("anju", "map_done"); await _step("lens", 50); await _at(16.0); for i in 3: await _use("lens_%d" % (i + 1))
	await _use("eyepiece"); await _heard("telescope_done", 40.0); await _step("storm", 106)
	await _at(18.6); player.put(_v(Ground.world.house) + Vector3(0, 0.6, 8.0), 0.0); await _heard("storm_on", 10.0); await _use("nook_cat"); await _step("cushion")
	await _night(); await _use("wake_nook"); await _step("rains")
	for lamp: String in Story._read("trails"): if Game.lamps.size() < 60: await _follow(lamp)
	for lamp: String in StarMachine.all.machines: if Game.lamps.size() < 60: await _solve(lamp)
	await _step("dry"); await _night(); await _step("tika")

func _high_pass() -> void:
	await _ask("hajurba", "tika"); await _step("kites")
	await _at(14.0); await _use("kite_fly", false); Story.run(["flag:kite_flown", "lamp:102", "say:kite_flown"]); await _use("swing_seat", false); Story.run(["flag:swung", "lamp:103", "say:swung"]); await _step("stop", 103)          # how one flies and swings: small_games
	await _ask("gopal", "stop_open"); await _mend("72"); await _step("bus", 72)
	await _at(15.2); player.put((main.get_node("Moments")._bus_stop() as Vector3) + Vector3(5, 0.3, 5), 0.0); await _heard("bus_home", 90.0); await _step("sheep", 45)
	await _ask("tashi", "sheep_lost"); await _wait(3.0); for i in 4: await _use("sheep_%d" % (i + 1))
	await _ask("tashi", "sheep_home"); await _step("crater", 42); await _use("star_shell"); await _step("blanket"); await _ask("tashi", "tashi_told"); await _step("pass", 43)
	await _at(15.5); await _use("star_cat"); await _heard("star_found", 90.0); await _step("tell", 107)
	await _use("talk_kanchha"); await _pick("I will find them"); await _step("rest")
	await _wishes(); await _step("eve", 105); _true(Game.lamps.size() == 107, "107 lamps, dark: %s" % [range(1, 108).filter(func(lamp: int) -> bool: return lamp not in Game.lamps)])

func _tihar() -> void:
	await _night(); await _step("last_lamp"); await _at(17.6); await _use("last_lamp"); await _heard("lamp:108", 40.0); await _step("day_1", 108)
	await _night(); await _use("crow_plate"); await _step("day_2"); await _night(); await _use("pet_dog"); await _step("day_3")
	await _night(); await _at(17.6); for i in 8: await _use("diya_%d" % (i + 1))
	await _step("doorstep"); await _use("doorstep"); await _heard("he_came", 120.0); await _use("cat_bowl"); await _step("letters")
	await _night(); await _use("talk_kanchha"); await _step("sixth"); await _ask("hajurba", "sixth_done"); await _step("new_year")
	await _night(); await _at(19.0); await _use("star_seat"); await _until(func() -> bool: return main.ui.mode == "letter", 10.0, "letter forty-four"); await _wait(1.5); await _press()
	await _heard("new_year", 200.0); await _step("live"); for i in 4: await _use("talk_bhupas"); await _listen()
	_true(Game.has_flag("b_3"), "he has things to say"); await _night(); await _check("first_morning"); await _step("live"); _true(Game.lamps.size() == 108, "all 108 lamps")

# ---- beside the story

## Talks to somebody until this is true: many have something else to say first.
func _ask(who: String, until: String) -> void:
	for i in 5: if not Story.holds(until): await _meet(who)
	_true(Story.holds(until), "%s: %s" % [who, until])

## Finds somebody at an hour when they are out, and talks to them.
func _meet(who: String, answer := "") -> void:
	for hour: float in [Game.hour, 9.5, 11.0, 13.0, 15.0, 16.5, 17.5, 8.0]:
		if who in Day.people and Mind.doing(who) == "sleep" or main.find_children("*", "Interactable", true, false).all(func(one: Interactable) -> bool: return one.id != "talk_" + who or not one.is_inside_tree() or not one.is_visible_in_tree()): await _at(hour); continue
		await _use("talk_" + who); if answer: await _pick(answer)
		await _listen(); return
	_true(false, "%s is never to be seen" % who)

func _when(condition: String) -> void:
	for i in range(12, 46):
		if Story.holds(condition): await _at(Game.hour); return
		Game.hour = i / 2.0
	_true(false, condition + " is never true")

func _night() -> void:
	await _at(21.0); var day := Game.day; await _use("my_bed"); await _until(func() -> bool: return Game.day == day + 1, 10.0, "night %d" % day); await _wait(5.0); await _listen()

## Something big happens by itself: wait, and listen to what is said.
func _heard(what: String, seconds: float) -> void:
	for i in int(seconds * 2.0):
		if Story.holds(what): break
		await _wait(0.5); if main.ui.mode == "talk": await _listen()
	_true(Story.holds(what), "it happened: " + what); await _listen()

func _mend(lamp: String) -> void:
	var job: Dictionary = Story.jobs[lamp]
	if int(lamp) in Game.lamps or not job.when.all(Story.holds): return
	if job.take: Game.give(job.take, job.count)
	for i in int(job.count): await _use("job_%s_%d" % [lamp, i + 1])
	await _wait(0.5); await _listen(); _lamp(int(lamp))

func _follow(lamp: String) -> void:
	if int(lamp) in Game.lamps: return
	await _use("trail_" + lamp); await _listen(); _lamp(int(lamp))

## Turns the rings of a star machine, the shortest way.
func _solve(lamp: String) -> void:
	if int(lamp) in Game.lamps: return
	var machine: StarMachine = main.find_children("*", "StarMachine", true, false).filter(func(one: StarMachine) -> bool: return one.lamp == int(lamp))[0]; var also: Array = StarMachine.all.machines[lamp].also
	var ways := [[Array(machine.turns), []]]; var known := {}
	while not StarMachine.solved(ways[0][0]):
		var way: Array = ways.pop_front()
		for i in also.size():
			var next := StarMachine.after(way[0], also, i).map(func(n: int) -> int: return n % 8)
			if next not in known: known[next] = true; ways.append([next, way[1] + [i]])
	for ring: int in ways[0][1]: await _use_thing(machine.get_node("Aims").get_child(ring)); await _wait(0.4)
	await _until(func() -> bool: return int(lamp) in Game.lamps, 12.0, "machine " + lamp); await _listen()

## Every lamp that is left: what people wish, all repairs, trails and machines.
func _wishes() -> void:
	for who: String in Story.kitler: await _ask(who, "name_" + who)
	await _use("bowl_shelf"); await _listen(); _lamp(105)
	await _ask("dolma", "curtain_given"); await _use("wake_bedroom"); await _listen(); _lamp(6)
	await _ask("maya", "lamp:25"); await _meet("hari"); Story.say("pot_done"); await _listen(); _lamp(27)          # how one throws a pot and folds a momo: crafts
	await _ask("bir", "coal_open")
	for i in 5: await _use("coal_%d" % (i + 1))
	await _ask("bir", "lamp:31"); await _ask("sarita", "books_open"); for i in 4: await _use("book_%d" % (i + 1))
	await _ask("sarita", "lamp:32"); await _ask("sarita", "lamp:33")
	await _ask("asha", "has_letter"); await _use("star_seat"); await _listen(); await _press(); await _night(); await _use("star_seat"); await _listen(); await _press(); await _wait(4.0); await _ask("asha", "lamp:35")
	await _at(18.0); await _use("talk_pema"); await _listen(); for i in 3: await _use("pema_lamp_%d" % (i + 1))
	await _listen(); _lamp(36); await _when("at:pema:kitchen_side"); await _use("talk_pema"); await _pick("In a moment"); Story.say("momo_done"); await _listen(); _lamp(37)
	await _ask("nima", "asked_ball"); Game.give("ball"); await _ask("nima", "lamp:38"); await _ask("lal", "lal_open"); Game.give("rope"); Game.give("log", 2); await _ask("lal", "lamp:40")
	for i in 3: await _use("comb_%d" % (i + 1))
	await _ask("lal", "lamp:41"); await _meet("ram"); await _at(18.0); await _use("great_bell"); await _heard("lamp:47", 25.0)
	await _when("at:rajan:bus_bench"); await _use("talk_rajan"); await _listen(); _lamp(53); await _ask("gopal", "lamp:55")
	Game.set_flag("found_slipper"); Game.give("slipper"); await _ask("gopal", "slipper_back")
	await _when("at:hajurba:chautari_board"); await _use("talk_hajurba"); await _pick("Not now"); Story.say("bagh_honest_won"); await _listen()
	await _ask("dolma", "trees_open")
	for lamp: String in Story.jobs: await _mend(lamp)
	for lamp: String in Story._read("trails"): await _follow(lamp)
	for lamp: String in StarMachine.all.machines: await _solve(lamp)
	await _ask("kanchha", "lamp:104")

## Pedals all the way, as in moments.gd.
func _race() -> void:
	await _wait(5.6); var bike: Bike = main.bike; var line: PackedVector3Array = main.get_node("Moments")._road(226, 120, 0.9); var at := 1; Input.action_press("forward")
	for i in 60 * 90:
		await get_tree().physics_frame
		while at < line.size() - 1 and bike.global_position.distance_to(line[at]) < 9.0: at += 1
		var to := bike.to_local(line[at]); var turn := clampf(-atan2(to.x, -to.z) * 2.0, -1.0, 1.0)
		for side: Array in [["left", turn], ["right", -turn]]: Input.action_press(side[0], maxf(side[1], 0.0))
		if at > 97: Input.action_release("forward"); Input.action_press("back")
		if Story.talk in [Story.talks.race_won, Story.talks.race_lost]: break
		if Story.talk: Story.finish_talk(-1)
	for key: String in ["forward", "back", "left", "right"]: Input.action_release(key)
	await _check("raced"); player.get_off()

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
	Story.moment.emit("bagh_goats"); await _until(func() -> bool: return board._turn, 12.0, "once more"); await _press(); await _until(func() -> bool: return not board._turn, 3.0, "his turn")
	for i in 2: await _press("jump")
	await _until(func() -> bool: return main.ui.mode != "game", 6.0, "one may get up while he thinks"); _true(Game.flags.get("bagh_lost", 0) == 1, "and has not lost by it"); await _listen(); await _wait(1.0)

## The clock at once, as after sleeping.
func _at(hour: float) -> void: await _listen(); Game.hour = hour; Game.loaded.emit(); await _wait(1.0)
func _step(id: String, lamp := 1) -> void:
	await _listen(); for i in 20: if Story.step.id != id: await _wait(0.5); await _listen()          # a moment may still be playing
	_true(Story.step.id == id and lamp in Game.lamps, "step %s, lamp %d (now %s)" % [id, lamp, Story.step.id])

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

func _use(id: String, press := true) -> void:
	await _listen()
	for i in 600:                            # a moment may still be playing
		if main.ui.mode == "play" and not player.frozen: break
		await _listen(); await get_tree().process_frame
	var thing: Interactable
	for other: Interactable in main.find_children("*", "Interactable", true, false):
		if other.id == id and other.is_inside_tree() and other.is_visible_in_tree(): thing = other
	if thing == null: return _true(false, "%s is nowhere in step %s" % [id, Story.step.id])
	await _use_thing(thing, press)

func _use_thing(thing: Interactable, press := true) -> void:
	var id := thing.id
	if Story.find(player.global_position) and Story.find(player.global_position).id.rstrip("0123456789") == id.rstrip("0123456789"): _sparked[Story.step.id] = true
	var why := "no place to stand"; var shut := {}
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
			if player.aim == thing and not _walk_to(floor_at, shut): why = "nobody can walk to %s" % (floor_at as Vector3).snappedf(0.1); continue
			if player.aim == thing:
				if press: await _press()
				print("used  ", id)
				return
			why = "looking at it from %s offers %s" % [player.global_position.snappedf(0.1), player.aim.id if player.aim else "nothing"]
	_true(false, "%s at %s cannot be used in step %s: %s (prompt '%s')" % [id, thing.global_position.snappedf(0.1), Story.step.id, why, Story.prompt(thing)])

## Can she walk here from a road or a path, without a jump? Looks for the way backwards, always from the place nearest to that road. What has no way out goes into shut.
func _walk_to(stand: Vector3, shut: Dictionary) -> bool:
	var road := Ways.net.get_point_position(Ways.net.get_closest_point(stand)); var far := func(at: Vector3) -> float: return Vector2(at.x - road.x, at.z - road.z).length() + absf(at.y - road.y) * 0.5
	var cell := func(at: Vector3) -> Vector3i: return Vector3i((at / Vector3(0.3, 0.6, 0.3)).round())
	if cell.call(stand) in shut: return false
	var known := {cell.call(stand): true}; var open := [[-far.call(stand), stand]]
	while open and known.size() < 6000:
		var at: Vector3 = open.pop_back()[1]
		if far.call(at) < 2.0: return true
		for k in 8:
			var next := at + Vector3(sin(k * PI / 4.0), 0, cos(k * PI / 4.0)) * 0.3; var from: Variant = _floor(next, 1.0, Player.STEP)
			if from == null or Ground.water_depth(next.x, next.z) > Player.DEEP and from.y < Ground.height(next.x, next.z) + 0.4 or cell.call(from) in known: continue
			known[cell.call(from)] = true; var spot := [-far.call(from), from]; open.insert(open.bsearch_custom(spot, func(a: Array, b: Array) -> bool: return a[0] < b[0]), spot)
	shut.merge(known); return false

## Where to look: the middle of a thing, but the rim of a ring, for the smaller rings lie in its middle.
func _middle(thing: Interactable) -> Vector3:
	for shape: CollisionShape3D in thing.find_children("*", "CollisionShape3D", true, false): return shape.global_position + (shape.global_basis.x * (shape.shape.radius - 0.05) if thing.get_parent().name == "Aims" else Vector3.ZERO)
	return thing.global_position

## The floor a person could stand on here, near the height of the thing; null when there is something in the way.
func _floor(at: Vector3, above := 0.6, below := 4.0) -> Variant:
	var space := main.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * above, at - Vector3.UP * below, 1))
	if hit.is_empty(): return null
	var body := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new(); capsule.radius = 0.22; capsule.height = 1.4
	body.shape = capsule; body.collision_mask = 1; body.transform.origin = hit.position + Vector3.UP * 1.05
	return hit.position + Vector3.UP * 0.02 if space.intersect_shape(body, 1).is_empty() else null
