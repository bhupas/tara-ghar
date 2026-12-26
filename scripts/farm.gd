class_name Farm
## Everything of the farm that is not soil: the crate at the gate, the wishes on the board, the work bench, compost, hay, honey and oranges.
## All words, recipes and wishes are in data/farm.json, all prices in data/market.json. The things in the scene have no script of their own:
## rule() says what can be done with them now, act() does it, talk() asks what you would like.
## State in Game.flags: crate {what: how many}, wishes [numbers], make_<place> {what, n, ready}, last_<thing> day, tally {what: how many so far}, earned.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/farm.json"))          ## not Bed.FARM: which script loads first is not certain
const TREATS := 1.7             ## a wish pays so many times the price
const SEASON_DAYS := 8          ## after the end of the story
const YEAR := {"winter": "spring", "spring": "monsoon", "monsoon": "autumn", "autumn": "winter", "dashain": "winter", "tihar": "winter"}
static func many() -> int: return 5 if Touch.on else 7          ## so many answers at once: fingers need more room

static func season() -> String: return "autumn" if Season.now() in ["dashain", "tihar"] else Season.now()
static func grows_now(crop: String) -> bool: return season() in data.crops[crop].seasons
static func nice(what: String, n: int) -> String: return Market.goods.sell[what].one if n == 1 else Market.goods.sell[what].many
static func worth(what: String) -> int: return int(Market.goods.sell[what].price)
static func mine() -> Array: return Market.goods.sell.keys().filter(func(what: String) -> bool: return Game.count(what) > 0 and not Market.goods.sell[what].has("fish"))
static func crate() -> Dictionary: return Game.flags.get("crate", {})
static func value(things: Dictionary) -> int: return things.keys().reduce(func(sum: int, what: String) -> int: return sum + worth(what) * int(things[what]), 0)
static func owns(place: String) -> bool: return place == "hearth" or Game.has_flag("has_" + place)
static func animals() -> int: return data.animals.keys().reduce(func(sum: int, kind: String) -> int: return sum + Game.count(kind), 0)

## One more of this has grown here or was made here.
static func count(what: String, n: int, how: String) -> void:
	var tally: Dictionary = Game.flags.get("tally", {}).duplicate(); tally[what] = tally.get(what, 0) + n
	Game.flags.tally = tally; Game.set_flag(how + "_" + what)

static func earn(rupees: int) -> void: Game.flags.earned = Game.flags.get("earned", 0) + rupees; Game.give("rupees", rupees)

## Days since this was last taken; what was never taken is there.
static func _since(what: String) -> int: return Game.day - Game.flags.get("last_" + what, -99)

## What a thing of the farm offers now: its words and what happens, or {}.
static func rule(id: String) -> Dictionary:
	var what := id.trim_prefix("farm_"); var words: Dictionary = data.prompts; var do := ["farm:" + what]
	if what in data.makers: return _maker(what)
	match what:
		"crate": return {"prompt": words.crate, "do": do} if mine() else {"prompt": words.crate_full % value(crate()), "do": do} if crate() else {"prompt": words.crate_empty, "do": []}
		"board": return {"prompt": words.board, "do": do}
		"compost": return {"prompt": words.compost, "do": do} if _since("compost") > 0 else {"prompt": words.compost_none, "do": []}
		"hay": return {"prompt": words.hay, "do": do} if Game.count("hay") < 10 else {}
		"hives": return {} if 20 not in Game.lamps else {"prompt": words.hives, "do": do} if _since("hives") >= 3 else {"prompt": words.hives_none, "do": []}
	if what.begins_with("trees") and 19 in Game.lamps: return {"prompt": words.trees, "do": do} if _since(what) >= 4 and season() in ["autumn", "winter"] else {"prompt": words.trees_none, "do": []}
	return {}

static func _maker(place: String) -> Dictionary:
	var words: Dictionary = data.prompts; var name: String = data.makers[place].name
	if not owns(place): return {"prompt": words.room % name, "do": []}
	var in_it: Dictionary = Game.flags.get("make_" + place, {})
	if in_it.is_empty(): return {"prompt": name.capitalize() if place != "hearth" else words.make, "do": ["farm:make:" + place]}
	if Bed.now() >= in_it.ready: return {"prompt": words.ready % [in_it.n, nice(in_it.what, in_it.n)], "do": ["farm:take:" + place]}
	return {"prompt": words["soon" if in_it.ready - Bed.now() < 0.5 else "tomorrow"] % name.capitalize(), "do": []}

