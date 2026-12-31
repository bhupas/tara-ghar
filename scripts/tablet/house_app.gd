extends Control
## The house cut open like a doll's house. A room that waits is dark and shows what it needs: to be cleared, swept, mended. One that is as good as new is lit. Beside it the material for repairs.

const PLAN := [[["kitchen", 2.1], ["prayer", 1.4], ["terrace", 1.5]], [["art", 1.5], ["nook", 1.25], ["guest", 1.25], ["bedroom", 1.5], ["balcony", 1.0]], [["living", 2.5], ["library", 1.4], ["bathroom", 1.4], ["outside", 1.2]]]          ## floor by floor, and how wide
const OPEN := ["terrace", "balcony", "outside"]
const NEEDS := {"clear": "trash", "sweep": "broom", "mend": "hammer"}
const INK := Color(0.227, 0.071, 0.157)
const PAPER := {"living": Color("d9804a"), "kitchen": Color("e0a13f"), "prayer": Color("b9574a"), "art": Color("5fa39b"), "nook": Color("c9915a"), "guest": Color("7f9fbf"), "bedroom": Color("a9729b"), "library": Color("8fa35e"), "bathroom": Color("69b3b8")}

var chosen := "living"

func _ready() -> void: $Plan.draw.connect(_paint); $Plan.gui_input.connect(_tap)

func fill() -> void:
	var stock: Control = $Right/Stock/Rows/Things; Tablet.empty(stock); var all: Dictionary = Home.data.words.stock
	for what: String in all:
		var one := Button.new(); one.theme_type_variation = "Tile"; one.size_flags_horizontal = SIZE_EXPAND_FILL; one.size_flags_vertical = SIZE_EXPAND_FILL; one.custom_minimum_size.y = 120.0; stock.add_child(one); var n := Game.count(what)
		one.pressed.connect(func() -> void: Sound.play("press"); $Right/Stock/Rows/Where.text = "%s: %s" % all[what])
		var picture := Tablet.show_picture(one, UI.picture(what), 92.0); picture.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE); picture.position.y -= 14.0; if n == 0: picture.modulate.a = 0.45
		var words := Tablet.write(one, str(n), "Head"); words.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 10); words.modulate.a = 1.0 if n else 0.4
	$Right/Stock/Rows/Where.text = said_first(all); _say()

static func said_first(all: Dictionary) -> String: var none := all.keys().filter(func(what: String) -> bool: return Game.count(what) == 0); return "%s: %s" % all[none[0]] if none else ""

func _say() -> void:
	var said: Dictionary = Tablet.words; var whole := Game.has_flag("whole_" + chosen); $Right/Room/Rows/Name.text = Home.data.rooms[chosen].name; $Right/Room/Rows/Words.text = said.gift if whole and chosen != "outside" else said.whole if whole else said.gift_waits
	var needs: Control = $Right/Room/Rows/Needs; Tablet.empty(needs); var left := Home.left(chosen)
	for what: String in NEEDS: if left[what]: Tablet.show_picture(needs, Tablet.icon(NEEDS[what]), 44.0, INK); Tablet.write(needs, "%d %s" % [left[what], said[what]])
	needs.visible = needs.get_child_count() > 0; $Plan.queue_redraw()

## Where each room is drawn: under the roof, above the meadow.
func _rooms() -> Dictionary:
	var all := {}; var room: Vector2 = $Plan.size - Vector2(84.0, 0.0); var high := (room.y - 226.0) / 3.0
	for floor_ in 3:
		var sum: float = PLAN[floor_].reduce(func(so_far: float, one: Array) -> float: return so_far + one[1], 0.0); var x := 42.0
		for one: Array in PLAN[floor_]: var wide: float = one[1] / sum * room.x; all[one[0]] = Rect2(x, 176.0 + floor_ * high, wide, high); x += wide
	return all

func _tap(event: InputEvent) -> void:
	if event is not InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return
	var all := _rooms(); for one: String in all: if all[one].has_point(event.position) and one != chosen: chosen = one; Sound.play("press"); return _say()

