class_name Touch extends CanvasLayer
## Playing with two thumbs: a stick wherever the left one lands, the rest of the screen turns your head, and a few round buttons.
## It presses the same actions as keys and pads do, so nothing else in the game has to know about fingers.
## There from the start on phones; on a computer from the first touch until the next key.

const LOOK := 1.3                    ## how far a finger turns your head, compared with the mouse
const PUSH := 120.0                  ## a full push of the stick
const TAP := 22.0                    ## a finger that moved less than this only tapped
const INK := Color(1.0, 0.95, 0.85)
const BIGGER := 1.3                  ## words and menus are this much larger on a phone

## What a phone lets you feel: the sounds of your own hands, as [milliseconds, strength]. Shorter than 20 many phones do not feel at all.
const FELT := {"hammer": [35, 0.8], "stone_set": [30, 0.6], "log_drop": [30, 0.6], "log_pick": [20, 0.3], "hoe": [25, 0.6], "plant": [20, 0.4], "rice_plant": [20, 0.4],
	"pick_crop": [20, 0.4], "sweep": [20, 0.2], "glass_wipe": [20, 0.2], "knock": [20, 0.5], "basket": [20, 0.4], "cup": [20, 0.3], "plop": [20, 0.3], "switch": [20, 0.5], "tap": [20, 0.3],
	"page": [20, 0.3], "door": [30, 0.5], "door_fall": [250, 0.9], "hop": [20, 0.4], "land": [40, 0.7], "bell_bike": [20, 0.4], "temple_bell": [200, 0.4], "thunder_near": [400, 0.4],
	"lamp_on": [30, 0.4], "lamp_off": [20, 0.3], "job_done": [60, 0.4], "star_chime": [60, 0.3]}

static var on := OS.has_feature("mobile")
static var motor: Callable = Input.vibrate_handheld          ## the tests put their own here
static var looking := false          ## a finger is turning your head just now

@export var ui: UI
@export var player: Player
@onready var pad: Control = $Pad
var _does := {}                      ## finger: "stick", "look", "point", or the action of the button it holds
var _began := {}                     ## finger: where and when
var _stick := Vector2.ZERO
var _dressed := false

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
	var goal: Label = ui.get_node("Hud/Goal"); goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; goal.offset_right = wide - 280.0; var hint: Control = ui.get_node("Hud/Guide/Hint"); hint.offset_left += aside; hint.offset_right += aside
	ui.get_node("Hud/Toasts").offset_top += 116.0; ui.answers.add_theme_constant_override("separation", 40); ui.get_node("Talk").grow_vertical = Control.GROW_DIRECTION_BEGIN
	var page: Control = ui.get_node("Book/Page"); page.pivot_offset = page.size / 2.0; page.scale = Vector2.ONE * 1.12
	for part: String in ["Buttons", "Options"]: ui.get_node("Menu/" + part).scale = Vector2.ONE * BIGGER
	var letters := {}          # some lines share theirs
	for words: String in ["Hud/Prompt", "Hud/Goal", "Talk/Line", "Talk/Speaker"]: letters[ui.get_node(words).label_settings] = true
	for line: KeyLine in get_tree().get_nodes_in_group("key_lines").filter(func(one: Node) -> bool: return not ui.is_ancestor_of(one)):          # the small games
		letters[line.label_settings] = true
		if line.get_parent() is CanvasLayer: line.offset_top = -80.0; line.offset_bottom = -26.0; line.offset_right = aside * 2.0
		if line.has_node("../Title"): letters[line.get_node("../Title").label_settings] = true
	for one: LabelSettings in letters: one.font_size = roundi(one.font_size * BIGGER)
	get_tree().call_group("key_lines", "refresh")
	var screen := Vector2(DisplayServer.screen_get_size()); var safe := DisplayServer.get_display_safe_area()
	if safe.size.x > 0 and OS.has_feature("mobile"): ui.get_node("Hud").offset_left = safe.position.x / screen.x * get_viewport().get_visible_rect().size.x

static func buzz(ms: int, strength: float) -> void: if on and Settings.values.vibration: motor.call(ms, strength)

