class_name UI extends CanvasLayer
## Everything written on the screen. It stays small and quiet, and never puts a box over the valley.

signal closed                       ## the letter was put away
signal asked(pin: String)           ## tapped twice on the map: the bicycle is to come, or you want to go home or to a place you know

const NICE := {"log": "log|logs", "hinge": "hinge|hinges", "slate": "slate|slates", "page": "page of sums", "books": "box of books", "paints": "box of paints", "slipper": "slipper, left", "ball": "football", "map_piece": "piece of a star map|pieces of a star map", "comb": "honeycomb|honeycombs", "coal": "piece of coal|pieces of coal",
	"honey": "jar of honey", "flour": "bag of flour", "school_book": "school book|school books", "letter_cat": "letter to somebody with paws", "answer": "answer with a paw print", "old_blanket": "old blanket", "colour": "handful of colour|handfuls of colour", "rope": "coil of rope|coils of rope", "plank": "plank|planks", "sapling": "orange sapling|orange saplings", "straw": "bale of straw|bales of straw"}
const PICTURES := "res://art/ui/items/%s.png"
const MAP := "res://data/map.json"             ## what the places are called
const DARK := "res://data/lamps.json"          ## where every lamp stands that is not in your house: [number, x, y, z]

@export var player: Player
@onready var line: Label = $Talk/Line
@onready var answers: HFlowContainer = $Talk/Answers

var aside := 0.0          ## see speak_aside()
var mode := "dark": set = _set_mode ## play, talk, game (at the board), book, letter, menu, dark
var _before := "play"               ## where the menu goes back to
var _lines: Array = []
var _chosen := 0
var _since := 0.0
var _seen := Image.create_empty(64, 64, false, Image.FORMAT_L8)
var _seen_texture: ImageTexture
var _counting := false
var _said_saved: Tween
var _map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
var _pictures := {}                ## of the things to do, by name

func _ready() -> void:
	for row: Dictionary in _map.things: _pictures[row.icon] = load("res://art/ui/icons/%s.svg" % row.icon)
	_seen_texture = ImageTexture.create_from_image(_seen)
	$Hud/Minimap.material.set_shader_parameter("seen", _seen_texture)
	$Book/Page/Map.material.set_shader_parameter("seen", _seen_texture)
	$Hud/Prompt.text = ""; $Hud/Goal.modulate.a = 0.0; $Talk.visible = false
	$Talk.visibility_changed.connect(func() -> void: create_tween().tween_property($Shade, "modulate:a", float($Talk.visible and aside == 0.0), 0.35))
	Story.talk_changed.connect(_on_talk)
	Story.step_changed.connect(_on_step)
	Story.toast.connect(toast)
	Game.item_changed.connect(_on_item)
	Game.lamp_lit.connect(_count_lamps)
	$Book/Page/Map/Marks.draw.connect(_mark)
	$Hud/Saved.draw.connect(func() -> void: Guide.shape($Hud/Saved, Vector2(-24, $Hud/Saved.size.y / 2.0 - 2.0), 17.0))
	Game.loaded.connect(_load_seen)
	if player: player.aim_changed.connect(_on_aim)
	$Menu/Buttons/Resume.pressed.connect(func() -> void: mode = _before)
	$Menu/Buttons/Settings.pressed.connect(func() -> void: $Menu/Options.visible = not $Menu/Options.visible; $Menu/Today.visible = not $Menu/Options.visible)
	$Menu/Buttons/Quit.pressed.connect(get_tree().quit)          # Save is a button of its own; Main does it
	_apply()

## Looking at dug soil with more than one kind of seed in the bag: the key of the bicycle bell takes the next kind.
func chooses_seed() -> bool: return player.bike == null and player.aim and player.aim.has_method("chooses") and player.aim.chooses()

## What the key of the bicycle bell does on foot, in one word: the next seed, turn what you hold, take up what stands there. "" for nothing.
func other() -> String:
	if player.bike: return ""
	if Decor.held: return Home.data.words.turn if Home.thing(Decor.held).on not in ["wall", "paint"] else ""
	return Home.data.words.move if player.aim is Decor.Piece else "Seeds" if chooses_seed() else ""

## What Use does with the thing you hold: Put down, Hang up or Paint.
func put_word() -> String: return Home.data.words[{"wall": "hang", "paint": "paint"}.get(Home.thing(Decor.held).on, "put")]

func _on_aim(thing: Interactable, prompt: String) -> void:
	var words: Dictionary = Home.data.words; var said := []; var second := other()
	if Decor.held: said = [("{use} " if Decor.fits else "{-use} ") + put_word(), "{jump} " + words.away]
	elif prompt: said = [("{use} " if Story.acts(thing) and not Touch.on else "") + prompt]
	if second and not Touch.on: said.insert(mini(1, said.size()), "{bell} " + (second if not chooses_seed() else Bed.FARM.prompts.other))
	$Hud/Hold.visible = Decor.held != ""; $Talk.offset_bottom = -190.0 if Decor.held else -70.0; $Hud/Hold/Keys.visible = not Touch.on          # there the round buttons say it. Who speaks meanwhile speaks above the bar
	if Decor.held: $Hud/Hold/Name.text = Home.title(Decor.held); $Hud/Hold/Keys.text = "      ".join(said); $Hud/Guide/Hint.text = ""
	$Hud/Prompt.text = "" if Decor.held else "      ".join(said)

