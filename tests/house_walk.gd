extends Node3D
## Walks through the whole house with the real player's body: from the yard to the star seat and back. Then the front door is hung again.
## Run: "$GODOT" --headless --path . res://tests/house_walk.tscn      Fails if it gets stuck or falls through a floor.

const PATH := [      # x east, y how high the floor is, z south; from the house's south-west corner
	["yard", -6.0, 0.0, -6.5], ["front steps", -3.5, 0.0, -6.7], ["porch", -1.0, 0.5, -6.5], ["through the front door", 1.6, 0.5, -6.5], ["stove", 3.2, 0.5, -6.3], ["cat bed", 3.6, 0.5, -5.2],
	["computer", 3.7, 0.5, -10.9], ["arch", 4.5, 0.5, -8.2], ["hall", 7.6, 0.5, -8.2], ["library door", 9.25, 0.5, -8.2], ["library", 9.0, 0.5, -9.8], ["hall again", 9.25, 0.5, -8.0], ["bath door", 9.2, 0.5, -4.4], ["bath", 9.2, 0.5, -2.6],
	["back", 9.2, 0.5, -4.2], ["foot of the stairs", 6.55, 0.5, -4.05], ["top of the stairs", 6.55, 3.4, -8.3], ["hall", 8.0, 3.4, -8.3], ["art room", 9.25, 3.4, -10.2], ["through the thick wall", 4.0, 3.4, -10.7], ["easel", 2.7, 3.4, -10.8], ["back", 9.25, 3.4, -10.2], ["hall", 9.25, 3.4, -8.0], ["guest door", 9.25, 3.4, -4.4], ["guest room", 8.6, 3.4, -2.2], ["guest door", 9.25, 3.4, -4.4], ["hall", 9.25, 3.4, -8.0], ["first arch", 5.5, 3.4, -8.2],
	["reading nook", 3.0, 3.4, -6.8], ["cushion", 1.5, 3.4, -6.5], ["reading nook", 3.0, 3.4, -6.8], ["bedroom door", 4.05, 3.4, -5.1], ["bedroom", 4.05, 3.4, -3.2], ["bed", 2.7, 3.4, -1.9], ["balcony", 2.55, 3.4, 0.7], ["along the balcony", 5.5, 3.4, 0.7], ["balcony door", 2.55, 3.4, 0.6], ["bedroom", 2.6, 3.4, -2.2], ["door", 4.05, 3.4, -3.6], ["nook", 4.05, 3.4, -5.2], ["arch", 4.2, 3.4, -8.2], ["hall", 7.7, 3.4, -8.3],
	["round the stairwell", 7.7, 3.4, -4.3], ["second flight", 6.55, 3.4, -4.05], ["top floor", 6.55, 6.3, -8.3], ["kitchen", 4.0, 6.3, -8.2], ["hearth", 3.45, 6.3, -9.3], ["past the table", 3.45, 6.3, -10.4], ["sink", 2.5, 6.3, -11.4], ["bowl shelf", 2.3, 6.3, -10.7], ["prayer room", 6.6, 6.3, -11.0], ["shrine", 8.6, 6.3, -10.9], ["kitchen again", 3.7, 6.3, -11.0], ["terrace door", 3.45, 6.3, -7.6], ["terrace", 3.45, 6.3, -4.0],
	["star seat", 1.3, 6.3, -4.6], ["round the glass garden", 6.3, 6.3, -1.0], ["stair door", 7.95, 6.3, -3.8], ["inside", 7.95, 6.3, -5.2], ["landing", 7.7, 6.3, -8.3], ["down", 6.55, 6.3, -8.3], ["first floor", 6.55, 3.4, -4.05], ["round", 7.8, 3.4, -4.2], ["landing", 7.7, 3.4, -8.3], ["down", 6.55, 3.4, -8.3], ["ground floor", 6.55, 0.5, -4.05], ["back door", 9.6, 0.5, -6.3], ["behind the house", 13.0, 0.0, -6.3]]
