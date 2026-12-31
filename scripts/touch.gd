class_name Touch extends CanvasLayer
## Playing with two thumbs: a stick wherever the left one lands, the rest of the screen turns your head, a few round buttons, and a tap on a thing uses it.
## It presses the same actions as keys and pads do, so nothing else in the game has to know about fingers.
## There from the start on phones; on a computer from the first touch until the next key.

const LOOK := 1.3                    ## how far a finger turns your head, compared with the mouse
const PUSH := 120.0                  ## a full push of the stick
const SPRINT := 1.5                  ## pushed so much further than that, you sprint
const TAP := 22.0                    ## a finger that moved less than this only tapped
const LINGER := 1.2                  ## seconds the buttons for moving stay after you stop
const INK := Color(1.0, 0.95, 0.85)
const GOLD := Color(1.0, 0.8, 0.42)
const BIGGER := 1.3                  ## words are this much larger on a phone

## What a phone lets you feel: the sounds of your own hands, as [milliseconds, strength]. Shorter than 20 many phones do not feel at all.
const FELT := {"hammer": [35, 0.8], "stone_set": [30, 0.6], "log_drop": [30, 0.6], "log_pick": [20, 0.3], "hoe": [25, 0.6], "plant": [20, 0.4], "rice_plant": [20, 0.4],
	"pick_crop": [20, 0.4], "sweep": [20, 0.2], "glass_wipe": [20, 0.2], "knock": [20, 0.5], "basket": [20, 0.4], "cup": [20, 0.3], "plop": [20, 0.3], "switch": [20, 0.5], "tap": [20, 0.3],
	"page": [20, 0.3], "camera": [20, 0.5], "print_out": [700, 0.2], "door": [30, 0.5], "door_fall": [250, 0.9], "hop": [20, 0.4], "land": [40, 0.7], "bell_bike": [20, 0.4], "temple_bell": [200, 0.4], "thunder_near": [400, 0.4],
	"lamp_on": [30, 0.4], "lamp_off": [20, 0.3], "job_done": [60, 0.4], "star_chime": [60, 0.3]}

static var on := OS.has_feature("mobile")
static var motor: Callable = Input.vibrate_handheld          ## the tests put their own here
static var looking := false          ## a finger is turning your head just now
static var cut := _cut               ## how much of the width the camera hole takes at the left and at the right. The tests put their own here

@export var ui: UI
@export var player: Player
@onready var pad: Control = $Pad
var _does := {}                      ## finger: "stick", "look", "point", or the action of the button it holds
var _began := {}                     ## finger: where and when
var _stick := Vector2.ZERO
var _dressed := false
var _fast := false                   ## Sprint was tapped; ends when the stick is let go
var _moved := 0.0                    ## seconds left in which the buttons for moving are there
var _seen := {}                      ## action: [button, how clear it is just now]. They fade in and out
var _ring := [Vector2.ZERO, 1.0]     ## a tap that found something: where, and how long ago
var _clock := 0.0
@onready var guide: Guide = ui.get_node("Hud/Guide")
@onready var photos: Photos = ui.get_node("Photos")

func _ready() -> void:
	pad.draw.connect(_draw_pad)
	get_viewport().size_changed.connect(pad.queue_redraw)
	_show(on)

func _show(now: bool) -> void:
	on = now; visible = now
	if now and not _dressed: _dressed = true; _dress.call_deferred()          # when every line of words is there
	if not now: _let_go(); get_tree().call_group("key_lines", "refresh")