func _set_mode(value: String) -> void:
	if value == "play" and Story.talk: value = "talk"          # somebody began to speak behind the menu, the notebook or a game
	var held := mode == "menu" and player and player.frozen; mode = value
	hud()
	$Hud/Dot.visible = value == "play"
	$Book.visible = value == "book"; $Photos.visible = value not in ["book", "menu"]
	if value != "book": see("")
	$Letter.visible = value == "letter"
	$Menu.visible = value == "menu"
	get_tree().paused = value == "menu"
	if player and value != "menu": player.frozen = value != "play" or held          # a pause does not let you out of a scene
	Settings.rest(value in ["book", "letter", "menu"])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value in ["menu", "book"] else Input.MOUSE_MODE_HIDDEN if value == "paint" else Input.MOUSE_MODE_CAPTURED
	if value == "menu":
		$Menu/Options.visible = false; $Menu/Today.visible = true; $Menu/Buttons/Save.text = "Save"; _fill_today()
		$Menu/Buttons/Resume.grab_focus()
	if value == "book": _fill_book()

## The words make room for the camera.
func hud() -> void: $Hud.visible = mode in ["play", "talk"] and not $Photos.up

func _input(event: InputEvent) -> void:
	KeyLine.heard(event, get_tree())
	if event.is_echo(): return
	if event.is_action_pressed("pause"):
		match mode:
			"play", "game" when $Photos.state == Photos.UP: $Photos.lower()
			"play", "talk", "game": _before = mode; mode = "menu"
			"menu": mode = _before
			"book" when _large: see("")
			"book": mode = "play"
	elif event.is_action_pressed("notebook") and (mode == "book" or mode == "play" and not player.frozen):
		if $Photos.up and Photos.newest(): _page = PHOTOS
		mode = "play" if mode == "book" else "book"
		Sound.play("notebook")
	elif event.is_action_pressed("camera") and mode in ["play", "game"]: $Photos.press()
	elif $Photos.up and mode == "play" and event.is_action_pressed("use"): $Photos.shoot()
	elif mode == "book" and event.is_action_pressed("bell"): turn_page()
	elif _large and event.is_action_pressed("use"): Photos.open(_large)
	elif _large and event.is_action_pressed("jump"): forget()
	elif mode == "book" and _page == 0 and event.is_action_pressed("jump"): show_things()
	elif mode == "play" and event.is_action_pressed("bell") and other():
		if Decor.held: Decor.me.turn()
		elif player.aim is Decor.Piece: Decor.me.move(player.aim)
		else: Bed.other_seed(); Sound.play("paper")
	elif event.is_action_pressed("minimap") and mode == "play":
		Settings.put("minimap", not Settings.values.minimap, get_tree()); _apply(); Sound.play("tick")
	elif mode == "book" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION: tap_book(event.position)
	elif mode == "letter" and _since > 1.0 and event.is_action_pressed("use"):
		Sound.play("page"); closed.emit()
	elif mode == "talk" and event.is_action_pressed("use"): _next()
	elif mode == "talk" and answers.get_child_count() and (event.is_action_pressed("forward") or event.is_action_pressed("back")):
		_choose(_chosen + (1 if event.is_action_pressed("back") else -1)); Sound.play("tick")
	else: return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_since += delta
	if mode == "talk" and line.visible_ratio < 1.0:
		line.visible_ratio += delta * 55.0 / maxf(line.text.length(), 1.0)
	if player == null or mode not in ["play", "talk", "book"]: return
	var at := player.rig.global_position
	var here := Vector2(at.x, at.z) / Ground.SIZE + Vector2(0.5, 0.5)
	$Hud/Minimap.material.set_shader_parameter("middle", here)
	$Hud/Minimap.material.set_shader_parameter("turn", -player.rig.rotation.y)
	_explore(here)

# ---- talking

func _on_talk(talk: Dictionary) -> void:
	$Talk.visible = not talk.is_empty()
	if talk.is_empty():
		if mode == "talk": mode = "play"
		return
	if mode in ["play", "book"]: mode = "talk"
	_lines = talk.lines.duplicate()
	_show_line()

## Somebody calls out as you pass. You do not have to stop.
func call_out(who: String, words: String) -> void:
	if mode not in ["play", "game"]: return
	_lines = []
	$Talk.visible = true
	_write([who, words])
	line.visible_ratio = 1.0
	await get_tree().create_timer(5.0).timeout
	if Story.talk.is_empty() and line.text == words: $Talk.visible = false

## Beside the board on a phone who speaks stands in a column this wide at the left, below 0 at the right. 0: in the middle below.
func speak_aside(column: float) -> void:
	aside = column; var edge: float = $Hud.offset_left + 30.0          # nothing behind the camera hole, whichever way the phone lies
	$Talk.anchor_left = 0.5 - 0.5 * signf(column); $Talk.anchor_right = $Talk.anchor_left
	$Talk.offset_left = minf(column, edge) if column else -760.0; $Talk.offset_right = maxf(column, -edge) if column else 760.0

