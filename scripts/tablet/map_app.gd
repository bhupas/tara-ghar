extends Control
## The map: drag it, pinch it or turn the wheel. Every place you know has a sign with its name, and a tap on one brings up a card: what it is, how far, "Show me the way", and the short way there if you have been there.
## The way lies on the map as a line, the same one the star flies along. Your bicycle, your house and today's goal have buttons of their own.
## ponytail: a controller has no pointer: it reaches the buttons and through them today's goal, the house and the bicycle, not every sign.

const NEAR := 6.0                    ## points to a metre
const EDGE := 900.0                  ## metres from the middle of the valley to where the map ends
const WALLS := 760.0                 ## and to the mountains at both sides
const INKS := {"nature": Color("4c9a5b"), "water": Color("2b95a5"), "holy": Color("8a5a9e"), "shop": Color("e27a2c"), "people": Color("b5583f"), "sight": Color("5b76b8"), "home": Color("ffc35c"), "wish": Color("d9483b"), "lamp": Color("6b5566"), "spot": Color("d9483b")}
const PAPER := Color(1.0, 0.98, 0.94)
const DARK := Color(0.227, 0.071, 0.157)

@onready var ui: UI = owner.ui
@onready var sheet: MapSheet = $Sheet
@onready var pins: Control = $Pins
var middle := Vector2.ZERO           ## what lies in the middle of the glass, in metres
var zoom := 2.0
var chosen := {}                     ## the place on the card
var _to := [Vector2.ZERO, 2.0]       ## where it glides
var _glide := false
var _points := []                    ## everything that has a sign: {id, spot, name, line, icon, kind, thing, wish}
var _drawn := []                     ## [the point, where its sign is just now]
var _fingers := {}
var _moved := 0.0
var _throw := Vector2.ZERO
var _way := PackedVector2Array()
var _filter := ""
var _pulse := 0.0

func _ready() -> void:
	pins.draw.connect(_paint); $Card.hide(); sheet.wide = 11.0
	for chip: Button in $Chips.get_children(): chip.pressed.connect(func() -> void: Sound.play("press"); _press(chip.name, chip.button_pressed))
	$Tools/Here.pressed.connect(func() -> void: Sound.play("press"); fly(_me(), maxf(zoom, 2.0))); $Tools/In.pressed.connect(func() -> void: Sound.play("tick"); fly(middle, zoom * 1.7)); $Tools/Out.pressed.connect(func() -> void: Sound.play("tick"); fly(middle, zoom / 1.7))
	$Card/Rows/Buttons/Way.pressed.connect(_lead); $Card/Rows/Buttons/Go.pressed.connect(_go); $Card/Rows/Head/Close.pressed.connect(func() -> void: Sound.play("press"); choose({}))

func _me() -> Vector2: return Vector2(ui.player.global_position.x, ui.player.global_position.z)

func fill() -> void:
	ui.get_node("Hud/Guide").look(); chosen = {}; $Card.hide(); _collect(); middle = _me(); zoom = clampf(zoom, _least(), NEAR); _glide = false; _throw = Vector2.ZERO; _fingers.clear(); _find_way(); _place()
	$Chips/Lamps.visible = _dark().size() > 0; $Chips/Wishes.visible = ui._wishes().size() > 0; $Chips/Bike.visible = _bike() != Vector2.INF

func _least() -> float: return size.x / (2.0 * EDGE) * 0.72
func _dark() -> Array: return ui._dark_lamps()
func _bike() -> Vector2: return Vector2(Bike.me.global_position.x, Bike.me.global_position.z) if is_instance_valid(Bike.me) and ui.player.bike == null else Vector2.INF
func _goal() -> Vector2: var goal: Vector3 = ui.get_node("Hud/Guide").goal; return Vector2(goal.x, goal.z) if goal != Vector3.INF else Vector2.INF

# ---- what there is

