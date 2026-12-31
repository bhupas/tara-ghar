class_name Canvas extends CanvasLayer
## The easel: a real picture, painted with mouse, finger or stick. "Frame it" makes it a thing for the house (decor.gd); leaving keeps what is on the easel.
## Every device moves the same brush, so everything on the page is found by where it lies. State: Game.flags.pictures (WebP, a seventh of a PNG and no eye sees it; older ones are PNG) and Game.flags.draft (PNG: it is saved again and again and must not fade).

const SIZE := Vector2i(320, 240)
const PAPER := Color("#efe6d2")
const COLOURS := ["#1d1a22", "#f6f0e2", "#a52a2a", "#e0662c", "#f0b429", "#4f7a3a", "#a9c36b", "#1f4e79", "#7db3d1", "#6b3f7a", "#e39aa6", "#7a4a2b"]
const BRUSHES := [4, 10, 24, 52]
const MOST := 60               ## pictures ...
const ROOM := 16384            ## ... and the bytes one may take: all of them stay under a megabyte, so the saved game never gets big. Most need less
const BACK := 12               ## strokes one can take back

var colour := 7
var brush := 1
var at := Vector2.ZERO         ## where the brush is on the screen
var picture := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
var _shown := ImageTexture.create_from_image(picture)
var _down := false
var _last := Vector2.INF
var _before: Array[Image] = []
var _stamps := {}
@onready var sheet: TextureRect = $Page/Sheet
@onready var ui: UI = $"../UI"

func _ready() -> void:
	visible = false; set_process(false); set_process_input(false); sheet.texture = _shown
	for i in COLOURS.size(): $Page/Colours.get_child(i).self_modulate = Color(COLOURS[i])
	for one: Control in $Page/Brushes.get_children(): one.self_modulate = KeyLine.INK
	Story.moment.connect(func(what: String) -> void: if what == "easel": open())
	Game.loaded.connect(_on_easel); _on_easel.call_deferred()

static func picture_from(bytes: PackedByteArray) -> Image:
	var image := Image.new()
	return image if (image.load_webp_from_buffer(bytes) if bytes.slice(0, 4) == "RIFF".to_ascii_buffer() else image.load_png_from_buffer(bytes)) == OK else Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)

## At nine tenths nobody sees a difference; only a page full of fine dots goes lower to fit.
static func small(image: Image) -> PackedByteArray:
	var bytes: PackedByteArray
	for sharp: float in [0.9, 0.8, 0.7, 0.5, 0.3, 0.1, 0.0]:
		bytes = image.save_webp_to_buffer(true, sharp)
		if bytes.size() <= ROOM: break
	return bytes

## The n-th picture you have framed.
static func framed(n: int) -> Texture2D:
	var all: Array = Game.flags.get("pictures", []); return ImageTexture.create_from_image(picture_from(all[n - 1])) if n <= all.size() else null

## What stands on the easel in the art room is what you painted last.
func _on_easel() -> void:
	var cloth: MeshInstance3D = $"../House".find_child("Canvas", true, false)
	if cloth == null or not Game.flags.has("draft"): return
	var paint := StandardMaterial3D.new(); paint.roughness = 1.0; paint.albedo_texture = ImageTexture.create_from_image(picture_from(Game.flags.draft)); cloth.material_override = paint

func open() -> void:
	await get_tree().process_frame
	_before.clear(); picture.fill(PAPER)
	if Game.flags.has("draft"): picture.copy_from(picture_from(Game.flags.draft)); picture.convert(Image.FORMAT_RGBA8)
	_shown.update(picture); at = sheet.get_global_rect().get_center(); ui.mode = "paint"; Game.clock_runs = false; _down = false
	visible = true; set_process(true); set_process_input(true); $Page/Keys.text = Home.data.words.paint_keys[KeyLine.device()]; _look()

func _close() -> void:
	visible = false; set_process(false); set_process_input(false); Game.clock_runs = true; Game.pass_time(0.5); ui.mode = "play"; _on_easel()

func leave() -> void: Game.flags.draft = picture.save_png_to_buffer(); _close()

func frame() -> void:
	var all: Array = Game.flags.get_or_add("pictures", [])
	if all.size() >= MOST: leave(); Story.toast.emit(Home.data.words.paint_full); return          # it waits on the easel
	all.append(small(picture)); Game.flags.draft = all[-1]; Game.give("decor_picture_%d" % all.size()); Game.set_flag("painted"); _close(); Game.flags.erase("draft"); Sound.play("star_chime", null, -6.0); Decor.me.hold("picture_%d" % all.size())