func _show_line() -> void:
	var said: Array = _lines.pop_front(); _write(said); get_tree().call_group("villagers", "speaks", said[0])
	if _lines.is_empty() and "choose" in Story.talk:
		var shop: bool = Story.talk.choose.any(func(one: Dictionary) -> bool: return "price" in one or "item" in one); var row := 860.0 if Touch.on else 680.0
		answers.custom_minimum_size.x = row if shop else 0.0; answers.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if shop else Control.SIZE_FILL
		for answer: Dictionary in Story.talk.choose:
			var label := KeyLine.new(); label.custom_minimum_size.x = $Talk.size.x * 0.6; label.size_flags_horizontal = Control.SIZE_EXPAND_FILL          # one below the other
			if shop:          # what it is at the left, what it costs at the right; the ways to other shelves and out stand two and two below
				label.fills = true; label.price = answer.get("price", 0); label.picture = picture(answer.get("item", "")); label.centre = not (label.price or label.picture); label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				label.custom_minimum_size = Vector2(row / 2.0 - 10.0 if label.centre else row, 0.0 if Touch.on else 64.0)
			label.label_settings = $Hud/Prompt.label_settings; label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.set_meta("text", answer.text)
			if Touch.on or shop: label.ribbon = $Hud/Hold/Keys.ribbon          # a button of its own for every finger
			answers.add_child(label)
		_choose(0)

func _write(said: Array) -> void:
	Sound.speak(said[0])
	$Talk/Speaker.text = Story.names.get(said[0], "")
	line.text = said[1]
	line.modulate = Color(0.86, 0.84, 0.95) if said[0] == "note" else Color.WHITE
	line.visible_ratio = 0.0
	_since = 0.0
	for old in answers.get_children(): answers.remove_child(old); old.queue_free()

func _choose(i: int) -> void:
	_chosen = wrapi(i, 0, answers.get_child_count())
	for n in answers.get_child_count():
		var label: KeyLine = answers.get_child(n)
		label.text = ("{use} " if n == _chosen and not Touch.on else "") + label.get_meta("text")
		label.modulate = Color.WHITE if Touch.on else Color(1.0, 0.86, 0.5) if n == _chosen else Color(1, 1, 1, 0.75)          # fingers choose for themselves

func _next() -> void:
	if _since < 0.15: return
	if line.visible_ratio < 1.0: line.visible_ratio = 1.0
	elif _lines.size(): _show_line()
	else:
		if answers.get_child_count(): Sound.play("press")
		Story.finish_talk(_chosen if answers.get_child_count() else -1)

# ---- notebook, map, small notes

func _on_step(step: Dictionary) -> void:
	$Hud/Goal.text = step.today
	var tween := create_tween()
	tween.tween_property($Hud/Goal, "modulate:a", 1.0, 1.2).set_delay(1.0)
	tween.tween_property($Hud/Goal, "modulate:a", 0.85 if Touch.on else 0.65, 2.5).set_delay(9.0)          # a phone is held in the sun

## The card beside the pause: where you are in the story and in the year.
func _fill_today() -> void:
	var rows := $Menu/Today/Rows; rows.get_node("Chapter").text = Story.step.chapter; rows.get_node("Goal").text = Story.step.today
	rows.get_node("Lamps/Bar").value = Game.lamps.size(); rows.get_node("Lamps/Words").text = "%d of 108 lamps" % Game.lamps.size()
	rows.get_node("When/Words").text = "Day %d,  %s,  %d:%02d" % [Game.day, Farm.data.words["is"][Farm.season()], int(Game.hour), int(fmod(Game.hour, 1.0) * 60.0)]

func _fill_book() -> void:
	var step := Story.step
	$Book/Page/Chapter.text = step.chapter
	$Book/Page/Left/Goals.text = "%s\n\nToday\n%s\n\nI wonder\n%s" % [step.big, step.today, step.wonder]
	var wishes := _wishes(); var left: Control = $Book/Page/Left; var room: float = $Book/Page/Lamps.position.y - left.position.y - 14.0 - _high(left.get_node("Goals"))
	for n: int in [2, 1, 0]:          # as many of them as there is room for above the lamps
		var rest := wishes.size() - n
		$Book/Page/Left/Wishes.text = "\n".join(["Somebody could use a hand"] + wishes.slice(0, n).map(func(ask: Dictionary) -> String: return ask.today + ".") + (["%d %s: the dots on the map." % [rest, "more" if n else "places" if rest > 1 else "place"]] if rest > 0 else [])) if wishes else ""
		if _high($Book/Page/Left/Wishes) < room: break
	$Book/Page/Map/Marks.queue_redraw(); _name_button()
	$Book/Page/Lamps.text = "%d of 108 lamps" % Game.lamps.size()
	var bag := _bag(func(item: String) -> bool: return not (Game.has_flag("has_seeds") and _farms(item)), 9)
	$Book/Page/Bag.text = bag if bag else "In my bag: nothing but the letter"
	var called := Story.cat_names()
	$Book/Page/Names.text = "The cat is called " + ", ".join(called) if called else ""
	var at := player.rig.global_position
	_pin($Book/Page/Map/You, Vector2(at.x, at.z))
	$Book/Page/Map/You.rotation = -player.rig.rotation.y
	$Hud/Guide.look()
	var goal: Vector3 = $Hud/Guide.goal
	$Book/Page/Map/Goal.visible = goal != Vector3.INF
	if goal != Vector3.INF:
		var cross: Control = $Book/Page/Map/Goal; _pin(cross, Vector2(goal.x, goal.z))
		for pin: Array in pins().values(): cross.position = Guide.apart(cross.position + cross.size / 2.0, pin[1], 36.0) - cross.size / 2.0
	$Book/Page/Note.text = _map["hint_touch" if Touch.on else "hint"]
	_show_page(_page)

