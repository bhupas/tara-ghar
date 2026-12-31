extends Node
## Opens every screen in the shape of a phone and measures what a thumb and an eye need. The glass of a phone is about 68 mm high and 1080 units: 16 units are a millimetre.
## Run: bash tools/test.sh phone_test          (tools/shot.sh run=res://tests/phone_test.tscn size=1600x720 shots makes a picture of each; menus only the title and the pause; 1, 2 or 3 only that part; short gives it the shape of an old phone)

const READ := 30.0                   ## the smallest letters, 1.9 mm
const THUMB := 100.0                 ## the smallest thing to touch, 6 mm
const ROW := 90.0                    ## an answer: it is as wide as the glass, so it may be a little lower

var main: Main
var wrong := 0
var seen := 0
var said := OS.get_cmdline_user_args()
var parts := ["1", "2", "3"].filter(func(part: String) -> bool: return part in said)          ## 1 the talks and lists, 2 the tablet and the pause, 3 the small games: side by side they are done in a minute. None: all
var shots := "shots" in said

func _ready() -> void:
	Game.save_path = "user://phone_save" + "".join(parts); Settings.path = Game.save_path + ".cfg"; Main.fresh = true; Touch.on = true; Photos.album = "user://phone_photos%s/" % "".join(parts); Photos.gallery = Photos.album + "gallery/"
	Game.reset(); Game.day = 12; Game.lamps = range(1, 38); Game.save(); Game.reset()          # the title shows Continue
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true); get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280 if "short" in OS.get_cmdline_user_args() else 1600, 720)
	var title: Control = load("res://scenes/title.tscn").instantiate(); add_child(title); title.get_node("Buttons/Update").show(); await _wait(2.0); await _look("title", title)
	title.get_node("Buttons/New").pressed.emit(); await _wait(0.2); if title._going or title.get_node("Buttons/New").text == "New story": _wrong("title", "one tap on New story throws the old one away")
	var load_: Update = title.get_node("Buttons/Update"); load_.grab_focus(); await _wait(0.5); var stood := load_.get_global_transform().origin.x
	for i in 8: load_.text = "Loading  %d %%" % (i + 5); await get_tree().process_frame; if absf(load_.get_global_transform().origin.x - stood) > 0.1: _wrong("title", "the button jumps %.0f units whenever its words change" % (load_.get_global_transform().origin.x - stood)); break
	await _look("title_sure", title); title.get_node("Buttons/Settings").pressed.emit(); await _wait(0.5); await _look("title_settings", title); var options: Options = title.get_node("Options"); Game.copy_to(Game.save_path + ".taraghar"); options._took(true, [Game.save_path + ".taraghar"], 0); await _wait(0.2); await _look("title_saved", title); options._chose(true, [Game.save_path + ".taraghar"], 0); await _wait(0.2); await _look("title_replace", title); title.free(); for ending in ["", ".taraghar"]: DirAccess.remove_absolute(Game.save_path + ending)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); var ui: UI = main.ui; var player: Player = main.player
	while ui.mode != "letter": await get_tree().process_frame
	if "menus" in OS.get_cmdline_user_args(): ui.closed.emit(); await _wait(1.2); ui.closed.emit(); await _wait(1.2); await _pause(ui); print("MENUS ", "PASS" if wrong == 0 else "FAIL"); return get_tree().quit(mini(wrong, 1))
	await _wait(1.5); await _look("letter"); ui.closed.emit(); await _wait(1.6); await _look("letter_cat"); ui.closed.emit(); await _wait(1.6); await _look("ride"); await _moving("riding")
	player.get_off(); await _wait(1.0); ui.toast("You found a piece of a star map"); await _wait(0.4); await _look("walk"); await _moving("walking")
	for flag: String in ["door_fell", "door_hung", "stove_lit", "room_living", "room_kitchen", "met_hari", "met_dolma", "met_pema", "has_seeds", "told_kanchha", "has_broom", "met_hajurba"]: Game.flags[flag] = true
	for item: String in Market.goods.sell.keys().slice(0, 12): Game.give(item, 3)
	Game.give("rupees", 500); await _wait(5.0)
	while not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
	Decor.me.hold("scarf_hanging"); await _wait(0.4); await _look("hold"); Decor.me.drop(); await _wait(0.3)
	if _does("1"):
		Farm.act(["put", "maize"]); Game.flags.wishes = [[0, 1], [1, 1], [3, 1]]
		for stall: String in ["market_sell", "market_buy", "market_home", "farm_crate", "farm_board", "farm_make_hearth"]:
			Story._open_talk(Market.talk(stall.trim_prefix("market_")) if "market" in stall else Farm.talk(stall.trim_prefix("farm_"))); await _wait(0.4)
			while ui.answers.get_child_count() == 0: ui._next(); await _wait(0.2)
			ui.line.visible_ratio = 1.0; await _wait(0.2); await _look(stall)
			while not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
		for id: String in Story.talks.keys().filter(func(one: String) -> bool: return Story.talks[one].get("choose", []).size() > 1 or Story.talks[one].get("lines", []).any(func(line: Array) -> bool: return line[1].length() > 170)):
			var talk: Dictionary = Story.talks[id].duplicate(true); talk.lines.sort_custom(func(a: Array, b: Array) -> bool: return a[1].length() < b[1].length()); talk.lines = [talk.lines[-1]]
			Story.talk = talk; ui._on_talk(talk); ui.line.visible_ratio = 1.0; await _wait(0.05); await _look("talk_" + id, main, false); Story.talk = {}; ui._on_talk({})
	if _does("2"):
		var longest := func(all: Array) -> String: all.sort_custom(func(a: String, b: String) -> bool: return a.length() < b.length()); return all[-1]
		var goal: Label = ui.get_node("Hud/Goal"); var hint: KeyLine = ui.get_node("Hud/Guide/Hint"); ui.get_node("Hud/Guide").set_process(false); ui.toast("You found a piece of a star map"); goal.modulate.a = 1.0
		goal.text = longest.call(Story.steps.map(func(step: Dictionary) -> String: return step.today)) + "    1240 m"; hint.text = longest.call(ui.get_node("Hud/Guide")._hints.map(func(one: Dictionary) -> String: return one.touch)); hint.visible = true
		await _wait(0.2); await _look("longest"); ui.get_node("Hud/Guide").set_process(true)
		var tablet := ui.tablet; for i in 15: tablet.camera._keep(Image.create_empty(480, 216, false, Image.FORMAT_RGB8), "2026-01-01 00.00.%02d Day 365, a resting place beside the road.jpg" % i, false)
		for item: String in UI.NICE: Game.items[item] = 2
		for item: String in Market.goods.sell: Game.items[item] = 3
		for app: String in Tablet.APPS: if app != "camera": tablet.open(app); await _wait(0.7); await _look("app_" + app)
		var map: Control = tablet.screen.get_node("Map"); tablet.open("map"); map.find("tara_ghar"); await _wait(0.8); await _look("map_card"); map.choose({}); for chip: String in ["Things", "Wishes", "Lamps"]: map._press(chip, true); await _wait(0.8); await _look("map_" + chip.to_lower())
		tablet.open("farm"); for tab: String in ["Crops", "Animals", "Make"]: var key: Button = tablet.screen.get_node("Farm").find_child(tab, true, false); key.button_pressed = true; key.pressed.emit(); await _wait(0.3); await _look("farm_" + tab.to_lower())
		var house: Control = tablet.screen.get_node("House"); tablet.open("house"); for room: String in Home.data.rooms: house.chosen = room; house.fill(); await get_tree().process_frame; await _look("house_" + room, main, false)
		var pages: Control = tablet.screen.get_node("Gallery"); tablet.open("gallery"); await _wait(0.4); pages.see(Photos.newest()[0]); await _wait(0.2); await _look("gallery_one"); pages.drop(); await _wait(0.1); await _look("gallery_sure")
		tablet.open("camera"); await _wait(0.7); await _look("camera"); tablet.camera.lower(); await _wait(0.4)
		var now := Story.step; tablet.open("today"); await _wait(0.7)
		for step: Dictionary in Story.steps: Story.step = step; tablet.show_app("today"); await get_tree().process_frame; await _look("today_at_" + step.id, main, false)
		Story.step = now; ui.mode = "play"; await _wait(0.2); await _pause(ui)
	if _does("3"):
		await _wait(0.3); Story.moment.emit("easel"); await _wait(0.5); await _look("easel"); main.get_node("Canvas").leave(); await _wait(0.3)
		await _small_game("fishing", main.get_node("Fishing"), Story.fish.pull, "Sahar, the golden mahseer, 120 cm   " + Story.fish.best); await _small_game("fishing_keep", main.get_node("Fishing"), Story.fish.keep, "Asala, 24 cm")
		var kite: KiteHill = main.get_node("World/Kite"); await _small_game("kite", kite, "45 m      " + kite.words.fly, kite.words.stands)
		var swing: Swing = main.get_node("World/Swing"); await _small_game("swing", swing, swing.words.keys, swing.words.off[2])
		var wing: Paraglider = main.get_node("World/Paraglider"); await _small_game("wing", wing, wing.words.fly, ""); await _small_game("wing_run", wing, wing.words.run, "")
		for craft: Craft in main.find_children("*", "Craft", true, false):
			Story.moment.emit(craft.id); await _until(func() -> bool: return craft.is_processing() and ui.get_node("Fade").color.a < 0.05, 9.0, craft.id + " begins"); await _wait(1.8); await _look(craft.id)
			craft.enough(); await _until(func() -> bool: return not Story.talk.is_empty(), 45.0, craft.id + " ends")
			while not Story.talk.is_empty(): Story.finish_talk(-1); await _wait(0.1)
	_end()

