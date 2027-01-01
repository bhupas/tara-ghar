extends Node
## The house: what one clears, sweeps and mends, and when a room is whole. Run: "$GODOT" --headless --path . res://tests/home_test.tscn

var failed := 0
var said: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok: failed += 1; printerr("  FAILED: ", what)

func _ready() -> void:
	Game.save_path = "user://home_test_save"; var count := 0; Story.toast.connect(func(words: String) -> void: said.append(words))
	for method in get_method_list():
		if method.name.begins_with("test_"):
			Game.reset(); Game.day = 5; Game.hour = 9.0; Game.flags.door_hung = true; Story.start(); said.clear(); print(method.name)
			await call(method.name)
			for child in get_children(): child.free()
			count += 1
	print("%d tests, %d failed" % [count, failed]); get_tree().quit(1 if failed else 0)

func does(id: String) -> void: Story.run(Story.rule(id).get("do", []))
func says(id: String) -> String: return Story.rule(id).get("prompt", "")
func tidy(room: String) -> void:
	for thing: String in Home.data.cleared.get(room, []): does("home_clear_" + thing)
	for floor: String in Home.data.rooms[room].get("sweep", []): Game.set_flag("swept_" + floor)

func test_everything_written_down_exists() -> void:
	for id: String in Home.data.mends: var mend: Dictionary = Home.data.mends[id]; check(mend.room in Home.data.rooms and mend.kind in Home.data.kinds, id + " is somewhere and of some kind")
	for room: String in Home.data.cleared: for thing: String in Home.data.cleared[room]: check(Home.sort(thing) in Home.data.clear, thing + " can be taken off")
	for room: String in Home.data.rooms: check(Home.data.mends.values().any(func(m: Dictionary) -> bool: return m.room == room), room + " has something to mend")
	for kind: String in Home.data.kinds: var take: String = Home.data.kinds[kind].take; check(take in ["", "mud"] or take in Market.goods.timber, "one can get " + take)

func test_every_key_in_the_words_has_a_name() -> void:
	for file: String in ["hints", "home", "talk"]:
		for mark in RegEx.create_from_string("\\{([a-z]+)\\}").search_all(FileAccess.get_file_as_string("res://data/%s.json" % file)):
			check(mark.get_string(1) in KeyLine.NAMES or mark.get_string(1) in ["from", "to"], "%s.json: %s" % [file, mark.get_string()])

func test_things_come_off_one_by_one() -> void:
	check(says("home_clear_GlobeSheet") == "Pull the sheet off", "a sheet: " + says("home_clear_GlobeSheet")); does("home_clear_GlobeSheet"); check(Game.has_flag("off_GlobeSheet") and says("home_clear_GlobeSheet") == "", "once")
	does("home_clear_BoardsArt"); check(Game.count("plank") == 2, "old boards are planks"); Game.set_flag("room_library"); check(says("home_clear_Web7") == "", "nothing is left in a room that is awake")

func test_a_room_wakes_when_it_is_clean() -> void:
	Game.give("books"); var first := says("wake_library"); check("4" in first and Story.rule("wake_library").do == [], "first the work: " + first); check(says("home_floor_library") == Home.data.words.no_broom, "with what? " + says("home_floor_library"))
	does("home_broom"); check(Game.has_flag("has_broom") and says("home_broom") == "" and says("home_floor_library") == Home.data.words.sweep, "a broom"); does("home_clear_GlobeSheet"); check("3" in says("wake_library"), "it counts down")
	tidy("library"); check(says("wake_library") == "Put the books on the shelf", "now: " + says("wake_library")); does("wake_library"); check(Game.has_flag("room_library"), "awake")

func test_the_curtain_and_the_first_day_do_not_wait() -> void:
	Game.give("curtain"); check(says("wake_bedroom") == "Hang the curtain", "the bedroom woke on the first evening"); Game.set_flag("room_nook"); Game.give("cushion"); check(not Home.dirty("nook"), "an old save has it behind it")

func test_mending_takes_one_thing_and_some_patience() -> void:
	Game.flags.erase("door_hung"); check(says("home_mend_living_floor") == "" and says("home_mud") == "", "not on the first day"); Game.flags.door_hung = true
	check(says("home_mend_living_floor") == "Needs a plank" and Story.rule("home_mend_living_floor").do == [], "needs a plank"); Game.give("plank", 2); Home.pieces.living_floor = 3
	for i in 3: check(says("home_mend_living_floor") == "Nail the board down", "piece %d" % (i + 1)); does("home_mend_living_floor"); check(Game.count("plank") == 1, "one plank for all of it")
	check(Game.has_flag("mended_living_floor") and says("home_mend_living_floor") == "", "done"); Home.pieces.front_steps = 2; does("home_mend_front_steps"); check(Game.flags.mend_front_steps == 1, "a stone costs nothing")

