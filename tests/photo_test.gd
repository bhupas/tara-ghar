extends Node
## The camera: a press takes one picture without words on it, keeps it in the album and in the gallery, and shows it in the notebook.
## Run: bash tools/test.sh photo_test

const PLACE := "user://photo_test/"
var failed := 0
var opened := ""

func check(ok: bool, what: String) -> void:
	if not ok: failed += 1; printerr("  FAILED: ", what)

func _ready() -> void:
	Game.save_path = "user://photo_test_save"; Settings.path = Game.save_path + ".cfg"; Main.fresh = true; Touch.on = true
	_clean(PLACE); Photos.album = PLACE + "album/"; Photos.gallery = PLACE + "gallery/"; Photos.opener = func(path: String) -> void: opened = path
	Photos.eye = func(_from: Viewport) -> Image: var seen := Image.create_empty(2400, 1080, false, Image.FORMAT_RGB8); seen.fill(Color.GREEN); return seen
	var main: Main = load("res://scenes/main.tscn").instantiate(); add_child(main); var ui: UI = main.ui; var photos: Photos = ui.get_node("Photos"); var pad: Touch = main.get_node("Touch")
	while ui.mode != "letter": await get_tree().process_frame
	await _press(); check(Photos.newest().is_empty(), "no picture while a letter is open")
	ui.closed.emit(); await _wait(0.2); ui.closed.emit(); await _wait(3.0)
	check(ui.mode == "play" and 4 not in ui._pages(), "no empty album in the notebook")
	check(pad._buttons().any(func(button: Array) -> bool: return button[0] == "camera"), "a phone has a button for it while you ride")
	Game.day = 7; _press(); await _press(); await _until(func() -> bool: return not photos._busy)
	var all := Photos.newest(); check(all.size() == 1, "one press, one picture, and a second one at once does nothing (%s)" % [all]); if all.is_empty(): return _end()
	check(Photos.words(all[0]).begins_with("Day 7, "), "it says when and where (%s)" % Photos.words(all[0]))
	var big := Image.load_from_file(PLACE + "album/" + all[0]); check(big and big.get_size() == Vector2i(1600, 720), "the album takes little room"); check(Image.load_from_file(PLACE + "gallery/" + all[0]).get_size() == Vector2i(2400, 1080), "the gallery has it as large as the glass"); check(Photos.small(all[0]).get_width() == 480, "and a small one for the page")
	check(Photos.shared(all[0]), "the gallery has it too")
	ui.mode = "game"; await _wait(0.1); check(pad._buttons().any(func(button: Array) -> bool: return button[0] == "camera"), "also on the swing and under the wing"); ui.mode = "play"
	await photos.take("Happy New Year"); await _until(func() -> bool: return not photos._busy); check(Photos.words(Photos.newest()[0]) == "Happy New Year", "the big evenings keep one by themselves (%s)" % [Photos.newest()])

	for i in Photos.KEEP + 3: FileAccess.open(PLACE + "album/2020-01-01 00.00.%02d Day 1, old.jpg" % i, FileAccess.WRITE).store_8(0)
	await _wait(1.1); await _press(); await _until(func() -> bool: return not photos._busy)          # two in one second have no order
	check(Photos.newest().size() == Photos.KEEP and Photos.words(Photos.newest()[0]).begins_with("Day 7"), "the album does not grow for ever, and the oldest go first (%d)" % Photos.newest().size())

	check(4 in ui._pages(), "the notebook has a page for them"); ui.mode = "book"; ui._show_page(4); await _wait(0.1)
	var cards: Array = ui.get_node("Book/Page/Photos/Cards").get_children(); check(cards.size() == 3 and ui.get_node("Book/Page/Photos").visible and not ui.get_node("Book/Page/Map").visible and not ui.get_node("Book/Page/Farm").visible, "those one can read are on it (%d)" % cards.size())
	ui.tap_book(cards[0].get_global_rect().get_center()); check(ui._large == Photos.newest()[0] and ui.get_node("Book/Large").visible, "a tap shows it large"); var large := ui._large
	_touch(pad, "picture_open"); check(opened.ends_with(large) and ui.mode == "book", "Open hands it to the viewer of the phone (%s)" % opened)
	ui.turn_page(); check(ui._large == Photos.newest()[1], "a swipe goes to the next one"); ui.turn_page(-1); check(ui._large == large, "and back")
	_touch(pad, "picture_drop"); check(large in Photos.newest() and ui.sure, "Delete asks first"); ui.tap_book(Vector2(900, 500)); check(ui._large == "" and ui.mode == "book" and large in Photos.newest(), "a tap on the picture goes back to the album")
	ui.see(large); check(not ui.sure, "and it has forgotten that it asked"); for i in 2: _touch(pad, "picture_drop")
	check(large not in Photos.newest() and not FileAccess.file_exists(Photos.album + large) and Photos.small(large) == null and ui._large == "" and ui._page == 4 and Photos.shared(large), "the second time it is gone from the album, and still in the gallery")
	check(ui.get_node("Book/Page/Photos/Cards").get_child_count() == 2, "the page knows"); ui.see(Photos.newest()[0]); ui._input(_event("pause")); check(ui.mode == "book" and ui._large == "", "the back of the phone closes the picture, not the notebook")
	FileAccess.open(Photos.album + "2020-01-01 00.00.00 Day 1, old.jpg", FileAccess.WRITE).store_8(0); Photos.album = Photos.album
	check(ui._pages().slice(-2) == [4, 5], "twenty-four pictures are two pages (%s)" % [ui._pages()]); Photos.newest()[14] = Photos.newest()[0]; check(ui.get_node("Book/Page/Turn").visible, "a phone shows that there are older ones"); ui.tap_book(ui.turn_room().get_center()); await _wait(0.1)
	check(ui._page == 5 and ui.get_node("Book/Page/Photos/Cards").get_child_count() == 1, "a tap turns to them (%d)" % ui._page); check(pad._buttons().filter(func(button: Array) -> bool: return button[0].begins_with("page_")).size() == 2, "and they need no more round buttons")
	ui._show_page(5); check(not ui.get_node("Book/Page/Turn").visible, "nothing older after the last page")
	ui._show_page(0); check(ui.get_node("Book/Page/Map").visible and not ui.get_node("Book/Page/Photos").visible, "and the map is still there"); ui.mode = "play"

	FileAccess.open(PLACE + "full", FileAccess.WRITE).store_8(0); Photos.album = PLACE + "full/"; await _press(); await _until(func() -> bool: return not photos._busy); check(ui.get_node("Hud/Toasts").get_children().any(func(note: Node) -> bool: return "keep" in note.get_child(0).text), "a full disk is said, not hidden")
	_end()

func _end() -> void:
	_clean(PLACE); for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	print("PHOTO ", "PASS" if failed == 0 else "FAIL: %d" % failed); get_tree().quit(1 if failed else 0)

func _press() -> void:
	for down: bool in [true, false]: Input.parse_input_event(_event("camera", down))
	await _wait(0.1)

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
