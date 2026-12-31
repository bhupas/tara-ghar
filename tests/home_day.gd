extends "res://tests/farm_day.gd"
## One day of work in the old house, with the keys: broom, sheets, webs, floor, a room wakes, every kind of repair, then rugs, lamps, colours and a picture of one's own.
## Run: bash tools/test.sh home_day          (bash tools/shot.sh run=res://tests/home_day.tscn size=1920x1080 makes pictures: build/shots/home_*.png; with the word late it begins after the repairs)

func _ready() -> void:
	Game.save_path = "user://home_day_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	while main.ui.mode != "letter": await get_tree().process_frame
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	for i in 2: main.ui.closed.emit()          # his letter, then the one from the cat
	await _wait(0.5); main.ui.mode = "play"; main.player.get_off()
	for flag: String in ["door_fell", "stove_lit", "met_maya", "has_seeds", "cooked", "saw_cat", "heard_story", "knows_walk", "knows_use", "knows_book", "knows_farm", "door_hung", "forge_lit", "room_living", "room_kitchen", "room_bedroom"]: Game.flags[flag] = true
	Story.step = Story.steps.filter(func(step: Dictionary) -> bool: return step.id == "nook")[0]; Game.flags.step = "nook"; Game.lamps = range(1, 7) + [30, 34, 57]; Game.day = 5; Game.hour = 10.0; Game.clock_runs = false; Game.loaded.emit(); Game.give("cushion")
	if "late" in OS.get_cmdline_user_args(): Game.set_flag("room_nook"); await _wait(5.0); await _close()  # only the second half: a window is closed after 90 seconds
	else:
		await _clean("nook"); await _at("wake_nook"); await _tap("use"); _true(Game.has_flag("room_nook"), "the cushion wakes the nook"); await _wait(5.0); await _close(); await _shot("nook_awake")
		await _mend()
	await _chest(); await _furnish(); await _yard(); await _paint()
	await _tap("notebook"); await _tap("bell"); await _wait(0.4); _true(main.ui._page == 3, "the notebook has a page about the house"); await _shot("page"); await _tap("notebook")
	var state := Game.now(); var stands := main.get_node("Decor").get_child_count(); Game.save(); Game.reset(); Game.loaded.emit(); await _wait(0.3); _true(main.get_node("Decor").get_child_count() == 0, "another story has other things"); Game.load_save(); await _wait(0.3)
	_true(main.get_node("Decor").get_child_count() == stands and Game.flags.decor == state.flags.decor and Game.flags.pictures == state.flags.pictures and Game.flags.walls == state.flags.walls, "everything is where it was: %d things" % stands)
	print("HOME ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	get_tree().quit(1 if wrong else 0)

func _hold(action: String, down: bool) -> void:
	var press := InputEventAction.new(); press.action = action; press.pressed = down; Input.parse_input_event(press); await get_tree().process_frame

## With the real broom.
func _clean(room: String) -> void:
	await _shot(room + "_before"); await _at("wake_" + room); _true(Story.rule("wake_" + room).do == [], "first the work: " + main.player.aim_prompt); await _at("home_broom"); await _shot("broom"); await _tap("use"); _true(Game.has_flag("has_broom"), "a broom")
	for id: String in Home.todo(room):
		if not id.begins_with("home_floor_"): await _at(id); await _shot(id.trim_prefix("home_")); await _tap("use"); await _wait(0.5); _true(Game.has_flag(id.trim_prefix("home_").replace("clear", "off")), id + " is off"); continue
		var floor: DustyFloor = get_tree().get_nodes_in_group("things").filter(func(one: Interactable) -> bool: return one.id == id)[0]; var middle: Vector3 = floor.get_node("Shape").global_position; var player := main.player
		player.put(middle, 0.0); player.pitch = -0.9; await _wait(0.3); _true(player.aim == floor, "the floor asks for the broom: " + player.aim_prompt); await _shot("dust"); await _hold("use", true)
		var began := Time.get_ticks_msec(); var half := false
		for i in 2400:
			if Game.has_flag("swept_" + floor.room): break
			if not half and floor.swept() > 0.3: half = true; await _shot("half_swept")
			player.yaw += 0.03; player.pitch = -0.9 + 0.4 * sin(i * 0.021); player.global_position = middle + Vector3(sin(i * 0.013), 0, cos(i * 0.017)) * 1.2; await get_tree().process_frame
		await _hold("use", false); _true(Game.has_flag("swept_" + floor.room), "swept %.2f of the floor in %.0f s" % [floor.swept(), (Time.get_ticks_msec() - began) / 1000.0]); await _wait(1.8); await _shot("swept")

## One place of every kind.
func _mend() -> void:
	await _at("home_saw"); Game.give("log"); await _shot("saw"); await _tap("use"); await _at("home_mud"); await _shot("mud"); await _tap("use"); await _at("home_slates"); await _shot("slates"); await _tap("use"); Game.give("glass"); Game.give("rope"); Game.give("plank", 4)
	_true(Game.count("plank") == 6 and Game.count("mud") == 3 and Game.count("slate") == 2, "planks, mud, slates: %s" % Game.items); var seen := {}
	for id: String in Home.data.mends:
		var kind: String = Home.data.mends[id].kind; if kind in seen or Home.data.mends[id].room not in ["living", "kitchen", "bedroom", "outside", "bathroom"]: continue
		seen[kind] = true; await _at("home_mend_" + id); await _shot("mend_%s_1" % kind); await _tap("use"); await _shot("mend_%s_2" % kind)
		for i in Home.pieces.get(id, 3) - 1: await _tap("use")
		await _wait(0.6); _true(Game.has_flag("mended_" + id), "%s is mended with %d of %d pieces, looking at %s" % [id, Game.flags.get("mend_" + id, 0), Home.pieces.get(id, 0), main.player.aim_prompt]); await _shot("mend_%s_3" % kind)

## Out of the chest, down, up again, turned, and somewhere else.
func _chest() -> void:
	for what: String in ["rug_red", "lantern", "scarf_hanging", "stool", "lime_ochre"]: Game.give("decor_" + what)
	await _at("home_chest"); await _shot("chest"); await _tap("use"); await _read(); await _shot("chest_list"); await _tap("use"); _true(Decor.held == "rug_red", "the first thing in your hands: " + Decor.held)

func _furnish() -> void:
	var player := main.player; var nook: Room = main.get_node("House/ReadingNook"); var middle := nook.to_global(nook.inner.get_center()); middle.y = nook.to_global(nook.inner.position).y + 0.2
	player.put(middle + Vector3(0.6, 0, 0.9), 0.4); player.pitch = -0.75; await _wait(0.5); await _shot("hold_rug"); _true(Decor.fits, "there is room for it"); await _tap("bell"); await _tap("use"); _true(Decor.held == "" and Game.flags.decor.size() == 1 and Game.count("decor_rug_red") == 0, "it lies there")
	await _wait(0.3); _true(player.aim is Decor.Piece and main.ui.other() == Home.data.words.move, "it can be moved"); await _tap("bell"); _true(Decor.held == "rug_red" and Game.flags.decor.is_empty() and Game.count("decor_rug_red") == 1, "up again"); await _tap("use")
	for thing: Array in [["stool", 1.3, -0.7], ["lantern", 1.9, -0.6], ["scarf_hanging", 2.6, 0.1]]:
		main.get_node("Decor").hold(thing[0]); player.yaw = thing[1]; player.pitch = thing[2]; await _wait(0.5); main.ui.call_out("kanchha", "Oh."); await _wait(0.1); _true(not main.ui.get_node("Talk").get_global_rect().intersects(main.ui.get_node("Hud/Hold").get_global_rect()), "words and keys side by side"); await _shot("hold_" + thing[0]); await _tap("use"); _true(Decor.held == "", "%s has its place" % thing[0])
	main.get_node("Decor").hold("lime_ochre"); player.yaw = 0.4; player.pitch = 0.1; await _wait(0.3); await _tap("use"); _true(Game.flags.get("walls", {}).get("ReadingNook", {}) == {"wall": "ochre"}, "the wall is ochre: %s" % Game.flags.get("walls")); await _wait(1.8); player.pitch = -0.2; await _shot("furnished")
	main.get_node("Decor").hold("stool") if Game.count("decor_stool") else null; await _tap("jump"); _true(Decor.held == "", "nothing in your hands")

func _paint() -> void:
	for flag: String in ["room_art"]: Game.set_flag(flag)
	await _wait(5.0); await _close(); await _at("home_easel"); await _shot("easel"); await _tap("use"); await _wait(0.3); var page: Canvas = main.get_node("Canvas"); _true(main.ui.mode == "paint" and page.visible, "paper on the easel")
	var sheet: Rect2 = page.sheet.get_global_rect(); var line := func(colour: int, brush: int, points: Array) -> void:
		page.colour = colour; page.brush = brush; page.at = sheet.position + points[0] * sheet.size; page._press()
		for p: Vector2 in points.slice(1): page.at = sheet.position + p * sheet.size; page._stroke()
		page._lift()
	for y in 7: line.call(8 if y < 4 else 6, 3, [Vector2(0.0, 0.05 + y * 0.15), Vector2(1.0, 0.05 + y * 0.15)])
	for x in 9: line.call(9, 2, [Vector2(0.08 + x * 0.1, 0.55), Vector2(0.08 + x * 0.1, [0.5, 0.4, 0.28, 0.2, 0.3, 0.44, 0.36, 0.3, 0.42][x])])
	line.call(1, 1, [Vector2(0.33, 0.26), Vector2(0.38, 0.18), Vector2(0.44, 0.27)]); line.call(2, 2, [Vector2(0.6, 0.72), Vector2(0.75, 0.72)]); line.call(4, 1, [Vector2(0.67, 0.73), Vector2(0.69, 0.73)]); await _shot("painting")
	main.notification(NOTIFICATION_APPLICATION_PAUSED); _true(Game.flags.get("draft", PackedByteArray()) == page.picture.save_png_to_buffer(), "the phone rings and never comes back: what you have painted so far is written down")
	page.at = page.get_node("Page/Does/Frame").get_global_rect().get_center(); await _hold("use", true); await _hold("use", false); _true(Decor.held == "picture_1" and main.ui.mode == "play" and Game.flags.pictures.size() == 1, "a framed picture in your hands")
	for turn in 24: main.player.yaw = turn * TAU / 24.0; main.player.pitch = 0.05; await _wait(0.1); if Decor.fits: break
	await _wait(0.4); await _shot("hang_picture"); await _tap("use"); _true(Game.flags.decor[-1].what == "picture_1", "it hangs"); await _wait(1.0); await _shot("my_picture")

func _shot(what: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await _wait(0.4); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/home_%s.png" % what)

## A table in the yard with tea on it, a goat that has no wish to be one, and two quick taps with the lime.
func _yard() -> void:
	var mine: Decor = main.get_node("Decor"); var player := main.player; var stood: Array = Game.flags.decor.duplicate(true); for what: String in ["low_table", "tea_set", "marigold_vase", "lime_sky", "lime_sky"]: Game.give("decor_" + what)
	var look := func(at: Vector3) -> void: var way := player.camera.global_position.direction_to(at); player.yaw = atan2(-way.x, -way.z); player.pitch = asin(way.y)
	player.put(Ground.on(322.5, 118.0) + Vector3.UP * 0.2, 0.0); await _wait(0.5); mine.hold("low_table"); player.pitch = -0.75; await _wait(0.4); mine.put(); var table: Vector3 = Game.flags.decor[-1].at
	mine.hold("tea_set"); await _wait(0.2); look.call(table + Vector3.UP * 0.4); await _wait(0.4); mine.put(); var tea: Dictionary = Game.flags.decor[-1]; _true(tea.at.y > table.y + 0.2, "tea on the table")
	var pieces := mine.get_children().filter(func(one: Node) -> bool: return one is Decor.Piece); mine.move(pieces[-2]); await _wait(0.2); _true(absf(tea.at.y - table.y) < 0.05 and absf(pieces[-1].global_position.y - table.y) < 0.05, "the table is taken up, and the tea stands on the ground, not %.2f m over it" % (tea.at.y - table.y)); mine.drop()
	var goat: Node3D = get_tree().get_nodes_in_group("animals").filter(func(one: Node3D) -> bool: return one.name.begins_with("Goat") and one.visible)[0]; player.put(goat.global_position + Vector3(0, 0.1, 1.5), 0.0); mine.hold("marigold_vase"); var on := 0
	for up in 16: look.call(goat.global_position + Vector3.UP * up * 0.1); await _wait(0.05); on += int(Decor.fits and mine._at.y > goat.global_position.y + 0.3 and Vector2(mine._at.x - goat.global_position.x, mine._at.z - goat.global_position.z).length() < 0.5)
	_true(on == 0, "nobody puts flowers on a goat"); mine.drop()
	var nook: Room = main.get_node("House/ReadingNook"); var middle := nook.to_global(nook.inner.get_center()); middle.y = nook.to_global(nook.inner.position).y + 0.2; player.put(middle + Vector3(0.6, 0, 0.9), 0.4); player.pitch = 0.1; mine.hold("lime_sky"); await _wait(0.3); mine.put(); mine.put()
	_true(Game.count("decor_lime_sky") == 1 and Game.flags.walls.ReadingNook.wall == "sky", "two quick taps are one pot of colour, %d are left" % Game.count("decor_lime_sky")); mine.drop()
	Game.flags.walls.ReadingNook.wall = "ochre"; Game.flags.decor = stood; Game.loaded.emit(); await _wait(0.3)