## [action, word on it, middle, radius]
func _buttons() -> Array:
	var end := pad.size; var all := [["pause", "", Vector2(end.x - 80, 80), 46.0], ["notebook", "", Vector2(end.x - 200, 80), 46.0]]
	if ui.mode == "book": return [["notebook", "", Vector2(end.x - 80, 80), 46.0]]
	if _at_board(): return [all[0], ["jump", "Get up", Vector2(end.x - 150 if ui.aside > 0.0 else 150.0, end.y - 130), 76.0]]
	if ui.mode not in ["play", "game"]: return []
	var riding := player.bike != null; var says := KeyLine.names_now(get_tree()); var use := ["use", says.get("use", "Use"), end - Vector2(180, 170), 96.0]; var jump := ["jump", says.get("jump", "Jump"), end - Vector2(385, 110), 68.0]
	if ui.mode == "game": return [all[0]] + [use, jump].filter(func(button: Array) -> bool: return button[0] in says)          # the hints of a small game name every button that does something
	if riding or Decor.held: use[1] = "Get off" if riding else ui.put_word()
	all.append(use)
	if Decor.held or player.seat or riding: jump[1] = "Back" if Decor.held else "Stand up" if player.seat else "Hop"
	all.append(jump)
	if riding or ui.other(): all.append(["bell", "Bell" if riding else ui.other(), end - Vector2(150, 390), 60.0])
	return all

## A game of bagh-chal: there a finger points at the board (scripts/village/board_game.gd).
func _at_board() -> bool: return ui.mode == "game" and ui.aside != 0.0

## Pottery, weaving, momo: there every finger is your hand (scripts/house/craft.gd).
func _at_craft() -> bool: return ui.mode == "game" and player.seat and player.seat.get_parent() is Craft

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		if on and event.pressed and not OS.has_feature("mobile"): _show(false)
	elif event is InputEventScreenTouch:
		if not on: _show(true)
		if event.pressed: _down(event.index, event.position)
		else: _up(event.index, event.position)
		pad.queue_redraw()
	elif event is InputEventScreenDrag and _does.has(event.index): _drag(event)

func _down(finger: int, at: Vector2) -> void:
	_began[finger] = [at, Time.get_ticks_msec()]
	for button: Array in _buttons():
		if at.distance_to(button[2]) < button[3] * 1.2: _does[finger] = button[0]; buzz(20, 0.2); return _press(button[0], true)
	if _at_board(): _does[finger] = "point"; get_tree().call_group("tapped", "touch", at)
	elif _at_craft(): _does[finger] = "look"; get_tree().call_group("tapped", "touch", at)
	elif ui.mode == "play" and _on_map(at): _does[finger] = "look"          # not the stick: a tap here opens the big map
	elif ui.mode in ["play", "game"]: _does[finger] = "stick" if at.x < pad.size.x * 0.42 and "stick" not in _does.values() else "look"
	looking = "look" in _does.values()

func _drag(event: InputEventScreenDrag) -> void:
	if _does[event.index] == "point": get_tree().call_group("tapped", "point", event.position)
	elif _does[event.index] == "stick": _push((event.position - _began[event.index][0]) / PUSH)
	elif _does[event.index] == "look" or _does[event.index] == "use" and ui.mode == "play":          # sweep and look around with one thumb
		var turn := InputEventMouseMotion.new(); turn.relative = event.relative * LOOK
		get_viewport().push_input.call_deferred(turn, true)
	pad.queue_redraw()

func _up(finger: int, at: Vector2) -> void:
	var does: String = _does.get(finger, ""); _does.erase(finger); looking = "look" in _does.values()
	var walks := ui.mode == "play"          # only there a slow finger looks around; everywhere else it may take its time
	var tapped: bool = _began.has(finger) and at.distance_to(_began[finger][0]) < (TAP if walks else TAP * 2.0) and (not walks or Time.get_ticks_msec() - _began[finger][1] < 400)
	if does == "stick": _push(Vector2.ZERO)
	elif does == "point": get_tree().call_group("tapped", "tap", at)
	elif does not in ["", "look"]: _press(does, false)
	elif tapped: _tap(at)

