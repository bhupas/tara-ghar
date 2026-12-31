extends Node
## The farm beside the soil: crate, wishes, work bench, tools, seasons. Run: "$GODOT" --headless --path . res://tests/farm_test.tscn
## What lives on the farm: see people_test. What grows: see bed_test.

var failed := 0

func check(ok: bool, what: String) -> void:
	if not ok: failed += 1; printerr("  FAILED: ", what)

func _ready() -> void:
	Game.save_path = "user://farm_test_save"; var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_"):
			Game.reset(); Game.hour = 8.0; Game.day = 3; Game.flags.has_seeds = true; Story.start(); print(method.name)
			await call(method.name)
			for child in get_children(): child.free()
			count += 1
	print("%d tests, %d failed" % [count, failed]); get_tree().quit(1 if failed else 0)

func does(id: String) -> void: for action: String in Farm.rule(id).get("do", []): var asked := Farm.act(action.split(":").slice(1)); if asked: Story.talk = asked
func field() -> Field: var f := Field.new(); f.position = Vector3(317, 80.9, 97); add_child(f); return f
func look(f: Field, i: int) -> String: f.here = i; f._look(); return f.prompt

func test_everything_written_down_exists() -> void:
	var goods: Dictionary = Market.goods.sell; var data := Farm.data
	for what: String in data.makes:
		var parts := 0
		for part: String in data.makes[what].of: check(part in goods or part == "rice", "%s needs %s, which nobody sells" % [what, part]); parts += (Farm.worth(part) if part in goods else 25) * int(data.makes[what].of[part])
		check(what in goods and Farm.worth(what) > parts, "%s is worth more than what is in it (%d)" % [what, parts]); check(data.makes[what].maker in data.makers, what + " is made somewhere")
	for wish: Dictionary in data.orders: check(wish.item in goods and wish.who in Story.names, "%s wishes for %s" % [wish.who, wish.item])
	for kind: String in data.animals: check(data.animals[kind].item in goods and kind in Market.goods.animals and data.animals[kind].names.size() > Market.goods.animals[kind].most, "%s has names, a price and something to give" % kind)
	for crop: String in data.crops: check(crop in goods and "seed_" + crop in Market.goods.buy and data.crops[crop].seasons.all(func(s: String) -> bool: return s in Tablet.words.season), crop + " can be bought and sold")
	for tool: String in data.tools: check("tool_" + tool in Market.goods.farm, tool + " is for sale")

func test_everything_has_a_picture() -> void:
	var all: Array = Farm.data.crops.keys().map(func(crop: String) -> String: return "seed_" + crop) + Home.data.words.stock.keys() + UI.NICE.keys() + Home.data.things.keys().map(func(what: String) -> String: return "decor_" + what) + ["compost", "hay", "rupees"]
	for shelf: String in ["sell", "buy", "timber", "animals", "farm"]: all += Market.goods[shelf].keys()
	var bare := all.filter(func(item: String) -> bool: return UI.picture(item) == null); check(bare.is_empty(), "without a picture (tools/items.py): %s" % [bare])

func test_the_crate_is_fetched_in_the_night() -> void:
	check(Farm.rule("farm_crate").do == [], "nothing to sell"); Game.give("radish", 12); Game.give("egg", 2); Game.give("asala", 1); does("farm_crate")
	check(Story.talk.choose.size() == 4 and Story.talk.choose[-1].text == Farm.data.words.done, "all, radishes, eggs, done, but no fish: %s" % [Story.talk.choose]); Farm.act(["put", "all"])
	check(Game.count("radish") == 0 and Game.count("asala") == 1 and Farm.crate() == {"radish": 12, "egg": 2} and Game.has_flag("crate_full"), "in the crate")
	Farm.act(["back"]); check(Game.count("radish") == 12 and Farm.crate() == {} and not Game.has_flag("crate_full"), "and out again"); Farm.act(["put", "radish"]); Farm.morning()
	check(Game.count("rupees") == 180 and Game.flags.earned == 180 and Farm.crate() == {} and Game.has_flag("sold_by_night"), "paid: %d" % Game.count("rupees")); Farm.morning(); check(Game.count("rupees") == 180, "once")

func test_wishes_can_be_fulfilled() -> void:
	for day in 60:
		Game.day = 3 + day; Farm.morning(); var hang: Array = Game.flags.wishes; check(hang.size() == 3, "three wishes on day %d, not %d" % [Game.day, hang.size()])
		for w: Array in hang: check(Farm.can(Farm.data.orders[w[0]].item), "nobody wishes for %s now" % Farm.data.orders[w[0]].item)
		if day == 0: check(hang.all(func(w: Array) -> bool: return Farm.data.orders[w[0]].item in Farm.data.crops), "vegetables to begin with"); Game.set_flag("has_jars"); Game.give("hen")
		var i: int = hang[0][0]; var wish: Dictionary = Farm.data.orders[i]; var had := Game.count("rupees"); Farm.act(["wish", str(i)]); check(Game.count("rupees") == had, "nothing for nothing")
		Game.give(wish.item, wish.n - Game.count(wish.item)); var thanks := Farm.act(["wish", str(i)])
		check(Game.count(wish.item) == 0 and Game.count("rupees") - had == Farm.price_of(wish) and Farm.price_of(wish) > Farm.worth(wish.item) * wish.n and thanks.lines[0][0] == wish.who, "a fair price and a thank you"); check(Game.flags.wishes.size() == 2, "taken down")
	check(Story._so_many("order_") >= 12, "different wishes, not always the same: %d" % Story._so_many("order_"))

