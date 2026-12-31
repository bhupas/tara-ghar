extends Node
## Runs the story in data/story.json and data/talk.json. It knows what comes next; it does not know how it looks.
## Conditions: "flag", "log>=3", "day>=2", "beds>=3", "lamps>=40", "names>=6" (people who told you what they call the cat), "lamp:1", "market_open", "season:spring",
## "painted_*>=5" (so many flags that begin like this are set),
## "at:hajurba:chautari_board" (that is where they are now), "ask:ball" (somebody has asked for it and waits); "!" in front turns one around.
## Actions: flag, !flag, give, take, lamp, weather, season (from the next morning on), hour, sound, say, moment, market, sell, buy, save, gone,
## farm:x (see Farm.act), tomorrow:x (next morning the flag x is set, and the talk x said if there is one),
## life:x (what they are doing just now; asked again, the talk x), knock (at the door of somebody who may be out or asleep).

signal step_changed(step: Dictionary)
signal talk_changed(talk: Dictionary)       ## somebody starts speaking; {} when they are done
signal moment(id: String)                   ## something to show that is bigger than words
signal toast(text: String)
signal sound(id: String, at: Variant)

var steps: Array = _read("story").steps
var asks: Array = _read("story").asks + _read("farm").wishes          ## what people would like beside the story: like a step, but many at once
var things: Dictionary = _read("story").things
var jobs: Dictionary = _read("jobs")                   ## repairs in a few pieces: the things job_<lamp>_1, _2 ...; the last piece lights the lamp
var gift: Dictionary = _read("gift")                   ## the present this game is: letter forty-four, the notes of B., and who comes at the end
var talks: Dictionary = _read("talk").talks.merged(gift.talks)
var names: Dictionary = _read("talk").names.merged(gift.names)
var called: Dictionary = _read("talk").called
var life: Dictionary = _read("talk").life              ## what they say about what they are doing
var knock: Dictionary = _read("talk").knock
var bagh: Dictionary = _read("talk").bagh              ## what is said over the board, scripts/village/board_game.gd
var fish: Dictionary = _read("talk").fish              ## scripts/village/fishing.gd
var kitler: Dictionary = _read("talk").kitler          ## who calls him what
var step: Dictionary = steps[0]
var talk := {}
var _used: Interactable
var _busy := false

static func _read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))

func _ready() -> void:
	Game.flag_set.connect(func(flag: String, _v: Variant) -> void: advance(); if flag.begins_with("room_"): Home.look(flag.trim_prefix("room_")))
	Game.item_changed.connect(func(_i, _n) -> void: advance())
	Game.loaded.connect(start)

## Picks up wherever the saved game is, or at the beginning.
func start() -> void:
	talk = {}; Game.flags.saying = _saying().filter(func(id: String) -> bool: return id in talks)
	step = steps[0]
	for s: Dictionary in steps:
		if s.id == Game.flags.get("step", ""):
			step = s
	if step == steps[-1] and not Game.has_flag("new_year"):          # an old save stands at the end of a shorter story: give it what has been written since
		step = steps.slice(steps.find_custom(func(s: Dictionary) -> bool: return s.id == "clapper") + 1).filter(func(s: Dictionary) -> bool: return not s.until.all(holds))[0]
	step_changed.emit(step)

## After loading, once you can see and hear: what was being said is said again, and what came true just before the end counts.
func go_on() -> void: _speak(); advance()

func holds(condition: String) -> bool:
	if condition.begins_with("!"):
		return not holds(condition.substr(1))
	if ">=" in condition:
		var name := condition.get_slice(">=", 0)
		var have: float = float(_so_many(name.trim_suffix("*"))) if name.ends_with("*") else Game.hour if name == "hour" else float(Game.day) if name == "day" else _beds() if name == "beds" else float(cat_names().size()) if name == "names" else float(Game.lamps.size()) if name == "lamps" else float(Game.count(name))
		return have >= float(condition.get_slice(">=", 1))
	if condition.begins_with("lamp:"):
		return int(condition.get_slice(":", 1)) in Game.lamps
	if condition == "market_open":
		return Market.open()
	if condition.begins_with("season:"): return Game.flags.get("season", "autumn") == condition.get_slice(":", 1)
	if condition.begins_with("at:"): return Mind.where(condition.get_slice(":", 1)) == condition.get_slice(":", 2)
	if condition.begins_with("ask:"): return asks.any(func(ask: Dictionary) -> bool: return ask.id == condition.get_slice(":", 1) and is_open(ask))
	return Game.has_flag(condition)

## what the cat is called by everybody who has told you
func cat_names() -> Array:
	return kitler.keys().filter(func(who: String) -> bool: return Game.has_flag("name_" + who)).map(func(who: String) -> String: return kitler[who])