const WAKES := {"library": "wake_library", "bath": "wake_bathroom", "easel": "wake_art", "guest room": "wake_guest", "reading nook": "wake_nook", "along the balcony": "wake_balcony", "shrine": "wake_prayer", "terrace": "wake_terrace"}        # what you can use from where you naturally stand
const LATER := {"front steps": ["front_step"], "cat bed": ["last_lamp", "cat_bowl"], "cushion": ["nook_cat", "wake_nook"], "bed": ["wake_bedroom"], "bowl shelf": ["bowl_shelf"], "star seat": ["crow_plate"]}       # and later in the story

@onready var house: Node3D = $House
@onready var body: CharacterBody3D = $Player

func _ready() -> void:
	Game.set_flag("door_fell")
	body.set_physics_process(false)      # we do the walking, with the player's own shape and climbing
	body.set_process(false)
	await get_tree().physics_frame
	for thing: Node in house.find_children("*", "Area3D", true, false):
		if thing is Moves and thing.prompt == "Open" and not thing.name.begins_with("Drawer"): thing.use()
	await _wait(90)
	var problem := await _work_in_reach()
	for thing: Node in get_tree().get_nodes_in_group("clear"): Game.set_flag("off_" + thing.name)          # what lies on a thing comes before the thing
	if problem == "": problem = await _walk(PATH)
	if problem == "": print("walked to all %d places" % PATH.size()); problem = _wake_all()
	if problem == "": problem = _story_things()
	if problem == "": problem = await _hang_the_door()
	_end(problem)

func _wait(frames: int) -> void:
	for i in frames: await get_tree().physics_frame

## Is this thing in front of your eyes and near enough, as player.gd sees it?
func _in_reach(thing: Interactable) -> bool:
	var eye := body.global_position + Vector3.UP * 1.6
	var ray := PhysicsRayQueryParameters3D.create(eye, eye + eye.direction_to(thing.get_node("Shape").global_position) * Player.REACH, 1 | 2 | 4, [body.get_rid()])
	ray.collide_with_areas = true
	return body.get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == thing

## Whatever is to be cleared or mended can be pointed at from somewhere on the floor where the player has room to stand.
func _work_in_reach() -> String:
	var space := body.get_world_3d().direct_space_state; var fits := PhysicsShapeQueryParameters3D.new(); var own: CollisionShape3D = body.find_children("*", "CollisionShape3D", false, false)[0]; fits.shape = own.shape; fits.collision_mask = 1
	var work := get_tree().get_nodes_in_group("clear") + get_tree().get_nodes_in_group("mends"); var out: Array[String] = []; var hard: Array = []
	for thing: Interactable in work:
		var shape: CollisionShape3D = thing.get_node("Shape"); var size: Vector3 = shape.shape.size; var from := 0
		for i in 17 * 17:
			var at := shape.global_position + Vector3(i % 17 - 8, 0, i / 17 - 8) * 0.3
			for floor: float in [0.5, 3.4, 6.3, 0.0]:
				var foot := Vector3(at.x, house.global_position.y + floor, at.z)
				if absf(foot.y + 1.6 - at.y) > 2.6 or space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.4, foot + Vector3.DOWN * 0.4, 1)).is_empty(): continue
				fits.transform = Transform3D(Basis(), foot + Vector3.UP * 0.06 + own.position)
				if space.intersect_shape(fits, 1): continue
				for k in 5:
					var goal := shape.global_transform * (size * Vector3([0, 0.35, -0.35, 0.35, -0.35][k], [0, 0.3, 0.3, -0.3, -0.3][k], [0, 0.35, 0.35, -0.35, -0.35][k])); var eye := foot + Vector3.UP * 1.6
					var ray := PhysicsRayQueryParameters3D.create(eye, eye + eye.direction_to(goal) * Player.REACH, 1 | 2 | 4); ray.collide_with_areas = true
					if space.intersect_ray(ray).get("collider") == thing: from += 1; break
		hard.append([from, thing.id.trim_prefix("home_")])
		if from < 3: out.append("%s (from %d places)" % [thing.id, from])
	hard.sort(); print("%d things to clear and to mend, %d of them out of reach. The hardest: %s" % [work.size(), out.size(), hard.slice(0, 12)])
	return "" if out.is_empty() else "out of reach: " + ", ".join(out)