func _does(part: String) -> bool: return parts.is_empty() or part in parts

func _end() -> void:
	print("PHONE ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong, ", %d screens on %s" % [seen, get_viewport().get_visible_rect().size])
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path.trim_suffix(".cfg") + ending)
	for folder: String in ["gallery/", "small/", ""]: if DirAccess.dir_exists_absolute(Photos.album + folder): for file: String in DirAccess.get_files_at(Photos.album + folder): DirAccess.remove_absolute(Photos.album + folder + file)
	get_tree().quit(1 if wrong else 0)

func _pause(ui: UI) -> void:
	ui._before = "play"; ui.mode = "menu"; await _wait(0.4); await _look("pause"); ui.get_node("Menu/Buttons/Settings").pressed.emit(); await _wait(0.3); await _look("pause_settings"); ui.mode = "play"

## The words and buttons of a small game without playing it: that is what small_games.tscn does.
func _small_game(what: String, game: Node3D, keys: String, title: String) -> void:
	main.ui.mode = "game"; game.set_process(false); var words := game.get_node("Words"); words.get_node("Keys").text = keys
	if title: words.get_node("Title").text = title
	await _wait(0.4); await _look(what); words.get_node("Keys").text = ""
	if title: words.get_node("Title").text = ""
	main.ui.mode = "play"; await _wait(0.2)