func _paint() -> void:
	var on: Control = $Plan; var all := _rooms(); var font := get_theme_font("font", "Head"); var ground: float = all.living.end.y
	_box(on, Rect2(Vector2.ZERO, on.size), Color("bfe0de"), 24, 0); on.draw_circle(Vector2(on.size.x - 120.0, 96.0), 44.0, Color("ffe08f"), true, -1.0, true)
	on.draw_colored_polygon([Vector2(10, ground), Vector2(on.size.x * 0.2, 210), Vector2(on.size.x * 0.42, ground)], Color("9ccbbf")); on.draw_colored_polygon([Vector2(on.size.x * 0.5, ground), Vector2(on.size.x * 0.84, 150), Vector2(on.size.x - 10.0, ground)], Color("8fc0b4"))
	_box(on, Rect2(0.0, ground - 6.0, on.size.x, on.size.y - ground + 6.0), Color("a9c46b"), 24, 0); _box(on, Rect2(Vector2.ZERO, on.size), Color.TRANSPARENT, 24, 4)
	var top: Rect2 = all.kitchen.merge(all.prayer); var slate := PackedVector2Array([Vector2(top.position.x - 26.0, top.position.y), Vector2(top.position.x + 80.0, 40.0), Vector2(top.end.x - 80.0, 40.0), Vector2(top.end.x + 26.0, top.position.y)])
	on.draw_rect(Rect2(top.position.x + 150.0, 16.0, 52.0, 70.0), INK); on.draw_rect(Rect2(top.position.x + 154.0, 20.0, 44.0, 66.0), Color("c4694c")); on.draw_colored_polygon(slate, Color("7d7f96"))
	for i in range(1, 5): var t := i / 5.0; on.draw_line(slate[1].lerp(slate[0], t), slate[2].lerp(slate[3], t), Color(INK, 0.35), 4.0, true)
	on.draw_polyline(slate + PackedVector2Array([slate[0], slate[1]]), INK, 5.0, true)
	for one: String in all:
		var its: Rect2 = all[one]; var left := Home.left(one); var needs := NEEDS.keys().filter(func(what: String) -> bool: return left[what] > 0); var whole := needs.is_empty(); var here := its.get_center(); var wood := Color("a86a44")
		if one in OPEN:
			_box(on, Rect2(its.position.x, its.end.y - 22.0, its.size.x, 22.0), Color("7fa04d") if one == "outside" else wood, 0, 4)
			if one != "outside": for x in range(int(its.position.x) + 18, int(its.end.x) - 6, 30): on.draw_line(Vector2(x, its.end.y - 22.0), Vector2(x, its.end.y - 70.0), wood, 6.0)
			if one != "outside": on.draw_line(Vector2(its.position.x + 4.0, its.end.y - 72.0), Vector2(its.end.x - 4.0, its.end.y - 72.0), INK, 10.0); on.draw_line(Vector2(its.position.x + 6.0, its.end.y - 72.0), Vector2(its.end.x - 6.0, its.end.y - 72.0), wood, 5.0)
		else:
			_box(on, its.grow(2.0), PAPER[one] if whole else PAPER[one].lerp(Color("8d7f86"), 0.55), 0, 4); on.draw_rect(Rect2(its.position.x + 2.0, its.end.y - 18.0, its.size.x - 4.0, 16.0), Color(INK, 0.35))
			var pane := Rect2(here.x - 34.0, its.position.y + its.size.y * 0.34, 68.0, 58.0); on.draw_rect(pane.grow(5.0), INK); on.draw_rect(pane, Color("ffd97a") if whole else Color("4a3a4c")); on.draw_line(Vector2(here.x, pane.position.y), Vector2(here.x, pane.end.y), INK, 4.0); on.draw_line(Vector2(pane.position.x, pane.get_center().y), Vector2(pane.end.x, pane.get_center().y), INK, 4.0)
		var called: String = Home.data.rooms[one].name; var large := mini(30, int(30.0 * (its.size.x - 14.0) / font.get_string_size(called, 0, -1, 30).x)); on.draw_string(font, Vector2(its.position.x, its.position.y + 38.0), called, HORIZONTAL_ALIGNMENT_CENTER, its.size.x, large, INK)
		if needs:          # the next thing to do here
			var tag := Rect2(here.x - 48.0, its.end.y - 62.0, 96.0, 52.0); _box(on, tag, Color("fffaf0"), 26, 4); on.draw_texture_rect(Tablet.icon(NEEDS[needs[0]]), Rect2(tag.position + Vector2(12, 9), Vector2.ONE * 34.0), false, INK); on.draw_string(font, tag.position + Vector2(50, 37), str(left[needs[0]]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
		elif one == chosen or whole: on.draw_texture_rect(Tablet.icon("sparkle"), Rect2(here.x - 24.0, its.end.y - 66.0, 48.0, 48.0), false, Color("fff3c4") if one not in OPEN else Color("e08a2c"))
	_box(on, all[chosen].grow(6.0), Color.TRANSPARENT, 8, 8, Color("f0823c"))

static func _box(on: Control, its: Rect2, ink: Color, round_: int, rim: int, edge := INK) -> void: var box := StyleBoxFlat.new(); box.bg_color = ink; box.draw_center = ink.a > 0.0; box.set_corner_radius_all(round_); box.set_border_width_all(rim); box.border_color = edge; box.anti_aliasing_size = 1.2; on.draw_style_box(box, its)