const PAGE_OF := {0: "map", 1: "farm", 2: "makes", 3: "house", 4: "photos"}
const PHOTOS := 4                  ## the first page of the album; the older pictures follow on 5, 6 ...
## The map; the house, once you live in it; the farm and what one can make, once you have seeds; your pictures, once there is one.
func _pages() -> Array: return [0] + ([3] if Game.has_flag("room_living") else []) + ([1, 2] if Game.has_flag("has_seeds") else []) + range(PHOTOS, PHOTOS + ceili(Photos.newest().size() / float(Photos.PAGE)))
func _after(page: int, by := 1) -> int: return _pages()[wrapi(_pages().find(page) + by, 0, _pages().size())]

func turn_page(by := 1) -> void:
	if _large: see(Photos.newest()[wrapi(Photos.newest().find(_large) + by, 0, Photos.newest().size())])
	elif _pages().size() > 1: show_page(_after(_page, by))
func show_page(page: int) -> void: _show_page(page); Sound.play("page")

var _page := 0
func _show_page(page: int) -> void:
	_page = page if page in _pages() else 0; page = _page; see("")
	for part: Control in $Book/Page.get_children(): part.visible = _pages().size() > 1 and (not Touch.on or page >= PHOTOS and _after(page) > page) if part.name == "Turn" else part.name == "Photos" if page >= PHOTOS else part.name == "Farm" if page else str(part.name) not in ["Farm", "Photos"]
	if page >= PHOTOS: _fill_photos()
	elif page == 3: _fill_house()
	elif page: _fill_farm()
	$Book/Page/Turn.text = ("{tap} %s" if Touch.on else "{bell} %s") % Home.data.words.pages[PAGE_OF.get(_after(page), "older")]

## Room by room: what lies on it, what is broken, and where the material is.
func _fill_house() -> void:
	var words: Dictionary = Home.data.words; var head := "[font_size=38]%s[/font_size]\n"; var cell := "[cell padding=0,0,26,0]%s[/cell]"; var pale := "[color=#7a5c48]%s[/color]"; var rows := ""
	for title: String in words.head: rows += cell % (pale % title)
	for room: String in Home.data.rooms:
		var left := Home.left(room); var done := Game.has_flag("whole_" + room)
		rows += cell % Home.data.rooms[room].name + "".join([left.clear, left.sweep, left.mend].map(func(n: int) -> String: return cell % ("-" if n == 0 else str(n)))) + cell % (words.is_whole if done else "")
	$Book/Page/Farm/Left.text = head % words.page + "[font_size=28][table=5]" + rows + "[/table][/font_size]"
	var stock := ""
	for what: String in words.stock: stock += "[cell padding=0,0,16,8]%s[/cell][cell]%s: %s\n%s[/cell]" % [_small(what, 60), words.stock[what][0], Game.count(what) if Game.count(what) else words.none, pale % words.stock[what][1]]
	$Book/Page/Farm/Right.text = head % words.needs + "[font_size=28][table=2]" + stock + "[/table][/font_size]\n\n" + head % words.yours + "[font_size=28]" + words.chest_page + "[/font_size]"

## The newest pictures, as if somebody had laid them there. A tap opens one in the viewer of the phone or computer.
func _fill_photos() -> void:
	var words: Dictionary = Home.data.words; var cards := $Book/Page/Photos/Cards; var all := Photos.newest().slice((_page - PHOTOS) * Photos.PAGE, (_page - PHOTOS + 1) * Photos.PAGE)
	for old in cards.get_children(): cards.remove_child(old); old.queue_free()
	for file: String in all:
		var image := Photos.small(file); if image == null: continue
		var i := cards.get_child_count(); var card := Photos.card(image, Photos.words(file)); card.set_meta("file", file); cards.add_child(card)
		card.position = Vector2(i % 4 * 340, i / 4 * 256); card.rotation = 0.022 * sin(i * 2.4 + 1.0)
	$Book/Page/Photos/Title.text = words.pages.photos; $Book/Page/Photos/Note.text = words["photos_touch" if Touch.on else "photos_keys"] if all.any(Photos.shared) else ""

var _large := ""                   ## the picture you look at, as large as the glass. "": none
var sure := false                  ## Delete was pressed once
## Shows one picture as large as the glass, or with "" the album again.
func see(file: String) -> void:
	if file: Sound.play("paper"); var image := Image.load_from_file(Photos.album + file); $Book/Large/Picture.texture = ImageTexture.create_from_image(image) if image else null
	_large = file; sure = false; $Book/Large.visible = file != ""; $Book/Page.visible = file == ""; $Book/Large/Words.text = Photos.words(file); $Book/Large/Keys.text = "" if Touch.on else Home.data.words.picture_keys

## The first time it asks, the second time the picture is gone from the album.
func forget() -> void:
	if not sure: sure = true; $Book/Large/Keys.text = "" if Touch.on else Home.data.words.picture_sure; return
	Photos.forget(_large); Sound.play("paper"); _show_page(_page if _page in _pages() else _page - 1 if _page > PHOTOS else 0)