func test_the_work_bench() -> void:
	check(Farm.rule("farm_jars").do == [] and "market" in Farm.rule("farm_jars").prompt, "first you buy jars"); Game.give("rupees", 200); check(Market.buy("has_jars") and Game.has_flag("has_jars") and Game.count("has_jars") == 0, "bought")
	check(not Market.talk("farm").choose.any(func(a: Dictionary) -> bool: return a.get("do", [""])[0] == "buy:has_jars"), "only once")
	does("farm_jars"); check(Story.talk.lines[0][1] == Farm.data.words.make_none, "not enough yet: " + Story.talk.lines[0][1]); Game.give("radish", 7); Game.give("chilli", 5); does("farm_jars"); check(Story.talk.choose.size() == 2, "pickle, or nothing: %s" % [Story.talk.choose])
	Farm.act(["cook", "pickle"]); check(Game.count("radish") == 1 and Game.count("chilli") == 3 and Game.has_flag("full_jars"), "two jars are full"); Farm.act(["cook", "pickle"]); check(Game.flags.make_jars.n == 2, "and stay as they are")
	check(Farm.rule("farm_jars").do == [], "not yet: " + Farm.rule("farm_jars").prompt); Game.day += 1; Game.hour = 8.5; check(Farm.rule("farm_jars").prompt == "Take 2 jars of radish pickle", Farm.rule("farm_jars").prompt)
	does("farm_jars"); check(Game.count("pickle") == 2 and not Game.has_flag("full_jars") and Game.has_flag("made_pickle") and Game.flags.tally.pickle == 2, "taken"); Game.give("egg", 5); Game.give("tomato", 2); Farm.act(["cook", "omelette"]); check(Game.count("omelette") == 2 and Game.count("egg") == 1, "the hearth is quick")

func test_heap_hay_bees_and_oranges() -> void:
	check(Farm.rule("farm_hives") == {} and Farm.rule("farm_trees_1") == {}, "not before they are there"); Game.lamps = [19, 20]
	does("farm_compost"); check(Game.count("compost") == 4 and Farm.rule("farm_compost").do == [], "once a day"); does("farm_hives"); check(Game.count("own_honey") == 2 and Farm.rule("farm_hives").do == [], "honey")
	does("farm_trees_1"); does("farm_trees_2"); check(Game.count("orange") == 10 and Farm.rule("farm_trees_1").do == [], "oranges"); Game.day += 4; check(Farm.rule("farm_trees_1").do != [] and Farm.rule("farm_hives").do != [], "again later"); Game.flags.season = "monsoon"; check(Farm.rule("farm_trees_1").do == [], "not in the rains")
	does("farm_hay"); does("farm_hay"); check(Game.count("hay") == 10 and Farm.rule("farm_hay") == {}, "two armfuls are enough")

func test_seasons() -> void:
	check(Bed.days("radish") == 2 and Bed.days("tomato") == 6, "tomatoes wait for spring"); Game.flags.season = "tihar"; check(Farm.season() == "autumn", "a feast is in autumn"); var f := field(); Game.give("seed_radish"); look(f, 0); f.use(); f._look(); f.use(); f._look(); f.use()
	Game.pass_time(24.2); var was := Bed.pace(Field.squares()[0], false); Game.flags.season = "monsoon"; check(is_equal_approx(was, Bed.pace(Field.squares()[0], false)) and was > 0.4, "nothing shrinks when the season turns: %f" % was)
	look(f, 0); f.use(); Game.pass_time(24.0); check(absf(Bed.pace(Field.squares()[0], false) - was - 0.25) < 0.01, "from then on it takes its time: %f" % Bed.pace(Field.squares()[0], false))
	Game.give("seed_mustard"); look(f, 1); f.use(); check("slow" in look(f, 1), "and it says so: " + f.prompt)