# ---- measuring

## Every word on the glass: [node, where its letters are, how high they are]
func _words(from: Node) -> Array:
	var all := []
	for node: Node in from.find_children("*", "Control", true, false):
		var one := node as Control
		if not one.is_visible_in_tree() or _clear(one) < 0.1 or one.get_parent() is Slider: continue
		var box := one.get_global_rect(); var high := 0.0; var size := Vector2.ZERO; var side := 0
		if one is KeyLine and one._parts: high = one.high; size = Vector2(one._wide, high * 1.4); side = 1 if one.centre else 0
		elif one is Label and one.text.strip_edges():
			var font: Font = one.label_settings.font if one.label_settings and one.label_settings.font else one.get_theme_font("font"); high = one.label_settings.font_size if one.label_settings else one.get_theme_font_size("font_size")
			size = font.get_multiline_string_size(one.text, 0, box.size.x if one.autowrap_mode else -1.0, int(high)); side = one.horizontal_alignment
			if one.clip_text: size.x = minf(size.x, box.size.x)
			size.y = one.get_line_count() * (font.get_height(int(high)) + (one.label_settings.line_spacing if one.label_settings else 0.0))
		elif one is Button and one.text: high = one.get_theme_font_size("font_size"); size = Vector2(one.get_minimum_size().x, high * 1.4)
		elif one is RichTextLabel and one.text: high = 1000.0; size = Vector2(one.get_content_width(), one.get_content_height()); for found in RegEx.create_from_string("font_size=(\\d+)").search_all(one.text): high = minf(high, float(found.get_string(1)))
		if size == Vector2.ZERO: continue
		if one is RichTextLabel and high == 1000.0: high = one.get_theme_font_size("normal_font_size")
		var at := box.position + Vector2([0.0, (box.size.x - size.x) / 2.0, box.size.x - size.x, 0.0][side], (box.size.y - size.y) / 2.0 if one is KeyLine or one is Button or one is Label and one.vertical_alignment == 1 else 0.0)
		var seen_ := _seen(one, Rect2(at, size)); if seen_.has_area(): all.append([one, seen_, high * one.get_global_transform().get_scale().y])
	return all

## What a list that scrolls shows of it; nothing when its middle is outside.
func _seen(one: Control, box: Rect2) -> Rect2:
	var up: Node = one.get_parent(); while up and up is not ScrollContainer: up = up.get_parent()
	return box if up == null else box.intersection(up.get_global_rect()) if up.get_global_rect().has_point(box.get_center()) else Rect2()

func _clear(one: Node) -> float: return 1.0 if one == null or one is not CanvasItem else (one as CanvasItem).modulate.a * _clear(one.get_parent())

## The buttons that are only there while you move.
func _moving(what: String) -> void: var pad: Touch = main.get_node("Touch"); pad._push(Vector2.UP); await _wait(0.4); await _look(what); pad._push(Vector2.ZERO); await _wait(1.6)

