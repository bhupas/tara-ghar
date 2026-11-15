extends Node
## Every logic test. Run: "$GODOT" --headless --path . res://tests/tests.tscn
## Each function starting with test_ runs by itself on a clean Game.

var failed := 0
var crashes := Crashes.new()

## A test that crashes must not look like a test that passed.
class Crashes extends Logger:
	var count := 0
	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _notify: bool, type: int, _traces: Array) -> void:
		if type == ERROR_TYPE_SCRIPT: count += 1

func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("  FAILED: ", what)

func _ready() -> void:
	OS.add_logger(crashes)
	Game.save_path = "user://test_save"
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_"):
			Game.reset()
			print(method.name)
			await call(method.name)
			count += 1
	for ending in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(Game.save_path + ending)
	failed += crashes.count
	print("%d tests, %d failed" % [count, failed])
	get_tree().quit(1 if failed else 0)

func test_items() -> void:
	Game.give("log", 2)
	check(Game.count("log") == 2, "two logs")
	check(not Game.take("log", 3), "cannot take three of two")
	check(Game.count("log") == 2, "a refused take changes nothing")
	check(Game.take("log", 2) and Game.count("log") == 0, "take both")

func test_a_lamp_lights_once() -> void:
	var seen := []
	var hear := func(id): seen.append(id)
	Game.lamp_lit.connect(hear)
	Game.light(1); Game.light(1); Game.light(5)
	Game.lamp_lit.disconnect(hear)
	check(seen == [1, 5], "each lamp is announced once")
	check(Game.lamps.size() == 2, "two lamps lit")

func test_clock_passes_midnight() -> void:
	Game.hour = 23.5
	Game.pass_time(1.0)
	check(is_equal_approx(Game.hour, 0.5) and Game.day == 2, "a new day after midnight")

func test_save_and_load() -> void:
	Game.set_flag("met_hajurba"); Game.set_flag("bed_3", "potato"); Game.give("log"); Game.light(2); Game.hour = 6.5; Game.day = 2; Game.weather = "rain"
	Game.where = {"player": Vector3(1, 2, 3)}
	check(Game.save() == OK, "saved")
	Game.reset()
	check(not Game.has_flag("met_hajurba"), "reset is clean")
	check(Game.load_save(), "loaded")
	check(Game.has_flag("met_hajurba") and Game.flags["bed_3"] == "potato" and Game.count("log") == 1 and Game.lamps == [2], "everything came back")
	check(Game.hour == 6.5 and Game.day == 2 and Game.weather == "rain" and Game.where["player"] == Vector3(1, 2, 3), "time, weather and place came back")

func test_broken_save_uses_the_backup() -> void:
	Game.give("log", 1); Game.save(); Game.give("log", 1); Game.save()
	var f := FileAccess.open(Game.save_path, FileAccess.WRITE); f.store_string("broken"); f.close()
	Game.reset()
	check(Game.load_save() and Game.count("log") == 1, "the save before the broken one is used")

func test_ground_knows_the_valley() -> void:
	var house: Array = Ground.world.house
	check(absf(Ground.height(house[0], house[2]) - house[1]) < 0.3, "the house stands on its yard")
	var river: Array = Ground.world.river[150]
	check(Ground.water_depth(river[0], river[2]) > 0.2, "there is water in the river")
	check(Ground.water_depth(house[0], house[2]) == 0.0, "the house is dry")
	check(Ground.surface(352, 138) == "dirt", "the road is dirt")

# ---- the story and the market

func _do(id: String) -> void:
	var thing := Interactable.new()
	thing.id = id
	add_child(thing)
	check(Story.prompt(thing) != "", "%s can be used in step %s" % [id, Story.step.id])
	Story.use(thing)
	thing.queue_free()
	_listen()

## Clicks through whatever is being said, always taking the last answer.
func _listen() -> void:
	for i in 20:
		if Story.talk.is_empty(): return
		var answers: Array = Story.talk.get("choose", [])
		Story.finish_talk(answers.size() - 1)

