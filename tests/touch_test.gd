extends Node
## Plays with fingers only, as on a phone: the letter, riding, getting off, walking, looking, talking, the tablet, pausing.
## Run: bash tools/test.sh touch_test          (tools/shot.sh run=res://tests/touch_test.tscn shots makes pictures; the window has the shape of a phone; short or tablet gives it another; board plays only the board, star only the star, tapping and saving)

var main: Main
var wrong := 0
var shots := "shots" in OS.get_cmdline_user_args()

func _ready() -> void:
	Game.save_path = "user://touch_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true; Photos.album = "user://touch_photos/"; Photos.gallery = Photos.album; Photos.eye = func(_from: Viewport) -> Image: return Image.create_empty(600, 270, false, Image.FORMAT_RGB8)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var shape := Vector2i(1440, 1080) if "tablet" in OS.get_cmdline_user_args() else Vector2i(1920, 1080) if "short" in OS.get_cmdline_user_args() else Vector2i(2400, 1080)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = shape * 2 / 3
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	var pad: Touch = main.get_node("Touch"); var ui: UI = main.ui; var player: Player = main.player
	while ui.mode != "letter": await get_tree().process_frame
	await _wait(1.3)
	_true(not Touch.on, "no thumbs on a computer until somebody touches the screen")
	await _slow(Vector2(900, 500)); _true(Touch.on and pad.visible, "the first touch brings them"); await _wait(1.3)
	_finger(0, true, Vector2(900, 500)); await _wait(0.1); _finger(0, false, Vector2(900, 500), "canceled"); await _wait(0.6)          # Android takes the finger away, for its own swipe from the side
	_true(ui.mode == "letter", "under his letter lies the one from the cat, and a finger that was taken away is no tap"); await _slow(Vector2(900, 500))
	_true(ui.mode == "play", "a slow tap that slips a little puts the letter away (%s)" % ui.mode)
	var size: Vector2 = pad.pad.size; await _wait(0.5)
	if "board" in OS.get_cmdline_user_args(): player.get_off(); await _wait(0.5); await _board(ui, player); print("BOARD ", "PASS" if wrong == 0 else "FAIL"); return get_tree().quit(mini(wrong, 1))

	if "star" in OS.get_cmdline_user_args(): await _star(ui, player); await _sprints(); player.get_off(); await _wait(0.5); await _taps(ui, player); await _hint(ui); await _saves(ui); await _hole(ui); print("STAR ", "PASS" if wrong == 0 else "FAIL"); return get_tree().quit(mini(wrong, 1))
	_true(_shown() == ["use"], "standing still there is only Get off (%s)" % [_shown()]); await _shot("still")
	_finger(0, true, Vector2(300, 800)); await _wait(0.5); _finger(0, true, Vector2(300, 800), "long_press"); _move(0, Vector2(300, 800), Vector2(300, 670)); await _wait(2.0)          # a thumb that rests first, as Android tells it
	_true(_shown() == ["run", "jump", "bell"], "riding brings Sprint, Hop and Bell (%s)" % [_shown()])
	_true(main.bike.speed > 1.5 and not Input.is_action_pressed("run"), "pushing the stick up rides (%.1f m/s)" % main.bike.speed); await _shot("ride")
	await _move(0, Vector2(300, 670), Vector2(300, 570)); _true(not Input.is_action_pressed("run"), "pushing it far does not sprint"); await _move(0, Vector2(300, 570), Vector2(300, 670))
	var yaw: float = player.yaw; var hand := _button("bell")
	var felt := []; Touch.motor = func(ms: int, strength: float) -> void: felt.append([ms, strength])
	_finger(1, true, hand); await _wait(0.1); _true("bell" in pad._does.values(), "the bell while riding"); _finger(1, false, hand)
	_true(felt == [[20, 0.2], [20, 0.4]], "you feel the button and the bell, and nothing while you only ride (%s)" % [felt])
	_finger(0, false, Vector2(300, 670)); await _tap(_button("tablet")); await _wait(0.6); _true(ui.mode == "tablet" and ui.tablet.app == "today", "the tablet comes up (%s, %s)" % [ui.mode, ui.tablet.app]); await _tap(_key("Camera")); await _wait(0.4); _true(ui.tablet.camera.up and ui.mode == "play" and "camera_shoot" in _shown() and "jump" not in _shown(), "a tap on its key brings the camera (%s)" % [_shown()])
	_finger(0, true, Vector2(300, 800)); await _move(0, Vector2(300, 800), Vector2(300, 670)); await _wait(0.6); _true(Input.is_action_pressed("forward") and main.bike.speed > 1.0, "you ride on while you look through it (%.1f m/s)" % main.bike.speed); await _shot("camera"); var red := _button("camera_shoot"); _finger(1, true, red); await _wait(0.1); _finger(1, false, red); await _until(func() -> bool: return Photos.newest().size() == 1, 5.0, "and take a picture while the other thumb rides"); for folder: String in ["small/", ""]: DirAccess.remove_absolute(Photos.album + folder + Photos.newest()[0])
	red = _button("camera_away"); _finger(1, true, red); await _wait(0.1); _finger(1, false, red); await _wait(0.4); _true(not ui.tablet.up and Input.is_action_pressed("forward"), "the cross puts it away, and you still ride")
	Photos.album = Photos.album          # looks again: the pages below are counted without it
	_move(0, Vector2(300, 670), Vector2(300, 930)); await _until(func() -> bool: return absf(main.bike.speed) < 0.6, 8.0, "pulling it down brakes")
	_finger(0, false, Vector2(300, 930)); await _wait(0.1)
	_true(not Input.is_action_pressed("back"), "letting go lets go"); await _star(ui, player); await _sprints(); await _tap(_button("use")); await _wait(0.6)
	_true(player.bike == null, "Get off gets off")

	player.yaw += 2.5; await _wait(1.6); _true(_shown() == [], "nothing to do, no buttons (%s)" % [_shown()]); await _shot("nothing")
	yaw = player.yaw; _finger(2, true, Vector2(1300, 500)); _move(2, Vector2(1300, 500), Vector2(1100, 500)); await _wait(0.2)
	_true(absf(angle_difference(yaw, player.yaw)) > 0.2, "a finger on the right turns your head (%.2f)" % angle_difference(yaw, player.yaw))
	var line := KeyLine.new(); line.text = "{use:Sweep}"; ui.get_node("Hud").add_child(line); await _wait(0.1)
	var hold := _button("use"); yaw = player.yaw; _finger(3, true, hold); _move(3, hold, hold + Vector2(-200, 0)); await _wait(0.2)
	_true(absf(angle_difference(yaw, player.yaw)) > 0.2 and Input.is_action_pressed("use"), "the thumb on Use sweeps and turns the head (%.2f)" % angle_difference(yaw, player.yaw)); _finger(3, false, hold + Vector2(-200, 0)); await _wait(0.1); _true(not Input.is_action_pressed("use"), "and lets go"); line.free()
	var from := player.global_position; _finger(0, true, Vector2(300, 800)); _move(0, Vector2(300, 800), Vector2(300, 600)); await _wait(1.0)
	_true(from.distance_to(player.global_position) > 1.0 and not Input.is_action_pressed("run"), "both thumbs at once: walking and looking, and only Sprint sprints (%.1f m)" % from.distance_to(player.global_position)); _true(_shown() == ["run", "jump"], "walking brings Jump and Sprint (%s)" % [_shown()]); await _shot("walk")
	_finger(0, false, Vector2(300, 600)); _finger(2, false, Vector2(1100, 500)); await _wait(0.2); _true(not Input.is_action_pressed("run") and not Touch.looking, "and stopping stops")

	Decor.me.hold("scarf_hanging"); await _wait(0.3); ui.call_out("kanchha", "Oh. Is that for the wall? My grandmother has one like it, but hers has a goat on it, and the goat looks at you wherever you go."); await _wait(0.2)
	_true(not ui.get_node("Talk").get_global_rect().intersects(ui.get_node("Hud/Hold").get_global_rect()), "who speaks while you hold something speaks above its name"); await _shot("hold"); Decor.me.drop(); ui.get_node("Talk").visible = false

	var who: String = Story.talks.keys().filter(func(id: String) -> bool: return Story.talks[id].get("choose", []).size() > 1)[0]
	Story.say(who); await _wait(0.5); _true(ui.mode == "talk", "somebody talks")
	for i in 40:
		if ui.answers.get_child_count(): break
		await _slow(Vector2(900, 300)); await _wait(0.2)
	await _wait(0.3); if ui.line.visible_ratio < 1.0: await _tap(Vector2(900, 300)); await _wait(0.3)
	_true(ui.answers.get_child_count() > 1, "tapping reads on to the answers of %s" % who); await _shot("talk")
	await _tap(Vector2(900, 200)); _true(ui.mode == "talk" and Story.talk.get("choose", []).size() > 1, "a tap beside the answers chooses nothing")
	var chosen := [-1]; var last: Control = ui.answers.get_child(ui.answers.get_child_count() - 1); var count: int = ui.answers.get_child_count()
	Story.talk_changed.connect(func(_talk: Dictionary) -> void: chosen[0] = ui._chosen, CONNECT_ONE_SHOT)
	await _slow(last.get_global_rect().get_center()); await _wait(0.3); _true(chosen[0] == count - 1, "a tap on an answer chooses it (%d of %d)" % [chosen[0], count]); print("talked: ", who)
	for i in 20: if not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)

	await _taps(ui, player); await _hint(ui); await _saves(ui); await _hole(ui); await _board(ui, player); await _wing(ui, player); await _crafts(ui)
	await _tap(ui.get_node("Hud/Minimap").get_global_rect().get_center()); await _wait(0.8); var map: Control = ui.tablet.screen.get_node("Map"); _true(ui.mode == "tablet" and map.visible, "a tap on the small map opens the large one (%s, talk %s, frozen %s)" % [ui.mode, Story.talk.get("id", Story.talk.keys()), player.frozen]); await _shot("map")
	var on := func(spot: Vector2) -> Vector2: return map.get_global_transform() * map.on_glass(spot)
	var middle: Vector2 = map.middle; var hold_: Vector2 = map.get_global_rect().get_center() + Vector2(60, 40); _finger(0, true, hold_); await _move(0, hold_, hold_ - Vector2(200, 0)); _finger(0, false, hold_ - Vector2(200, 0)); await _wait(0.9); _true(map.middle.x > middle.x + 40.0 or map.middle.x > 300.0, "a finger moves it (%s, %s)" % [middle, map.middle]); _true(map.chosen.is_empty(), "and chooses nothing")
	var zoom: float = map.zoom; _finger(0, true, hold_); _finger(1, true, hold_ + Vector2(100, 0)); await _move(1, hold_ + Vector2(100, 0), hold_ + Vector2(260, 0)); _finger(1, false, hold_ + Vector2(260, 0)); _finger(0, false, hold_); await _wait(0.2); _true(map.zoom > zoom * 1.8 or map.zoom == map.NEAR, "two fingers bring it nearer (%.1f, %.1f)" % [zoom, map.zoom])
	map.find("market"); map.choose({}); await _wait(1.0); var shop: Vector2 = map._to[0]; await _tap(on.call(shop) + Vector2(24, 20)); _true(map.chosen.get("id") == "market" and map.get_node("Card").visible, "a tap 2 mm beside a place means that place (%s)" % [map.chosen.get("id")]); await _shot("map_card")
	await _tap(map.get_node("Card/Rows/Buttons/Way").get_global_rect().get_center()); _true(Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(shop) < 1.0, "Show me the way puts a mark there"); await _tap(map.get_node("Card/Rows/Buttons/Way").get_global_rect().get_center()); _true(not Game.flags.get("mark"), "once more takes it away"); await _tap(on.call(shop + Vector2(60, -60))); _true(map.chosen.is_empty(), "a tap on the bare map puts the card away")
	Game.set_flag("has_seeds"); Game.set_flag("room_living"); Game.set_flag("room_nook"); ui.tablet.show_app("map"); await _wait(0.2)
	for app: String in ["Farm", "House", "Radio", "Gallery", "Settings", "Today", "Map"]: await _tap(_key(app)); await _wait(0.3); _true(ui.mode == "tablet" and ui.tablet.app == app.to_lower() and ui.tablet.screen.get_node(app).visible, "a tap on its key opens " + app); _true(ui.tablet.keys.get_children().filter(func(key: Button) -> bool: return key.button_pressed).size() == 1, "one key is lit"); await _shot("app_" + app.to_lower())
	await _tap(ui.tablet.get_node("Room/Body/Away").get_global_rect().get_center()); await _wait(0.4); _true(ui.mode == "play" and not ui.tablet.up, "the cross puts it away"); await _tap(_button("tablet")); await _wait(0.6); _true(ui.tablet.app == "map", "it opens where you were"); Story.say("kanchha_later"); await _wait(0.2); _true(ui.mode == "talk" and not ui.tablet.up, "who begins to speak comes first (%s)" % ui.mode)
	for i in 12: if not Story.talk.is_empty(): await _tap(Vector2(900, 200)); await _wait(0.3)
	_true(Story.talk.is_empty() and ui.mode == "play", "and can be heard to the end (%s)" % ui.mode); if not Story.talk.is_empty(): ui.mode = "talk"; for i in 20: if not Story.talk.is_empty(): Story.finish_talk(-1)
	await _tap(_button("pause")); _true(ui.mode == "menu" and not pad.pad.visible, "pause, and no thumbs over the menu (%s)" % ui.mode); await _shot("pause")
	DirAccess.remove_absolute(Game.save_path); await _tap(ui.get_node("Menu/Buttons/Save").get_global_rect().get_center())
	_true(ui.mode == "menu" and FileAccess.file_exists(Game.save_path) and ui.get_node("Menu/Buttons/Save").text == "Saved", "Save saves, says so, and stays (%s)" % ui.get_node("Menu/Buttons/Save").text); await _shot("saved")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST); await _wait(0.2); _true(ui.mode == "play" and pad.pad.visible, "the back button of the phone goes back")
	Input.action_press("forward"); Input.action_release("forward"); var key := InputEventKey.new(); key.keycode = KEY_W; key.physical_keycode = KEY_W; key.pressed = true
	Input.parse_input_event(key); await _wait(0.2); _true(not Touch.on and not pad.visible, "a key puts the thumbs away")
	print("TOUCH ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong, " on ", size)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute("user://touch_save" + ending)
	if wrong: return get_tree().quit(1)
	ui.mode = "menu"; await get_tree().process_frame; ui.get_node("Menu/Buttons/Quit").pressed.emit(); await _wait(1.0)
	_true(false, "Exit leaves the game"); get_tree().quit(1)

## The star flies ahead along the road. When you look away it waits at the edge of the glass, and a tap on it turns your head to it.
func _star(ui: UI, player: Player) -> void:
	var guide: Guide = ui.get_node("Hud/Guide"); await _wait(1.0); var here := player.global_position; var far := here.distance_to(guide.at)
	var road := INF
	for name: String in Ground.world.roads: for p: Array in Ground.world.roads[name]: road = minf(road, Vector2(p[0] - guide.at.x, p[2] - guide.at.z).length())
	_true(far > 12.0 and far < 30.0 and road < 7.0, "the star is ahead of you (%.0f m) and over the road (%.1f m from its middle)" % [far, road]); _true("m" in guide.get_node("Words").text, "and says how far it is (%s)" % guide.get_node("Words").text)
	player.yaw += 2.2; await _wait(0.8); var star: Control = guide.get_node("Star"); var where := star.global_position; var glass := get_viewport().get_visible_rect()
	_true(glass.grow(-60.0).has_point(where) and (where.x < 200.0 or where.x > glass.size.x - 200.0), "looking away, it waits at the edge (%s)" % where); await _shot("star_edge")
	await _tap(where); await _wait(1.0); var to := player.camera.global_position.direction_to(guide.at); _true(-player.camera.global_basis.z.dot(to) > 0.95, "a tap on it turns your head (%.2f)" % -player.camera.global_basis.z.dot(to)); await _shot("star")

## What a hint tells you is done when you have done it by thumb, too: no key goes down on the way over the tablet.
func _hint(ui: UI) -> void:
	var guide: Guide = ui.get_node("Hud/Guide"); for one: Dictionary in guide._hints: Game.flags["knows_" + one.id] = one.id != "camera"
	Game.set_flag("room_living"); await _wait(0.8); _true("Camera" in guide.get_node("Hint").text, "a hint says where the camera is (%s)" % guide.get_node("Hint").text)
	await _tap(_button("tablet")); await _wait(0.6); await _tap(_key("Camera")); await _wait(0.4); await _tap(_button("camera_away")); await _wait(0.8)
	_true(guide.get_node("Hint").is_visible_in_tree() and guide.get_node("Hint").text == "", "and goes away once you have been there (%s)" % guide.get_node("Hint").text)

## Sprint makes you faster while the other thumb steers. It never moves you by itself, and stopping ends it.
func _sprints() -> void:
	var from := Vector2(300, 850); var up := from - Vector2(0, 100); _finger(0, true, from); await _move(0, from, up); await _wait(0.3); await _tap(_button("run"), 1); await _wait(0.3)
	_true(Input.is_action_pressed("run") and Input.is_action_pressed("forward"), "a tap on Sprint, and the thumb goes faster"); await _shot("sprint")
	await _tap(_button("run"), 1); _true(not Input.is_action_pressed("run") and Input.is_action_pressed("forward"), "one more tap, and it goes on slower"); await _move(0, up, up - Vector2(0, 150)); _true(not Input.is_action_pressed("run"), "however far the thumb goes then"); await _tap(_button("run"), 1); await _move(0, up - Vector2(0, 150), from - Vector2(100, 0)); _true(not Input.is_action_pressed("run"), "a bend is no sprint"); var where := _button("run"); _finger(0, false, up); await _wait(0.1)
	_true(not Input.is_action_pressed("run") and not Input.is_action_pressed("forward") and "run" not in _shown(), "the thumb lets go: no sprint, no push, no button")
	await _until(func() -> bool: return absf(main.bike.speed) < 0.1, 4.0, "and the bicycle comes to rest, downhill too"); await _tap(where); await _wait(0.6); _true(absf(main.bike.speed) < 0.1 and not Input.is_action_pressed("run"), "a tap where Sprint was moves nobody (%.2f m/s)" % main.bike.speed)
	_finger(0, true, from); await _move(0, from, up); await _wait(0.3); _true(not Input.is_action_pressed("run"), "the next ride begins calmly"); _finger(0, false, up)
	for i in 3: _finger(0, true, from); await _move(0, from, from - Vector2(0, 320)); _finger(0, false, from - Vector2(0, 320)); await _wait(0.1); _true(not Input.is_action_pressed("forward"), "wherever the thumb lets go, you stop")
	await _until(func() -> bool: return absf(main.bike.speed) < 0.1, 8.0, "and stand"); await _wait(1.6)

## You tap a thing: near by it is used, further off you walk there first. The stick ends the walk.
func _taps(ui: UI, player: Player) -> void:
	var bike := main.bike; var saddle: Interactable = bike.find_children("*", "Interactable", true, false)[0]
	var side := bike.global_basis.x; var stand := func(metres: float, turn: float) -> void: var at := bike.global_position + side * metres; player.put(Vector3(at.x, Ways.height(at.x, at.z) + 0.3, at.z), atan2(side.x, side.z) + turn)
	stand.call(6.0, 0.35); await _wait(0.6); var spot := player.camera.unproject_position(saddle.centre()); _true(player.aim == null and spot.x < 2400.0, "the bicycle stands 6 m away"); Game.flags.erase("knows_use"); await _tap(spot); await _wait(0.4)
	_true(player.bike == null and player.global_position.distance_to(bike.global_position) < 5.8, "a tap on it, and you walk there (%.1f m)" % player.global_position.distance_to(bike.global_position))
	await _until(func() -> bool: return player.bike != null, 5.0, "and get on"); _true(Game.flags.has("knows_use"), "and the hint that says how is done"); await _wait(0.3); player.get_off()
	stand.call(6.0, 0.35); await _wait(0.4); await _tap(player.camera.unproject_position(saddle.centre())); await _wait(0.3); _finger(0, true, Vector2(300, 800)); await _move(0, Vector2(300, 800), Vector2(300, 930)); _finger(0, false, Vector2(300, 930)); await _wait(2.5); _true(player.bike == null, "the stick ends the walk")
	stand.call(1.9, 0.5); player.pitch = -0.3; await _wait(0.4); await _tap(player.camera.unproject_position(saddle.centre())); await _until(func() -> bool: return player.bike != null, 1.5, "near by one tap is enough"); await _wait(0.3); player.get_off(); await _wait(0.3)
	stand.call(1.6, 0.0); player.pitch = -0.4; await _wait(0.4); _true(player.aim == saddle and _word("use") == "Ride", "the round button says what it does (%s)" % _word("use"))
	var book := Interactable.new(); var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = Vector3.ONE * 1.8; book.add_child(shape); ui.add_child(book); book.global_position = saddle.centre(); await _wait(0.4)
	_true(player.aim == saddle, "a thing with nothing to do does not hide what lies in the same place"); book.free()
	player.yaw += 2.5; await _wait(0.3); _true("use" not in _shown(), "and it goes when there is nothing to use"); if ui.mode != "play": _true(false, "still playing: " + ui.mode)

## What you have done is written down a moment later, and the glass says so.
func _saves(ui: UI) -> void:
	DirAccess.remove_absolute(Game.save_path); var word: Control = ui.get_node("Hud/Saved"); main._saving = 0.0; Game.light(90); await _wait(1.0); _true(not FileAccess.file_exists(Game.save_path), "not in the middle of it")
	await _until(func() -> bool: return FileAccess.file_exists(Game.save_path), 5.0, "a lamp is lit, and it is written down"); await _wait(0.4); _true(word.modulate.a > 0.5, "a small word says so"); await _shot("autosave"); await _wait(2.6); _true(word.modulate.a < 0.05, "and goes away")
	DirAccess.remove_absolute(Game.save_path); await _tap(_button("pause")); _true(FileAccess.file_exists(Game.save_path), "to pause saves too"); await _tap(ui.get_node("Menu/Buttons/Resume").get_global_rect().get_center()); await _wait(0.2)

## The camera hole may be on either side, and changes sides when you turn the phone round.
func _hole(ui: UI) -> void:
	var was := Touch.cut; var glass := get_viewport().get_visible_rect().size.x; var end := _button("pause").x
	Touch.cut = func() -> Vector2: return Vector2(0.0, 0.05); await _wait(1.2); _true(absf(end - _button("pause").x - glass * 0.05) < 2.0 and ui.get_node("Hud").offset_left == 0.0, "a hole at the right moves the buttons in")
	Touch.cut = func() -> Vector2: return Vector2(0.05, 0.0); await _wait(1.2); _true(absf(end - _button("pause").x) < 2.0 and ui.get_node("Hud/Goal").global_position.x > glass * 0.05, "a hole at the left moves the words"); Touch.cut = was; await _wait(1.2)

func _word(action: String) -> String: return main.get_node("Touch")._buttons().filter(func(button: Array) -> bool: return button[0] == action)[0][1]

## Bagh-chal: the points are as far apart as fingertips; a finger puts down, slides and takes; the mouse moves the pointer gently.
func _board(ui: UI, player: Player) -> void:
	var board: BoardGame = main.get_node("Baghchal"); Story.moment.emit("bagh_goats")
	await _until(func() -> bool: return board._turn, 20.0, "Hajurba waits for you"); await _wait(1.5)
	var spot := func(i: int) -> Vector2: return player.camera.unproject_position(board.to_global(board.place(i)))
	var room: float = INF; for i in 25: for j in BaghChal.NEAR[i]: room = minf(room, (spot.call(i) as Vector2).distance_to(spot.call(j)))
	_true(room > 150.0, "a fingertip has room on every point: %.0f, and 150 are 9 mm on a phone" % room)
	for i in 25: for button: Array in main.get_node("Touch")._buttons(): _true((spot.call(i) as Vector2).distance_to(button[2]) > button[3] * 1.2 + room * 0.4, "%s is not over point %d" % [button[0], i])
	var at := board._pointer; var yaw := player.yaw; var mouse := InputEventMouseMotion.new(); mouse.relative = get_viewport().get_screen_transform().basis_xform(Vector2(30, 0)); Input.parse_input_event(mouse); await _wait(0.1)
	_true(board._pointer.x > at.x and board._pointer.x < at.x + 0.6, "a small move of the mouse is a small move on the board (%.2f)" % (board._pointer.x - at.x)); _true(is_equal_approx(player.yaw, yaw), "and your head stays still"); await _shot("board")
	var clear := func() -> void: for i in 25: for words: Control in [ui.get_node("Talk"), board.get_node("Words/Count")]: _true(not words.visible or not words.get_global_rect().has_point(spot.call(i)), "%s is not over point %d" % [words.name, i])
	clear.call()
	_finger(0, true, spot.call(11)); await _wait(0.6); await _move(0, spot.call(11), spot.call(12)); _true(board._here == 12 and board._turn, "the ring goes with the finger"); await _shot("board_finger")
	_finger(0, false, spot.call(12)); await _wait(0.6); _true(board.game.board[12] == BaghChal.GOAT and board.game.board[11] == 0, "and the goat stands where a slow finger lets go")
	await _until(func() -> bool: return board._turn, 20.0, "he answers"); await _tap(Vector2(60, 400)); _true(board._turn, "a tap beside the board does nothing")
	for i in (6 if shots else 18):          # all the others too, wherever he leaves room
		var free: int = board.game.think(1).y; await _tap(spot.call(free)); await _until(func() -> bool: return board._turn or board.game.winner() != "", 20.0, "goat %d" % (i + 2))
		if board.game.winner(): break
		board.game.taken = 0
	board.game.to_place = 0; board._count(); board._offer(); await _wait(0.3); await _shot("board_full")
	var move: Vector2i = board.game.moves()[0]; await _tap(spot.call(move.x)); _true(board._from == move.x, "a tap takes a goat up"); await _tap(spot.call(move.x)); _true(board._from == -1, "one more puts it down")
	_finger(0, true, spot.call(move.x)); await _wait(0.1); await _move(0, spot.call(move.x), spot.call(move.y)); _finger(0, false, spot.call(move.y)); await _wait(0.6)
	_true(board.game.board[move.x] != BaghChal.GOAT and not board._turn, "a goat slides along its line under the finger"); await _until(func() -> bool: return board._turn, 20.0, "he answers that too")
	move = board.game.moves()[0]; await _tap(spot.call(move.x)); await _tap(spot.call(move.y)); await _wait(0.5); _true(not board._turn, "a goat, then a gold dot"); await _until(func() -> bool: return board._turn, 20.0, "and he answers again")
	await _tap(_button("jump")); await _wait(0.3); await _tap(_button("jump")); await _until(func() -> bool: return ui.mode in ["play", "talk"], 10.0, "Get up twice gets you up"); await _wait(1.0)
	for i in 20: if not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
	Story.moment.emit("bagh_tigers"); await _until(func() -> bool: return board._turn, 20.0, "the goats have begun"); await _wait(1.5); move = board.game.moves()[0]
	clear.call(); for goat in board._waiting: _true(not board.get_node("Words/Count").get_global_rect().has_point(player.camera.unproject_position(goat.global_position)), "no goat stands under the words")
	_finger(0, true, spot.call(move.x)); await _wait(0.1); _true(board._from == move.x, "a finger picks a tiger up"); await _shot("tigers"); await _move(0, spot.call(move.x), spot.call(move.y)); _finger(0, false, spot.call(move.y)); await _wait(0.6); _true(board.game.board[move.y] == BaghChal.TIGER, "and slides it")
	await _until(func() -> bool: return board._turn, 20.0, "the goats go on"); await _tap(_button("jump")); await _wait(0.3); await _tap(_button("jump")); await _until(func() -> bool: return ui.mode in ["play", "talk"], 10.0, "and up again"); await _wait(1.0)
	for i in 20: if not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
	_true(absf(ui.get_node("Talk").get_global_rect().get_center().x - get_viewport().get_visible_rect().size.x / 2.0) < 5.0, "people speak in the middle again")

func _wing(ui: UI, player: Player) -> void:
	var wing: Paraglider = main.get_node("World/Paraglider"); var step := Story.step; Story.step = Story.steps.filter(func(one: Dictionary) -> bool: return one.id == "kites")[0]; Game.set_flag("wing_read"); wing._open()
	var at := wing.thing.global_position; player.put(at + Vector3(2.6, 0.5, 1.0), atan2(2.6, 1.0)); player.pitch = -0.4; await _wait(0.6)
	await _tap(_button("use")); await _wait(2.6); _true(wing.state == Paraglider.RUNS and "*up" in wing.get_node("Words/Keys")._parts.map(func(part: Array) -> String: return part[1]), "a tap takes the wing and says how")
	_finger(0, true, Vector2(300, 800)); _move(0, Vector2(300, 800), Vector2(300, 680)); await _until(func() -> bool: return wing.state == Paraglider.FLIES, 9.0, "the thumb runs down the hill"); await _shot("wing")
	_move(0, Vector2(300, 680), Vector2(190, 800)); await _wait(0.5); var yaw := wing.air.yaw; await _wait(1.5); _true(angle_difference(yaw, wing.air.yaw) > 0.2, "and turns it left (%.2f)" % angle_difference(yaw, wing.air.yaw))
	_finger(2, true, Vector2(1300, 500)); _move(2, Vector2(1300, 500), Vector2(1100, 700)); await _wait(0.2); _true(absf(angle_difference(player.yaw, wing.air.yaw)) > 0.2, "while the other looks round"); _finger(2, false, Vector2(1100, 700)); _finger(0, false, Vector2(190, 800))
	wing._home(); Story.step = step; await _wait(0.3); _true(ui.mode == "play", "and back on your feet")

## At a craft every finger is your hand, wherever it lands, and a momo is folded the moment you touch it.
func _crafts(ui: UI) -> void:
	for id: String in ["pottery", "momo"]:
		var craft: Craft = main.find_children("*", "Craft", true, false).filter(func(one: Craft) -> bool: return one.id == id)[0]
		Story.moment.emit(id); await _until(func() -> bool: return craft.is_processing() and ui.get_node("Fade").color.a < 0.05, 9.0, id + " begins"); await _wait(1.8)
		if craft is Pottery:
			var tall: float = craft.tall; _finger(0, true, Vector2(500, 800)); await _move(0, Vector2(500, 800), Vector2(500, 500)); await _wait(0.1); _true(craft.tall > tall + 0.01, "a finger at the left draws the clay up too (%.3f)" % (craft.tall - tall))
			tall = craft.tall; await _wait(0.5); _true(is_equal_approx(craft.tall, tall), "and holds it when it rests"); _finger(0, false, Vector2(500, 500)); await _wait(0.1)
			craft.wet = 0.2; await _tap(Vector2(500, 500)); _true(craft.wet > 0.9, "a tap is water")
		else:
			_finger(0, true, Vector2(900, 500)); await _until(func() -> bool: return craft._beating, 2.0, "the filling comes as you touch"); _finger(0, false, Vector2(900, 500)); await _wait(0.3); _true(craft.made.is_empty() and craft._beating and craft._phase > 0.2, "letting go does nothing")
		await _tap(_button("jump")); await _until(func() -> bool: return not Story.talk.is_empty(), 45.0, id + " ends")
		for i in 20: if not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)