func _collect() -> void:
	_points.clear(); var words: Dictionary = ui._map; var wishes := {}; for ask: Dictionary in ui._wishes(): wishes[ask.at] = ask
	for id: String in words.names:
		var at := UI.place(id); var spot := Vector2(at.x, at.z); var known: bool = ui._known(spot) or id in ["tara_ghar", "market", "temple", "chautari"]; var its: Array = words.signs.get(id, ["house", "people"])
		var point := {"id": id, "spot": spot, "name": Tablet.big(words.names[id]), "line": "", "icon": its[0], "kind": its[1], "known": known}
		if id in wishes: point.wish = wishes[id]; wishes.erase(id)
		_points.append(point)
	for row: Dictionary in words.things:
		var point: Dictionary = {"id": row.words, "spot": Vector2(row.spot[0], row.spot[1]), "name": row.words, "line": "", "icon": row.icon, "kind": "shop", "known": true} if "spot" in row else _points.filter(func(one: Dictionary) -> bool: return one.id == row.at)[0]
		if "spot" in row: _points.append(point)
		elif not point.known: point.name = row.words; point.icon = row.icon; point.known = true
		point.thing = row; point.open = row.when.all(Story.holds)
	for id: String in wishes: var at := UI.place(id); _points.append({"id": id, "spot": Vector2(at.x, at.z), "name": wishes[id].today, "line": "", "icon": "hand_heart", "kind": "wish", "known": true, "wish": wishes[id]})
	_points = _points.filter(func(one: Dictionary) -> bool: return one.known or "wish" in one)          # the rest she finds herself
	for at: Vector3 in _dark(): _points.append({"id": "lamp", "spot": Vector2(at.x, at.z), "name": Tablet.big(words.lamp), "line": "", "icon": "lamp", "kind": "lamp", "known": true})
	var goal := _goal(); if goal != Vector2.INF:
		var near := _points.filter(func(one: Dictionary) -> bool: return one.spot.distance_to(goal) < 45.0 and one.kind != "lamp"); near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.spot.distance_to(goal) < b.spot.distance_to(goal))
		if near: near[0].goal = true
		else: _points.append({"id": "goal", "spot": goal, "name": Story.step.today, "line": "", "icon": "star_four", "kind": "home", "known": true, "goal": true})
	var bike := _bike(); if bike != Vector2.INF: _points.append({"id": "bike", "spot": bike, "name": words.your_bike, "line": "", "icon": "bicycle", "kind": "home", "known": true})
	var mark: Array = Game.flags.get("mark", []); if mark and not _points.any(func(one: Dictionary) -> bool: return ui._marked(one.spot)): _points.append(_spot(Vector2(mark[0], mark[1])))
	_points.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _weight(a) > _weight(b))

func _spot(at: Vector2) -> Dictionary: return {"id": "spot", "spot": at, "name": Tablet.big(ui._map.open if ui._known(at) else ui._map.blank), "line": "", "icon": "map_pin", "kind": "spot", "known": true}

## Where two signs would lie on each other the one that matters more stays. Come nearer and both are there.
func _weight(point: Dictionary) -> float:
	if "goal" in point: return 9.0
	return {"tara_ghar": 8.0, "bike": 7.0, "spot": 7.5}.get(point.id, 6.0 if "wish" in point else (5.0 if point.open else 3.5) if "thing" in point else 4.0 if point.kind == "lamp" else 3.0 if point.icon not in ["", "house"] else 2.0 if point.icon else 1.0)

func find(id: String) -> void: for point: Dictionary in _points: if point.id == id or id == "goal" and "goal" in point: fly(point.spot, maxf(zoom, 2.4)); return choose(point)

func _press(chip: String, on: bool) -> void:
	match chip:
		"Goal": find("goal")
		"House": find("tara_ghar")
		"Bike": find("bike")
		_:
			_filter = chip if on else ""; for other: Button in [$Chips/Things, $Chips/Wishes, $Chips/Lamps]: other.set_pressed_no_signal(other.name == _filter)
			if _filter: fly(Vector2.ZERO, _least() * 1.15)
			pins.queue_redraw()

