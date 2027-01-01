extends Control
## The first thing you see: our valley at dusk. It is light enough to be here at once, and loads the real valley behind it.

const VALLEY := "res://scenes/main.tscn"
const DEPTH := {"Peaks": 6.0, "Far": 12.0, "Village": 24.0, "House": 44.0}
const EDGE := Vector2(-50, -24)          ## the pictures are this much larger than the screen, so that they can move

var _drift := Vector2.ZERO
var _going := false
var _sure := false

func _ready() -> void:
	Settings.read(); if Touch.on: Touch.calm()
	Settings.apply(get_tree()); $Waking/Card.hide()
	$Version.text = "Version " + ProjectSettings.get_setting("application/config/version")
	_saved(); Game.looked.connect(_news); Game.look(); $Buttons/Resume.pressed.connect(_go.bind(false))
	$Buttons/New.pressed.connect(_new)
	$Buttons/Settings.pressed.connect(func() -> void: _settings(not $Options.visible))
	$Options.shut.connect(_settings.bind(false)); $Options.brought.connect(func() -> void: _settings(false); _saved(); $Buttons/Resume.grab_focus(); Sound.play("star_chime"))
	$Buttons/Quit.pressed.connect(get_tree().quit)
	(($Buttons/Resume if $Buttons/Resume.visible else $Buttons/New) as Button).grab_focus.call_deferred()
	for map in ["bumps", "colour"]: ResourceLoader.load_threaded_request("res://art/nature/%s.png" % map)          # a fifth of a second to unpack: beside the rest, not in its way
	ResourceLoader.load_threaded_request(VALLEY)
	Sound.mood("arrival"); Sound.radio.off()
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
	$Options.visible = open; $Version.visible = not open          # on a short phone it would lie under the card
	create_tween().tween_property($Picture, "modulate", Color(0.42, 0.36, 0.50) if open else Color.WHITE, 0.4)

func _go(fresh: bool) -> void:
	if _going: return
	_going = true
	Main.fresh = fresh
	_settings(false)
	var tween := create_tween().set_parallel()
	tween.tween_property($Buttons, "modulate:a", 0.0, 0.5)
	$Waking/Card.show(); $Waking/Card.modulate.a = 0.0; $Waking.far = 0.0; tween.tween_property($Waking/Card, "modulate:a", 1.0, 0.5).set_delay(0.3)
	tween.tween_property($Picture, "scale", Vector2(1.10, 1.10), 14.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	$Buttons.process_mode = Node.PROCESS_MODE_DISABLED

## The stripes run along while the valley gets ready. When they arrive, so do you.
var _far := 0.0
var _waits := 0.0
func _walk(delta: float) -> void:
	var progress := []
	var state := ResourceLoader.load_threaded_get_status(VALLEY, progress)
	_far = move_toward(_far, progress[0] if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS else 1.0, delta * 0.8); $Waking.far = _far
	_waits += delta
	if state == ResourceLoader.THREAD_LOAD_LOADED and _far >= 1.0 and (not Game.busy() or _waits > 12.0):          # perhaps a newer game is on its way
		_going = false
		var tween := create_tween()
		tween.tween_interval(0.05)          # one whole picture of it, before nothing moves
		tween.tween_callback(func() -> void:          # change_scene would draw one empty picture first, and on a phone that one stays for six seconds
			Main.view = ImageTexture.create_from_image(get_viewport().get_texture().get_image())          # this very page stays until the valley has drawn itself
			var valley: Node = ResourceLoader.load_threaded_get(VALLEY).instantiate(); get_tree().root.add_child(valley); get_tree().current_scene = valley; queue_free())
	elif state == ResourceLoader.THREAD_LOAD_FAILED:
		_going = false
		$Waking/Card/Rows/Words.text = "The valley could not be opened. Please install the game again."