## Room for the thumbs: the small map goes up, the words grow, and nothing hides behind the camera hole.
func _dress() -> void:
	var wide := get_viewport().get_visible_rect().size.x; var aside := minf(0.0, wide / 2.0 - 1200.0)          # on a short phone the lines below move over, away from the right thumb
	var map: Control = ui.get_node("Hud/Minimap"); map.set_anchors_preset(Control.PRESET_TOP_LEFT); map.position = Vector2(40, 150)
	var goal: Label = ui.get_node("Hud/Goal"); goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; goal.offset_right = wide - 400.0; var hint: Control = ui.get_node("Hud/Guide/Hint"); hint.offset_left += aside; hint.offset_right += aside
	ui.get_node("Hud/Toasts").offset_top += 116.0; ui.answers.add_theme_constant_override("v_separation", 40); ui.get_node("Talk").add_theme_constant_override("separation", 24); ui.get_node("Talk").grow_vertical = Control.GROW_DIRECTION_BEGIN
	var page: Control = ui.get_node("Book/Page"); page.pivot_offset = page.size / 2.0; page.scale = Vector2.ONE * 1.12
	var letters := {}          # some lines share theirs
	for words: String in ["Hud/Prompt", "Hud/Goal", "Talk/Line", "Talk/Speaker"]: letters[ui.get_node(words).label_settings] = true
	for line: KeyLine in get_tree().get_nodes_in_group("key_lines").filter(func(one: Node) -> bool: return not ui.is_ancestor_of(one)):          # the small games
		letters[line.label_settings] = true
		if line.get_parent() is CanvasLayer: line.ribbon = hint.ribbon; line.offset_top = -80.0; line.offset_bottom = -26.0; line.offset_right = aside * 2.0
		if line.has_node("../Title"): letters[line.get_node("../Title").label_settings] = true
	for one: LabelSettings in letters: one.font_size = roundi(one.font_size * BIGGER)
	get_tree().call_group("key_lines", "refresh")
	_inside()

static func _cut() -> Vector2:
	var wide := float(DisplayServer.screen_get_size().x); var safe := DisplayServer.get_display_safe_area()
	return Vector2(safe.position.x, wide - safe.end.x).maxf(0.0) / wide if safe.size.x > 0 and OS.has_feature("mobile") else Vector2.ZERO

## Nothing hides behind the camera hole, whichever way you hold the phone.
func _inside() -> void:
	var hole: Vector2 = cut.call() * get_viewport().get_visible_rect().size.x; var hud: Control = ui.get_node("Hud")
	if hole.x == hud.offset_left and -hole.y == hud.offset_right: return
	hud.offset_left = hole.x; hud.offset_right = -hole.y; pad.offset_right = -hole.y; pad.queue_redraw()

static func buzz(ms: int, strength: float) -> void: if on and Settings.values.vibration: motor.call(ms, strength)

## [action, word on it, middle, radius]: only what does something just now. Every button has its own place, so none moves under a thumb.
func _buttons() -> Array:
	var end := pad.size; var all := [["pause", "", Vector2(end.x - 80, 80), 46.0], ["notebook", "", Vector2(end.x - 200, 80), 46.0], ["camera", "", Vector2(end.x - 320, 80), 46.0]]
	if ui.mode == "book":
		var pages := ui._pages(); var names: Dictionary = Home.data.words.tabs
		return [["notebook", "", Vector2(end.x - 80, 80), 50.0]] + (range(pages.size()).map(func(i: int) -> Array: return ["page_%d" % pages[i], names[UI.PAGE_OF[pages[i]]], Vector2(end.x - 80, 290 + i * 160), 64.0]) if pages.size() > 1 else [])
	if photos.up:
		if photos.state == Photos.SHOT: return []
		var view := photos.window(); var red := photos.knob(); var away := ["camera_away", "", Vector2(end.x - 80, 80), 50.0]; if ui.mode != "album": return [away, ["camera_shoot", "", red, 100.0]]
		var words: Dictionary = Home.data.words; var beside := [away, ["picture_back", words.camera, red + Vector2(0, 40), 64.0], ["picture_open", words.open, red + Vector2(0, 200), 64.0], ["picture_drop", words.sure if photos.sure else words.delete, red + Vector2(0, 360), 64.0]]
		return beside + ([["picture_last", "", Vector2(view.position.x + 80.0, view.get_center().y), 50.0], ["picture_next", "", Vector2(view.end.x - 80.0, view.get_center().y), 50.0]] if Photos.newest().size() > 1 else [])
	if _at_board(): return [all[0], ["jump", "Get up", Vector2(end.x - 150 if ui.aside > 0.0 else 150.0 + ui.get_node("Hud").offset_left, end.y - 130), 76.0]]
	if ui.mode not in ["play", "game"]: return []
	var riding := player.bike != null; var says := KeyLine.names_now(get_tree()); var use := ["use", says.get("use", ""), end - Vector2(180, 170), 96.0]; var jump := ["jump", says.get("jump", "Jump"), end - Vector2(385, 110), 68.0]
	if ui.mode == "game": return [all[0]] + ([all[2]] if photos.can() else []) + [use, jump].filter(func(button: Array) -> bool: return button[0] in says)          # the hints of a small game name every button that does something
	if riding: use[1] = "Get off" if _stick.y >= 0.0 and absf(player.bike.speed) < 4.0 else ""
	elif Decor.held: use[1] = ui.put_word()
	elif player.aim and Story.acts(player.aim) and "use" not in says: use[1] = player.aim_prompt.get_slice(" ", 0).trim_suffix(",")          # Talk, Light, Take: it says what it will do
	if use[1]: all.append(use)
	if _stick and not player.seat and not Decor.held: all.append(["run", "Sprint", end - Vector2(375, 290), 68.0])
	if Decor.held or player.seat or riding: jump[1] = "Back" if Decor.held else "Stand up" if player.seat else "Hop"
	if _moved > 0.0 or Decor.held or player.seat or "jump" in says: all.append(jump)
	if riding and _moved > 0.0 or ui.other(): all.append(["bell", "Bell" if riding else ui.other(), end - Vector2(150, 390), 60.0])
	return all