func test_the_whole_first_day() -> void:
	Story.start()
	var moments := []
	var hear := func(moment: String) -> void:
		moments.append(moment)
		match moment:      # what main.gd shows on screen, without the picture
			"door_falls": Game.set_flag("door_fell"); Story.say("kanchha_welcome")
			"cat_on_stone": Story.say("cat_seen")
			"sleep": Game.day += 1; Game.hour = 6.5; Story.new_day()
			"path_stone": Story.count_stones()
			"cook": Game.set_flag("cooked")
	Story.moment.connect(hear)
	_do("talk_hajurba"); check(Game.has_flag("met_hajurba"), "met Hajurba")
	_do("front_door"); check(Story.step.id == "fire", "the door is a floor now")
	for i in [1, 2, 3]: _do("log_%d" % i)
	_do("stove"); check(1 in Game.lamps and Game.count("log") == 0, "lamp 1")
	_do("cat_bed"); _do("star_seat"); _do("my_bed"); _listen()
	Story.advance(); _listen(); check(Story.step.id == "maya" and Game.has_flag("room_bedroom"), "the second morning, in a room that is awake")
	_do("talk_maya")
	for i in [1, 2, 3]: _do("log_%d" % i)
	_do("maya_wood"); check(2 in Game.lamps, "lamp 2")
	_do("seed_sack"); Game.give("radish", 5)
	for i in 3: Game.set_flag("bed_%d" % (i + 1), {"crop": "radish", "watered": true})
	_listen(); check(3 in Game.lamps and Game.has_flag("path_open"), "lamp 3")
	for i in 6: _do("path_stone_%d" % (i + 1))
	check(4 in Game.lamps, "lamp 4")
	Game.hour = 15.0
	Story.run(["market:sell"]); Story.finish_talk(0); _listen(); check(Game.count("rupees") >= 45, "radishes pay for dinner: %d rupees" % Game.count("rupees"))
	for food: String in ["rice", "lentils"]: check(Market.buy(food), "can afford " + food)
	Story.advance(); _listen(); check(Game.weather == "rain", "surprise rain")
	_do("kitchen_hearth"); check(5 in Game.lamps, "lamp 5")
	_do("talk_hajurba"); _do("my_bed"); Story.advance(); _listen(); _do("doorstep")
	check(Story.step.id == "home", "the first part is finished, at step " + Story.step.id)
	check(Game.lamps == [1, 2, 3, 4, 5], "five lamps, in order")
	Story.moment.disconnect(hear)

func test_sixteen_dinners() -> void:
	Game.lamps = [1, 2, 3, 4, 5]; Game.day = 3; Game.hour = 9.0
	for flag: String in ["door_fell", "met_maya", "met_asha", "maya_has_wood", "path_open", "path_done", "heard_story", "gift_1", "saw_gift"]: Game.set_flag(flag)
	Game.set_flag("step", "home"); Story.start()
	var hear := func(moment: String) -> void: if moment == "path_stone": Story.count_stones()
	Story.moment.connect(hear)
	var at := func(step: String, lamps: Array) -> void: check(Story.step.id == step and lamps.all(func(l: int) -> bool: return l in Game.lamps), "step %s with lamps %s, not %s with %s" % [step, lamps, Story.step.id, Game.lamps])
	for who: String in ["maya", "hari", "dolma", "bir", "sarita"]: _do("talk_" + who)
	at.call("home", []); check(Story.cat_names().size() == 5 and Story.cat_names()[0] == "Chiya", "five names in the notebook: %s" % [Story.cat_names()])
	_do("talk_nima"); at.call("forge", []); _do("talk_bir"); _do("forge_fire"); at.call("forge", [])
	for i in [1, 2, 3]: _do("log_%d" % i)
	_do("forge_fire"); at.call("door", [71]); _do("hang_door"); at.call("upper", [30])
	for i in 6: _do("upper_stone_%d" % (i + 1))
	at.call("harvest", [57]); _do("talk_maya"); at.call("harvest", []); Game.give("radish", 3); _do("talk_maya"); at.call("asha", [23])
	_do("talk_asha"); _listen(); at.call("asha", []); _do("talk_asha"); at.call("paws", [])          # first what she calls him, then what is wrong
	for i in 5: _do("paw_%d" % (i + 1))
	at.call("page", []); _do("talk_asha"); at.call("nook", [34]); _do("wake_nook"); at.call("school", [8]); _do("school_ladder"); at.call("school", [])
	for i in 4: _do("slate_%d" % (i + 1))
	_do("school_ladder"); at.call("library", [66]); _do("wake_library"); at.call("wall", [12]); _do("wall_gate"); at.call("wall", [])
	for who: String in ["hari", "hari", "dolma", "dolma", "hari", "dolma"]: _do("talk_" + who)          # asking twice only makes them impatient
	at.call("gate", []); _do("wall_gate"); at.call("rooms", [26, 28, 58]); _do("wake_guest"); _do("wake_art"); at.call("visit", [7, 56])
	Story.say("cat_wall"); _listen(); at.call("clapper", []); _do("doorstep"); at.call("live", [])
	check(Game.lamps.size() == 18, "18 lamps, not %d" % Game.lamps.size())
	for item: String in ["log", "hinge", "page", "cushion", "books", "slate", "blanket", "paints", "radish"]: check(Game.count(item) == 0, "no %s left in the bag" % item)
	Story.moment.disconnect(hear)