## Does it. What comes back is a talk to open, or {}.
static func act(words: PackedStringArray) -> Dictionary:
	match words[0]:
		"crate", "board": return talk(words[0])
		"make": return talk("make_" + words[1])
		"compost": Game.flags.last_compost = Game.day; Game.give("compost", 4 + 2 * animals()); _sound("hoe")
		"hay": Game.give("hay", 5); _sound("sweep")
		"hives": Game.flags.last_hives = Game.day; Game.give("own_honey", 2); count("own_honey", 2, "made"); _sound("basket")
		"put":
			var full := crate().duplicate()
			for what: String in (mine() if words[1] == "all" else [words[1]]): full[what] = full.get(what, 0) + Game.count(what); Game.take(what, Game.count(what))
			Game.set_flag("crate", full); Game.set_flag("crate_full"); _sound("basket")
		"back":
			for what: String in crate(): Game.give(what, crate()[what])
			Game.set_flag("crate", {}); Game.set_flag("crate_full", false); _sound("basket")
		"wish": return _fulfil(int(words[1]))
		"cook": _begin(words[1])
		"take":
			var in_it: Dictionary = Game.flags["make_" + words[1]]
			Game.flags.erase("make_" + words[1]); Game.set_flag("full_" + words[1], false); Game.give(in_it.what, in_it.n); count(in_it.what, in_it.n, "made"); _sound(data.makers[words[1]].sound)
	if words[0].begins_with("trees"): Game.flags["last_" + words[0]] = Game.day; Game.give("orange", 5); count("orange", 5, "made"); _sound("pick_crop")
	return {}

static func _sound(id: String) -> void: Story.run(["sound:" + id])

## How often you could make this with what you carry.
static func enough_for(what: String) -> int:
	var of: Dictionary = data.makes[what].of
	return of.keys().map(func(part: String) -> int: return Game.count(part) / int(of[part])).min()

static func _begin(what: String) -> void:
	var place: String = data.makes[what].maker; var n := mini(enough_for(what), 5)
	if n < 1 or Game.flags.has("make_" + place): return
	for part: String in data.makes[what].of: Game.take(part, n * int(data.makes[what].of[part]))
	if data.makers[place].days == 0: Game.give(what, n); count(what, n, "made")
	else: Game.flags["make_" + place] = {"what": what, "n": n, "ready": Bed.now() + data.makers[place].days}; Game.set_flag("full_" + place)
	_sound(data.makers[place].sound)

# ---- wishes on the board

static func price_of(wish: Dictionary) -> int: return snappedi(worth(wish.item) * wish.n * TREATS, 5)

## Could you have this now? Nobody wishes for tomatoes in the snow, or for wool before there is a sheep.
static func can(what: String) -> bool:
	if Game.count(what): return true
	if what in data.crops: return grows_now(what)
	if what in data.makes: return owns(data.makes[what].maker) and data.makes[what].of.keys().all(func(part: String) -> bool: return part == "rice" or can(part))
	if what == "orange": return 19 in Game.lamps and season() in ["autumn", "winter"]
	if what == "own_honey": return 20 in Game.lamps
	return data.animals.keys().any(func(kind: String) -> bool: return data.animals[kind].item == what and Game.count(kind) > 0)

## Three wishes hang on the board. One that nobody could fulfil for a week makes room for another.
static func _hang_up() -> void:
	var hang: Array = Game.flags.get("wishes", []).filter(func(w: Array) -> bool: return Game.day - w[1] < 7)
	var free: Array = range(data.orders.size()).filter(func(i: int) -> bool: return can(data.orders[i].item) and hang.all(func(w: Array) -> bool: return w[0] != i and data.orders[w[0]].who != data.orders[i].who))
	free.sort_custom(func(a: int, b: int) -> bool: return Game.flags.get("order_%d" % a, 0) < Game.flags.get("order_%d" % b, 0) or Game.flags.get("order_%d" % a, 0) == Game.flags.get("order_%d" % b, 0) and hash("%d %d" % [a, Game.day]) < hash("%d %d" % [b, Game.day]))
	while hang.size() < 3 and free: hang.append([free.pop_front(), Game.day])
	Game.flags.wishes = hang; Game.set_flag("wish_waits", hang.size() > 0)