## A game of bagh-chal: there a finger points at the board (scripts/village/board_game.gd).
func _at_board() -> bool: return ui.mode == "game" and ui.aside != 0.0

## Pottery, weaving, momo: there every finger is your hand (scripts/house/craft.gd).
func _at_craft() -> bool: return ui.mode == "game" and player.seat and player.seat.get_parent() is Craft

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		if on and event.pressed and not OS.has_feature("mobile"): _show(false)
	elif event is InputEventScreenTouch:
		if event.long_press: return          # Android says once more that a resting finger is down
		if event.canceled: _began.erase(event.index)          # it took the finger for itself (back, a call): no tap
		if not on: _show(true)
		if event.pressed: _down(event.index, event.position)
		else: _up(event.index, event.position)
		pad.queue_redraw()
	elif event is InputEventScreenDrag and _does.has(event.index): _drag(event)

func _down(finger: int, at: Vector2) -> void:
	_began[finger] = [at, Time.get_ticks_msec()]
	for button: Array in _buttons():
		if at.distance_to(button[2]) < button[3] * 1.2:
			_does[finger] = button[0]; buzz(20, 0.2)
			if button[0] == "run": _fast = not Input.is_action_pressed("run"); return _push(_stick)          # no key goes down: it only counts together with the stick
			match button[0]:
				"picture_back": ui.mode = "play"
				"picture_open": Photos.open(photos.seen)
				"picture_drop": photos.drop()
				"picture_last": photos.turn(-1)
				"picture_next": photos.turn(1)
				"camera_away": photos.lower()
				"camera_shoot": photos.shoot()
			if button[0].begins_with("page_"): ui.show_page(int(button[0].trim_prefix("page_")))
			return _press(button[0], true)
	if _at_board(): _does[finger] = "point"; get_tree().call_group("tapped", "touch", at)
	elif _at_craft(): _does[finger] = "look"; get_tree().call_group("tapped", "touch", at)
	elif ui.mode == "play" and _on_map(at): _does[finger] = "look"          # not the stick: a tap here opens the big map
	elif ui.mode in ["play", "game"]: _does[finger] = "stick" if at.x < pad.size.x * 0.42 and "stick" not in _does.values() else "look"
	looking = "look" in _does.values()

func _drag(event: InputEventScreenDrag) -> void:
	if _does[event.index] == "point": get_tree().call_group("tapped", "point", event.position)
	elif _does[event.index] == "stick":
		_push((event.position - _began[event.index][0]) / PUSH)
	elif _does[event.index] == "look" or _does[event.index] == "use" and ui.mode == "play":          # sweep and look around with one thumb
		var turn := InputEventMouseMotion.new(); turn.relative = event.relative * LOOK
		get_viewport().push_input.call_deferred(turn, true)
	pad.queue_redraw()

