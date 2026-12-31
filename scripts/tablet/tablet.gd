class_name Tablet extends CanvasLayer
## One tablet, as people around 1970 thought of the year 2000, for everything you want to know: today, map, camera, pictures, farm, house, settings.
## The bar at the left is the same everywhere. With the camera you look and walk through the screen.

const APPS := {"today": "", "map": "", "camera": "", "gallery": "", "farm": "has_seeds", "house": "room_living", "settings": ""}          ## and what must have happened before its key is there
const RIM := 46.0                    ## the shell, the same all round
const HIGH := 1040.0
const WORDS := "res://data/tablet.json"
static var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORDS))

@export var ui: UI
@onready var room: Control = $Room
@onready var body: Control = $Room/Body
@onready var screen: Control = $Room/Body/Screen
@onready var keys: Control = $Room/Body/Keys
@onready var camera: Photos = $Room/Body/Screen/Camera
@onready var look: ShaderMaterial = $Room/Body/Shell.material
var app := "today"                   ## what is on the screen, or was when you put it away
var up := false
var _moves: Tween

func _ready() -> void:
	room.resized.connect(_fit); _fit(); screen.get_node("Bar/Row/Title").draw.connect(_stripes); body.position.y = room.size.y - 2.0; body.modulate.a = 0.01; body.show()
	for key: Button in keys.get_children(): key.pressed.connect(func() -> void: Sound.play("switch"); open(key.name.to_lower()); _light())
	$Room/Body/Away.pressed.connect(func() -> void: Sound.play("switch"); away())
	for i in 3: await get_tree().process_frame          # its shaders are built behind the black of the beginning, not when you first lift it
	body.modulate.a = 1.0; if not up: body.hide(); room.hide()

func _fit() -> void:
	var hole: Vector2 = Touch.cut.call() * room.size.x; body.size = Vector2(minf(room.size.x - 2.0 * maxf(24.0, maxf(hole.x, hole.y) + 8.0), 2200.0), HIGH); body.position.x = (room.size.x - body.size.x) / 2.0
	look.set_shader_parameter("size", body.size); look.set_shader_parameter("hole", Vector4(RIM, RIM, body.size.x - 2.0 * RIM, body.size.y - 2.0 * RIM))

static func has(which: String) -> bool: return APPS[which] == "" or Game.has_flag(APPS[which])

## Only when you stand in the valley with free hands.
func browses() -> bool: return ui.mode == "tablet" or ui.mode == "play" and not ui.player.frozen

func open(which: String) -> void:
	if not browses(): return
	if which == "camera": camera.raise()
	else: camera.up = false; show_app(which); ui.mode = "tablet"

func away() -> void:
	if camera.up: camera.lower()
	else: ui.mode = "play"

## What the new mode of the game means for it.
func follow(mode: String) -> void:
	if mode == "tablet": show_app(app if app != "camera" and has(app) else "today")
	elif not camera.up: _sink()

