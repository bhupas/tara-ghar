extends Control
## The old radio from the reading nook, drawn as it stands there, and beside it the stations it finds (data/radio.json, scripts/radio.gd). It plays on when the tablet is away.

const INK := Color(0.227, 0.071, 0.157)
const FROM := 88.0                   ## megahertz, where the dial begins
const TO := 108.0
var _needle := FROM
var _beat := 0.0
@onready var radio: Radio = Sound.radio

func _ready() -> void:
	$Set.draw.connect(_paint); radio.changed.connect(_say)
	for i in Radio.stations.size():
		var one := Button.new(); one.theme_type_variation = "Tile"; one.toggle_mode = true; one.size_flags_vertical = SIZE_EXPAND_FILL; one.custom_minimum_size.y = 104.0; $Right/Rows/All.add_child(one); one.pressed.connect(func() -> void: Sound.play("switch"); radio.tune(i); _say())
		var row := HBoxContainer.new(); row.mouse_filter = MOUSE_FILTER_IGNORE; row.add_theme_constant_override("separation", 20); one.add_child(row); row.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 20)
		var its: Dictionary = Radio.stations[i]; Tablet.write(row, str(its.at), "Head").custom_minimum_size.x = 112.0; Tablet.write(row, its.name).size_flags_horizontal = SIZE_EXPAND_FILL; Tablet.write(row, its.where, "Quiet")
		for word: Control in row.get_children(): word.size_flags_vertical = SIZE_SHRINK_CENTER

func fill() -> void: _needle = _at(); _say()

func _at() -> float: return Radio.stations[Radio.station()].at

func _say() -> void:
	var its: Dictionary = Radio.stations[Radio.station()]; var on := radio.state != "off"; $Right/Rows/Head/Name.text = its.name; $Right/Rows/Head/State.text = Tablet.words.radio[radio.state]
	for key: Button in $Right/Rows/All.get_children(): key.set_pressed_no_signal(on and key.get_index() == Radio.station())
	$Set.queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var beat := lerpf(_beat, radio.beat(), 1.0 - exp(-14.0 * delta)); var to := lerpf(_needle, _at(), 1.0 - exp(-5.0 * delta)); if absf(beat - _beat) + absf(to - _needle) < 0.002: return
	_beat = beat; _needle = to; $Set.queue_redraw()