## A room that is awake has nothing left to wake: the thing must not stand in the way of others.
func _wake_all() -> String:
	for thing: Interactable in house.find_children("Wake", "Interactable", true, false):
		Game.set_flag(thing.get_parent().flag)
		if thing.id != "wake_" + thing.get_parent().flag.trim_prefix("room_"): return "%s wakes the wrong room" % thing.id
	Game.loaded.emit()                    # before the rooms are done waking
	for thing: Node3D in house.find_children("*Sheet", "Node3D", true, false):
		if thing.scale != Vector3.ONE: return "%s stays squashed for the next story" % thing.name
	for thing: Interactable in house.find_children("Wake", "Interactable", true, false):
		if thing.can_process() or not thing.get_node("../Awake").visible: return "%s is still there" % thing.id
	return ""

## What only comes later is there exactly then, and nothing of it stands in the way before.
func _story_things() -> String:
	var later := house.find_children("*", "Node3D", true, false).filter(func(one: Node) -> bool: return one.get_script() == preload("res://scripts/village/shown.gd") and one.flag != "!has_broom")
	var quiet := house.find_children("*", "Area3D", true, false).filter(func(one: Node) -> bool: return one.get_script() == preload("res://scripts/house/story_thing.gd"))
	var there := func(name: String) -> bool: return (house.find_child(name, true, false) as Node3D).is_visible_in_tree()
	Game.flags = {}; Game.items = {}; Game.lamps = []; Game.loaded.emit()
	for one: Node3D in later: if one.is_visible_in_tree(): return "%s is there from the beginning" % one.name
	for one: Interactable in quiet: if one.collision_layer: return "%s is in the way from the beginning" % one.name
	for who: String in ["rajan", "anju", "kamala", "lal", "tashi"]: Story.kitler.get_or_add(who, who)          # what they call him may not be written yet
	for row: Array in [["wake_bedroom", ["curtain"], []], ["bowl_shelf", [], Story.kitler.keys().map(func(who: String) -> String: return "name_" + who)], ["last_lamp", [], ["eve_ready"]], ["cat_bowl", [], ["he_came"]], ["nook_cat", [], ["storm_on"]], ["wake_nook", [], ["after_storm"]], ["crow_plate", [], ["tihar_1"]]]:
		Game.flags = {}; Game.items = {}; Game.loaded.emit()
		for item: String in row[1]: Game.give(item, 1)
		for flag: String in row[2]: Game.set_flag(flag)
		var on := quiet.filter(func(one: Interactable) -> bool: return one.collision_layer == 4).map(func(one: Interactable) -> String: return one.id)
		if on != [row[0]]: return "with %s %s you can use %s" % [row[1], row[2], on]
	Game.flags = {"room_curtain": true, "he_is_home": true, "tihar": true, "crows_fed": true, "sixth_ready": true, "woven": true, "momo_folded": true, "tomorrow:letter_back": true}; Game.lamps = [105]; Game.loaded.emit()
	for one: Node3D in later: if one.is_visible_in_tree() == one.name.begins_with("LetterStoneMoved"): return "%s is wrong" % one.name
	for crow: Bird in house.get_node("Terrace/Crows").get_children(): if not crow.visible: return "no crows"
	Game.flags = {"letter_back": true}; Game.loaded.emit()
	if not there.call("LetterStoneMoved") or there.call("LetterPaper") or there.call("LetterStone"): return "the letter is not gone in the morning"
	Game.flags.got_answer = true; Game.loaded.emit()
	if there.call("LetterStoneMoved"): return "the stone stays after the answer"
	Game.flags = {"door_fell": true}; Game.lamps = []; Game.loaded.emit()
	print("%d later things and %d places to use come and go" % [later.size(), quiet.size()])
	return ""