func undo() -> void: if _before: picture = _before.pop_back(); _shown.update(picture)
func fresh() -> void: _remember(); picture.fill(PAPER); _shown.update(picture)
func _remember() -> void: _before.append(picture.duplicate()); if _before.size() > BACK: _before.pop_front()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion: at = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT: at = event.position; call("_press" if event.pressed else "_lift")
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: brush = clampi(brush + (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1), 0, BRUSHES.size() - 1)
	elif event.is_action_pressed("use"): _press()
	elif event.is_action_released("use"): _lift()
	elif event.is_action_pressed("bell"): colour = (colour + 1) % COLOURS.size()
	elif event.is_action_pressed("jump"): undo()
	elif event.is_action_pressed("pause"): leave()
	elif event is not InputEventKey: return
	get_viewport().set_input_as_handled(); _look()

func _process(delta: float) -> void:
	var stick := Input.get_vector("left", "right", "forward", "back") + Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick: at = (at + stick * stick.length() * delta * 620.0).clamp(Vector2.ZERO, $Page.get_viewport_rect().size)
	if _down and _last != Vector2.INF: _stroke()
	_look()

## On the paper the brush paints; everywhere else it takes a colour, a brush, or does what is written there.
func _press() -> void:
	if sheet.get_global_rect().has_point(at): _remember(); _down = true; _last = _on_paper(); _dab(_last); _shown.update(picture); return
	for i in COLOURS.size(): if _is_at($Page/Colours.get_child(i)): colour = i; Sound.play("tap", null, -12.0)
	for i in BRUSHES.size(): if _is_at($Page/Brushes.get_child(i)): brush = i; Sound.play("tap", null, -12.0)
	for button: Control in $Page/Does.get_children(): if _is_at(button): Sound.play("paper", null, -8.0); call(button.name.to_lower()); return

## Where one may touch it. A thin brush is hard to hit, so each has the same room.
func room(what: Control) -> Rect2:
	var box := what.get_global_rect()
	return Rect2(box.get_center() - Vector2(72, 50), Vector2(144, 100)) if what.get_parent().name == "Brushes" else box.grow(6.0)
func _is_at(what: Control) -> bool: return room(what).has_point(at)
func _lift() -> void: _down = false; _last = Vector2.INF
func _on_paper() -> Vector2: return (at - sheet.global_position) / sheet.size * Vector2(SIZE)

func _stroke() -> void:
	var to := _on_paper(); var step: float = maxf(BRUSHES[brush] * 0.22, 1.0)
	if to.distance_to(_last) < 0.5: return
	while _last.distance_to(to) > step: _last = _last.move_toward(to, step); _dab(_last)
	_shown.update(picture)

## One touch of the brush: soft at the edge, and its hairs leave a little of what was there.
func _dab(where: Vector2) -> void:
	var key := Vector2i(colour, brush)
	if key not in _stamps:
		var wide: int = BRUSHES[brush]; var stamp := Image.create_empty(wide, wide, false, Image.FORMAT_RGBA8); var ink := Color(COLOURS[colour])
		for x in wide: for y in wide:
			var out := (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(Vector2.ONE * wide / 2.0) / (wide / 2.0)
			stamp.set_pixel(x, y, Color(ink, clampf((1.0 - out) * 3.0, 0.0, 1.0) * lerpf(0.35, 0.8, randf())))
		_stamps[key] = stamp
	var mark: Image = _stamps[key]; picture.blend_rect(mark, Rect2i(Vector2i.ZERO, mark.get_size()), Vector2i(where) - mark.get_size() / 2)

func _look() -> void:
	var ring: Control = $Brush; var wide: float = BRUSHES[brush] * sheet.size.x / SIZE.x; ring.size = Vector2.ONE * maxf(wide, 16.0); ring.position = at - ring.size / 2.0; ring.self_modulate = Color(COLOURS[colour]).lightened(0.15)
	for pair: Array in [[$Page/Paint, $Page/Colours.get_child(colour)], [$Page/Point, $Page/Brushes.get_child(brush)]]: pair[0].global_position = pair[1].get_global_rect().get_center() - pair[0].size / 2.0          # what is chosen lies on gold
	for button: Control in $Page/Does.get_children(): button.self_modulate = KeyLine.GOLD if _is_at(button) and not Touch.on else Color.WHITE
