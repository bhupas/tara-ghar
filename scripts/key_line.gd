class_name KeyLine extends Control
## A line of words with keys in it. "{use} Put down   {jump} Back" shows E and Space as the caps of keys, the round buttons of a controller,
## or the buttons on the glass, whatever was touched last (data/keys.json). Three spaces make a wide gap. {-use} is a key that does nothing just now, {anything else} a button with these words.
## {use:Keep} keep it: on the glass the round button is called Keep while the line stands there, and what begins with it needs no words in the line.

const PAPER := Color("#f6ead0")
const EDGE := Color("#a87c4f")
const INK := Color("#3a2318")
static var NAMES: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/keys.json"))
static var pad := false              ## a controller was touched last

@export var label_settings: LabelSettings
@export var centre := true
@export var ribbon: StyleBox         ## what lies behind the line
@export_multiline var text := "": set = _set_text
var fills := false                   ## the ribbon is as wide as the line itself: the rows of a shop
var price: Variant = 0               ## at its right end: rupees, golden with a coin, or words
var picture: Texture2D               ## at its left end: what it is about
var says := {}                      ## {"use": "Keep"}: names for the round buttons
var _parts := []                     ## [what: "word", "cap", "gap"; words; width; clear]
var _wide := 0.0

## 0 keyboard, 1 controller, 2 fingers
static func device() -> int: return 2 if Touch.on else 1 if pad else 0

## Called for every event: does it come from something else than before?
static func heard(event: InputEvent, tree: SceneTree) -> void:
	var now := pad
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5: now = true
	elif event is InputEventKey or event is InputEventMouseButton: now = false
	if now != pad: pad = now; tree.call_group("key_lines", "refresh")

func _ready() -> void: add_to_group("key_lines"); refresh()

## What the round buttons on the glass are called just now, by all the lines one can see.
static func names_now(tree: SceneTree) -> Dictionary:
	var all := {}
	for line: KeyLine in tree.get_nodes_in_group("key_lines"): if line.says and line.is_visible_in_tree(): all.merge(line.says)
	return all

func _set_text(value: String) -> void:
	if value == text: return
	text = value
	if is_inside_tree(): refresh()

func refresh() -> void:
	says.clear(); var shown := text
	for named in RegEx.create_from_string("\\{(use|jump):([^}]+)\\}").search_all(text): says[named.get_string(1)] = named.get_string(2)
	if device() == 2: shown = "      ".join(Array(text.split("   ", false)).filter(func(part: String) -> bool: return not (part.strip_edges().begins_with("{use:") or part.strip_edges().begins_with("{jump:"))))
	_parts.clear(); var font := label_settings.font; var high := label_settings.font_size; var clear := 1.0
	for piece in RegEx.create_from_string("\\{[^}]+\\}|\\s{3,}|(?:(?!\\{|\\s{3,}).)+").search_all(shown):
		var words := piece.get_string()
		if words.begins_with("{"):
			clear = 0.35 if words[1] == "-" else 1.0; var key := words.lstrip("{-").rstrip("}").get_slice(":", 0); var names: Variant = says[key] if key in says and device() == 2 else NAMES[key][device()] if key in NAMES else key
			for one: String in names if names is Array else [names]:
				if one.begins_with("*"): _add("sign", one, high * 1.8, clear)
				else: _add("cap", one, maxf(font.get_string_size(one, 0, -1, _small()).x + high * (0.75 if one.length() > 1 else 0.4), high * 1.3) + high * 0.16, clear)
			_add("gap", "", high * 0.28, clear)
		elif words.strip_edges() == "": clear = 1.0; _add("gap", "", high * 1.5, clear)
		else:
			if _parts and _parts[-1][0] == "word" or words.begins_with(" ") and _parts and _parts[-1][0] != "gap": _add("gap", "", high * 0.28, clear)
			_add("word", words.strip_edges(), font.get_string_size(words.strip_edges(), 0, -1, high).x, clear)
			if words.ends_with(" "): _add("gap", "", high * 0.28, clear)
	_wide = _parts.reduce(func(sum: float, part: Array) -> float: return sum + part[2], 0.0)
	update_minimum_size(); queue_redraw()

func _add(what: String, words: String, wide: float, clear: float) -> void: _parts.append([what, words, wide, clear])
func _small() -> int: return roundi(label_settings.font_size * 0.84)
func _get_minimum_size() -> Vector2: return Vector2(0.0, label_settings.font_size * 1.55) if label_settings else Vector2.ZERO