func _so_many(beginning: String) -> int:
	return Game.flags.keys().filter(func(flag: String) -> bool: return flag.begins_with(beginning) and Game.has_flag(flag)).size()

func _beds() -> float:
	var ready := 0.0
	for flag: String in Game.flags:
		var bed: Variant = Game.flags[flag]
		if flag.begins_with("bed_") and bed is Dictionary and bed.get("crop", "") != "" and bed.get("watered", false):
			ready += 1.0
	return ready + Field.well_kept()

func is_open(ask: Dictionary) -> bool: return not Game.has_flag("done_" + ask.id) and ask.when.all(holds)

## One piece of a repair: what you do there, or what is missing for it.
func _job(id: String) -> Dictionary:
	var number := id.get_slice("_", 1); var job: Dictionary = jobs[number]
	if Game.has_flag(id) or not job.when.all(holds): return {}
	if job.take and Game.count(job.take) < 1: return {"prompt": job.needs, "do": []}
	return {"prompt": job.prompt, "do": (["take:" + job.take] if job.take else []) + ["sound:" + job.sound, "flag:" + id, "job:" + number]}

func _knows(id: String) -> bool: return id in things or id.begins_with("job_") or id.begins_with("farm_") or id.begins_with("home_")

## The rule that applies to this thing now, or {} if the story has nothing to say about it.
func rule(id: String) -> Dictionary:
	if id.begins_with("job_"): return _job(id)
	if id.begins_with("farm_"): return Farm.rule(id)
	if id.begins_with("home_"): return Home.rule(id)
	for r: Dictionary in things.get(id, []):
		if r.when.all(holds):
			var room := id.trim_prefix("wake_"); return {"prompt": Home.first(room), "do": []} if "flag:room_" + room in r.do and Home.dirty(room) else r
	return {}

func prompt(thing: Interactable) -> String:
	if not thing.enabled:
		return ""
	return rule(thing.id).get("prompt", "") if _knows(thing.id) else thing.prompt

## Would something happen now, or are those only words?
func acts(thing: Interactable) -> bool: return not rule(thing.id).get("do", []).is_empty() if _knows(thing.id) else not thing.rests()

## What today's goal needs next: the nearest thing of the first entry in "find" that can be used now. "radish>=1?market_sell" counts only while that holds.
func find(from: Vector3) -> Interactable:
	for what: String in step.get("find", []):
		if "?" in what and not holds(what.get_slice("?", 0)): continue
		var id := what.get_slice("?", 1) if "?" in what else what; var best: Interactable; var room := id.trim_prefix("wake_")
		var ids: Array = Home.todo(room) if room != id and room in Home.data.rooms and Home.dirty(room) else [id]
		for thing: Interactable in get_tree().get_nodes_in_group("things"):
			if ids.any(func(one: String) -> bool: return thing.id.match(one)) and thing.is_visible_in_tree() and prompt(thing) and not thing.rests() and (best == null or from.distance_squared_to(thing.global_position) < from.distance_squared_to(best.global_position)): best = thing
		if best: return best
	return null

func use(thing: Interactable) -> void:
	var r := rule(thing.id)
	if _knows(thing.id) and r.is_empty():
		return
	_used = thing
	thing.use()
	run(r.get("do", []))

func run(actions: Array) -> void:
	for action: String in actions:
		var words := action.split(":")
		var amount := int(words[2]) if words.size() > 2 else 1
		match words[0]:
			"flag": Game.set_flag(words[1])
			"!flag": Game.set_flag(words[1], false)
			"give": Game.give(words[1], amount)
			"take": Game.take(words[1], amount)
			"ensure": Game.give(words[1], maxi(0, amount - Game.count(words[1])))
			"lamp": Game.light(int(words[1])); sound.emit("lamp_on", null)
			"weather": Game.weather = words[1]; Game.flags.story_sky = [words[1], Game.day]          # held until the story ends it, see season.gd
			"season": Game.set_flag("next_season", words[1])
			"tomorrow": Game.set_flag("tomorrow:" + words[1])
			"job": if range(1, int(jobs[words[1]].count) + 1).all(func(i: int) -> bool: return Game.has_flag("job_%s_%d" % [words[1], i])): run(["sound:job_done", "lamp:" + words[1], "say:" + jobs[words[1]].done])
			"hour": Game.hour = float(words[1])
			"sound": sound.emit(words[1], _used.global_position if is_instance_valid(_used) and _used.is_inside_tree() else null)
			"say": say(words[1])
			"moment": moment.emit(words[1])
			"market": _open_talk(Market.talk(words[1]) if Market.open() or words[1] == "board" else talks.market_closed)
			"sell": if Market.sell(words[1], amount): sound.emit("coins", null)
			"buy":
				if Market.buy(words[1]): sound.emit("coins", null)
				else: toast.emit("Not enough rupees yet")
			"farm":
				var asked := Farm.act(words.slice(1))
				if asked: _open_talk(asked)
			"home":
				var asked := Home.act(words[1])
				if asked: _open_talk(asked)
			"gone": Game.set_flag("gone:" + _used.id)
			"save": Game.save.call_deferred()          # after the whole list: half of it would be a story nobody can finish
			"life": _open_talk(_life(_used.id.trim_prefix("talk_"), words[1]))
			"knock": _open_talk(_knock(_used.id.trim_prefix("door_")))