## door_fell stays set all the time: door_hung comes on top of it.
func _hang_the_door() -> String:
	var door: Moves = house.get_node("LivingRoom/FrontDoor")
	var inside := PATH.slice(2, 4)
	if door.id != "hang_door" or door.basis.y.y > 0.1: return "the fallen front door cannot be hung"
	Game.set_flag("door_hung")
	await _wait(200)
	if door.id != "" or door.prompt != "Open" or door.basis.y.y < 0.99: return "the front door does not hang"
	if await _walk(inside) == "": return "walked through the shut front door"
	door.use(); await _wait(90)
	var problem := await _walk(inside)
	if problem: return "front door open: " + problem
	door.use(); await _wait(90)
	var guest := AnimatableBody3D.new(); guest.collision_layer = 2; guest.sync_to_physics = false
	var shape := CollisionShape3D.new(); shape.shape = CapsuleShape3D.new(); guest.add_child(shape)
	guest.position = _at(inside[0]) + Vector3(-3, 0.9, 0); add_child(guest)
	for i in 180: guest.position.x += 0.02; await get_tree().physics_frame
	if door.shut: return "the front door does not open for a guest"
	Game.loaded.emit(); await _wait(2)
	if door.id != "" or not door.shut: return "after loading, the hung door has fallen again"
	Game.flags = {}; Game.loaded.emit(); await _wait(2)
	if door.id != "front_door" or door.get_node("Model/CatDoor").visible: return "a new story begins with the mended door"
	print("the front door falls, hangs, opens and shuts")
	return ""

## Goes from the first spot to the last; says what went wrong, or nothing.
func _walk(path: Array) -> String:
	var step := 1.0 / Engine.physics_ticks_per_second
	var last := "start"
	body.global_position = _at(path[0]) + Vector3.UP * 0.1
	for spot: Array in path:
		var goal := _at(spot)
		var time := 0.0
		while Vector2(goal.x - body.global_position.x, goal.z - body.global_position.z).length() > 0.12:
			var to := goal - body.global_position
			var go := Vector3(to.x, 0, to.z).limit_length(1.0).normalized() * Player.WALK
			body.velocity = Vector3(go.x, body.velocity.y - 11.0 * step if not body.is_on_floor() else -0.5, go.z)
			body._climb(step)
			body.move_and_slide()
			time += step
			if time > 12.0: return "stuck between %s and %s at %s" % [last, spot[0], house.to_local(body.global_position)]
			if body.global_position.y < goal.y - 4.0: return "fell through the floor near " + spot[0]
			await get_tree().physics_frame
		for i in 12:
			body.velocity = Vector3(0, -3.0, 0)
			body.move_and_slide()
		if absf(body.global_position.y - goal.y) > 0.12: return "%s: feet at %.2f, floor at %.2f" % [spot[0], body.global_position.y, goal.y]
		if spot[0] in WAKES:
			var thing: Interactable
			for other: Interactable in house.find_children("Wake", "Interactable", true, false): if other.id == WAKES[spot[0]]: thing = other
			if thing == null or not _in_reach(thing): return "%s: %s is not in reach" % [spot[0], WAKES[spot[0]]]
		for id: String in LATER.get(spot[0], []):
			var thing: Interactable = house.find_children("*", "Interactable", true, false).filter(func(one: Interactable) -> bool: return one.id == id and one.name != "Wake")[0]
			var was := thing.collision_layer; thing.collision_layer = 4; await get_tree().physics_frame; await get_tree().physics_frame
			var near := _in_reach(thing); thing.collision_layer = was; await get_tree().physics_frame
			if not near: return "%s: %s is not in reach" % [spot[0], id]
		last = spot[0]
	return ""

func _at(spot: Array) -> Vector3:
	return house.to_global(Vector3(spot[1], spot[2], spot[3]))

func _end(problem: String) -> void:
	if problem: printerr("  FAILED: ", problem)
	get_tree().quit(1 if problem else 0)
