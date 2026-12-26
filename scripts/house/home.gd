class_name Home
## The worn-down house: what lies on it (clear.gd), its dusty floors (floor.gd), what is broken (mend.gd), and when a room is whole again.
## All lists and words are in data/home.json. rule() says what can be done with a thing now, act() does it, as in farm.gd.
## State in Game.flags: off_<thing>, swept_<floor>, mend_<id> pieces in place, mended_<id>, whole_<room>, has_broom.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/home.json"))
static var pieces := {}          ## how many pieces each broken place needs; the scene knows it (mend.gd)

## What kind of thing "LibraryTableSheet" is: "Sheet".
static func sort(thing: String) -> String:
	for kind: String in data.clear: if kind in thing: return kind
	return ""

static func _room_of(thing: String) -> String:
	for room: String in data.cleared: if thing in data.cleared[room]: return room
	return ""

static func awake(room: String) -> bool: return Game.has_flag("room_" + room) or room == "outside"

## What there still is to do in a room.
static func left(room: String) -> Dictionary:
	var sleeps := not awake(room); var not_yet := func(flag: String) -> Callable: return func(what: String) -> bool: return not Game.has_flag(flag + what)
	return {"clear": data.cleared.get(room, []).filter(not_yet.call("off_")).size() if sleeps else 0, "sweep": data.rooms[room].get("sweep", []).filter(not_yet.call("swept_")).size() if sleeps else 0,
		"mend": data.mends.keys().filter(func(id: String) -> bool: return data.mends[id].room == room and not Game.has_flag("mended_" + id)).size()}

## Nothing new comes into a room before this is false.
static func dirty(room: String) -> bool: var todo := left(room); return todo.clear + todo.sweep > 0

static func first(room: String) -> String: var todo := left(room); return data.words.first % (todo.clear + todo.sweep)

static func rule(id: String) -> Dictionary:
	var what := id.trim_prefix("home_"); var words: Dictionary = data.words; var begun := Game.has_flag("door_hung"); var name := what.substr(what.find("_") + 1); var do := ["home:" + what]
	match what.get_slice("_", 0):
		"clear": return {} if Game.has_flag("off_" + name) or awake(_room_of(name)) else {"prompt": data.clear[sort(name)].prompt, "do": do}
		"floor": return {} if Game.has_flag("swept_" + name) or awake(name.trim_suffix("2")) else {"prompt": words.sweep, "do": do} if Game.has_flag("has_broom") else {"prompt": words.no_broom, "do": []}
		"mend":
			var kind: Dictionary = data.kinds[data.mends[name].kind]
			if not begun or Game.has_flag("mended_" + name): return {}
			return {"prompt": kind.needs, "do": []} if kind.take and not Game.flags.has("mend_" + name) and Game.count(kind.take) < 1 else {"prompt": kind.prompt, "do": do}
		"broom": return {} if Game.has_flag("has_broom") else {"prompt": words.broom, "do": do}
		"mud": return {} if not begun else {"prompt": words.mud, "do": do} if Game.count("mud") < 6 else {"prompt": words.mud_full, "do": []}
		"slates": return {} if not begun else {"prompt": words.slates, "do": do} if Game.count("slate") < 4 else {"prompt": words.slates_full, "do": []}
		"saw": return {} if not begun else {"prompt": words.saw, "do": do} if Game.count("log") else {"prompt": words.saw_none, "do": []}
	return {}

static func act(what: String) -> void:
	var name := what.substr(what.find("_") + 1)
	match what.get_slice("_", 0):
		"clear":
			var kind: Dictionary = data.clear[sort(name)]; _do(kind.sound, "put" if sort(name) == "Pots" else "pull")
			if "give" in kind: Game.give(kind.give.get_slice(":", 0), int(kind.give.get_slice(":", 1)))
			Game.set_flag("off_" + name)
		"mend":
			var kind: Dictionary = data.kinds[data.mends[name].kind]; var n: int = Game.flags.get("mend_" + name, 0); _do(kind.sound, kind.hands)
			if n == 0 and kind.take: Game.take(kind.take)
			Game.set_flag("mend_" + name, n + 1)
			if n + 1 >= pieces.get(name, 3): Game.set_flag("mended_" + name); look(data.mends[name].room)
		"broom": _do("log_pick", "pull"); Game.set_flag("has_broom")
		"mud": _do("dig", "pull"); Game.give("mud", 3)
		"slates": _do("stone_set", "pull"); Game.give("slate", 2)
		"saw": _do("chop", "hammer"); Game.take("log"); Game.give("plank", 2)

static func _do(sound: String, hands: String) -> void: Story.run(["sound:" + sound]); Story.get_tree().call_group("hands", "act", hands)

## Is this room whole now? Asked after its last nail and when it wakes.
static func look(room: String) -> void:
	if room not in data.rooms or not awake(room) or Game.has_flag("whole_" + room) or left(room).mend: return
	Game.set_flag("whole_" + room); Game.give("decor_" + data.rooms[room].gift); Story.run(["sound:job_done"]); Story.toast.emit(data.words.whole % data.rooms[room].name)