## How high its words stand, also before the page is open.
func _high(words: Label) -> float:
	var look := words.label_settings; var line_ := look.font.get_height(look.font_size)
	return look.font.get_multiline_string_size(words.text, 0, words.custom_minimum_size.x, look.font_size).y / line_ * (line_ + look.line_spacing)

## The small picture of a thing one can carry, buy or make (tools/items.py), or null.
static func picture(item: String) -> Texture2D: return load(PICTURES % item) if ResourceLoader.exists(PICTURES % item) else null
func _small(item: String, side := 44) -> String: return "[img width=%d height=%d align=center,center]%s[/img]" % [side, side, PICTURES % item]

## What is in the bag, as pictures with a number. A full bag does not run off the page.
func _bag(which: Callable, most: int) -> String:
	var all := Game.items.keys().filter(func(item: String) -> bool: return Game.items[item] > 0 and not item.begins_with("decor_") and which.call(item))
	return "   ".join(all.slice(0, most).map(func(item: String) -> String: return "%s %d" % [_small(item, 52), Game.items[item]])) + (_map.more % (all.size() - most) if all.size() > most else "")

func _farms(item: String) -> bool: return item.begins_with("seed_") or item in Market.goods.sell or item in Farm.data.animals or item in ["compost", "hay"]

func _fill_farm() -> void:
	var words: Dictionary = Farm.data.words; var crops: Dictionary = Farm.data.crops; var head := "[font_size=38]%s[/font_size]\n"; var cell := "[cell padding=0,0,9,0]%s[/cell]"; var pale := "[color=#7a5c48]%s[/color]"
	if _page == 1:
		var next := Story.asks.filter(func(ask: Dictionary) -> bool: return ask.has("farm") and Story.is_open(ask)).slice(0, 3).map(func(ask: Dictionary) -> String: return "• %s." % ask.today)
		var beasts := []
		for kind: String in Farm.data.animals: for n in range(1, Game.count(kind) + 1):
			var love: int = Game.flags.get("pet_%s_%d" % [kind, n], {}).get("love", 0)
			beasts.append(_small(kind, 48) + " " + words.fond % [Farm.data.animals[kind].names[n - 1], words.love[0 if love < 1 else 1 if love < 8 else 2 if love < 20 else 3]])
		$Book/Page/Farm/Left.text = head % words.page + words.now % [words["is"][Farm.season()]] + "\n" + " ".join(crops.keys().filter(Farm.grows_now).map(func(crop: String) -> String: return _small(crop, 56))) + ("\n\n" + head % words.next + "\n".join(next) if next else "") \
			+ "\n\n" + head % words.animals + ("\n".join(beasts) if beasts else words.nobody) + "\n\n" + words.earned % Game.flags.get("earned", 0)
		var bag := _bag(func(item: String) -> bool: return _farms(item) and item not in Farm.data.animals, 11)
		var rows := "".join(words.head.map(func(title: String) -> String: return cell % (pale % title)))
		for crop: String in crops:          # what does not grow now stands back
			var ink := "%s" if Farm.grows_now(crop) else "[color=#a58a70]%s[/color]"
			for it: Variant in [_small(crop, 42) + " " + ink % crops[crop].many, ink % ", ".join(crops[crop].seasons.map(func(s: String) -> String: return words.seasons[s])), ink % int(crops[crop].days), ink % Farm.worth(crop)]: rows += cell % it
		$Book/Page/Farm/Right.text = head % words.kinds + "[font_size=27][table=4]" + rows + "[/table]\n[/font_size]\n" + head % words.bag + "[font_size=27]%s[/font_size]" % (bag if bag else words.bag_empty)
	else:
		var sides := ["", ""]
		for place: String in Farm.data.makers:
			var side := int(place in ["needles", "hearth"]); sides[side] += head % (Farm.data.makers[place].name.capitalize() + ("" if Farm.owns(place) else "  [font_size=27]%s[/font_size]" % (pale % words.buy))) + "[table=2]"
			for what: String in Farm.data.makes: if Farm.data.makes[what].maker == place: sides[side] += "[cell padding=0,0,14,6]%s[/cell][cell]%s, %d\n%s[/cell]" % [_small(what, 64), Market.goods.sell[what].one, Farm.worth(what), "  ".join(Farm.data.makes[what].of.keys().map(func(part: String) -> String: return pale % str(int(Farm.data.makes[what].of[part])) + " " + _small(part, 36)))]
			sides[side] += "[/table]\n\n"
		$Book/Page/Farm/Left.text = sides[0]; $Book/Page/Farm/Right.text = sides[1]

## What people would like, the nearest first.
func _wishes() -> Array:
	var open: Array = Story.asks.filter(func(ask: Dictionary) -> bool: return not ask.has("farm") and Story.is_open(ask)); var at := player.rig.global_position
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return at.distance_to(place(a.at)) < at.distance_to(place(b.at)))
	return open