## The round buttons at the bottom that can be pressed just now.
func _shown() -> Array: return main.get_node("Touch")._buttons().map(func(button: Array) -> String: return button[0]).filter(func(action: String) -> bool: return action not in ["pause", "tablet"])          # those are always there

func _key(app: String) -> Vector2: return main.ui.tablet.keys.get_node(app).get_global_rect().get_center()
func _button(action: String) -> Vector2: return main.get_node("Touch")._buttons().filter(func(button: Array) -> bool: return button[0] == action)[0][2]

func _finger(index: int, down: bool, at: Vector2, how := "") -> void:
	var event := InputEventScreenTouch.new(); if how: event.set(how, true)
	event.index = index; event.pressed = down; event.position = get_viewport().get_screen_transform() * at
	Input.parse_input_event(event)

func _move(index: int, from: Vector2, to: Vector2) -> void:
	for i in 10:
		var event := InputEventScreenDrag.new(); event.index = index; event.position = get_viewport().get_screen_transform() * from.lerp(to, (i + 1) / 10.0); event.relative = (to - from) / 10.0
		Input.parse_input_event(event); await get_tree().process_frame

func _tap(at: Vector2, finger := 0) -> void: _finger(finger, true, at); await _wait(0.08); _finger(finger, false, at); await _wait(0.12)

## How people really tap: it takes a while, and slips.
func _slow(at: Vector2) -> void: _finger(0, true, at); await _wait(0.7); await _move(0, at, at + Vector2(24, 18)); _finger(0, false, at + Vector2(24, 18)); await _wait(0.12)

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _until(what: Callable, seconds: float, words: String) -> void:
	var left := seconds
	while left > 0.0 and not what.call(): left -= get_process_delta_time(); await get_tree().process_frame
	_true(what.call(), words)

func _true(ok: bool, what: String) -> void:
	if not ok: wrong += 1; print("WRONG: ", what)

func _shot(what: String) -> void:
	if not shots: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/shots/touch_%s_%d.png" % [what, get_window().size.x]); print("saved touch_%s_%d.png" % [what, get_window().size.x])