## A tap anywhere reads on; on an answer it chooses it; on what you look at it uses it.
func _tap(at: Vector2) -> void:
	match ui.mode:
		"letter": _click("use")
		"book": ui.tap_book(at)
		"game": get_tree().call_group("tapped", "tap", at)
		"play":
			if _on_map(at): _click("notebook")
			elif player.aim or Decor.held: _click("use")
		"talk":
			var answers := ui.answers.get_children()
			for i in answers.size(): if answers[i].get_global_rect().grow(20.0).has_point(at): ui._choose(i); return _click("use")
			if answers.is_empty() or ui.line.visible_ratio < 1.0: _click("use")

func _on_map(at: Vector2) -> bool: return ui.get_node("Hud/Minimap").visible and ui.get_node("Hud/Minimap").get_global_rect().has_point(at)

func _click(action: String) -> void: _press(action, true); _press(action, false)

func _press(action: String, down: bool) -> void:
	var event := InputEventAction.new(); event.action = action; event.pressed = down
	Input.parse_input_event(event)

func _push(way: Vector2) -> void:
	_stick = way.limit_length(1.0)
	for side: Array in [["left", -_stick.x], ["right", _stick.x], ["forward", -_stick.y], ["back", _stick.y]]:
		if side[1] > 0.12: Input.action_press(side[0], side[1])
		elif Input.is_action_pressed(side[0]): Input.action_release(side[0])
	if way.length() > 1.15 and player.bike == null: Input.action_press("run")
	elif Input.is_action_pressed("run"): Input.action_release("run")

## Nothing stays pressed when the screen changes under the fingers.
func _let_go() -> void:
	for does: String in _does.values(): if does not in ["stick", "look", "point"]: _press(does, false)
	_does.clear(); _began.clear(); looking = false          # a finger from before is not a tap on the new page
	if _stick: _push(Vector2.ZERO)

func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]: _let_go()
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]: pad.visible = what == NOTIFICATION_UNPAUSED

var _was := []
func _process(_delta: float) -> void:
	if not on: return
	pad.modulate.a = 1.0 if ui.mode == "game" else (ui.get_node("Hud") as Control).modulate.a          # in the big scenes the picture is all there is
	var now := [ui.mode, player.bike != null, player.seat != null, player.aim != null, ui.aside, KeyLine.names_now(get_tree()), ui.other(), Decor.held, Decor.fits]
	if now == _was: return
	if _was and now[0] != _was[0]: _let_go()
	_was = now; pad.queue_redraw()

func _draw_pad() -> void:
	var font: Font = ui.get_node("Hud/Prompt").label_settings.font
	for button: Array in _buttons():
		var at: Vector2 = button[2]; var wide: float = button[3]; var held: bool = button[0] in _does.values()
		var clear := 0.95 if held or button[0] == "use" and (Decor.fits if Decor.held else player.aim or ui.mode == "game" or player.bike) else 0.55
		pad.draw_circle(at, wide, Color(0.07, 0.04, 0.06, 0.42 if held else 0.26), true, -1.0, true); pad.draw_circle(at, wide, Color(INK, clear * 0.8), false, 3.0, true)
		if button[1]: pad.draw_string(font, at + Vector2(-wide, 10), button[1], HORIZONTAL_ALIGNMENT_CENTER, wide * 2.0, 36 if wide > 90.0 else 30, Color(INK, clear))
		elif button[0] == "pause": for y in [-13, 0, 13]: pad.draw_line(at + Vector2(-19, y), at + Vector2(19, y), Color(INK, 0.9), 4.0, true)
		else:
			for side: float in [-1.0, 1.0]: pad.draw_polyline([at + Vector2(0, -13), at + Vector2(20 * side, -18), at + Vector2(20 * side, 13), at + Vector2(0, 18), at + Vector2(0, -13)], Color(INK, 0.9), 3.0, true)
	for finger: int in _does:
		if _does[finger] != "stick": continue
		var middle: Vector2 = _began[finger][0]
		pad.draw_circle(middle, PUSH, Color(INK, 0.45), false, 3.0, true); pad.draw_circle(middle + _stick * PUSH, 46.0, Color(INK, 0.55), true, -1.0, true)