func show_app(which: String) -> void:
	var new := app != which or not up; app = which
	_rise()
	for one: Control in screen.get_children(): if one.name not in ["Back", "Bar"]: one.visible = one.name.to_lower() == which
	var live := which == "camera"; screen.get_node("Back").visible = not live; screen.get_node("Bar").visible = not live; $Room/Dim.visible = not live
	look.set_shader_parameter("glass", 0.0 if live else 1.0); body.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if live else Control.MOUSE_BEHAVIOR_INHERITED          # with the camera the mouse turns your head
	for key: Button in keys.get_children():
		var its := key.name.to_lower(); key.visible = has(its); key.focus_mode = Control.FOCUS_NONE if live else Control.FOCUS_ALL
	_light(); _tell(); screen.get_node("Bar/Row/Title").queue_redraw(); for lit: Control in [screen, keys, $Room/Body/Rail]: var clear := lit.modulate.a; lit.modulate = Color(Color(0.80, 0.74, 0.72).lerp(Color.WHITE, _day()) if not live or lit != screen else Color.WHITE, clear)
	var page: Control = screen.get_node(which.capitalize()); if page.has_method("fill"): page.fill()
	if not new or live: page.modulate.a = 1.0; page.position.x = 0.0; return
	page.modulate.a = 0.0; page.position.x = 48.0; var tween := create_tween().set_parallel(); tween.tween_property(page, "modulate:a", 1.0, 0.2); tween.tween_property(page, "position:x", 0.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if which != "gallery": (keys.get_node(which.capitalize()) as Button).grab_focus()

## The key of the open app is lit, and no other. On the swing and under the wing there is only the camera.
func _light() -> void: keys.modulate.a = 1.0 if browses() else 0.35; for key: Button in keys.get_children(): key.set_pressed_no_signal(key.name.to_lower() == app)

## The next app, for a key or a controller.
func turn() -> void:
	var all := APPS.keys().filter(func(one: String) -> bool: return one not in ["settings", "camera"] and has(one)); Sound.play("switch"); open(all[(all.find(app) + 1) % all.size()])

## A step back inside the app. false: there is none.
func back() -> bool: return app == "gallery" and screen.get_node("Gallery").back()

func _rise() -> void:
	if up: return
	up = true; room.show(); _fit(); if not body.visible: body.show(); body.position.y = room.size.y
	look.set_shader_parameter("light", lerpf(0.5, 1.0, _day()))
	_slide(20.0, 0.45).set_trans(Tween.TRANS_BACK); _moves.parallel().tween_property($Room/Dim, "modulate:a", 1.0, 0.25)

## 0 at night, when a bright screen would blind you, 1 by day.
func _day() -> float: return smoothstep(5.0, 7.5, Game.hour) * smoothstep(20.0, 17.0, Game.hour)

func _sink() -> void:
	if not up: return
	up = false; _slide(room.size.y + 20.0, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC); _moves.parallel().tween_property($Room/Dim, "modulate:a", 0.0, 0.25)
	_moves.tween_callback(func() -> void: body.hide(); room.hide())

func _slide(to: float, seconds: float) -> PropertyTweener:
	if _moves: _moves.kill()
	_moves = create_tween(); return _moves.tween_property(body, "position:y", to, seconds).set_ease(Tween.EASE_OUT)

## The name of the app between fine stripes, as the windows of the first home computers had it.
func _stripes() -> void:
	var on: Control = screen.get_node("Bar/Row/Title"); var font := on.get_theme_font("font", "Head"); var called: String = keys.get_node(app.capitalize() + "/Word").text; var wide := font.get_string_size(called, 0, -1, 40).x; var middle := on.size.x / 2.0
	for i in 6: var y := on.size.y / 2.0 - 20.0 + i * 8.0; for side: Array in [[20.0, middle - wide / 2.0 - 24.0], [middle + wide / 2.0 + 24.0, on.size.x - 20.0]]: on.draw_rect(Rect2(side[0], y - 1.5, side[1] - side[0], 3.0), Color(0.227, 0.071, 0.157, 0.85))
	on.draw_string(font, Vector2(0.0, on.size.y / 2.0 + 14.0), called, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, 40, Color(0.227, 0.071, 0.157))

## The line at the top: the hour, the day, the season, your lamps and your money.
func _tell() -> void:
	var bar := screen.get_node("Bar/Row"); bar.get_node("Clock").text = "%d:%02d" % [int(Game.hour), int(fmod(Game.hour, 1.0) * 60.0)]; bar.get_node("Day").text = words.day % [Game.day, words.season[Farm.season()]]
	bar.get_node("Lamps").text = str(Game.lamps.size()); bar.get_node("Rupees").text = str(Game.count("rupees")); bar.get_node("Weather").texture = icon({"rain": "cloud_rain"}.get(Game.weather, "sun_horizon" if Game.hour < 6.0 or Game.hour > 18.5 else "sun"))

var _soon := 0.0
func _process(delta: float) -> void:
	_soon -= delta; if up and _soon < 0.0: _soon = 1.0; _tell()

## Where a finger finds what is on the tablet while the camera is up: [action, "", middle, radius], as in touch.gd.
func touches() -> Array:
	var spot := func(what: String, on: Control) -> Array: var its := on.get_global_rect(); return [what, "", its.get_center(), minf(its.size.x, its.size.y) / 2.0]
	var tools := [spot.call("camera_away", $Room/Body/Away), spot.call("camera_shoot", camera.get_node("Shutter"))]; if not browses(): return tools
	return tools + ([spot.call("app_gallery", camera.get_node("Last"))] if Photos.newest() else []) \
		+ keys.get_children().filter(func(key: Button) -> bool: return key.visible and key.name != "Camera").map(func(key: Button) -> Array: return spot.call("app_" + key.name.to_lower(), key))

# ---- small parts the apps are made of

static var _icons := {}              ## kept: what is only drawn would be gone before it is on the glass
static func icon(called: String) -> Texture2D: return _icons.get_or_add(called, load("res://art/ui/icons/%s.svg" % called))

static func write(on: Node, text: String, kind := "Plain", folds := false) -> Label:
	var line := Label.new(); line.text = text; line.theme_type_variation = kind; line.mouse_filter = Control.MOUSE_FILTER_IGNORE; if folds: line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	on.add_child(line); return line

static func show_picture(on: Node, what: Texture2D, side: float, ink := Color.WHITE) -> TextureRect:
	var one := TextureRect.new(); one.texture = what; one.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; one.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; one.custom_minimum_size = Vector2.ONE * side; one.modulate = ink; one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(one); return one

static func empty(what: Node) -> void: for old in what.get_children(): what.remove_child(old); old.queue_free()

static func big(text: String) -> String: return text[0].to_upper() + text.substr(1) if text else ""