func _life(who: String, again: String) -> Dictionary:
	var doing := Mind.doing(who); var now := "%d %s" % [Game.day, doing]
	if Game.flags.get("said_" + who, "") == now or doing not in life[who]: return talks[again]
	Game.set_flag("said_" + who, now); Game.set_flag("met_" + who)
	return {"lines": [[who, life[who][doing]]]}

func _knock(who: String) -> Dictionary:
	if who not in life: return {"lines": [["note", knock[""]]]}
	var doing := Mind.doing(who)
	for one: String in [who] + life.keys():          # whoever of the family is there and awake
		if Day.people[one].home == Day.people[who].home and Mind.at_home(one) and Mind.doing(one) in life[one]: return {"lines": [[one, life[one][Mind.doing(one)]]]}
	return {"lines": [["note", knock[doing] % names[who] if "%s" in knock[doing] else knock[doing]]]}

## The talks that are not over yet, first the one you hear. They are saved: what a talk gives comes at its end, and nobody says it twice by themselves.
func _saying() -> Array: return Game.flags.get_or_add("saying", [])

func say(id: String) -> void:
	if talk.is_empty(): _say_now(id)
	else: _saying().append(id)

func _say_now(id: String) -> void:
	if not Moments._busy: _saying().push_front(id)          # a big scene is played again as a whole
	_open_talk(talks[id])

func _speak() -> void: if talk.is_empty() and _saying(): _open_talk(talks[_saying()[0]])

func _open_talk(t: Dictionary) -> void:
	talk = t
	talk_changed.emit(talk)

## The last line was read. answer is the number of the chosen reply, or -1 if there was nothing to choose.
func finish_talk(answer := -1) -> void:
	var done := talk
	var reply: Dictionary = done.choose[answer] if answer >= 0 and "choose" in done else {}
	talk = {}; if _saying() and is_same(done, talks[_saying()[0]]): _saying().pop_front()
	run(done.get("do", []) + reply.get("do", []))
	var go: String = reply.get("go", "")
	if go.begins_with("market_"):
		_open_talk(Market.talk(go.trim_prefix("market_")))
	elif go.begins_with("farm_"): _open_talk(Farm.talk(go.trim_prefix("farm_")))
	elif go.begins_with("home_"): _open_talk(Home.talk(go.trim_prefix("home_")))
	elif go != "": _say_now(go)
	else: _speak()
	if talk.is_empty():
		talk_changed.emit(talk)
	advance()

## Moves on while the current step is finished. One change can finish several steps.
func advance() -> void:
	if _busy:
		return
	_busy = true
	while step.until.all(holds):
		var finished := step
		step = steps[steps.find(step) + 1]
		Game.set_flag("step", step.id)
		run(step.get("start", []) + finished.then)
		step_changed.emit(step)
	for ask: Dictionary in asks:
		if ask.until.all(holds) and is_open(ask): Game.set_flag("done_" + ask.id); run(ask.then); _thank()
	_busy = false

## Somebody's wish came true: hearts where you are just now.
func _thank() -> void: if is_instance_valid(_used) and _used.is_inside_tree(): Joy.rise(self, "heart", _used.global_position + Vector3.UP * 0.9, 7, 0.35)

func count_stones() -> void:
	for way: String in ["path", "upper"]:
		if range(1, 7).all(func(i: int) -> bool: return Game.has_flag("%s_stone_%d" % [way, i])): Game.set_flag(way + "_done")

## Called every morning: the wall has logs again, a new season may begin, and what was to happen tomorrow happens.
func new_day() -> void:
	if Game.flags.get("next_season", ""): Game.set_flag("season", Game.flags.next_season); Game.flags.erase("next_season")
	for flag: String in Game.flags.keys():
		if flag.begins_with("gone:log"):
			Game.set_flag(flag, false)
		elif flag.begins_with("tomorrow:") and Game.has_flag(flag):
			var what := flag.get_slice(":", 1)
			Game.flags.erase(flag); Game.set_flag(what)
			if what in talks: say(what)
	if Game.has_flag("village_helps") and Game.lamps.size() < 107:          # all night there were small lights on the hills, going up
		for lamp in range(1, 108): Game.light(lamp)
		say("village_lit")
	Farm.morning()
	var born := Beast.morning()
	if born: talks.born = {"lines": [["note", born]]}; say("born")
	if Game.has_flag("has_channel"): get_tree().call_group("soil", "soak")
	advance()