func _up(finger: int, at: Vector2) -> void:
	var does: String = _does.get(finger, ""); _does.erase(finger); looking = "look" in _does.values()
	var walks := ui.mode == "play"          # only there a slow finger looks around; everywhere else it may take its time
	var tapped: bool = _began.has(finger) and at.distance_to(_began[finger][0]) < (TAP if walks else TAP * 2.0) and (not walks or Time.get_ticks_msec() - _began[finger][1] < 400)
	if does == "stick":
		_push(Vector2.ZERO)
		if tapped: _tap(at)
	elif does == "" and ui.mode in ["book", "album"] and _began.has(finger) and absf(at.x - _began[finger][0].x) > maxf(140.0, 2.0 * absf(at.y - _began[finger][0].y)): ui.turn_page(-1 if at.x > _began[finger][0].x else 1)
	elif does == "point" and _began.has(finger): get_tree().call_group("tapped", "tap", at)
	elif does not in ["", "look", "run"]: _press(does, false)
	elif tapped: _tap(at)

## A tap anywhere reads on; on an answer it chooses it; on a thing it uses it, and walks there first; on the star it turns your head.
func _tap(at: Vector2) -> void:
	if ui.mode == "album": return photos.tap(at)
	if photos.up: if photos.last_room().has_point(at): photos.browse()
	if photos.up: return
	match ui.mode:
		"letter": _click("use")
		"book": ui.tap_book(at)
		"game": get_tree().call_group("tapped", "tap", at)
		"play":
			if _on_map(at): _click("notebook")
			elif Decor.held: _click("use")
			else:
				var chosen := player.under(at); var star := guide.touches(at)
				if star and chosen == null and guide.thing and guide.thing.centre().distance_to(player.camera.global_position) < Player.FAR and not player.bike: chosen = guide.thing
				if chosen: player.go_to(chosen); _ring = [at, 0.0]; buzz(20, 0.2)
				elif star: guide.face()
				elif player.aim: _click("use")
		"talk":
			var answers := ui.answers.get_children()
			for i in answers.size(): if answers[i].get_global_rect().grow(20.0).has_point(at): ui._choose(i); return _click("use")
			if answers.is_empty() or ui.line.visible_ratio < 1.0: _click("use")

func _on_map(at: Vector2) -> bool: return ui.get_node("Hud/Minimap").is_visible_in_tree() and ui.get_node("Hud/Minimap").get_global_rect().has_point(at)

func _click(action: String) -> void: _press(action, true); _press(action, false)

func _press(action: String, down: bool) -> void:
	if not InputMap.has_action(action): return          # the pages of the notebook
	var event := InputEventAction.new(); event.action = action; event.pressed = down
	Input.parse_input_event(event)

func _push(way: Vector2) -> void:
	_stick = way.limit_length(1.0); _fast = _fast and way != Vector2.ZERO
	for side: Array in [["left", -_stick.x], ["right", _stick.x], ["forward", -_stick.y], ["back", _stick.y]]:
		if side[1] > 0.12: Input.action_press(side[0], side[1])
		elif Input.is_action_pressed(side[0]): Input.action_release(side[0])
	if (way.length() if player.bike == null else -way.y) >= (0.12 if _fast else SPRINT): Input.action_press("run")          # a bend to the side is no sprint
	elif Input.is_action_pressed("run"): Input.action_release("run")

## Nothing stays pressed when the screen changes under the fingers.
func _let_go() -> void:
	for does: String in _does.values(): if does not in ["stick", "look", "point", "run"]: _press(does, false)
	_does.clear(); _began.clear(); looking = false; _moved = 0.0          # a finger from before is not a tap on the new page
	if _stick: _push(Vector2.ZERO)

func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]: _let_go()
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]: pad.visible = what == NOTIFICATION_UNPAUSED

var _was := []
func _process(delta: float) -> void:
	if not on: return
	_clock -= delta
	if _clock <= 0.0: _clock = 1.0; _inside()
	if _ring[1] < 1.0: _ring[1] += delta * 3.0; pad.queue_redraw()
	pad.modulate.a = 1.0 if ui.mode == "game" else (ui.get_node("Hud") as Control).modulate.a          # in the big scenes the picture is all there is
	_moved = LINGER if _stick else _moved - delta
	var there := _buttons(); var now := [ui.mode, there, ui._page, Decor.fits, player.aim != null]
	for button: Array in there: _seen[button[0]] = [button, _seen[button[0]][1] if button[0] in _seen else 0.0]
	for action: String in _seen.keys():
		var clear: float = _seen[action][1]; var to := 1.0 if action in _does.values() or there.any(func(button: Array) -> bool: return button[0] == action) else 0.0
		if clear == to: continue
		_seen[action][1] = move_toward(clear, to, delta * 6.0); pad.queue_redraw()
		if _seen[action][1] == 0.0: _seen.erase(action)
	if now == _was: return
	if _was and now[0] != _was[0]: _let_go()
	_was = now; pad.queue_redraw()

