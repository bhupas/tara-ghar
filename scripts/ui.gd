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
@onready var line: Label = $Talk/Card/Line
@onready var answers: HFlowContainer = $Talk/Answers
@onready var tablet: Tablet = $Tablet

var aside := 0.0          ## see speak_aside()
var mode := "dark": set = _set_mode ## play, talk, game (at the board), tablet, menu (the pause: the valley stands still), letter, dark
var _before := "play"               ## where the pause goes back to
var _lines: Array = []
var _chosen := 0
var _since := 0.0
var _seen := Image.create_empty(64, 64, false, Image.FORMAT_L8)
var _counting := false
var _said_saved: Tween
var _map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))

func _ready() -> void:
	$Hud/Prompt.text = ""; $Hud/Goal.modulate.a = 0.0; $Talk.visible = false
	$Talk.visibility_changed.connect(func() -> void: create_tween().tween_property($Shade, "modulate:a", float($Talk.visible and aside == 0.0), 0.35))
	Story.talk_changed.connect(_on_talk)
	Story.step_changed.connect(_on_step)
	Story.toast.connect(toast)
	Game.item_changed.connect(_on_item)
	Game.lamp_lit.connect(_count_lamps)
	$Talk/Card/Tag/More.draw.connect(func() -> void: $Talk/Card/Tag/More.draw_colored_polygon([Vector2(-4, 2), Vector2(24, 2), Vector2(10, 20)], Color(0.227, 0.071, 0.157)))
	$Hud/Saved.draw.connect(func() -> void: Guide.shape($Hud/Saved, Vector2(-24, $Hud/Saved.size.y / 2.0 - 2.0), 17.0))
	Game.loaded.connect(_load_seen)
	if player: player.aim_changed.connect(_on_aim)
	$Menu/Buttons/Resume.pressed.connect(func() -> void: mode = _before)
	$Menu/Buttons/Settings.pressed.connect(func() -> void: $Menu/Options.visible = not $Menu/Options.visible); $Menu/Options.shut.connect($Menu/Options.hide)
	$Menu/Buttons/Quit.pressed.connect(get_tree().quit)          # Save is a button of its own; Main does it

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
	if value == "play" and Story.talk: value = "talk"          # somebody began to speak behind the tablet or a game
	if mode == "tablet" and value == "menu" and player: player.frozen = false          # it was only the tablet that held you
	var held := mode == "menu" and player and player.frozen; mode = value
	hud()
	$Hud/Dot.visible = value == "play"
	$Letter.visible = value == "letter"
	get_tree().paused = value == "menu"
	if player and value != "menu": player.frozen = value != "play" or held          # a pause does not let you out of a scene
	Settings.rest(value in ["tablet", "letter", "menu"])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value in ["menu", "tablet"] else Input.MOUSE_MODE_HIDDEN if value == "paint" else Input.MOUSE_MODE_CAPTURED
	tablet.follow(value); $Menu.visible = value == "menu"
	if value == "menu": $Menu/Options.hide(); $Menu/Buttons/Save.text = "Save"; $Menu/Buttons/Resume/Under.text = Game.short({"day": Game.day, "lamps": Game.lamps}); $Menu/Buttons/Resume.grab_focus()

## The words make room for the camera, those of a small game too.
func hud() -> void: $Hud.visible = mode in ["play", "talk"] and not tablet.camera.up; get_tree().call_group("key_lines", "aside", tablet.camera.up)

func pause() -> void: _before = "play" if mode == "tablet" else mode; mode = "menu"

func _input(event: InputEvent) -> void:
	KeyLine.heard(event, get_tree())
	if event.is_echo(): return
	if event.is_action_pressed("pause"):
		match mode:
			"play", "game" when tablet.camera.up: tablet.camera.lower()
			"play", "talk", "game": pause()
			"menu":
				if $Menu/Options.visible: $Menu/Options.hide()
				else: mode = _before
			"tablet": if not tablet.back(): mode = "play"
	elif event.is_action_pressed("notebook") and (mode == "tablet" or mode == "play" and not player.frozen):
		Sound.play("switch")
		if mode == "tablet": mode = "play"
		else: tablet.open("map")
	elif event.is_action_pressed("camera") and (mode in ["play", "game"] or tablet.browses()): tablet.camera.press()
	elif tablet.camera.up and mode == "play" and event.is_action_pressed("use"): tablet.camera.shoot()
	elif tablet.camera.up and mode == "play" and event.is_action_pressed("bell") and Photos.newest(): tablet.open("gallery")
	elif mode == "tablet" and event.is_action_pressed("bell"): tablet.turn()
	elif mode == "play" and event.is_action_pressed("bell") and other():
		if Decor.held: Decor.me.turn()
		elif player.aim is Decor.Piece: Decor.me.move(player.aim)
		else: Bed.other_seed(); Sound.play("paper")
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
	$Talk/Card/Tag/More.visible = mode == "talk" and line.visible_ratio >= 1.0 and answers.get_child_count() == 0; $Talk/Card/Tag/More.position.y = $Talk/Card/Tag.size.y + 4.0 + 4.0 * sin(_since * 5.0)
	if player == null or mode not in ["play", "talk"] or tablet.camera.up: return
	var at := player.rig.global_position
	var here := Vector2(at.x, at.z) / Ground.SIZE + Vector2(0.5, 0.5)
	$Hud/Minimap/Glass/Sheet.look(Vector2(at.x, at.z), Guide.ZOOM, player.rig.rotation.y)
	_explore(here)

