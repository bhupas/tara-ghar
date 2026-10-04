class_name UI extends CanvasLayer
## Everything written on the screen. It stays small and quiet, and never puts a box over the valley.

signal closed                       ## the letter was put away
signal new_story
signal go_on

const OPTIONS := [["Text size", "text", 0.8, 1.5], ["Look speed", "look", 0.3, 2.5], ["View width", "fov", 60.0, 95.0], ["All sound", "Master", 0.0, 1.0], ["Music", "Music", 0.0, 1.0], ["Weather and nature", "World", 0.0, 1.0],
	["Steps and things", "Effects", 0.0, 1.0], ["Minimap", "minimap"], ["Head movement", "head_bob"], ["Look upside down", "invert"], ["Full screen", "fullscreen"], ["Picture quality", "quality"]]
const NICE := {"log": "logs", "rupees": "rupees", "rice": "rice", "lentils": "lentils"}

@export var player: Player
@onready var line: Label = $Talk/Line
@onready var answers: VBoxContainer = $Talk/Answers

var mode := "play": set = _set_mode ## play, talk, book, letter, menu, dark
var _lines: Array = []
var _chosen := 0
var _since := 0.0
var _seen := Image.create_empty(64, 64, false, Image.FORMAT_L8)
var _seen_texture: ImageTexture
var _title := true

func _ready() -> void:
	_seen_texture = ImageTexture.create_from_image(_seen)
	$Hud/Minimap.material.set_shader_parameter("seen", _seen_texture)
	$Book/Page/Map.material.set_shader_parameter("seen", _seen_texture)
	$Hud/Prompt.text = ""; $Hud/Goal.modulate.a = 0.0; $Talk.visible = false
	Story.talk_changed.connect(_on_talk)
	Story.step_changed.connect(_on_step)
	Story.toast.connect(toast)
	Game.item_changed.connect(_on_item)
	Game.lamp_lit.connect(func(_id: int) -> void: toast("Lamp %d of 108" % Game.lamps.size()))
	Game.loaded.connect(_load_seen)
	if player: player.aim_changed.connect(func(_thing, prompt: String) -> void: $Hud/Prompt.text = "%s   %s" % [_key("use"), prompt] if prompt else "")
	$Menu/Buttons/Resume.pressed.connect(func() -> void:
		if _title: _title = false; go_on.emit()
		else: mode = "play")
	$Menu/Buttons/New.pressed.connect(func() -> void: _title = false; new_story.emit())
	$Menu/Buttons/Settings.pressed.connect(func() -> void: $Menu/Options.visible = not $Menu/Options.visible)
	$Menu/Buttons/Quit.pressed.connect(func() -> void: get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST))
	_make_options()
	_apply()

func _set_mode(value: String) -> void:
	mode = value
	$Hud.visible = value in ["play", "talk"]
	$Hud/Dot.visible = value == "play"
	$Book.visible = value == "book"
	$Letter.visible = value == "letter"
	$Menu.visible = value == "menu"
	get_tree().paused = value == "menu" and not _title
	if player: player.frozen = value != "play"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value == "menu" else Input.MOUSE_MODE_CAPTURED
	if value == "menu":
		$Menu/Dim.color.a = 0.25 if _title else 0.62
		$Menu/Buttons/Quit.text = "Leave" if _title else "Save and leave"
		$Menu/Buttons/Resume.visible = not _title or FileAccess.file_exists(Game.save_path)
		(($Menu/Buttons/Resume if $Menu/Buttons/Resume.visible else $Menu/Buttons/New) as Button).grab_focus()
	if value == "book": _fill_book()

func _input(event: InputEvent) -> void:
	if event.is_echo(): return
	if event.is_action_pressed("pause"):
		match mode:
			"play", "talk": mode = "menu"
			"menu": if not _title: mode = "talk" if Story.talk else "play"
			"book": mode = "play"
	elif event.is_action_pressed("notebook") and mode in ["play", "book"]:
		mode = "play" if mode == "book" else "book"
		Sound.play("notebook")
	elif event.is_action_pressed("minimap") and mode == "play":
		Settings.put("minimap", not Settings.values.minimap, get_tree()); _apply()
	elif mode == "letter" and _since > 1.0 and event.is_action_pressed("use"):
		closed.emit()
	elif mode == "talk" and event.is_action_pressed("use"): _next()
	elif mode == "talk" and answers.get_child_count() and (event.is_action_pressed("forward") or event.is_action_pressed("back")):
		_choose(_chosen + (1 if event.is_action_pressed("back") else -1))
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
	if mode == "play": mode = "talk"
	_lines = talk.lines.duplicate()
	_show_line()

## Somebody calls out as you pass. You do not have to stop.
func call_out(who: String, words: String) -> void:
	if mode != "play": return
	_lines = []
	$Talk.visible = true
	_write([who, words])
	line.visible_ratio = 1.0
	await get_tree().create_timer(5.0).timeout
	if Story.talk.is_empty() and line.text == words: $Talk.visible = false

func _show_line() -> void:
	_write(_lines.pop_front())
	if _lines.is_empty() and "choose" in Story.talk:
		for answer: Dictionary in Story.talk.choose:
			var label := Label.new()
			label.label_settings = $Hud/Prompt.label_settings
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.set_meta("text", answer.text)
			answers.add_child(label)
		_choose(0)

func _write(said: Array) -> void:
	$Talk/Speaker.text = Story.names.get(said[0], "")
	line.text = said[1]
	line.modulate = Color(0.86, 0.84, 0.95) if said[0] == "note" else Color.WHITE
	line.visible_ratio = 0.0
	_since = 0.0
	for old in answers.get_children(): answers.remove_child(old); old.queue_free()