func _draw() -> void:
	if _parts.is_empty(): return
	var look := label_settings; var font := look.font; var high := look.font_size; var x := (size.x - _wide) / 2.0 if centre else 0.0; var y := size.y / 2.0
	if fills:
		if not centre: x = high * 0.9
		var tall := high * (2.3 if Touch.on else 1.9); draw_style_box(ribbon, Rect2(0.0, y - tall / 2.0, size.x, tall))
		if picture: draw_texture_rect(picture, Rect2(high * 0.5, y - tall * 0.44, tall * 0.88, tall * 0.88), false); x = high * 0.8 + tall * 0.88
		if price:
			var words := str(price); var gold := Color(1.0, 0.82, 0.46); var coin := Vector2(size.x - high * 1.25, y); var pays := price is not String
			draw_string(font, Vector2(coin.x - high * (0.65 if pays else -0.36) - font.get_string_size(words, 0, -1, high).x, y + (font.get_ascent(high) - font.get_descent(high)) / 2.0), words, 0, -1, high, gold if pays else Color(PAPER, 0.7))
			if pays: draw_circle(coin, high * 0.36, gold, true, -1.0, true); draw_circle(coin, high * 0.22, Color(0.62, 0.36, 0.12), false, high * 0.07, true)
	elif ribbon: draw_style_box(ribbon, Rect2(x - high * 1.1, y - high * 1.15, _wide + high * 2.2, high * 2.3))
	for part: Array in _parts:
		if part[0] == "word":
			var at := Vector2(x, y + (font.get_ascent(high) - font.get_descent(high)) / 2.0); var faint := Color(1, 1, 1, part[3])
			if look.shadow_size: draw_string_outline(font, at + look.shadow_offset, part[1], 0, -1, high, look.outline_size + look.shadow_size, look.shadow_color * faint)
			if look.outline_size: draw_string_outline(font, at, part[1], 0, -1, high, look.outline_size, look.outline_color * faint)
			draw_string(font, at, part[1], 0, -1, high, look.font_color * faint)
		elif part[0] == "sign": _sign(part[1], Vector2(x + part[2] / 2.0, y), high * 0.8, part[3])
		elif part[0] == "cap": _cap(part[1], Rect2(x + high * 0.08, y - high * 0.65, part[2] - high * 0.16, high * 1.3), part[3])
		x += part[2]

## A small picture of what a thumb does on the glass: "*stick", "*up", "*down", "*sides", "*look" or "*tap".
func _sign(what: String, at: Vector2, wide: float, clear: float) -> void:
	var ink := Color(PAPER, clear); var gold := Color(1.0, 0.8, 0.42, clear); var thin := maxf(wide * 0.09, 2.0)
	if what == "*tap":
		draw_circle(at, wide * 0.36, gold, true, -1.0, true); draw_circle(at, wide * 0.62, Color(gold, 0.7 * clear), false, thin, true); draw_circle(at, wide * 0.9, Color(gold, 0.35 * clear), false, thin, true); return
	var ways: Array = {"*stick": [0, 1, 2, 3], "*up": [0], "*down": [2], "*sides": [1, 3], "*look": [1, 3]}[what]; var push := Vector2.ZERO if ways.size() > 1 else Vector2.UP.rotated(ways[0] * PI / 2.0)
	if what != "*look": draw_circle(at, wide, Color(0.1, 0.06, 0.08, 0.5 * clear), true, -1.0, true); draw_circle(at, wide, Color(PAPER, 0.8 * clear), false, thin, true)          # the ring of the stick. The other thumb has none: it slides over the picture
	draw_circle(at - push * wide * 0.3, wide * 0.32, gold, true, -1.0, true)
	for way: int in ways:
		var to := Vector2.UP.rotated(way * PI / 2.0); var side := to.orthogonal() * wide * 0.2; var tip := at + to * wide * (0.72 if ways.size() > 1 else 0.6)
		draw_polyline([tip - to * wide * 0.18 + side, tip, tip - to * wide * 0.18 - side], ink, thin, true)

## A key of cream paper with a worn edge below; on a controller and on the glass it is round.
func _cap(name_: String, box: Rect2, clear: float) -> void:
	var font := label_settings.font; var high := box.size.y; var glass := device() == 2; var cap := StyleBoxFlat.new(); cap.anti_aliasing_size = 1.2
	cap.set_corner_radius_all(roundi(high * (0.26 if device() == 0 else 0.5)))
	cap.bg_color = Color(0.1, 0.06, 0.08, 0.55) if glass else EDGE; cap.shadow_color = Color(0.05, 0.03, 0.04, 0.0 if glass else 0.35); cap.shadow_size = 0 if glass else roundi(high * 0.1); cap.bg_color.a *= clear; cap.shadow_color.a *= clear
	if glass: cap.set_border_width_all(maxi(roundi(high * 0.06), 2)); cap.border_color = Color(PAPER, 0.85 * clear)
	draw_style_box(cap, box)
	if not glass: cap.bg_color = Color(PAPER, clear); cap.shadow_size = 0; draw_style_box(cap, Rect2(box.position, box.size - Vector2(0, high * 0.11)))
	var small := _small(); var wide := font.get_string_size(name_, 0, -1, small).x
	draw_string(font, Vector2(box.get_center().x - wide / 2.0, box.get_center().y - (0.0 if glass else high * 0.055) + (font.get_ascent(small) - font.get_descent(small)) / 2.0), name_, 0, -1, small, Color(PAPER if glass else INK, clear))