func test_four_rooms_wake_with_what_the_farm_gives() -> void:
	Game.set_flag("forge_lit"); Game.lamps = []
	for room: Array in [["bathroom", "log", 2, 24], ["prayer", "seed_mustard", 2, 10], ["balcony", "chilli", 3, 9], ["terrace", "seed_radish", 3, 11]]:
		_do("wake_" + room[0]); check(not Game.has_flag("room_" + room[0]), "%s needs %s" % [room[0], room[1]])
		Game.give(room[1], room[2]); _do("wake_" + room[0]); check(Game.has_flag("room_" + room[0]) and room[3] in Game.lamps and Game.count(room[1]) == 0, "%s wakes with lamp %d" % [room[0], room[3]])

func test_story_words_all_exist() -> void:
	var rules := []
	for id: String in Story.things: rules += Story.things[id]
	var actions := []
	for rule: Dictionary in rules: actions += rule.do
	for step: Dictionary in Story.steps: actions += step.then + step.get("start", [])
	for id: String in Story.talks:
		var talk: Dictionary = Story.talks[id]
		actions += talk.get("do", [])
		for line: Array in talk.lines: check(line[0] in Story.names and line[1].length() < 130, "%s: a known speaker and a short line" % id)
		for answer: Dictionary in talk.get("choose", []): check(answer.go in Story.talks, "%s leads to %s" % [id, answer.go])
	for action: String in actions:
		var words := action.split(":")
		check(words[0] in ["flag", "!flag", "give", "take", "lamp", "weather", "hour", "sound", "say", "moment", "market", "save", "gone", "ensure", "life", "knock"], "known action " + action)
		if words[0] in ["say", "life"]: check(words[1] in Story.talks, "a talk called " + words[1])

func test_the_board_tells_the_news() -> void:
	var shown := preload("res://scripts/village/shown.gd"); var told := {}
	for lamps: int in [0] + shown.STALLS.values() + shown.FAMILIES.values() + [shown.FIRE, shown.LANE]:
		Game.lamps = range(1, lamps + 1); var news: String = Market.talk("board").lines[1][1]
		check(not news in told or told[news] == lamps, "%d lamps are news" % lamps); told[news] = lamps
	Game.lamps = range(1, 20); check(Market.talk("board").lines[1][1] == Market.goods.news["16"], "until something new happens the last note stays")