static func _fulfil(i: int) -> Dictionary:
	var wish: Dictionary = data.orders[i]
	if not Game.take(wish.item, wish.n): return talk("board")
	earn(price_of(wish)); _sound("coins"); Game.set_flag("order_%d" % i, Game.day)
	Game.flags.wishes = Game.flags.wishes.filter(func(w: Array) -> bool: return w[0] != i); Game.set_flag("wish_waits", Game.flags.wishes.size() > 0)
	return {"lines": [[wish.who, wish.thanks]]}

# ---- what you are asked

static func _label(things: Dictionary) -> String: return ", ".join(things.keys().map(func(what: String) -> String: return "%d %s" % [things[what], nice(what, things[what])]))

static func talk(about: String) -> Dictionary:
	var words: Dictionary = data.words; var place := about.get_slice(":", 0); var from := int(about.get_slice(":", 1)) if ":" in about else 0
	var ask := func(line: String, answers: Array, last := []) -> Dictionary: return {"lines": [["note", line]], "choose": page(answers, "farm_" + place, from) + [{"text": words.done}] + last}
	if place == "crate":
		var answers := mine().map(func(what: String) -> Dictionary: return {"text": words.put % [Game.count(what), nice(what, Game.count(what)), Game.count(what) * worth(what)], "do": ["farm:put:" + what], "go": "farm_crate"})
		if answers.size() > 1: answers.push_front({"text": words.put_all % mine().reduce(func(sum: int, what: String) -> int: return sum + Game.count(what) * worth(what), 0), "do": ["farm:put:all"], "go": "farm_crate"})
		return ask.call(words.crate % (_label(crate()) if crate() else words.crate_nothing), answers, [{"text": words.back, "do": ["farm:back"], "go": "farm_crate"}] if crate() else [])
	if place == "board":
		if Game.flags.get("wishes", []).is_empty(): return {"lines": [["note", words.no_wish]]}
		var open: Array = Game.flags.wishes.map(func(w: Array) -> int: return w[0]); var lines := [["note", words.board]]; var answers := []
		for i: int in open:
			var wish: Dictionary = data.orders[i]; var who: String = Story.names[wish.who]; lines.append([wish.who, wish.words])
			if Game.count(wish.item) >= wish.n: answers.append({"text": words.wish % [who, wish.n, nice(wish.item, wish.n), price_of(wish)], "do": ["farm:wish:%d" % i]})
			else: answers.append({"text": words.wish_short % [who, wish.n, nice(wish.item, wish.n), Game.count(wish.item)]})
		return {"lines": lines, "choose": answers + [{"text": words.done}]}
	var maker := place.trim_prefix("make_"); var all: Array = data.makes.keys().filter(func(what: String) -> bool: return data.makes[what].maker == maker); var able := all.filter(func(what: String) -> bool: return enough_for(what) > 0)
	if able.is_empty(): return {"lines": [["note", words.make_none % "; ".join(all.map(func(what: String) -> String: return "%s (%s)" % [nice(what, 2), _label(data.makes[what].of) if "rice" not in data.makes[what].of else recipe(what)]))]]}
	return ask.call(data.makers[maker].title, able.map(func(what: String) -> Dictionary: var n := mini(enough_for(what), 5); return {"text": words.make % [n, nice(what, n), recipe(what, n)], "do": ["farm:cook:" + what]}))

static func recipe(what: String, times := 1) -> String:
	var of: Dictionary = data.makes[what].of
	return ", ".join(of.keys().map(func(part: String) -> String: var n := int(of[part]) * times; return "%d %s" % [n, nice(part, n) if part in Market.goods.sell else data.words[part]]))

## Long lists come in pages.
static func page(answers: Array, go: String, from: int, most := many()) -> Array:
	if answers.size() <= most + 1: return answers
	return answers.slice(from, from + most) + [{"text": data.words.more, "go": "%s:%d" % [go, from + most if from + most < answers.size() else 0]}]

# ---- the night

## Every morning: the crate was fetched, new wishes hang on the board, and after the end of the story the year goes round.
static func morning() -> void:
	if crate():
		var rupees := value(crate()); Game.flags.last_night = crate(); Game.set_flag("crate", {}); Game.set_flag("crate_full", false)
		earn(rupees); Game.set_flag("sold_by_night"); Story.toast.emit(data.words.sold % rupees)
	if Game.has_flag("has_seeds"): _hang_up()
	if Game.flags.get("in_season", "") != Season.now(): Game.flags.in_season = Season.now(); Game.flags.season_day = Game.day
	elif Story.step.id == "live" and Game.day - Game.flags.season_day >= SEASON_DAYS: Game.set_flag("next_season", YEAR[Season.now()])
