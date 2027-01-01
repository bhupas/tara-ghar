extends Node
## The camera of the tablet: one press lifts it, the next takes one picture of what is on its screen and keeps it on the tablet and in the gallery of the phone; the Gallery shows, shares and deletes them.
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
	var main: Main = load("res://scenes/main.tscn").instantiate(); add_child(main); var ui: UI = main.ui; var tablet := ui.tablet; photos = tablet.camera; var pad: Touch = main.get_node("Touch")
	var names := func() -> Array: return pad._buttons().map(func(button: Array) -> String: return button[0])
	while ui.mode != "letter": await get_tree().process_frame
	await _press(); check(not photos.up, "no camera while a letter is open")
	ui.closed.emit(); await _wait(0.2); ui.closed.emit(); await _wait(3.0)
	check(ui.mode == "play" and "camera" not in names.call() and "tablet" in names.call(), "you can ride off, and the camera is on the tablet (%s)" % [names.call()])

	var hud: Control = ui.get_node("Hud"); Game.day = 7; await _press(); check(photos.up and tablet.app == "camera" and ui.mode == "play" and Photos.newest().is_empty() and not hud.visible, "the first press only lifts it, and the words make room")
	check(names.call() == ["camera_away", "camera_shoot", "app_today", "app_map", "app_gallery", "app_settings"], "a thumb finds the button, the cross and the other apps (%s)" % [names.call()]); await _wait(0.6)
	var body := tablet.body.get_global_rect(); for one: Array in pad._buttons(): check(body.encloses(Rect2(one[2] - Vector2.ONE * one[3], Vector2.ONE * one[3] * 2.0)), one[0] + " is on the tablet"); for other: Array in pad._buttons(): check(one == other or one[2].distance_to(other[2]) > one[3] + other[3], "%s does not lie on %s" % [one[0], other[0]])
	ui._input(_event("pause")); check(not photos.up and ui.mode == "play" and hud.visible, "Esc and the back of the phone put it away"); await _press(); _touch(pad, "camera_away"); check(not photos.up, "the cross too"); await _press(); ui.mode = "talk"; await _wait(0.1); check(not photos.up and hud.visible, "nobody talks to a camera"); ui.mode = "play"
	await _press(); await _wait(0.6); _touch(pad, "camera_shoot"); await _press(); await _until(func() -> bool: return not photos._busy)
	var all := Photos.newest(); check(all.size() == 1, "the button takes one picture, and a second press at once does nothing (%s)" % [all]); if all.is_empty(): return _end()
	check(Photos.words(all[0]).begins_with("Day 7, "), "it says when and where (%s)" % Photos.words(all[0]))
	var big := Image.load_from_file(PLACE + "album/" + all[0]); check(big and big.get_width() == 1600, "the tablet's own takes little room"); var large := Image.load_from_file(PLACE + "gallery/" + all[0]).get_size(); check(Vector2(large).distance_to(photos.window().size * 2.0) < 3.0, "the gallery has what was on the screen, as large as the glass (%s, %s)" % [large, photos.window().size * 2.0]); check(Photos.small(all[0]).get_width() == Photos.SMALL, "and a small one for the page"); check(masks == [2] and photos.get_viewport().canvas_cull_mask == 0xFFFFFFFF, "no words were on the glass, only the shell (%s)" % [masks])
	check(Photos.shared(all[0]), "the gallery has it too"); check(photos.up, "you can take the next one at once")
	await _until(func() -> bool: return photos.get_node("Last").visible); _touch(pad, "app_gallery"); await _wait(0.4); var pages: Control = tablet.screen.get_node("Gallery"); var tiles: Control = pages.get_node("All/Grid")
	check(ui.mode == "tablet" and tablet.app == "gallery" and not photos.up and tiles.get_child_count() == 1, "the small picture beside the button leads to all of them"); check(_lit(tablet) == ["Gallery"], "one key is lit (%s)" % [_lit(tablet)]); tiles.get_child(0).pressed.emit(); check(pages.seen == all[0] and pages.get_node("One").visible and not pages.get_node("One/Tools/Row/Next").visible, "a tap makes it large, and one alone needs no arrows")
	check(ui.tablet.back() and pages.seen == "" and ui.mode == "tablet", "back goes to all of them"); tablet.away(); check(ui.mode == "play" and hud.visible, "the cross puts it away")
	ui.mode = "game"; await _wait(0.1); check("camera" in names.call(), "a thumb finds the camera in a small game (%s)" % [names.call()]); _touch(pad, "camera"); await _wait(0.1); check(get_tree().get_nodes_in_group("key_lines").all(func(line: KeyLine) -> bool: return line.self_modulate.a == float(line == photos.get_node("Keys"))), "and its words do not stand in the picture"); check(photos.up and names.call() == ["camera_away", "camera_shoot"], "also on the swing and under the wing, and there only the camera (%s)" % [names.call()]); (tablet.keys.get_node("Map") as Button).pressed.emit(); check(_lit(tablet) == ["Camera"] and ui.mode == "game", "a key that cannot open anything does not stay lit (%s)" % [_lit(tablet)]); photos.lower(); check(get_tree().get_nodes_in_group("key_lines").all(func(line: KeyLine) -> bool: return line.self_modulate.a == 1.0), "and are back afterwards"); ui.mode = "play"
	await photos.take("Happy New Year"); check(masks[-1] == 0, "without the tablet on it"); await _until(func() -> bool: return not photos._busy); check(Photos.words(Photos.newest()[0]) == "Happy New Year", "the big evenings keep one by themselves (%s)" % [Photos.newest()])

	for i in Photos.KEEP + 3: FileAccess.open(PLACE + "album/2020-01-01 00.00.%02d Day 1, old.jpg" % i, FileAccess.WRITE).store_8(0)
	await _wait(1.1); await _shot(); await _until(func() -> bool: return not photos._busy)          # two in one second have no order
	check(Photos.newest().size() == Photos.KEEP and Photos.words(Photos.newest()[0]).begins_with("Day 7"), "they do not grow for ever, and the oldest go first (%d)" % Photos.newest().size())

	_act("bell"); await _wait(0.1); all = Photos.newest(); check(ui.mode == "tablet" and tablet.app == "gallery", "a key leads there too"); pages.see(all[0]); var gone: String = all[0]; var tools: Control = pages.get_node("One/Tools/Row")
	tools.get_node("Next").pressed.emit(); check(pages.seen == all[1], "the next one is older"); for i in 2: tools.get_node("Last").pressed.emit()
	check(pages.seen == all[-1], "and round it goes (%s)" % pages.seen); for x: float in [900.0, 300.0]: var finger := InputEventMouseButton.new(); finger.button_index = MOUSE_BUTTON_LEFT; finger.pressed = x == 900.0; finger.position = Vector2(x, 300); pages._swipe(finger)
	check(pages.seen == gone, "a swipe does it too"); tools.get_node("Share").pressed.emit(); check(opened.ends_with(gone), "Open hands it to the viewer of the phone (%s)" % opened)
	var bin: Button = tools.get_node("Delete"); bin.pressed.emit(); check(gone in Photos.newest() and pages.sure, "Delete asks first"); pages.turn(1); pages.turn(-1); check(not pages.sure, "and forgets that it asked"); for i in 2: bin.pressed.emit()
	check(gone not in Photos.newest() and not FileAccess.file_exists(Photos.album + gone) and Photos.small(gone) == null and pages.seen == all[1] and Photos.shared(gone), "the second time it is gone from the tablet, still in the gallery, and the next one is there")
	ui._input(_event("pause")); check(ui.mode == "tablet" and pages.seen == "", "the back of the phone goes back to all of them"); Story.say("kanchha_later"); await _wait(0.2); check(ui.mode == "talk" and not tablet.up, "who speaks comes first (%s)" % ui.mode); while not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
	while Photos.newest().size() > 1: Photos.forget(Photos.newest()[0])
	tablet.open("gallery"); pages.see(Photos.newest()[0]); for i in 2: bin.pressed.emit()
	check(Photos.newest().is_empty() and pages.get_node("None").visible, "after the last one the page says how to take one"); pages.get_node("None/Camera").pressed.emit(); check(photos.up and ui.mode == "play" and not photos.get_node("Last").visible, "and leads to the camera"); photos.lower()

	FileAccess.open(PLACE + "full", FileAccess.WRITE).store_8(0); Photos.album = PLACE + "full/"; await _shot(); await _until(func() -> bool: return not photos._busy); check(ui.get_node("Hud/Toasts").find_children("*", "Label", true, false).any(func(note: Label) -> bool: return "keep" in note.text), "a full disk is said, not hidden")
	_end()

func _lit(tablet: Tablet) -> Array: return tablet.keys.get_children().filter(func(key: Button) -> bool: return key.button_pressed).map(func(key: Button) -> String: return key.name)

func _end() -> void:
	_clean(PLACE); for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	print("PHOTO ", "PASS" if failed == 0 else "FAIL: %d" % failed); get_tree().quit(1 if failed else 0)

func _shot() -> void:
	for i in 2 if not photos.up else 1: await _press()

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