func _shows(point: Dictionary) -> bool: return _filter == "" and point.kind != "lamp" and point.get("open", true) or "goal" in point or point.id in ["tara_ghar", "bike", "spot"] or {"Things": "thing" in point, "Wishes": "wish" in point, "Lamps": point.kind == "lamp"}.get(_filter, false)

# ---- the card

func choose(point: Dictionary) -> void:
	chosen = point; $Card.visible = not point.is_empty(); pins.queue_redraw(); if point.is_empty(): return
	var words: Dictionary = ui._map; var far := maxf(point.spot.distance_to(_me()), 10.0); var line: String = point.line
	if line == "": line = point.wish.today + "." if "wish" in point and point.wish.today != point.name else words.later % point.thing.words if "thing" in point and not point.open else point.thing.words + "." if "thing" in point and point.thing.words != point.name else Story.step.today + "." if "goal" in point and point.name != Story.step.today else ""
	$Card/Rows/Head/Name.text = point.name; $Card/Rows/Line.text = line; $Card/Rows/Line.visible = line != ""; $Card/Rows/Head/Far.text = Guide.metres(far)
	var marked := ui._marked(point.spot); var leads: bool = marked or "goal" in point and not Game.flags.get("mark")
	$Card/Rows/Buttons/Way.text = words.stop if marked else words.leads if leads else words.way; $Card/Rows/Buttons/Way.disabled = leads and not marked; $Card/Rows/Buttons/Way.theme_type_variation = "Card" if marked else "Gold"
	var go := _can(point); $Card/Rows/Buttons/Go.visible = go != ""; if go: $Card/Rows/Buttons/Go.text = words[go]
	$Card.reset_size(); $Card.position.y = size.y - $Card.size.y - 24.0; $Card.pivot_offset = $Card.size / 2.0; $Card.scale = Vector2.ONE * 0.94; create_tween().tween_property($Card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); $Card/Rows/Buttons/Way.grab_focus()

## The short way: "bring" for the bicycle, "home", "there" for a place where you have been, or "".
func _can(point: Dictionary) -> String:
	if point.id == "bike": return "bring" if ui._free(point.spot) else ""
	if point.id == "tara_ghar": return "home" if ui._free(point.spot) and Game.has_flag("stove_lit") else ""
	return "there" if point.id not in ["spot", "goal"] and ui._can_go(point.spot) else ""

func _lead() -> void:
	Sound.play("star_chime" if not ui._marked(chosen.spot) else "press", null, -10.0)
	if ui._marked(chosen.spot): Game.flags.erase("mark")
	elif "goal" in chosen: Game.flags.erase("mark")
	else: Game.flags.mark = [chosen.spot.x, chosen.spot.y]
	_again(chosen.id, chosen.spot)

func _go() -> void:
	var what := _can(chosen); Sound.play("press"); if what == "": return
	if what != "home": Game.flags.mark = [chosen.spot.x, chosen.spot.y]
	ui.asked.emit({"bring": "bike", "home": "home", "there": "place"}[what])
	if what == "bring": Game.flags.erase("mark"); _again("bike", _bike()); chosen.line = ui._map.brought; choose(chosen); fly(chosen.spot, maxf(zoom, 3.0))

## Everything anew, with the same card.
func _again(id: String, spot: Vector2) -> void:
	ui.get_node("Hud/Guide").look(); _collect(); _find_way(); var same := _points.filter(func(one: Dictionary) -> bool: return one.id == id and one.spot.distance_to(spot) < 3.0); choose(same[0] if same else _spot(spot) if id == "spot" else {})

func _find_way() -> void:
	var mark: Array = Game.flags.get("mark", []); var to := Vector2(mark[0], mark[1]) if mark else _goal(); _way = PackedVector2Array(); if to == Vector2.INF or to.distance_to(_me()) < 6.0: return sheet.lead(_way)
	_way.append(_me()); for at: Vector3 in Ways.route(ui.player.global_position, Vector3(to.x, Ways.height(to.x, to.y), to.y)): _way.append(Vector2(at.x, at.z))
	sheet.lead(_way)