func _draw_pad() -> void:
	var font: Font = ui.get_node("Hud/Prompt").label_settings.font
	for one: Array in _seen.values().filter(func(each: Array) -> bool: return each[0][0] != "camera_shoot"):          # that one is on the camera
		var button: Array = one[0]; var there: float = one[1]; var at: Vector2 = button[2]; var held: bool = button[0] in _does.values(); var wide: float = button[3] * (0.7 + 0.3 * there) * (0.92 if held else 1.0)          # it grows in and gives under the thumb
		var ready_: bool = button[0] == "use" and (Decor.fits if Decor.held else player.aim or ui.mode == "game" or player.bike) or button[0] == "page_%d" % ui._page or button[0] in ["pause", "notebook", "camera"] or button[0] == "run" and Input.is_action_pressed("run")
		var clear := (0.95 if held or ready_ else 0.85 if button[0] != "use" else 0.6) * there; var gold: bool = ready_ and button[1] and ui.mode != "game" and (not player.bike or button[0] == "run")
		pad.draw_circle(at, wide, Color(0.32, 0.17, 0.07, 0.6 * there) if gold else Color(0.07, 0.04, 0.06, (0.75 if photos.up else 0.5 if held else 0.34) * there), true, -1.0, true); pad.draw_circle(at, wide, Color(GOLD if gold else INK, clear * 0.85), false, 4.0 if gold else 3.0, true)
		if button[1]: pad.draw_string(font, at + Vector2(-wide, 10), button[1], HORIZONTAL_ALIGNMENT_CENTER, wide * 2.0, 36 if button[3] > 90.0 else 30, Color(INK, clear))
		elif ui.mode == "book" or button[0] == "camera_away": for side: float in [-1.0, 1.0]: pad.draw_line(at - Vector2(16, 16 * side), at + Vector2(16, 16 * side), Color(INK, 0.95 * there), 4.0, true)
		elif button[0] in ["picture_last", "picture_next"]: var tip := 9.0 if button[0] == "picture_next" else -9.0; pad.draw_polyline([at + Vector2(-tip, -20), at + Vector2(tip, 0), at + Vector2(-tip, 20)], Color(INK, 0.95 * there), 5.0, true)
		elif button[0] == "pause": for y in [-13, 0, 13]: pad.draw_line(at + Vector2(-19, y), at + Vector2(19, y), Color(INK, 0.9 * there), 4.0, true)
		elif button[0] == "camera":
			pad.draw_polyline([at + Vector2(-22, -10), at + Vector2(-11, -10), at + Vector2(-7, -17), at + Vector2(7, -17), at + Vector2(11, -10), at + Vector2(22, -10), at + Vector2(22, 16), at + Vector2(-22, 16), at + Vector2(-22, -10)], Color(INK, 0.9 * there), 3.0, true)
			pad.draw_circle(at + Vector2(0, 2), 8.0, Color(INK, 0.9 * there), false, 3.0, true)
		else:
			for side: float in [-1.0, 1.0]: pad.draw_polyline([at + Vector2(0, -13), at + Vector2(20 * side, -18), at + Vector2(20 * side, 13), at + Vector2(0, 18), at + Vector2(0, -13)], Color(INK, 0.9 * there), 3.0, true)
	if _ring[1] < 1.0: pad.draw_circle(_ring[0], 30.0 + 40.0 * _ring[1], Color(GOLD, 1.0 - _ring[1]), false, 5.0, true)
	for finger: int in _does:
		if _does[finger] != "stick": continue
		var middle: Vector2 = _began[finger][0]
		var fast := Input.is_action_pressed("run"); var paint := GOLD if fast else INK
		pad.draw_circle(middle, PUSH, Color(paint, 0.8 if fast else 0.45), false, 5.0 if fast else 3.0, true); pad.draw_circle(middle + _stick * PUSH * (1.25 if fast else 1.0), 46.0, Color(paint, 0.6), true, -1.0, true)