func test_a_whole_room_gives_something() -> void:
	Game.set_flag("room_prayer"); for id: String in ["prayer_wall", "prayer_floor"]:
		check(not Game.has_flag("whole_prayer"), "not before the last nail"); Home.pieces[id] = 1; Game.give("mud"); Game.give("plank"); does("home_mend_" + id)
	check(Game.has_flag("whole_prayer") and Game.count("decor_marigold_string") == 1 and said.any(func(words: String) -> bool: return "Prayer room" in words), "whole: %s" % [said])
	Home.pieces.balcony_floor = 1; Home.pieces.balcony_rail = 1; Game.give("plank", 2); does("home_mend_balcony_floor"); does("home_mend_balcony_rail"); check(not Game.has_flag("whole_balcony"), "it still sleeps"); Game.set_flag("room_balcony"); check(Game.has_flag("whole_balcony"), "whole when it wakes")

func test_the_whole_house() -> void:
	for room: String in Home.data.rooms: Game.set_flag("room_" + room); check(Story.talk.is_empty(), "not yet: " + room); for id: String in Home.data.mends: if Home.data.mends[id].room == room: Game.set_flag("mended_" + id)
	for room: String in Home.data.rooms: Home.look(room)
	check(Story.talk == Story.talks.house_whole, "the neighbours come"); Story.finish_talk(); check(Game.count("decor_star_map") == 1, "with a present")

func test_material_is_near() -> void:
	does("home_mud"); check(Game.count("mud") == 3, "mud"); does("home_mud"); check(Game.count("mud") == 6 and Story.rule("home_mud").do == [], "both hands full"); does("home_slates"); check(Game.count("slate") == 2, "slates")
	check(Story.rule("home_saw").do == [], "nothing to saw"); Game.give("log"); does("home_saw"); check(Game.count("log") == 0 and Game.count("plank") == 2, "sawn")

func test_what_is_left() -> void:
	var left := Home.left("guest"); check(left.clear == 3 and left.sweep == 1 and left.mend == 3, "guest room: %s" % left); tidy("guest"); left = Home.left("guest"); check(left.clear == 0 and left.sweep == 0, "clean: %s" % left)
	Game.set_flag("room_guest"); for id: String in Home.data.mends: if Home.data.mends[id].room == "guest": Game.set_flag("mended_" + id)
	check(Home.left("guest").values().all(func(n: int) -> bool: return n == 0), "nothing left")

func test_the_spark_leads_through_the_work() -> void:
	for id: String in ["wake_library", "home_broom", "home_clear_GlobeSheet", "home_clear_Web7", "home_floor_library"]: var thing := Interactable.new(); thing.id = id; add_child(thing); thing.position.x = get_child_count()
	Story.step = Story.steps.filter(func(step: Dictionary) -> bool: return step.id == "library")[0]; Game.give("books"); var next := func() -> String: var thing := Story.find(Vector3.ZERO); return thing.id if thing else "nothing"
	check(next.call() == "home_broom", "first the broom, not " + next.call()); does("home_broom"); check(next.call() == "home_clear_GlobeSheet", "then the nearest: " + next.call()); does("home_clear_GlobeSheet"); check(next.call() == "home_clear_Web7", "the next: " + next.call())
	tidy("library"); check(next.call() == "wake_library", "then the shelf: " + next.call())

func test_the_market_sells_for_the_house() -> void:
	Game.give("rupees", 40); check(Market.buy("decor_lime_ochre") and Game.count("decor_lime_ochre") == 1 and Game.count("rupees") == 20, "a pot of colour"); check(not Market.buy("decor_lime_sky"), "too dear")
	check(Home.owned() == ["lime_ochre"] and "chest" in Home.rule("home_chest").prompt.to_lower() or Home.rule("home_chest").do, "in the chest: %s" % [Home.rule("home_chest")]); var talk := Home.talk("chest"); check(talk.choose.size() == 2 and talk.choose[0].do == ["home:hold_lime_ochre"], "%s" % [talk.choose])
	check(Market.talk("home").choose.size() <= Farm.many() + 4, "in pages"); Game.give("scarf"); check(Home.talk("chest").choose[0].do == ["home:own_scarf"], "what you knitted comes first")

func _floor() -> DustyFloor:
	var floor := DustyFloor.new(); floor.id = "home_floor_library"; var shape := CollisionShape3D.new(); shape.name = "Shape"; shape.shape = BoxShape3D.new(); shape.shape.size = Vector3(4, 0.05, 5); shape.position = Vector3(2, -0.025, -2.5); floor.add_child(shape); add_child(floor); return floor

func test_the_broom_takes_the_dust_along() -> void:
	var floor := _floor(); check(floor.swept() < 0.01, "all dust"); floor.sweep_at(Vector3(2, 0, -2.5)); var one := floor.swept(); check(one > 0.01 and one < 0.12, "one stroke: %.3f" % one); floor.sweep_at(Vector3(2, 0, -2.5)); check(floor.swept() < one * 1.3, "the same place again does little")
	floor.keep(); var state := Game.now(); Game.reset(); Game.flags.door_hung = true; Game.loaded.emit(); check(floor.swept() < 0.01, "another story"); Game.be(state); check(absf(floor.swept() - one) < one, "kept: %.3f" % floor.swept())
	for x in 9: for z in 11: if not Game.has_flag("swept_library"): floor.sweep_at(Vector3(x * 0.5, 0, -z * 0.5))
	check(Game.has_flag("swept_library") and "sweep_library" not in Game.flags, "clean at %.2f" % floor.swept()); check(floor.collision_layer == 0, "nothing more to sweep"); check(Game.flags.has("knows_sweep"), "and no hint tells you how any more")