func test_nine_at_once_and_compost() -> void:
	var f := field(); look(f, 13); f.use(); check(Field.squares().size() == 1, "one"); Game.set_flag("tool_wide_hoe"); look(f, 26); f.use(); check(Field.squares().size() == 9, "nine, one of them was dug: %d" % Field.squares().size()); look(f, 119); f.use(); check(Field.squares().size() == 13, "four in the corner")
	Game.give("seed_potato", 5); look(f, 26); f.use(); check(Game.count("seed_potato") == 0 and Field.squares().values().filter(func(s: Dictionary) -> bool: return s.crop == "potato").size() == 5, "as many as there are seeds")
	Game.set_flag("tool_big_can"); Game.set_flag("tool_big_doko"); var at: int = Field.squares().keys().filter(func(i: int) -> bool: return Field.squares()[i].crop == "potato")[0]; look(f, at); check(f.prompt == "Water", f.prompt); for i: int in Field.squares(): if Field.squares()[i].crop: look(f, i); if f._next == "water": f.use()
	Game.give("compost", 3); check(look(f, at) == "Compost (3)", f.prompt); f.use(); check(Game.count("compost") == 3 - Field.squares().values().filter(func(s: Dictionary) -> bool: return s.get("fed", false)).size() and Game.has_flag("composted"), "a handful each")
	for i: int in Field.squares(): Field.squares()[i].grown = 1.0
	var fed := Field.squares().values().filter(func(s: Dictionary) -> bool: return s.get("fed", false)).size(); for i: int in Field.squares(): look(f, i); if f._next == "pick": f.use()
	check(Game.count("potato") == 15 + 2 * fed and Game.flags.tally.potato == Game.count("potato") and Game.has_flag("grew_potato"), "half as much again: %d" % Game.count("potato"))

func test_the_channel_waters_before_you_are_awake() -> void:
	var f := field(); var b := Bed.new(); b.id = "bed_1"; add_child(b); for i in 3: Game.give("seed_radish"); b.use()
	Game.give("seed_radish"); look(f, 0); f.use(); look(f, 0); f.use(); Story.new_day(); check(look(f, 0) == "Water", "not by itself: " + f.prompt); Game.set_flag("has_channel"); Story.new_day(); look(f, 0); check(f._next in ["", "plant"] and b.state().watered and Field.squares()[0].wet > Bed.now(), "with the channel: " + f._next)

func test_the_year_goes_round_after_the_story() -> void:
	Game.flags.season = "spring"; for day in 20: Game.day += 1; Story.new_day()
	check(Season.now() == "spring", "the story turns the year"); Story.step = Story.steps[-1]; var seen := []
	for day in 40: Game.day += 1; Story.new_day(); if Season.now() not in seen: seen.append(Season.now())
	check(seen.size() == 4, "then it turns by itself: %s" % [seen])

func test_long_lists_have_pages() -> void:
	for what: String in Farm.data.crops: Game.give(what, 3)
	var first := Farm.talk("crate"); check(first.choose.size() == Farm.many() + 2 and first.choose[-2].go == "farm_crate:7", "%s" % [first.choose]); check(Farm.talk("crate:7").choose[-2].go == "farm_crate:0", "and back to the first")
	check(Market.talk("sell").choose.size() <= Farm.many() + 2 and Market.talk("buy:7").choose.size() <= Farm.many() + 4, "at the market too")
	check(Market.talk("buy:%d" % Farm.many()).choose.any(func(a: Dictionary) -> bool: return a.get("do", [""])[0].begins_with("buy:") and a.go == "market_buy:%d" % Farm.many()), "who buys on the second page stays on it"); check(Market.talk("buy:99").choose[0].go == "market_buy:0", "until it is empty")

## Her saved game must never be lost by an update. This file was written by version 0.9.
func test_a_game_saved_by_version_0_9_goes_on() -> void:
	var was := Game.save_path; Game.save_path = "res://tests/saves/version_0_9"; check(Game.load_save(), "it opens"); Game.save_path = was
	var rupees := Game.count("rupees"); var step: String = Story.step.id; check(Game.day >= 2 and step != Story.steps[0].id, "in the middle of the story: day %d, %s" % [Game.day, step])
	Game.flags.bed_7 = {"step": "growing", "crop": "radish", "watered": true, "grown": 0.9, "at": Bed.now(), "wet": Bed.now() + 0.5}; var b := Bed.new(); b.id = "bed_7"; add_child(b); var f := field()
	for day in 3: Game.day += 1; Story.new_day()
	b.tick(); check(b.prompt == "Pick radishes", "what stood in the beds is still there: " + b.prompt); b.use(); check(Game.count("radish") >= 5, "and can be picked"); look(f, 3); f.use(); check(Field.squares().size() == 1, "the new field can be dug")
	check(Game.flags.wishes.size() == 3 and Game.count("rupees") == rupees and Story.step.id == step, "new wishes, the same money, the same step: %s" % Story.step.id)

func test_a_young_one_is_told_in_the_morning() -> void:
	Story.step = Story.steps[-1]; Game.give("goat", 2); for n in [1, 2]: Game.flags["pet_goat_%d" % n] = {"love": 9}
	Game.day += 1; Story.new_day(); check(Game.has_flag("born_goat") and "kid" in Story.talk.get("lines", [["", ""]])[0][1], "%s" % [Story.talk]); check(Game.has_flag("done_farm_young") or not Story.is_open(Story.asks.filter(func(a: Dictionary) -> bool: return a.id == "farm_young")[0]), "and the farm's goal is reached")
