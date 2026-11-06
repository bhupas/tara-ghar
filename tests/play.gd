extends Node
## Plays the first day in the real game: stands by each thing, looks at it, presses E, and clicks through what people say.
## Walking there is not tested here (see ride.tscn and house_walk.tscn), only that everything can be found, reached with the eyes and used.
## Run: "$GODOT" --headless --fixed-fps 60 --path . res://tests/play.tscn

var main: Main
var player: Player
var wrong := 0

func _ready() -> void:
	Game.save_path = "user://play_save"
	Settings.path = "user://play_settings.cfg"
	Main.fresh = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	player = main.player
	await _until(func() -> bool: return main.ui.mode == "letter", 10.0, "the letter")
	await _wait(1.5); await _press()
	await _until(func() -> bool: return main.ui.mode == "play", 6.0, "the letter goes away")
	player.get_off()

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
	await _use("market_sell"); await _pick("Sell "); await _listen(); _true(Game.count("rupees") > 0, "sold the radishes for %d rupees" % Game.count("rupees"))
	await _use("market_seeds"); await _pick("rice"); await _pick("lentils"); await _listen()
	_true(Game.count("rice") > 0 and Game.count("lentils") > 0, "bought dinner")
	await _wait(1.0); await _listen()
	await _use("kitchen_hearth"); await _until(func() -> bool: return Game.has_flag("cooked"), 10.0, "dinner is ready")
	await _wait(2.0); await _listen(); _lamp(5)
	await _use("talk_hajurba"); await _check("heard_story")
	await _use("my_bed"); await _until(func() -> bool: return Game.day == 3, 10.0, "the second night")
	await _wait(5.0); await _listen()
	await _use("doorstep"); await _check("saw_gift")
	_true(Story.step.id == "home", "the first part is finished, at step " + Story.step.id)
	print("PLAY ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(Game.save_path + ending)
	DirAccess.remove_absolute(Settings.path)
	get_tree().quit(1 if wrong else 0)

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

func _press() -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new(); e.action = "use"; e.pressed = down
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
		heard = main.ui.answers.get_children().map(func(answer: Label) -> String: return answer.get_meta("text"))
		for n in heard.size():
			if words in heard[n]:
				main.ui._choose(n)
				await _press()
				return
	_true(false, "nobody offers '%s', only %s" % [words, heard])

## Stands near a thing on real floor, looks at it, and presses E when the game offers it.
func _use(id: String) -> void:
	await _listen()
	for i in 600:                            # a moment may still be playing
		if main.ui.mode == "play" and not player.frozen: break
		await get_tree().process_frame
	var thing: Interactable
	for other: Interactable in main.find_children("*", "Interactable", true, false):
		if other.id == id and other.is_visible_in_tree(): thing = other
	if thing == null: return _true(false, "%s is nowhere in step %s" % [id, Story.step.id])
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