## The room behind it, the table, the set.
func _paint() -> void:
	var on: Control = $Set; var wide := on.size.x; var lit := radio.state != "off"; var middle := Vector2(wide / 2.0, 330.0); var half := Vector2(minf(wide / 2.0 - 46.0, 500.0), 212.0); var box := Rect2(middle - half, half * 2.0)
	var all := PackedVector2Array(); for i in 4: for k in 9: all.append([on.size - Vector2(24, 24), Vector2(24.0, on.size.y - 24.0), Vector2(24, 24), Vector2(on.size.x - 24.0, 24.0)][i] + Vector2.from_angle((i + k / 8.0) * PI / 2.0) * 24.0)
	var inside := func(what: PackedVector2Array, ink: Color) -> void: for part in Geometry2D.intersect_polygons(what, all): on.draw_colored_polygon(part, ink)
	on.draw_colored_polygon(all, Color("bfe0de")); var sun := Vector2(middle.x, 560.0); var top := box.end.y + 4.0
	for i in 9: var a := PI + (i + 0.5) * PI / 9.0; inside.call(PackedVector2Array([sun, sun + Vector2.from_angle(a - 0.085) * 1400.0, sun + Vector2.from_angle(a + 0.085) * 1400.0]), Color("d3ebe4"))
	inside.call(PackedVector2Array([Vector2(0.0, top), Vector2(wide, top), Vector2(wide, on.size.y), Vector2(0.0, on.size.y)]), Color("c98a52")); inside.call(PackedVector2Array([Vector2(0.0, top), Vector2(wide, top), Vector2(wide, top + 30.0), Vector2(0.0, top + 30.0)]), Color("e0a868"))          # the table
	for i in 4: var y := top + 74.0 + i * 52.0; for k in 2: var x := 30.0 + fposmod(i * 311.0 + k * wide * 0.52, wide - 300.0); on.draw_line(Vector2(x, y), Vector2(x + 190.0 + i * 23.0, y), Color(INK, 0.16), 4.0, true)
	for y: float in [top, top + 30.0]: on.draw_line(Vector2(0.0, y), Vector2(wide, y), INK, 4.0)
	on.draw_polyline(all + PackedVector2Array([all[0]]), INK, 4.0, true)
	var foot := box.position + Vector2(half.x * 1.5, 20.0); var tip := Vector2(box.end.x - 24.0, 34.0); on.draw_line(foot, tip, INK, 13.0, true); on.draw_line(foot, tip, Color("e0b050"), 6.0, true); on.draw_circle(tip, 17.0, INK, true, -1.0, true); on.draw_circle(tip, 12.0, Color("ffc35c") if lit else Color("c93b2b"), true, -1.0, true)
	_round(on, box, Color("d9a24a"), 190, 6); _round(on, box.grow(-20.0), Color("fff1d6"), 172, 4)
	var eye := Vector2(box.position.x + half.y + 4.0, middle.y); var far := half.y - 46.0
	if lit: for i in 3: on.draw_circle(eye, far + 10.0 + (i + 1) * (5.0 + 9.0 * _beat), Color(1.0, 0.72, 0.28, 0.20), true, -1.0, true)
	on.draw_circle(eye, far + 6.0, INK, true, -1.0, true); on.draw_circle(eye, far, Color("1f7672").lerp(Color("35aaa2"), 0.35 + 0.65 * _beat) if lit else Color("2c5f60"), true, -1.0, true)
	var font := get_theme_font("font", "Head")
	for i in 21: var way := Vector2.from_angle(_turn(FROM + i)); var long := 26.0 if i % 4 == 0 else 14.0; on.draw_line(eye + way * (far - 8.0), eye + way * (far - 8.0 - long), Color("fff1d6"), 5.0 if i % 4 == 0 else 3.0, true); if i % 4 == 0: on.draw_string(font, eye + way * (far - 62.0) + Vector2(-40.0, 11.0), str(int(FROM) + i), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 30, Color("fff1d6"))
	var hand := Vector2.from_angle(_turn(_needle)); on.draw_line(eye - hand * 20.0, eye + hand * (far - 22.0), INK, 15.0, true); on.draw_line(eye - hand * 20.0, eye + hand * (far - 24.0), Color("ffc35c"), 8.0, true); on.draw_circle(eye, 20.0, INK, true, -1.0, true); on.draw_circle(eye, 14.0, Color("ee7a2e"), true, -1.0, true)
	var from := eye.x + far + 52.0; var long := box.end.x - 92.0 - from
	for i in 3:          # what it speaks through
		var y := box.position.y + 92.0 + i * 56.0; on.draw_line(Vector2(from, y), Vector2(from + long, y), INK, 34.0); for side: float in [from, from + long]: on.draw_circle(Vector2(side, y), 17.0, INK, true, -1.0, true)
		var fill := long * (0.16 + 0.84 * clampf(_beat * (1.15 - i * 0.18), 0.0, 1.0)) if lit else 0.0; if fill: on.draw_line(Vector2(from, y), Vector2(from + fill, y), Stripes.BANDS[i], 22.0); for side: float in [from, from + fill]: on.draw_circle(Vector2(side, y), 11.0, Stripes.BANDS[i], true, -1.0, true)
	for x: float in [0.28, 0.72]: on.draw_circle(Vector2(from + long * x, box.end.y - 92.0), 30.0, INK, true, -1.0, true); on.draw_circle(Vector2(from + long * x, box.end.y - 92.0), 24.0, Color("d9a24a"), true, -1.0, true)

## Where a frequency is on the round dial: from lower left over the top to lower right.
static func _turn(at: float) -> float: return lerpf(PI * 0.8, PI * 2.2, (at - FROM) / (TO - FROM))

static func _round(on: Control, its: Rect2, ink: Color, round_: int, rim: int) -> void: var box := StyleBoxFlat.new(); box.bg_color = ink; box.set_corner_radius_all(round_); box.corner_detail = 20; box.set_border_width_all(rim); box.border_color = INK; box.anti_aliasing_size = 1.2; on.draw_style_box(box, its)
