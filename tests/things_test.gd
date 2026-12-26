extends Node
## The story can only be finished if everything it speaks of stands in the world: things to use, places on the map, people, lamps, big scenes.

func _ready() -> void:
	Game.save_path = "user://things_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	var main: Main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	for i in 5: await get_tree().process_frame
	var there := {}; var lamps := {}; var missing: Array[String] = []
	for node in main.find_children("*", "Interactable", true, false): there[(node as Interactable).id] = true
	for node in main.find_children("*", "Lamp", true, false): lamps[(node as Lamp).id] = true
	for id: String in Story.things: if id not in there and not id.begins_with("talk_") and id != "hang_door": missing.append("thing " + id)          # the fallen door makes hang_door itself
	for lamp: String in Story.jobs: for n in range(1, int(Story.jobs[lamp].count) + 1): if "job_%s_%d" % [lamp, n] not in there: missing.append("job_%s_%d" % [lamp, n])
	for id: String in Home.data.mends: if "home_mend_" + id not in there: missing.append("broken place " + id)
	for room: String in Home.data.cleared: for thing: String in Home.data.cleared[room]: if "home_clear_" + thing not in there: missing.append("to clear: " + thing)
	for room: String in Home.data.rooms: for floor: String in Home.data.rooms[room].get("sweep", []): if "home_floor_" + floor not in there: missing.append("floor of " + floor)
	for id: String in ["broom", "chest", "easel", "saw", "mud", "slates"]: if "home_" + id not in there: missing.append("home_" + id)
	for what: String in Home.data.things.keys() + Home.data.rooms.values().map(func(room: Dictionary) -> String: return room.gift): if not ResourceLoader.exists(Decor.MODELS % what) or what not in Home.data.things: missing.append("thing for the house: " + what)
	for lamp in range(1, 109): if lamp not in lamps: missing.append("lamp %d" % lamp)
	for step: Dictionary in Story.steps: for what: String in step.get("find", []): var id := what.get_slice("?", 1) if "?" in what else what; if not there.keys().any(func(one: String) -> bool: return one.match(id)) and id != "hang_door": missing.append("%s, which the spark of step %s looks for" % [id, step.id])
	for step: Dictionary in Story.steps + Story.asks: if step.at and UI.place(step.at) == Vector3.ZERO: missing.append("place %s of %s" % [step.at, step.id])
	for id in ["rajan", "kamala", "anju", "lal", "tashi", "hajurba", "maya"]: if not get_tree().get_nodes_in_group("villagers").any(func(one: Node) -> bool: return one is Person and one.who == id): missing.append("person " + id)
	if main.get_node("Moments/Bus").get_child_count() == 0: missing.append("the bus")
	for what in ["Old_blanket"]: if not main.find_child(what, true, false): missing.append(what)
	if not get_tree().get_nodes_in_group("seats").any(func(seat: Node) -> bool: return seat is Interactable and seat.id == "star_view"): missing.append("seat star_view")
	for what in missing: print("WRONG: missing: ", what)
	print("THINGS ", "PASS" if missing.is_empty() else "FAIL: %d missing" % missing.size(), ", %d things in the story" % Story.things.size())
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute("user://things_save" + ending)
	get_tree().quit(1 if missing else 0)
