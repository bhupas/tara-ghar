extends Control
## The first thing you see: our valley at dusk. It is light enough to be here at once, and loads the real valley behind it.

const VALLEY := "res://scenes/main.tscn"
const DEPTH := {"Peaks": 6.0, "Far": 11.0, "Middle": 18.0, "Village": 30.0, "House": 46.0, "Front": 90.0}
const EDGE := Vector2(-50, -24)          ## the pictures are this much larger than the screen, so that they can move
const PAWS := 13

var _drift := Vector2.ZERO
var _going := false
var _sure := false

func _ready() -> void:
	Settings.read()
	Settings.apply(get_tree())
	$Version.text = "Version " + ProjectSettings.get_setting("application/config/version")
	_saved(); Game.looked.connect(_news); Game.look(); $Buttons/Resume.pressed.connect(_go.bind(false))
	$Buttons/New.pressed.connect(_new)
	$Buttons/Settings.pressed.connect(func() -> void: _settings(not $Options.visible))
	$Options.brought.connect(func() -> void: _settings(false); _saved(); $Buttons/Resume.grab_focus(); Sound.play("star_chime"))
	$Buttons/Quit.pressed.connect(get_tree().quit)
	(($Buttons/Resume if $Buttons/Resume.visible else $Buttons/New) as Button).grab_focus.call_deferred()
	for i in PAWS:
		var paw := TextureRect.new()
		paw.texture = preload("res://art/ui/paw.png")
		paw.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paw.size = Vector2(38, 38)
		paw.pivot_offset = paw.size / 2.0
		var x := 160.0 + i * 84.0
		paw.position = Vector2(x, 985.0 - 14.0 * sin(i * 0.55) + (15.0 if i % 2 else -15.0))
		paw.rotation = 1.45 + 0.12 * sin(i * 1.3)
		paw.self_modulate = Color(9.0, 7.0, 5.0)       # the print is dark brown; here it has to shine
		paw.modulate.a = 0.0
		$Paws.add_child(paw)
	for map in ["bumps", "colour"]: ResourceLoader.load_threaded_request("res://art/nature/%s.png" % map)          # a fifth of a second to unpack: beside the rest, not in its way
	ResourceLoader.load_threaded_request(VALLEY)
	Sound.mood("arrival")
	$Fade.color.a = 1.0
	create_tween().tween_property($Fade, "color:a", 0.0, 1.8)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if $Options.visible: _settings(false)
		else: get_tree().quit()

func _process(delta: float) -> void:
	var mouse := get_viewport().get_mouse_position() / get_viewport_rect().size - Vector2(0.5, 0.5)
	var t := Time.get_ticks_msec() * 0.001
	_drift = _drift.lerp(mouse.clampf(-0.5, 0.5) + Vector2(sin(t * 0.11), 0.0) * 0.35, 1.0 - exp(-2.0 * delta))
	for layer: String in DEPTH:
		var picture: Control = $Picture.get_node(layer)
		picture.position = EDGE + Vector2(-_drift.x * DEPTH[layer], -_drift.y * DEPTH[layer] * 0.35)
	if _going: _walk(delta)

func _unhandled_input(event: InputEvent) -> void:
	if $Options.visible and (event.is_action_pressed("ui_cancel") or event is InputEventMouseButton and event.pressed):          # beside the card
		_settings(false)
		$Buttons/Settings.grab_focus()

func _saved() -> void:
	var before := Game.written(); $Buttons/Resume.visible = not before.is_empty(); $Buttons/New.theme_type_variation = "Card" if before else "Gold"
	if before: $Buttons/Resume/Under.text = Game.short(before)

## She has played on another device since.
func _news(other: Dictionary) -> void:
	var what := Game.weigh(other)
	if what == "" or _going and (Main.fresh or what == "ask"): return
	if what == "take": $Options.bring(other, Game.twin.at)
	else: _settings(true); $Options.ask(other, Game.twin.at)

## A new story writes over the old one, so that takes two taps.
func _new() -> void:
	var button: Button = $Buttons/New; var words := button.text
	if not $Buttons/Resume.visible or _sure: return _go(true)
	_sure = true; button.text = "Start over? Once more"
	await get_tree().create_timer(4.0).timeout
	_sure = false; button.text = words

## The valley steps back into the dark while you choose, so the words are easy to read.
func _settings(open: bool) -> void:
	$Options.visible = open
	create_tween().tween_property($Picture, "modulate", Color(0.42, 0.36, 0.50) if open else Color.WHITE, 0.4)

func _go(fresh: bool) -> void:
	if _going: return
	_going = true
	Main.fresh = fresh
	_settings(false)
	var tween := create_tween().set_parallel()
	tween.tween_property($Buttons, "modulate:a", 0.0, 0.5)
	tween.tween_property($Name, "modulate:a", 0.0, 0.8)
	tween.tween_property($Picture, "scale", Vector2(1.10, 1.10), 14.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	$Buttons.process_mode = Node.PROCESS_MODE_DISABLED

## Kitler walks towards the house while the valley gets ready. When he arrives, so do you.
var _steps := 0.0
var _waits := 0.0
func _walk(delta: float) -> void:
	var progress := []
	var state := ResourceLoader.load_threaded_get_status(VALLEY, progress)
	_steps = move_toward(_steps, progress[0] * PAWS if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS else float(PAWS), delta * 10.0)
	for i in PAWS: $Paws.get_child(i).modulate.a = clampf(_steps - i, 0.0, 1.0) * 0.9
	_waits += delta
	if state == ResourceLoader.THREAD_LOAD_LOADED and _steps >= PAWS and (not Game.busy() or _waits > 12.0):          # perhaps a newer game is on its way
		_going = false
		var tween := create_tween()
		tween.tween_property($Fade, "color:a", 1.0, 0.8); tween.parallel().tween_property($Fade/Waking, "modulate:a", 1.0, 0.8)
		tween.tween_interval(0.05)          # one whole picture of it, before nothing moves
		tween.tween_callback(func() -> void:          # change_scene would draw one empty picture first, and on a phone that one stays for six seconds
			var valley: Node = ResourceLoader.load_threaded_get(VALLEY).instantiate(); get_tree().root.add_child(valley); get_tree().current_scene = valley; queue_free())
	elif state == ResourceLoader.THREAD_LOAD_FAILED:
		_going = false
		$Name/Under.text = "The valley could not be opened. Please install the game again."
		$Name.modulate.a = 1.0