## On the map: a dot for every wish, and once Kanchha has marked them a ring for every lamp that is still dark.
func _mark() -> void:
	var marks: Control = $Book/Page/Map/Marks; var ink := Color(0.45, 0.16, 0.09)
	for ask: Dictionary in _wishes(): var at := place(ask.at); marks.draw_circle(_on_map(Vector2(at.x, at.z)), 5.0, ink, true, -1.0, true)
	for at: Vector3 in _dark_lamps(): marks.draw_circle(_on_map(Vector2(at.x, at.z)), 7.0, ink, false, 2.5, true)
	var doable := things()
	for thing: Dictionary in doable:
		marks.draw_line(_on_map(thing.spot), thing.drawn, Color(ink, 0.5), 2.0, true)
		Guide.draw_pin(marks, thing.drawn, thing.picture, WIDE, _marked(thing.spot), not thing.open)
	var all := pins(); for pin: String in all: Guide.draw_pin(marks, all[pin][1], Guide.PINS[pin], 22.0, _marked(all[pin][0]))
	if Game.flags.get("mark") and not all.values().any(func(pin: Array) -> bool: return _marked(pin[0])) and not doable.any(func(thing: Dictionary) -> bool: return _marked(thing.spot)): Guide.draw_mark(marks, _on_map(Vector2(Game.flags.mark[0], Game.flags.mark[1])))

## What you always find on the map: [where it is, where it is drawn]. A bicycle at home stands beside the house, and one near you beside you.
func pins() -> Dictionary:
	var home := place("tara_ghar"); var all := {"home": [Vector2(home.x, home.z)]}
	if is_instance_valid(Bike.me) and player.bike == null: all.bike = [Vector2(Bike.me.global_position.x, Bike.me.global_position.z)]
	for pin: Array in all.values(): pin.append(_on_map(pin[0]))
	if "bike" in all: all.bike[1] = Guide.apart(Guide.apart(all.bike[1], _on_map(Vector2(player.global_position.x, player.global_position.z)), 40.0), all.home[1], 50.0)
	return all

const WIDE := 15.0          ## half of a picture of something to do

## What one can do in the valley (data/map.json), with the place, where its picture is drawn, and whether the story has opened it. Empty while they are hidden.
## In the village they would lie on each other and on the dots: they move aside, and a thin line shows where they belong.
func things() -> Array:
	if not Settings.values.things: return []
	var others := []; for pin: Array in pins().values(): others.append([pin[1], 22.0 + WIDE + 6.0])
	for at: Vector3 in _wishes().map(func(ask: Dictionary) -> Vector3: return place(ask.at)) + _dark_lamps(): others.append([_on_map(Vector2(at.x, at.z)), WIDE + 9.0])
	for sign_: Control in [$Book/Page/Map/You, $Book/Page/Map/Goal]: if sign_.visible: others.append([sign_.position + sign_.size / 2.0, WIDE + 16.0])
	var all := []
	for row: Dictionary in _map.things:
		var at := place(row.at); var spot := Vector2(row.spot[0], row.spot[1]) if "spot" in row else Vector2(at.x, at.z); var from := _on_map(spot); var free := from
		for i in 400:          # round and round, always a little further out, to the first free spot
			free = from + Vector2.from_angle(i * 2.4) * 2.6 * sqrt(i)
			if others.all(func(other: Array) -> bool: return free.distance_to(other[0]) >= other[1]): break
		others.append([free, WIDE * 2.0 + 7.0])
		all.append({"spot": spot, "drawn": free, "picture": _pictures[row.icon], "open": row.when.all(Story.holds), "words": row.words})
	return all

func show_things() -> void:
	Settings.put("things", not Settings.values.things, get_tree()); Sound.play("page"); _name_button(); $Book/Page/Map/Marks.queue_redraw()

func _name_button() -> void: $Book/Page/Things.text = ("{tap} " if Touch.on else "{jump} ") + _map["hide" if Settings.values.things else "show"]

func _marked(at: Vector2) -> bool: return Game.flags.get("mark", []) != [] and Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(at) < 3.0

## The first tap sends the star there. The second brings you together, unless you are near already or in the middle of something.
func _tap_pin(pin: String, at: Vector2) -> void:
	var far := func(to: Vector2) -> String: return Guide.metres(maxf(to.distance_to(Vector2(player.global_position.x, player.global_position.z)), 10.0))
	var comes := _free(at) and (pin == "bike" or Game.has_flag("stove_lit"))
	if not _marked(at): Game.flags.mark = [at.x, at.y]; $Book/Page/Note.text = _map[pin] % far.call(at) + (" " + _map[pin + ("_touch" if Touch.on else "_click")] if comes else "")
	elif not comes: Game.flags.erase("mark"); $Book/Page/Note.text = _map.gone
	else:
		asked.emit(pin)
		if pin == "bike": $Book/Page/Note.text = _map.brought % far.call(pins().bike[0])

func _free(at: Vector2) -> bool: return at.distance_to(Vector2(player.global_position.x, player.global_position.z)) > 25.0 and not Moments._busy and player.seat == null
## The second tap takes you to a place where you have been, as it takes you home.
func _can_go(at: Vector2) -> bool: return Game.has_flag("stove_lit") and _free(at) and stood(at) != Vector3.INF
## Where you stood when you first came to this place; at a house you have seen, the road before it. INF: you do not know it.
func stood(at: Vector2) -> Vector3:
	for id: String in _map.names:
		var here := place(id); if Vector2(here.x, here.z).distance_to(at) > 1.0: continue
		var been: Variant = Game.flags.get("been_" + id)
		if been is Array: return Vector3(been[0], been[1], been[2])
		if id not in Ground.world.places and _known(at): return Ways.net.get_point_position(Ways.net.get_closest_point(here))
	return Vector3.INF