# ---- moving it

func fly(to: Vector2, how: float) -> void: how = clampf(how, _least(), NEAR); _to = [_inside(to, how), how]; _glide = true; _throw = Vector2.ZERO

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	_pulse += delta; var was := [middle, zoom]
	if _glide:
		var t := 1.0 - exp(-7.0 * delta); middle = middle.lerp(_to[0], t); zoom = lerpf(zoom, _to[1], t); if middle.distance_to(_to[0]) * zoom < 0.5 and absf(zoom / _to[1] - 1.0) < 0.002: middle = _to[0]; zoom = _to[1]; _glide = false
	elif _throw.length() > 4.0 and _fingers.is_empty(): middle -= _throw * delta / zoom; _throw *= exp(-4.0 * delta)
	if was != [middle, zoom]: _place()
	else: pins.queue_redraw()          # you breathe

## The bare mountains take no more than a third of the glass.
func _inside(at: Vector2, how: float) -> Vector2: var free := (Vector2(WALLS, EDGE) - size / how * Vector2(0.2, 0.5)).maxf(0.0); return at.clamp(-free, free)
func _place() -> void: middle = _inside(middle, zoom); sheet.look(middle, zoom); pins.queue_redraw()
func on_glass(spot: Vector2) -> Vector2: return (spot - middle) * zoom + size / 2.0
func in_valley(at: Vector2) -> Vector2: return (at - size / 2.0) / zoom + middle

func _zoom_at(at: Vector2, by: float) -> void: var held := in_valley(at); zoom = clampf(zoom * by, _least(), NEAR); middle += held - in_valley(at); _glide = false; _place()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _zoom_at(event.position, 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15); return accept_event()
	if event.device == InputEvent.DEVICE_ID_EMULATION and (event is InputEventMouse) and Touch.on: return          # the finger itself comes too
	if event is InputEventMagnifyGesture: _zoom_at(event.position, event.factor)
	elif event is InputEventScreenTouch or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var finger: int = event.index if event is InputEventScreenTouch else 0
		if event.pressed: if _fingers.is_empty(): _moved = 0.0
		if event.pressed: _fingers[finger] = event.position; _throw = Vector2.ZERO; _glide = false
		elif _fingers.erase(finger) and _fingers.is_empty() and _moved < (26.0 if Touch.on else 6.0): tap(event.position)
	elif event is InputEventScreenDrag and event.index in _fingers or event is InputEventMouseMotion and 0 in _fingers:
		var finger: int = event.index if event is InputEventScreenDrag else 0; var before := _fingers.duplicate(); _fingers[finger] = event.position; _moved += event.relative.length()
		if _fingers.size() > 1:
			var two := _fingers.keys().slice(0, 2); var old: Vector2 = (before[two[0]] + before[two[1]]) / 2.0; var new: Vector2 = (_fingers[two[0]] + _fingers[two[1]]) / 2.0
			middle -= (new - old) / zoom; _moved = 99.0; _zoom_at(new, _fingers[two[0]].distance_to(_fingers[two[1]]) / maxf(before[two[0]].distance_to(before[two[1]]), 1.0))
		else: middle -= event.relative / zoom; _throw = _throw.lerp(event.velocity, 0.5) if _moved > 26.0 else Vector2.ZERO; _place()

## The nearest sign, or this spot itself. Beside an open card a tap on the bare map only puts the card away.
func tap(at: Vector2) -> void:
	var near := _drawn.filter(func(one: Array) -> bool: return one[1].distance_to(at) < (62.0 if Touch.on else 38.0)); near.sort_custom(func(a: Array, b: Array) -> bool: return a[1].distance_to(at) < b[1].distance_to(at)); Sound.play("press")
	choose(near[0][0] if near else {} if chosen else _spot(in_valley(at)))

# ---- the signs

