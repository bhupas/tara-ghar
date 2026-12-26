extends Node
## Plays with fingers only, as on a phone: the letter, riding, getting off, walking, looking, talking, the notebook, pausing.
## Run: bash tools/test.sh touch_test          (tools/shot.sh run=res://tests/touch_test.tscn shots makes pictures; the window has the shape of a phone; short or tablet gives it another; board plays only the board)

var main: Main
var wrong := 0
var shots := "shots" in OS.get_cmdline_user_args()

func _ready() -> void:
	Game.save_path = "user://touch_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var shape := Vector2i(1440, 1080) if "tablet" in OS.get_cmdline_user_args() else Vector2i(1920, 1080) if "short" in OS.get_cmdline_user_args() else Vector2i(2400, 1080)
	get_window().mode = Window.MODE_WINDOWED; get_window().size = shape * 2 / 3
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	var pad: Touch = main.get_node("Touch"); var ui: UI = main.ui; var player: Player = main.player
	while ui.mode != "letter": await get_tree().process_frame
	await _wait(1.3)
	_true(not Touch.on, "no thumbs on a computer until somebody touches the screen")
	await _slow(Vector2(900, 500)); _true(Touch.on and pad.visible, "the first touch brings them"); await _wait(1.3)
	_true(ui.mode == "letter", "under his letter lies the one from the cat"); await _slow(Vector2(900, 500))
	_true(ui.mode == "play", "a slow tap that slips a little puts the letter away (%s)" % ui.mode)
	var size: Vector2 = pad.pad.size; await _wait(0.5)
	if "board" in OS.get_cmdline_user_args(): player.get_off(); await _wait(0.5); await _board(ui, player); print("BOARD ", "PASS" if wrong == 0 else "FAIL"); return get_tree().quit(mini(wrong, 1))

	_finger(0, true, Vector2(300, 800)); _move(0, Vector2(300, 800), Vector2(300, 670)); await _wait(2.0)
	_true(main.bike.speed > 2.0, "pushing the stick up rides (%.1f m/s)" % main.bike.speed); await _shot("ride")
	var yaw: float = player.yaw; var hand := _button("bell")
	var felt := []; Touch.motor = func(ms: int, strength: float) -> void: felt.append([ms, strength])
	_finger(1, true, hand); await _wait(0.1); _true("bell" in pad._does.values(), "the bell while riding"); _finger(1, false, hand)
	_true(felt == [[20, 0.2], [20, 0.4]], "you feel the button and the bell, and nothing while you only ride (%s)" % [felt])
	_move(0, Vector2(300, 670), Vector2(300, 930)); await _until(func() -> bool: return absf(main.bike.speed) < 0.6, 8.0, "pulling it down brakes")
	_finger(0, false, Vector2(300, 930)); await _wait(0.1)
	_true(not Input.is_action_pressed("back"), "letting go lets go"); await _tap(_button("use")); await _wait(0.6)
	_true(player.bike == null, "Get off gets off")

	yaw = player.yaw; _finger(2, true, Vector2(1300, 500)); _move(2, Vector2(1300, 500), Vector2(1100, 500)); await _wait(0.2)
	_true(absf(angle_difference(yaw, player.yaw)) > 0.2, "a finger on the right turns your head (%.2f)" % angle_difference(yaw, player.yaw))
	var hold := _button("use"); yaw = player.yaw; _finger(3, true, hold); _move(3, hold, hold + Vector2(-200, 0)); await _wait(0.2)
	_true(absf(angle_difference(yaw, player.yaw)) > 0.2 and Input.is_action_pressed("use"), "the thumb on Use sweeps and turns the head (%.2f)" % angle_difference(yaw, player.yaw)); _finger(3, false, hold + Vector2(-200, 0)); await _wait(0.1); _true(not Input.is_action_pressed("use"), "and lets go")
	var from := player.global_position; _finger(0, true, Vector2(300, 800)); _move(0, Vector2(300, 800), Vector2(300, 640)); await _wait(1.0)
	_true(from.distance_to(player.global_position) > 1.0 and Input.is_action_pressed("run"), "both thumbs at once: walking and looking, a hard push runs (%.1f m)" % from.distance_to(player.global_position)); await _shot("walk")
	_finger(0, false, Vector2(300, 640)); _finger(2, false, Vector2(1100, 500)); await _wait(0.2); _true(not Input.is_action_pressed("run") and not Touch.looking, "and stopping stops")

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

	await _board(ui, player); await _wing(ui, player); await _crafts(ui)
	await _tap(_button("notebook")); _true(ui.mode == "book", "the notebook opens (%s, talk %s, frozen %s)" % [ui.mode, Story.talk.get("id", Story.talk.keys()), player.frozen]); await _shot("book")
	var map: Rect2 = ui.get_node("Book/Page/Map").get_global_rect(); await _tap(map.position + map.size * 0.4)
	_true(ui.mode == "book" and Game.flags.get("mark"), "a tap on the map sets a mark there"); await _shot("map"); await _slow(map.position + map.size * 0.4 + Vector2(20, -25)); _true(not Game.flags.get("mark"), "one more near it takes it away")
	var spot: Vector2 = ui._spots().keys()[0]; await _tap(ui.get_node("Book/Page/Map").get_global_transform() * ui._on_map(spot) + Vector2(24, 20)); _true(Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(spot) < 1.0, "a tap 2 mm beside a place means that place"); Game.flags.erase("mark")
	Game.set_flag("has_seeds"); ui._show_page(0); for page in [1, 2, 0]: await _tap(ui.get_node("Book/Page/Turn").get_global_rect().get_center()); _true(ui.mode == "book" and ui._page == page, "a tap on the words below turns to page %d" % page)
	await _tap(map.position - Vector2(40, 0)); _true(ui.mode == "play", "and a tap beside the map closes the book")
	await _tap(ui.get_node("Hud/Minimap").get_global_rect().get_center()); _true(ui.mode == "book", "a tap on the small map opens it again"); await _tap(map.position - Vector2(40, 0))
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
	await _tap(_button("use")); await _wait(2.6); _true(wing.state == Paraglider.RUNS and "thumb up" in wing.get_node("Words/Keys")._parts.map(func(part: Array) -> String: return part[1]), "a tap takes the wing and says how")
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

func _button(action: String) -> Vector2: return main.get_node("Touch")._buttons().filter(func(button: Array) -> bool: return button[0] == action)[0][2]

func _finger(index: int, down: bool, at: Vector2) -> void:
	var event := InputEventScreenTouch.new(); event.index = index; event.pressed = down; event.position = get_viewport().get_screen_transform() * at
	Input.parse_input_event(event)

func _move(index: int, from: Vector2, to: Vector2) -> void:
	for i in 10:
		var event := InputEventScreenDrag.new(); event.index = index; event.position = get_viewport().get_screen_transform() * from.lerp(to, (i + 1) / 10.0); event.relative = (to - from) / 10.0
		Input.parse_input_event(event); await get_tree().process_frame

func _tap(at: Vector2) -> void: _finger(0, true, at); await _wait(0.08); _finger(0, false, at); await _wait(0.12)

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
