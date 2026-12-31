extends Control
## The farm in pictures: every bed and the field as they are just now, the plants and when they grow, the animals with their hearts, and what one can make of what.

const BEDS := 8
const SEASONS := {"autumn": "leaf", "winter": "snowflake", "spring": "flower_lotus", "monsoon": "cloud_rain"}
const SOIL := {"wild": Color("8fae5d"), "bare": Color("c49a6c"), "dry": Color("c98f5a"), "wet": Color("8a5a3c")}
const INK := Color(0.227, 0.071, 0.157)
const ORANGE := Color(0.941, 0.51, 0.235)

var chosen := ""                     ## the plant of which more is said
var _count := {}
@onready var tabs: Control = $Tabs

func _ready() -> void:
	$Fields.draw.connect(_paint)
	for tab: Button in tabs.get_children(): tab.pressed.connect(func() -> void: Sound.play("press"); _show(tab.name))
	$Animals/None/Market.pressed.connect(func() -> void: owner.open("map"); owner.screen.get_node("Map").find("market"))

func fill() -> void:
	_lay_crops(); _lay_animals(); _lay_makes()
	for tab: Button in tabs.get_children(): if tab.button_pressed: _show(tab.name)

func _show(tab: String) -> void: $Now.visible = tab == "Fields"; for page: String in ["Fields", "Crops", "Animals", "Make"]: get_node(page).visible = page == tab
func _process(_delta: float) -> void: if is_visible_in_tree() and Engine.get_process_frames() % 30 == 0: $Fields.queue_redraw()          # it grows while you look

# ---- the plants

func _lay_crops() -> void:
	var grid: Control = $Crops/Grid; Tablet.empty(grid); var crops: Dictionary = Farm.data.crops; if chosen == "": chosen = crops.keys().filter(Farm.grows_now)[0]
	for crop: String in crops:
		var one := Button.new(); one.theme_type_variation = "Tile"; one.toggle_mode = true; one.button_pressed = crop == chosen; one.size_flags_horizontal = SIZE_EXPAND_FILL; one.size_flags_vertical = SIZE_EXPAND_FILL; one.custom_minimum_size.y = 110.0; grid.add_child(one)
		one.pressed.connect(func() -> void: Sound.play("press"); chosen = crop; _tell(); for other: Button in grid.get_children(): other.set_pressed_no_signal(other == one))
		var picture := Tablet.show_picture(one, UI.picture(crop), 128.0); picture.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE); picture.modulate.a = 1.0 if Farm.grows_now(crop) else 0.3
		if Game.count("seed_" + crop): var packet := Tablet.show_picture(one, UI.picture("seed_" + crop), 58.0); packet.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 10)
	_tell()

## The one you tapped: when it grows, how long it takes, what it brings, how many seeds you have.
func _tell() -> void:
	var its: Dictionary = Farm.data.crops[chosen]; var said: Dictionary = Tablet.words; var rows: Control = $Crops/Crop/Rows; rows.get_node("Picture").texture = UI.picture(chosen); rows.get_node("Name").text = Tablet.big(its.many)
	var facts: Control = rows.get_node("Facts"); Tablet.empty(facts); Tablet.show_picture(facts, Tablet.icon("clock"), 42.0, INK); Tablet.write(facts, said.days % its.days + "    "); Tablet.show_picture(facts, UI.picture("rupees"), 46.0); Tablet.write(facts, str(Farm.worth(chosen)))
	var seeds := Game.count("seed_" + chosen); rows.get_node("Seeds").text = said.seeds % seeds if seeds else said.no_seeds
	var when: Control = rows.get_node("When"); Tablet.empty(when); for season: String in SEASONS: Tablet.show_picture(when, Tablet.icon(SEASONS[season]), 52.0, Color(INK, 0.16) if season not in its.seasons else ORANGE if season == Farm.season() else INK)

# ---- the beds and the field