func test_everybody_can_tell_about_their_day() -> void:
	var people: Node = load("res://scenes/people.tscn").instantiate(); add_child(people)
	for who: String in Story.life:
		for hour in 24:
			Game.hour = hour + 0.5; Game.flags.erase("said_" + who)
			var said: Dictionary = Story._life(who, who + "_again"); var heard: Dictionary = Story._knock(who)
			check(Mind.doing(who) == "sleep" or said.lines[0][1] in Story.life[who].values(), "%s knows what to say at %d h (%s)" % [who, hour, Mind.doing(who)])
			check(heard.lines[0][1] != "" and not "%s" in heard.lines[0][1], "somebody or nobody answers at the door of %s at %d h" % [who, hour])

func test_the_families_that_come_back_can_talk() -> void:
	for who: String in Day.people:
		if Day.people[who].get("home", "") not in Day.Shown.FAMILIES: continue
		check(who in Story.life and Story.names.get(who, "") != "", "%s has a name and a day to tell about" % who)
		_do("talk_" + who); check(Game.has_flag("met_" + who), "you have met %s" % who)
		for answer: Dictionary in Story.talks[who + "_meet"].get("choose", []): check("flag:met_" + who in Story.talks[answer.go].do, "whatever you ask %s" % who)

func test_whoever_is_at_home_opens() -> void:
	var people: Node = load("res://scenes/people.tscn").instantiate(); add_child(people); var others := 0
	for hour in range(24, 88):
		Game.hour = hour / 4.0; var heard: Array = Story._knock("hajurba").lines[0]
		if heard[0] == "asha": others += 1; check(Mind.at_home("asha") and not (Mind.at_home("hajurba") and Mind.doing("hajurba") != "sleep"), "Asha only answers when Hajurba cannot")
	check(others > 0, "the child of the house opens when the old man is out")

func test_market_is_fair() -> void:
	Game.give("potato", 3)
	check(Market.price("potato") == Market.price("potato"), "one price all day")
	check(Market.sell("potato", 3) and Game.count("potato") == 0 and Game.count("rupees") > 0, "sold")
	check(not Market.sell("potato", 1), "cannot sell what you do not have")
	Game.items["rupees"] = 5
	check(not Market.buy("goat") and Game.count("rupees") == 5, "too poor for a goat, and nothing is lost")

func test_dinner_is_never_out_of_reach() -> void:
	Story.start(); Game.items = {}
	check(Market.buy("rice") and Market.buy("lentils") and Game.count("rice") == 1, "Suntali writes it in her book")
	check(not Market.buy("rice") and Game.count("rice") == 1, "but only one bag at a time")

func test_settings_are_kept() -> void:
	Settings.path = "user://test_settings.cfg"
	var before := Settings.values.duplicate()
	var options: Options = load("res://scenes/options.tscn").instantiate()
	add_child(options)
	check(options.get_child_count() == 8, "four settings, each with its name")
	(options.get_child(1) as HSlider).value = 0.5
	Settings.values = before.duplicate()
	Settings.read()
	check(is_equal_approx(Settings.values.Master, 0.5), "the sound I chose is still there next time")
	options.free()
	Settings.values = before
	Settings.apply(get_tree())
	DirAccess.remove_absolute(Settings.path)

func test_the_picture_suits_the_computer() -> void:
	check(Settings.suits(3.0) == 2, "a fast computer gets Beautiful")
	check(Settings.suits(8.0) == 1, "a good one gets Normal")
	check(Settings.suits(20.0) == 0, "a slow one gets Fast")

func test_the_picture_keeps_pace() -> void:
	check(Settings.sharper(0.85, 0.85, 45.0, 20.0) < 0.85, "too slow: a little less sharp")
	check(Settings.sharper(0.5, 0.85, 20.0, 40.0) == 0.5, "never less than half")
	check(Settings.sharper(0.85, 0.85, 40.0, 4.0) == 0.85, "when the drawing is not what is slow, it stays sharp")
	check(Settings.sharper(0.7, 0.85, 60.0, 5.0) > 0.7, "time to spare: sharper again")
	check(Settings.sharper(0.85, 0.85, 60.0, 2.0) == 0.85, "never sharper than the setting")
	check(Settings.sharper(0.7, 0.85, 60.0, 12.0) == 0.7, "smooth and busy: leave it alone")