# ---- talking

func _on_talk(talk: Dictionary) -> void:
	$Talk.visible = not talk.is_empty()
	if talk.is_empty():
		if mode == "talk": mode = "play"
		return
	if mode in ["play", "tablet"]: mode = "talk"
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
	$Talk.offset_left = minf(column, edge) if column else -620.0; $Talk.offset_right = maxf(column, -edge) if column else 620.0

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
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.set_meta("text", answer.text)
			label.fills = true          # each a button of its own
			answers.add_child(label)
		_choose(0)

func _write(said: Array) -> void:
	Sound.speak(said[0])
	var who: Label = $Talk/Card/Tag/Speaker; who.text = Story.names.get(said[0], ""); who.visible = who.text != ""; who.size.x = 0.0
	line.text = said[1]
	line.visible_ratio = 0.0
	_since = 0.0
	for old in answers.get_children(): answers.remove_child(old); old.queue_free()

func _choose(i: int) -> void:
	_chosen = wrapi(i, 0, answers.get_child_count())
	for n in answers.get_child_count():
		var label: KeyLine = answers.get_child(n)
		label.text = ("{use} " if n == _chosen and not Touch.on else "") + label.get_meta("text")
		label.lit = n == _chosen and not Touch.on          # fingers choose for themselves

func _next() -> void:
	if _since < 0.15: return
	if line.visible_ratio < 1.0: line.visible_ratio = 1.0
	elif _lines.size(): _show_line()
	else:
		if answers.get_child_count(): Sound.play("press")
		Story.finish_talk(_chosen if answers.get_child_count() else -1)

# ---- what you know of the valley, small notes

func _on_step(step: Dictionary) -> void:
	$Hud/Goal.text = step.today
	var tween := create_tween()
	tween.tween_property($Hud/Goal, "modulate:a", 1.0, 1.2).set_delay(1.0)
	tween.tween_property($Hud/Goal, "modulate:a", 0.85 if Touch.on else 0.65, 2.5).set_delay(9.0)          # a phone is held in the sun

## The small picture of a thing one can carry, buy or make (tools/items.py), or null.
static func picture(item: String) -> Texture2D: return load(PICTURES % item) if ResourceLoader.exists(PICTURES % item) else null

## What people would like, the nearest first.
func _wishes() -> Array:
	var open: Array = Story.asks.filter(func(ask: Dictionary) -> bool: return not ask.has("farm") and Story.is_open(ask)); var at := player.rig.global_position
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return at.distance_to(place(a.at)) < at.distance_to(place(b.at)))
	return open

func _marked(at: Vector2) -> bool: return Game.flags.get("mark", []) != [] and Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(at) < 3.0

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

static func place(id: String) -> Vector3:
	if id in Ground.world.places:
		var p: Array = Ground.world.places[id]
		return Vector3(p[0], p[1], p[2])
	for home: Dictionary in Ground.world.homes:
		if home.id == id: return Vector3(home.x, home.y, home.z)
	return Vector3.ZERO

func _explore(here: Vector2) -> void:
	var c := Vector2i(here * 64.0)
	if _seen.get_pixelv(c.clampi(0, 63)).r > 0.98: return
	for y in range(-4, 5): for x in range(-4, 5):
		var p := c + Vector2i(x, y)
		if Rect2i(0, 0, 64, 64).has_point(p):
			_seen.set_pixelv(p, Color(maxf(_seen.get_pixelv(p).r, clampf(1.35 - Vector2(x, y).length() * 0.3, 0.0, 1.0)), 0, 0))
	Game.flags["seen"] = _seen.get_data()

func _load_seen() -> void:
	_had = Game.items.duplicate()          # what is in the bag already is not news
	if Game.flags.get("seen") is PackedByteArray and Game.flags.seen.size() == 64 * 64:
		_seen = Image.create_from_data(64, 64, false, Image.FORMAT_L8, Game.flags.seen)
	else: _seen.fill(Color.BLACK)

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
	var note := PanelContainer.new(); note.mouse_filter = Control.MOUSE_FILTER_IGNORE; note.size_flags_horizontal = Control.SIZE_SHRINK_END; note.add_theme_stylebox_override("panel", $Hud/Goal.get_theme_stylebox("normal"))
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14); note.add_child(row); if picture(item): Tablet.show_picture(row, picture(item), 48.0)
	var label := Label.new(); label.text = text; label.label_settings = $Hud/Goal.label_settings; row.add_child(label)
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