## Every spot on the map that has something to say, and its words.
func _spots() -> Dictionary:
	var spots := {}
	for id: String in _map.names: var at := place(id); spots[Vector2(at.x, at.z)] = _map.names[id] if _known(Vector2(at.x, at.z)) or id not in Ground.world.places or id in ["tara_ghar", "market", "temple", "chautari"] else _map.blank
	for ask: Dictionary in _wishes(): var at := place(ask.at); spots[Vector2(at.x, at.z)] = "%s (%s)" % [_map.names.get(ask.at, _map.open), ask.today]
	for at: Vector3 in _dark_lamps(): spots[Vector2(at.x, at.z)] = _map.lamp
	return spots

func _known(at: Vector2) -> bool: return _seen.get_pixelv(Vector2i(((at / Ground.SIZE + Vector2(0.5, 0.5)) * 64.0).clampf(0.0, 63.0))).r > 0.4

## The dark lamps outside your house, once Kanchha has marked them.
func _dark_lamps() -> Array:
	if not Game.has_flag("told_kanchha"): return []
	return JSON.parse_string(FileAccess.get_file_as_string(DARK)).filter(func(lamp: Array) -> bool: return int(lamp[0]) not in Game.lamps).map(func(lamp: Array) -> Vector3: return Vector3(lamp[1], lamp[2], lamp[3]))

## The nearest wish or marked lamp, when the day has no goal with a place of its own.
func nearest_open() -> Vector3:
	var best := Vector3.INF; var from := player.global_position
	for at: Vector3 in _wishes().slice(0, 1).map(func(ask: Dictionary) -> Vector3: return place(ask.at)) + _dark_lamps():
		if from.distance_squared_to(at) < from.distance_squared_to(best): best = at
	return best

## A click or a tap on the open notebook: on the map it sets your own mark or takes it away, beside the page it closes the book.
## ponytail: a controller has no pointer, so it cannot set marks. Give it one if somebody misses it.
func tap_book(at: Vector2) -> void:
	if _large: see(""); return
	var map: Control = $Book/Page/Map
	if $Book/Page/Turn.visible and turn_room().has_point(at): turn_page(); return
	if $Book/Page/Things.visible and things_room().has_point(at): show_things(); return
	if _page >= PHOTOS: for card: Control in $Book/Page/Photos/Cards.get_children(): if card.get_global_rect().has_point(at): see(card.get_meta("file")); return
	if _page or not map.get_global_rect().has_point(at):
		if Touch.on or not $Book/Page.get_global_rect().has_point(at): mode = "play"; Sound.play("notebook")
		return
	var here := map.get_global_transform().affine_inverse() * at; var reach := 45.0 if Touch.on else 16.0; var old: Array = Game.flags.get("mark", []); var all := pins()
	var pin: String = all.keys().reduce(func(a: String, b: String) -> String: return a if here.distance_to(all[a][1]) < here.distance_to(all[b][1]) else b)
	if here.distance_to(all[pin][1]) < (34.0 if Touch.on else 24.0): _tap_pin(pin, all[pin][0])
	elif _tap_thing(here): pass
	else:
		var spot := (here / map.size - Vector2(0.5, 0.5)) * Ground.SIZE * 0.86
		var words: String = _map.open if _known(spot) else _map.blank; var near := reach; var spots := _spots(); var was := Vector2(old[0], old[1]) if old else Vector2.INF
		if old and was not in spots: spots[was] = ""
		for other: Vector2 in spots:
			if here.distance_to(_on_map(other)) < near: near = here.distance_to(_on_map(other)); spot = other; words = spots[other]
		if old and spot.distance_to(was) < 1.0:
			if _can_go(spot): asked.emit("place")
			else: Game.flags.erase("mark"); $Book/Page/Note.text = _map.gone
		else:
			Game.flags.mark = [spot.x, spot.y]
			$Book/Page/Note.text = _map.mark % [words, Guide.metres(spot.distance_to(Vector2(player.global_position.x, player.global_position.z)))] + (" " + _map["place_touch" if Touch.on else "place_click"] if _can_go(spot) else "")
	Sound.play("paper"); $Book/Page/Map/Marks.queue_redraw()

static func place(id: String) -> Vector3:
	if id in Ground.world.places:
		var p: Array = Ground.world.places[id]
		return Vector3(p[0], p[1], p[2])
	for home: Dictionary in Ground.world.homes:
		if home.id == id: return Vector3(home.x, home.y, home.z)
	return Vector3.ZERO

## A finger needs more room than an arrow.
func turn_room() -> Rect2: return $Book/Page/Turn.get_global_rect().grow(36.0 if Touch.on else 16.0)

func things_room() -> Rect2: return $Book/Page/Things.get_global_rect().grow(36.0 if Touch.on else 8.0)

## The star goes there, and the line above the map says what it is. A second tap takes you there if it is open and you have been there, or else the mark away.
func _tap_thing(here: Vector2) -> bool:
	var near := things().filter(func(thing: Dictionary) -> bool: return here.distance_to(thing.drawn) < (30.0 if Touch.on else 19.0))
	if near.is_empty(): return false
	var thing: Dictionary = near.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if here.distance_to(a.drawn) < here.distance_to(b.drawn) else b)
	if _marked(thing.spot):
		if thing.open and _can_go(thing.spot): asked.emit("place")
		else: Game.flags.erase("mark"); $Book/Page/Note.text = _map.gone
	else:
		Game.flags.mark = [thing.spot.x, thing.spot.y]; var far: float = thing.spot.distance_to(Vector2(player.global_position.x, player.global_position.z))
		$Book/Page/Note.text = _map.later % thing.words if not thing.open else "%s. %s" % [thing.words, _map["place_touch" if Touch.on else "place_click"]] if _can_go(thing.spot) else _map.do % [thing.words, Guide.metres(maxf(far, 10.0))]
	return true