func _paint() -> void:
	var on: Control = $Fields; var room := on.size; var rain := Game.weather == "rain"; var gap := 16.0; _count = {"grows": 0, "thirsty": 0, "ripe": 0}
	var cell := floorf(minf((room.y - 16.0) / Field.DEEP, room.x * 0.5 / Field.WIDE)); var field := Rect2(room.x - cell * Field.WIDE - 16.0, 0.0, cell * Field.WIDE + 16.0, cell * Field.DEEP + 16.0)
	var left := field.position.x - 28.0; var across := 4 if left > 900.0 else 2; var down := BEDS / across; var tile := Vector2((left - gap * (across - 1)) / across, (field.size.y - gap * (down - 1)) / down)
	for i in BEDS:
		var its := Rect2(Vector2(i % across, i / across) * (tile + Vector2.ONE * gap), tile); var s: Dictionary = Game.flags.get("bed_%d" % (i + 1), Bed.NEW); var wet: bool = rain or s.watered and Bed.now() <= s.wet; var ripe: bool = s.crop != "" and Bed.pace(s, rain) >= 1.0
		_box(on, its, SOIL[s.step] if s.step in SOIL else SOIL.wet if wet else SOIL.dry, 24, 7 if ripe else 4, Color(1.0, 0.72, 0.25) if ripe else INK)
		if s.step == "wild": for tuft: Vector2 in [Vector2(0.22, 0.34), Vector2(0.52, 0.24), Vector2(0.80, 0.42), Vector2(0.34, 0.72), Vector2(0.68, 0.74)]: on.draw_texture_rect(Tablet.icon("plant"), Rect2(its.position + its.size * tuft - Vector2.ONE * 23.0, Vector2.ONE * 46.0), false, Color("5f8240"))
		else: for row in 4: var y := its.position.y + its.size.y * (0.2 + 0.2 * row); on.draw_line(Vector2(its.position.x + 24.0, y), Vector2(its.end.x - 24.0, y), Color(INK, 0.16), 8.0, true)
		if s.crop: _bed(on, its, s.crop, Bed.pace(s, rain), wet)
	_box(on, field, SOIL.wild, 20, 4, INK); var squares := Field.squares()
	for i in squares:
		var s: Dictionary = squares[i]; var its := Rect2(field.position + Vector2.ONE * 8.0 + Vector2(i % Field.WIDE, i / Field.WIDE) * cell + Vector2.ONE * 2.0, Vector2.ONE * (cell - 4.0)); var wet: bool = rain or Bed.now() <= s.wet; var grown := Bed.pace(s, rain) if s.crop else 0.0; _box(on, its, SOIL.wet if wet else SOIL.dry, 10, 4 if grown >= 1.0 else 0, Color(1.0, 0.8, 0.35))
		if s.crop: _tally(grown, wet); var side := cell * lerpf(0.45, 0.95, minf(grown, 1.0)); on.draw_texture_rect(UI.picture(s.crop), Rect2(its.get_center() - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)
	if _shown != _count: _shown = _count.duplicate(); _lay_now.call_deferred()

var _shown := {}
## How many grow, are thirsty, are ripe: three small pictures with a number.
func _lay_now() -> void:
	Tablet.empty($Now); for what: Array in [["grows", "plant", Color("5d9c59")], ["thirsty", "drop", Color("2f9bb0")], ["ripe", "sparkle", ORANGE]]: Tablet.show_picture($Now, Tablet.icon(what[1]), 48.0, what[2]); Tablet.write($Now, str(_count[what[0]]) + " ", "Head")

func _tally(grown: float, wet: bool) -> void: _count["ripe" if grown >= 1.0 else "grows"] += 1; if not wet and grown < 1.0: _count.thirsty += 1

static func _box(on: Control, its: Rect2, ink: Color, round_: int, rim: int, edge: Color) -> void: var box := StyleBoxFlat.new(); box.bg_color = ink; box.set_corner_radius_all(round_); box.set_border_width_all(rim); box.border_color = edge; box.anti_aliasing_size = 1.2; on.draw_style_box(box, its)

## Three plants in a row, as large as they have grown, a ring that fills, a drop when they are thirsty.
func _bed(on: Control, its: Rect2, crop: String, grown: float, wet: bool) -> void:
	_tally(grown, wet); var side := minf(its.size.y * 0.8, its.size.x * 0.42) * lerpf(0.4, 1.0, minf(grown, 1.0)); for i in 3: var here := its.position + its.size * Vector2(0.24 + 0.26 * i, 0.58 if i % 2 else 0.5); on.draw_texture_rect(UI.picture(crop), Rect2(here - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)
	if grown >= 1.0: return
	var ring := its.position + Vector2(its.size.x - 36.0, 36.0); on.draw_circle(ring, 25.0, INK, true, -1.0, true); on.draw_circle(ring, 21.0, Color(1.0, 0.98, 0.94), true, -1.0, true); on.draw_arc(ring, 13.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(grown, 0.03), 32, Color("5d9c59"), 12.0, true)
	if not wet: on.draw_circle(ring + Vector2(0, 58), 25.0, INK, true, -1.0, true); on.draw_circle(ring + Vector2(0, 58), 21.0, Color("8fd6e0"), true, -1.0, true); on.draw_texture_rect(Tablet.icon("drop"), Rect2(ring + Vector2(-14, 44), Vector2.ONE * 28.0), false, INK)

# ---- animals, and what one can make

func _lay_animals() -> void:
	var grid: Control = $Animals/All/Grid; Tablet.empty(grid); $Animals/None.visible = Farm.animals() == 0; if Farm.animals() == 0: var row: Control = $Animals/None/Row; Tablet.empty(row); for kind: String in Farm.data.animals: Tablet.show_picture(row, UI.picture(kind), 180.0)
	for kind: String in Farm.data.animals: for n in range(1, Game.count(kind) + 1):
		var its: Dictionary = Farm.data.animals[kind]; var love: int = Game.flags.get("pet_%s_%d" % [kind, n], {}).get("love", 0); var card := PanelContainer.new(); card.theme_type_variation = "Tone"; card.size_flags_horizontal = SIZE_EXPAND_FILL; grid.add_child(card); var rows := VBoxContainer.new(); rows.add_theme_constant_override("separation", 6); card.add_child(rows)
		Tablet.show_picture(rows, UI.picture(kind), 190.0); Tablet.write(rows, its.names[n - 1] if n <= its.names.size() else Tablet.big(kind), "Head").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var hearts := HBoxContainer.new(); hearts.alignment = BoxContainer.ALIGNMENT_CENTER; rows.add_child(hearts); for i in 5: Tablet.show_picture(hearts, Tablet.icon("heart"), 38.0, Color("d9483b") if love > [0, 3, 7, 13, 19][i] else Color(INK, 0.15))
		var gives := HBoxContainer.new(); gives.alignment = BoxContainer.ALIGNMENT_CENTER; rows.add_child(gives); Tablet.write(gives, str(int(its.amount)), "Quiet"); Tablet.show_picture(gives, UI.picture(its.item), 60.0); for food: String in its.eats: Tablet.show_picture(gives, UI.picture(food), 40.0, Color(1, 1, 1, 0.7))

func _lay_makes() -> void:
	var grid: Control = $Make/Grid; Tablet.empty(grid)
	var makes: Array = Farm.data.makes.keys(); var near := func(what: String) -> int: return 2 if Farm.enough_for(what) and Farm.owns(Farm.data.makes[what].maker) else 1 if Farm.owns(Farm.data.makes[what].maker) else 0
	for what: String in makes.filter(func(one: String) -> bool: return near.call(one) == 2) + makes.filter(func(one: String) -> bool: return near.call(one) == 1) + makes.filter(func(one: String) -> bool: return near.call(one) == 0):
		var its: Dictionary = Farm.data.makes[what]; var n := Farm.enough_for(what); var own := Farm.owns(its.maker); var card := PanelContainer.new(); card.theme_type_variation = "Tone"; card.size_flags_horizontal = SIZE_EXPAND_FILL; card.modulate.a = 1.0 if own else 0.5; grid.add_child(card); var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 18); card.add_child(row)
		Tablet.show_picture(row, UI.picture(what), 120.0); var words := VBoxContainer.new(); words.alignment = BoxContainer.ALIGNMENT_CENTER; words.size_flags_horizontal = SIZE_EXPAND_FILL; words.add_theme_constant_override("separation", 0); row.add_child(words); Tablet.write(words, Tablet.big(Market.goods.sell[what].one.trim_prefix("a ").trim_prefix("an ")), "Plain", true)
		var parts := HBoxContainer.new(); parts.add_theme_constant_override("separation", 4); words.add_child(parts); for part: String in its.of: Tablet.write(parts, str(int(its.of[part])), "Quiet"); Tablet.show_picture(parts, UI.picture(part), 52.0)
		if own and n: Tablet.write(row, "×%d" % n, "Head")
		elif not own: Tablet.show_picture(row, UI.picture("has_" + its.maker), 64.0)
