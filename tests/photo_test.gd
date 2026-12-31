extends Node
## The camera: one press lifts it to your eye, the next takes one picture of what is in its window, keeps it in the album and in the gallery, and the camera shows it again.
## Run: bash tools/test.sh photo_test

const PLACE := "user://photo_test/"
var failed := 0
var opened := ""
var photos: Photos

func check(ok: bool, what: String) -> void:
	if not ok: failed += 1; printerr("  FAILED: ", what)

func _ready() -> void:
	Game.save_path = "user://photo_test_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true; Touch.on = true
	_clean(PLACE); Photos.album = PLACE + "album/"; Photos.gallery = PLACE + "gallery/"; Photos.opener = func(path: String) -> void: opened = path
	var masks := []; Photos.eye = func(from: Viewport) -> Image: masks.append(from.canvas_cull_mask); var seen := Image.create_empty(int(from.get_visible_rect().size.x * 2.0), int(from.get_visible_rect().size.y * 2.0), false, Image.FORMAT_RGB8); seen.fill(Color.GREEN); return seen
	var main: Main = load("res://scenes/main.tscn").instantiate(); add_child(main); var ui: UI = main.ui; photos = ui.get_node("Photos"); var pad: Touch = main.get_node("Touch")
	while ui.mode != "letter": await get_tree().process_frame
	await _press(); check(Photos.newest().is_empty() and not photos.up, "no camera while a letter is open")
	ui.closed.emit(); await _wait(0.2); ui.closed.emit(); await _wait(3.0)
	check(ui.mode == "play", "you can ride off"); await _press(); photos.browse(); check(photos.up and ui.mode == "play", "no album without a picture"); photos.lower()
	check(pad._buttons().any(func(button: Array) -> bool: return button[0] == "camera"), "a phone has a button for it while you ride")
	var hud: Control = ui.get_node("Hud"); Game.day = 7; await _press(); check(photos.up and Photos.newest().is_empty() and not hud.visible, "the first press only lifts the camera, and the words make room")
	check(pad._buttons().map(func(button: Array) -> String: return button[0]) == ["camera_away", "camera_shoot"] and pad._buttons()[1][2].distance_to(photos.knob()) < 1.0, "a thumb finds the red button and the cross, nothing else")
	var glass := photos.room.get_global_rect(); check(glass.encloses(photos.window()) and glass.encloses(Rect2(photos.knob() - Vector2.ONE * 95.0, Vector2.ONE * 190.0)) and photos.window().end.x < photos.knob().x - 95.0 and photos.knob().y < photos.window().get_center().y, "window and button have room (%s, %s)" % [photos.window(), photos.knob()])
	ui._input(_event("pause")); check(not photos.up and ui.mode == "play" and hud.visible and Photos.newest().is_empty(), "Esc and the back of the phone put it away"); await _press(); _touch(pad, "camera_away"); check(not photos.up, "the cross too"); await _press(); ui.mode = "talk"; await _wait(0.1); check(not photos.up and hud.visible, "nobody talks to a camera"); ui.mode = "play"
	await _press(); _touch(pad, "camera_shoot"); await _press(); await _until(func() -> bool: return not photos._busy)
	var all := Photos.newest(); check(all.size() == 1, "the red button takes one picture, and a second press at once does nothing (%s)" % [all]); if all.is_empty(): return _end()
	check(Photos.words(all[0]).begins_with("Day 7, "), "it says when and where (%s)" % Photos.words(all[0]))
	var big := Image.load_from_file(PLACE + "album/" + all[0]); check(big and big.get_width() == 1600, "the album takes little room"); check(Image.load_from_file(PLACE + "gallery/" + all[0]).get_size() == Vector2i(photos.window().size * 2.0), "the gallery has what was in the window, as large as the glass"); check(Photos.small(all[0]).get_width() == Photos.SMALL, "and a small one for the page"); check(masks == [2] and photos.get_viewport().canvas_cull_mask == 0xFFFFFFFF, "no words were on the glass, only the camera (%s)" % [masks])
	check(Photos.shared(all[0]), "the gallery has it too")
	await _until(func() -> bool: return photos.room.get_node_or_null("Print") != null); check(not photos.up and hud.visible, "the print comes out, and the camera goes down by itself"); await _until(func() -> bool: return photos.room.get_node_or_null("Print") == null); check(photos.room.get_node_or_null("Print") == null, "and the print flies away")
	await _press(); await _wait(0.5); check(photos.last_room().has_area() and glass.encloses(photos.last_room()) and not photos.last_room().intersects(photos.window()), "the newest picture is on the camera (%s)" % photos.last_room()); pad._tap(photos.last_room().get_center()); await _wait(0.1); check(ui.mode == "album" and photos.seen == all[0] and photos.up and ui.player.frozen, "a tap on it shows it in the window"); check(not pad._buttons().any(func(button: Array) -> bool: return button[0] == "camera_shoot"), "there is no red button beside it"); _touch(pad, "picture_back"); check(ui.mode == "play" and photos.state == Photos.UP and photos.seen == "" and Photos.newest().size() == 1, "Camera goes back to the camera"); photos.lower()
	ui.mode = "game"; await _wait(0.1); check(pad._buttons().any(func(button: Array) -> bool: return button[0] == "camera"), "also on the swing and under the wing"); ui.mode = "play"
	await photos.take("Happy New Year"); check(masks[-1] == 0, "without the camera on it"); await _until(func() -> bool: return not photos._busy); check(Photos.words(Photos.newest()[0]) == "Happy New Year", "the big evenings keep one by themselves (%s)" % [Photos.newest()])

	for i in Photos.KEEP + 3: FileAccess.open(PLACE + "album/2020-01-01 00.00.%02d Day 1, old.jpg" % i, FileAccess.WRITE).store_8(0)
	await _wait(1.1); await _shot(); await _until(func() -> bool: return not photos._busy)          # two in one second have no order
	check(Photos.newest().size() == Photos.KEEP and Photos.words(Photos.newest()[0]).begins_with("Day 7"), "the album does not grow for ever, and the oldest go first (%d)" % Photos.newest().size())

	await _until(func() -> bool: return not photos.up); check(ui._pages().max() < 4, "the notebook has no page for them"); await _press(); _act("bell"); await _wait(0.1); all = Photos.newest(); var names := func() -> Array: return pad._buttons().map(func(button: Array) -> String: return button[0])
	check(ui.mode == "album" and photos.seen == all[0] and names.call() == ["camera_away", "picture_back", "picture_open", "picture_drop", "picture_last", "picture_next"], "a key shows them too, and everything is on the camera (%s)" % [names.call()])
	for one: Array in pad._buttons(): check(photos.room.get_global_rect().encloses(Rect2(one[2] - Vector2.ONE * one[3], Vector2.ONE * one[3] * 2.0)), one[0] + " is on the glass"); for other: Array in pad._buttons(): check(one == other or one[2].distance_to(other[2]) > one[3] + other[3], "%s does not lie on %s" % [one[0], other[0]])
	_touch(pad, "picture_next"); check(photos.seen == all[1], "the next one is older"); _touch(pad, "picture_last"); _touch(pad, "picture_last"); check(photos.seen == all[-1], "and round it goes (%s)" % photos.seen); ui.turn_page(); check(photos.seen == all[0], "a swipe does it too"); photos.tap(photos.window().get_center() + Vector2(200, 0)); check(photos.seen == all[1], "and a tap"); photos.see(all[0]); var large: String = all[0]
	_touch(pad, "picture_open"); check(opened.ends_with(large) and ui.mode == "album", "Open hands it to the viewer of the phone (%s)" % opened)
	_touch(pad, "picture_drop"); check(large in Photos.newest() and photos.sure, "Delete asks first"); photos.turn(1); photos.turn(-1); check(not photos.sure, "and forgets that it asked"); for i in 2: _touch(pad, "picture_drop")
	check(large not in Photos.newest() and not FileAccess.file_exists(Photos.album + large) and Photos.small(large) == null and photos.seen == all[1] and Photos.shared(large), "the second time it is gone from the album, still in the gallery, and the next one is there")
	ui._input(_event("pause")); check(ui.mode == "play" and photos.state == Photos.UP and photos.seen == "", "the back of the phone goes back to the camera"); photos.browse(); Story.say("kanchha_later"); await _wait(0.2); check(ui.mode == "talk" and not photos.up and photos.seen == "", "who speaks comes first (%s)" % ui.mode); while not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
	while Photos.newest().size() > 1: Photos.forget(Photos.newest()[0])
	await _press(); photos.browse(); _touch(pad, "camera_away"); check(ui.mode == "play" and not photos.up, "the cross puts everything away"); await _press(); photos.browse(); check("picture_next" not in names.call(), "one alone needs no arrows"); for i in 2: _touch(pad, "picture_drop")
	check(ui.mode == "play" and photos.state == Photos.UP and Photos.newest().is_empty() and not photos.last_room().has_area(), "after the last one you are back at the camera"); photos.lower()

	FileAccess.open(PLACE + "full", FileAccess.WRITE).store_8(0); Photos.album = PLACE + "full/"; await _until(func() -> bool: return not photos.up); await _shot(); await _until(func() -> bool: return not photos._busy); check(ui.get_node("Hud/Toasts").get_children().any(func(note: Node) -> bool: return "keep" in note.get_child(0).text), "a full disk is said, not hidden")
	_end()

func _end() -> void:
	_clean(PLACE); for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	print("PHOTO ", "PASS" if failed == 0 else "FAIL: %d" % failed); get_tree().quit(1 if failed else 0)

func _shot() -> void: await _press(); await _press()

func _press() -> void:
	for down: bool in [true, false]: Input.parse_input_event(_event("camera", down))
	await _wait(0.1)

func _act(action: String) -> void: Input.parse_input_event(_event(action)); Input.parse_input_event(_event(action, false))

func _event(action: String, down := true) -> InputEventAction: var event := InputEventAction.new(); event.action = action; event.pressed = down; return event

func _touch(pad: Touch, button: String) -> void:
	var at: Vector2 = pad._buttons().filter(func(one: Array) -> bool: return one[0] == button)[0][2]
	pad._down(7, at); pad._up(7, at)

func _clean(folder: String) -> void:
	for inner: String in DirAccess.get_directories_at(folder): _clean(folder + inner + "/")
	for file: String in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)

func _until(ready_: Callable) -> void:
	for i in 3000:
		if ready_.call(): return
		await get_tree().process_frame
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