func _choose(i: int) -> void:
	_chosen = wrapi(i, 0, answers.get_child_count())
	for n in answers.get_child_count():
		var label: Label = answers.get_child(n)
		label.text = ("%s   " % _key("use") if n == _chosen else "") + label.get_meta("text")
		label.modulate = Color(1.0, 0.86, 0.5) if n == _chosen else Color(1, 1, 1, 0.6)

func _next() -> void:
	if _since < 0.15: return
	if line.visible_ratio < 1.0: line.visible_ratio = 1.0
	elif _lines.size(): _show_line()
	else: Story.finish_talk(_chosen if answers.get_child_count() else -1)

# ---- notebook, map, small notes

func _on_step(step: Dictionary) -> void:
	$Hud/Goal.text = step.today
	var tween := create_tween()
	tween.tween_property($Hud/Goal, "modulate:a", 1.0, 1.2).set_delay(1.0)
	tween.tween_property($Hud/Goal, "modulate:a", 0.0, 2.5).set_delay(9.0)

func _fill_book() -> void:
	var step := Story.step
	$Book/Page/Chapter.text = step.chapter
	$Book/Page/Goals.text = "%s\n\nToday\n%s\n\nI wonder\n%s" % [step.big, step.today, step.wonder]
	$Book/Page/Lamps.text = "%d of 108 lamps" % Game.lamps.size()
	var bag := []
	for item: String in Game.items:
		if Game.items[item] > 0: bag.append("%d %s" % [Game.items[item], _nice(item, Game.items[item])])
	$Book/Page/Bag.text = "In my bag: " + (", ".join(bag) if bag else "nothing but the letter")
	var at := player.rig.global_position
	_pin($Book/Page/Map/You, Vector2(at.x, at.z))
	$Book/Page/Map/You.rotation = -player.rig.rotation.y
	var goal := place(step.at)
	_pin($Book/Page/Map/Goal, Vector2(goal.x, goal.z))

static func place(id: String) -> Vector3:
	if id in Ground.world.places:
		var p: Array = Ground.world.places[id]
		return Vector3(p[0], p[1], p[2])
	for home: Dictionary in Ground.world.homes:
		if home.id == id: return Vector3(home.x, home.y, home.z)
	return Vector3.ZERO

func _pin(pin: Control, at: Vector2) -> void:
	var zoom := 0.86
	pin.pivot_offset = pin.size / 2.0
	pin.position = (at / (Ground.SIZE * zoom) + Vector2(0.5, 0.5)) * $Book/Page/Map.size - pin.size / 2.0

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
	if Game.flags.get("seen") is PackedByteArray and Game.flags.seen.size() == 64 * 64:
		_seen = Image.create_from_data(64, 64, false, Image.FORMAT_L8, Game.flags.seen)
	else: _seen.fill(Color.BLACK)
	_seen_texture.update(_seen)

func _nice(item: String, amount: int) -> String:
	if item.begins_with("seed_"): return Market.goods.sell[item.trim_prefix("seed_")].one + (" seeds" if amount > 1 else " seed")
	if item in Market.goods.sell: return Market.goods.sell[item].one if amount == 1 else Market.goods.sell[item].many
	return "log" if item == "log" and amount == 1 else NICE.get(item, item)

var _had := {}
func _on_item(item: String, count: int) -> void:
	var change: int = count - _had.get(item, 0)
	_had[item] = count
	if change and mode != "menu": toast("%+d %s" % [change, _nice(item, absi(change))])

func toast(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.label_settings = $Hud/Goal.label_settings
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	$Hud/Toasts.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 1.0).set_delay(3.0)
	tween.tween_callback(label.queue_free)

func fade(dark: float, seconds: float) -> void:
	await create_tween().tween_property($Fade, "color:a", dark, seconds).finished

func show_letter() -> void:
	mode = "letter"
	_since = 0.0
	$Letter.modulate.a = 0.0
	$Letter/Hint.text = "%s   Go and see" % _key("use")
	move_child($Letter, -1)
	create_tween().tween_property($Letter, "modulate:a", 1.0, 1.5)

## The key or button that does this, for the last thing the player touched.
func _key(action: String) -> String:
	var pad := Input.get_connected_joypads().size() > 0
	return {"use": "Ⓐ" if pad else "E"}.get(action, "")

# ---- settings

func _make_options() -> void:
	for option: Array in OPTIONS:
		var key: String = option[1]
		var name_label := Label.new()
		name_label.text = option[0]
		$Menu/Options.add_child(name_label)
		var control: Control
		if option.size() == 4:
			control = HSlider.new()
			control.min_value = option[2]; control.max_value = option[3]; control.step = (option[3] - option[2]) / 20.0
			control.value = Settings.values[key]
			control.value_changed.connect(func(v: float) -> void: _set_option(key, v))
		elif key == "quality":
			control = OptionButton.new()
			for q: String in ["Light", "Normal", "Beautiful"]: control.add_item(q)
			control.selected = Settings.values[key]
			control.item_selected.connect(func(i: int) -> void: _set_option(key, i))
		else:
			control = CheckButton.new()
			control.button_pressed = Settings.values[key]
			control.toggled.connect(func(on: bool) -> void: _set_option(key, on))
		control.custom_minimum_size = Vector2(380, 44)
		$Menu/Options.add_child(control)

func _set_option(key: String, value: Variant) -> void:
	Settings.put(key, value, get_tree())
	_apply()

func _apply() -> void:
	$Hud/Minimap.visible = Settings.values.minimap
	for pair: Array in [[$Talk/Line, 34], [$Talk/Speaker, 26], [$Hud/Prompt, 26], [$Hud/Goal, 30]]:
		pair[0].label_settings.font_size = roundi(pair[1] * Settings.values.text)