func _paint() -> void:
	var font := get_theme_font("font", "Label"); var glass := Rect2(Vector2.ZERO, size); var full: Array[Rect2] = []; _drawn.clear(); var all := _points.filter(_shows)
	if chosen: all.erase(chosen); all.push_front(chosen)
	var me := on_glass(_me()); var names := zoom > 1.0
	for i in all.size():
		var point: Dictionary = all[i]; var at := on_glass(point.spot); if not glass.grow(40.0).has_point(at): continue
		var its: bool = not chosen.is_empty() and i == 0; var important := _weight(point) >= 5.0; var wide := 30.0 if important else 23.0 if point.icon else 11.0
		var box := Rect2(at - Vector2.ONE * wide, Vector2.ONE * wide * 2.0); if not its and full.any(func(other: Rect2) -> bool: return other.intersects(box)): if zoom > 0.9 or important: pins.draw_circle(at, 7.0, PAPER, true, -1.0, true); pins.draw_circle(at, 5.0, INKS[point.kind], true, -1.0, true)
		if not its and full.any(func(other: Rect2) -> bool: return other.intersects(box)): continue
		full.append(box.grow(3.0)); _drawn.append([point, at]); _sign(point, at, wide, its)
		if (names or important and zoom > 0.75) and point.kind != "lamp" and not its:
			var words: String = point.name.get_slice(",", 0); var long := font.get_string_size(words, 0, -1, 30).x; for side: float in [1.0, -1.0]:
				var line := Rect2(at.x + wide + 8.0 if side > 0.0 else at.x - wide - 8.0 - long, at.y - 20.0, long, 40.0); if side > 0.0 and line.end.x > size.x or full.any(func(other: Rect2) -> bool: return other.intersects(line)) or line.intersects(Rect2(me - Vector2.ONE * 24.0, Vector2.ONE * 48.0)): continue
				full.append(line); var low := Vector2(line.position.x, at.y + 11.0); pins.draw_string_outline(font, low, words, 0, -1, 30, 10, Color(PAPER, 0.95)); pins.draw_string(font, low, words, 0, -1, 30, INKS[point.kind].darkened(0.45) if point.kind != "home" else DARK); break
	var turn := -ui.player.rig.rotation.y; var breath := 0.5 + 0.5 * sin(_pulse * 2.4)
	pins.draw_circle(me, 30.0 + 10.0 * breath, Color(0.13, 0.52, 0.62, 0.22), true, -1.0, true); Guide.draw_you(pins, me, turn)

func _sign(point: Dictionary, at: Vector2, wide: float, large: bool) -> void:
	var ink: Color = INKS[point.kind]; var gold: bool = point.kind == "home"
	if large:          # it stands up like a pin
		pins.draw_circle(at, 7.0, Color(0, 0, 0, 0.25), true, -1.0, true); at -= Vector2(0, 58); pins.draw_colored_polygon([at + Vector2(-29, 24), at + Vector2(29, 24), at + Vector2(0, 60)], PAPER); pins.draw_circle(at, 42.0, PAPER, true, -1.0, true); pins.draw_colored_polygon([at + Vector2(-24, 24), at + Vector2(24, 24), at + Vector2(0, 53)], ink); wide = 37.0
	Guide.draw_sign(pins, at, wide, Tablet.icon(point.icon) if point.icon else null, ink if point.get("open", true) else ink.lerp(Color(0.75, 0.72, 0.72), 0.6), DARK if gold else Color.WHITE)
	if "goal" in point: var up := at + Vector2(wide * 0.8, -wide * 0.8); pins.draw_circle(up, 18.0, DARK, true, -1.0, true); Guide.shape(pins, up, 19.0)
	elif "wish" in point and point.kind != "wish": var up := at + Vector2(wide * 0.8, -wide * 0.8); pins.draw_circle(up, 15.0, PAPER, true, -1.0, true); pins.draw_texture_rect(Tablet.icon("heart"), Rect2(up - Vector2.ONE * 11.0, Vector2.ONE * 22.0), false, INKS.wish)