func _pin(pin: Control, at: Vector2) -> void:
	pin.pivot_offset = pin.size / 2.0
	pin.position = _on_map(at) - pin.size / 2.0

func _on_map(at: Vector2) -> Vector2: return (at / (Ground.SIZE * 0.86) + Vector2(0.5, 0.5)) * $Book/Page/Map.size

func _explore(here: Vector2) -> void:
	var c := Vector2i(here * 64.0)
	if _seen.get_pixelv(c.clampi(0, 63)).r > 0.98: return
	for y in range(-4, 5): for x in range(-4, 5):
		var p := c + Vector2i(x, y)
		if Rect2i(0, 0, 64, 64).has_point(p):
			_seen.set_pixelv(p, Color(maxf(_seen.get_pixelv(p).r, clampf(1.35 - Vector2(x, y).length() * 0.3, 0.0, 1.0)), 0, 0))
	_seen_texture.update(_seen)
	Game.flags["seen"] = _seen.get_data()

func _load_seen() -> void:
	_had = Game.items.duplicate()          # what is in the bag already is not news
	if Game.flags.get("seen") is PackedByteArray and Game.flags.seen.size() == 64 * 64:
		_seen = Image.create_from_data(64, 64, false, Image.FORMAT_L8, Game.flags.seen)
	else: _seen.fill(Color.BLACK)
	_seen_texture.update(_seen)

func _nice(item: String, amount: int) -> String:
	if item.begins_with("decor_"): return Home.thing(item.trim_prefix("decor_")).name
	if item == "compost": return "handful of compost" if amount == 1 else "handfuls of compost"
	if item == "hay": return "armful of hay" if amount == 1 else "armfuls of hay"
	if item.begins_with("seed_"): return item.trim_prefix("seed_") + (" seeds" if amount > 1 else " seed")
	if item in Market.goods.sell: return Market.goods.sell[item].one if amount == 1 else Market.goods.sell[item].many
	var words: PackedStringArray = NICE.get(item, item).split("|")
	return words[0 if amount == 1 else words.size() - 1]

var _had := {}
func _on_item(item: String, count: int) -> void:
	var change: int = count - _had.get(item, 0)
	_had[item] = count
	if change > 0 and item != "rupees": Sound.play("got")          # coins have a sound of their own
	if change and mode != "menu" and item != "decor_" + Decor.held and (change > 0 or not item.begins_with("seed_")): toast("%+d %s" % [change, _nice(item, absi(change))], item)

## Many lamps may be lit in one night: they are counted once.
func _count_lamps(_id: int) -> void:
	if _counting: return
	_counting = true; await get_tree().process_frame; _counting = false
	toast("Lamp %d of 108" % Game.lamps.size())

func toast(text: String, item := "") -> void:
	var label := Label.new(); var note := HBoxContainer.new(); note.alignment = BoxContainer.ALIGNMENT_END; note.mouse_filter = Control.MOUSE_FILTER_IGNORE; note.add_child(label)
	label.text = text
	label.label_settings = $Hud/Goal.label_settings
	if picture(item):
		var small := TextureRect.new(); small.texture = picture(item); small.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; small.custom_minimum_size = Vector2.ONE * 56.0; small.mouse_filter = Control.MOUSE_FILTER_IGNORE; note.add_child(small)
	$Hud/Toasts.add_child(note)
	if $Hud/Toasts.get_child_count() > 9: $Hud/Toasts.get_child(0).free()
	var tween := note.create_tween()
	tween.tween_property(note, "modulate:a", 0.0, 1.0).set_delay(3.0)
	tween.tween_callback(note.queue_free)

## A small word with a star that comes and goes: what you have done is written down.
func saved() -> void:
	var word: Control = $Hud/Saved; if _said_saved: _said_saved.kill()
	_said_saved = create_tween(); _said_saved.tween_property(word, "modulate:a", 0.85, 0.3); _said_saved.tween_property(word, "modulate:a", 0.0, 0.8).set_delay(1.3)

func fade(dark: float, seconds: float) -> void:
	await create_tween().tween_property($Fade, "color:a", dark, seconds).finished

@onready var _free_house: String = $Letter/Sheet/Words.text
## The letter of the beginning, or another one with words of its own.
func show_letter(words := "", then := "Go and see") -> void:
	mode = "letter"; Sound.play("paper")
	$Letter/Sheet/Words.text = words if words else _free_house; $Letter/Sheet/Words.label_settings.font_size = 36 if words else 44
	_since = 0.0
	$Letter.modulate.a = 0.0
	$Letter/Hint.text = ("Tap   " if Touch.on else "{use} ") + then
	move_child($Letter, -1)
	create_tween().tween_property($Letter, "modulate:a", 1.0, 1.5)

func _apply() -> void:
	$Hud/Minimap.visible = Settings.values.minimap