func _look(what: String, from: Node = main, picture := true) -> void:
	seen += 1
	if shots and picture: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/phone_%s.png" % what)
	var words := _words(from); var glass := get_viewport().get_visible_rect(); var name_ := func(one: Variant) -> String: return "%s \"%s\"" % [one.name, str(one.get("text")).left(24).replace("\n", " ")] if one is Control else str(one)
	for word: Array in words:
		if word[2] < READ: _wrong(what, "%s has small letters, %d" % [name_.call(word[0]), word[2]])
		if word[0] is RichTextLabel and word[0].get_content_height() > word[0].size.y: _wrong(what, "%s runs off the page, %d of %d" % [name_.call(word[0]), word[0].get_content_height(), word[0].size.y])
		if not glass.grow(1.0).encloses(word[1]): _wrong(what, "%s is off the glass %s" % [name_.call(word[0]), word[1]])
		if word[0] is KeyLine and word[0].fills and word[0].price and word[0]._wide > word[0].size.x - 230.0: _wrong(what, "%s runs into its price" % name_.call(word[0]))
		if word[0] is KeyLine: for part: Array in word[0]._parts: if part[0] == "cap" and part[1] in ["E", "Space", "F", "M", "Esc", "W", "mouse", "left button", "wheel", ""]: _wrong(what, "%s shows the key '%s'" % [name_.call(word[0]), part[1]])
		if "click" in str(word[0].text).to_lower() or "mouse" in str(word[0].text).to_lower(): _wrong(what, "%s speaks of a mouse" % name_.call(word[0]))
	var round_: Array = [] if from != main or not main.get_node("Touch/Pad").is_visible_in_tree() else main.get_node("Touch")._buttons().map(func(button: Array) -> Array: return ["the button " + button[0], Rect2(button[2] - Vector2.ONE * button[3], Vector2.ONE * button[3] * 2.0), 99.0])
	var all := words + round_
	for i in all.size(): for j in range(i + 1, all.size()):
		if all[i][0] is Label and all[i][0].name in ["Big", "Count"] and all[j][0] is Label and all[j][0].name == "Under": continue          # the two names on the title are one picture, and so are the lamps
		if all[i][0] is Button and all[i][0].is_ancestor_of(all[j][0]): continue          # its second line stands in the room it keeps free below
		if all[j][0] is String and all[i][0] is Label and all[i][0].name == "Word": continue          # the keys of the tablet: this word is on it
		var both: Rect2 = all[i][1].intersection(all[j][1])
		if both.size.x > 6.0 and both.size.y > 12.0: _wrong(what, "%s lies on %s" % [name_.call(all[i][0]), name_.call(all[j][0])])
	for card: Control in from.find_children("*", "PanelContainer", true, false).filter(func(one: Control) -> bool: return one.is_visible_in_tree()):
		if not glass.encloses(_seen(card, card.get_global_rect())): _wrong(what, "the card %s is off the glass %s" % [card.name, card.get_global_rect()])
		for word: Array in words: if not card.is_ancestor_of(word[0]) and card.get_global_rect().intersects(word[1]): _wrong(what, "the card %s covers %s" % [card.name, name_.call(word[0])])
	for one: Array in _things(from): if minf(one[1].size.x, one[1].size.y) < (ROW if one[0] is KeyLine else THUMB): _wrong(what, "%s is %d x %d to touch" % [name_.call(one[0]), one[1].size.x, one[1].size.y])

## Everything that takes a finger, with the room around it that counts too.
func _things(from: Node) -> Array:
	var all := []
	for one: Control in from.find_children("*", "Control", true, false).filter(func(one: Control) -> bool: return one.is_visible_in_tree() and (one is BaseButton or one is Slider) and _seen(one, one.get_global_rect()).has_area()): all.append([one, one.get_global_rect()])
	if from != main: return all
	var ui: UI = main.ui; var easel: Canvas = main.get_node("Canvas"); var gap: float = ui.answers.get_theme_constant("v_separation")
	if ui.answers.is_visible_in_tree(): for answer: Control in ui.answers.get_children(): all.append([answer, answer.get_global_rect().grow(gap / 2.0)])
	if easel.visible: for group: String in ["Colours", "Brushes", "Does"]: for one: Control in easel.get_node("Page/" + group).get_children(): all.append([one, easel.room(one)])
	return all

func _wrong(where: String, what: String) -> void: wrong += 1; print("WRONG: %s: %s" % [where, what])

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _until(what: Callable, seconds: float, words: String) -> void:
	var left := seconds
	while left > 0.0 and not what.call(): left -= get_process_delta_time(); await get_tree().process_frame
	if not what.call(): _wrong("test", words)
