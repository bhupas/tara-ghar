class_name Photos extends Control
## The camera of the tablet: its screen shows the valley, you still walk and look round, and the round button takes what you see. A copy goes into the pictures of the phone
## or computer: from there she can send it. Pictures belong to the player, not to the story: a new story keeps them, and the copy for other devices leaves them out.

const KEEP := 24                     ## so many are on the tablet: about 4 MB. The older ones are still in the gallery
const WIDE := 1600                   ## the tablet has them no wider than this; the gallery gets them as large as the glass
const SMALL := 640                   ## how wide the small one is
const DATED := 20                    ## letters of the date at the beginning of a file name; the rest is what stands below the picture

static var album := "user://photos/":          ## the tests put their own here, as everywhere below
	set(value): album = value; _all = _read()
static var _all := _read()
static var gallery := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) + "/Tara Ghar/"
static var eye: Callable = _see
static var opener: Callable = OS.shell_open

@onready var ui: UI = owner.ui
var up := false
var _busy := false
var _pressed := 0.0

func _ready() -> void: $Frame.draw.connect(_corners); $Shutter.draw.connect(_button)

## Your hands are free and nobody is talking.
func can() -> bool: return ui.get_node("Fade").color.a < 0.1 and (owner.browses() or ui.mode == "game" and ui.aside == 0.0 and not (ui.player.seat and ui.player.seat.get_parent() is Craft))
func _process(_delta: float) -> void: if up and (not can() or ui.mode not in ["play", "game"]): lower()

func press() -> void:
	if up: shoot()
	else: raise()

func raise() -> void:
	if up or not can(): return
	up = true; if ui.mode == "tablet": ui.mode = "play"
	Sound.play("cloth"); owner.show_app("camera"); ui.hud(); _say(); $Frame.queue_redraw(); $Shutter.queue_redraw(); _lay()

func lower() -> void:
	if not up: return
	up = false; Sound.play("cloth"); ui.hud(); owner.follow(ui.mode)

## What becomes the picture: all one sees in the screen.
func window() -> Rect2: return get_global_rect()
func _say() -> void: $Keys.visible = not Touch.on; $Keys.text = (Tablet.words.camera_look if _all else "") + Tablet.words.camera_keys
func _lay() -> void: var image := small(_all[0]) if _all else null; $Last.visible = image != null; if image: $Last.texture = ImageTexture.create_from_image(image)

func _corners() -> void:
	var on: Control = $Frame; var far := 60.0
	for x: float in [0.0, on.size.x]: for y: float in [0.0, on.size.y]: var at := Vector2(x, y); var way := Vector2(1.0 if x == 0.0 else -1.0, 1.0 if y == 0.0 else -1.0); on.draw_polyline([at + Vector2(0, far * way.y), at, at + Vector2(far * way.x, 0)], Color(1.0, 0.96, 0.88, 0.8), 5.0, true)
	on.draw_arc(on.size / 2.0, 30.0, 0.0, TAU, 40, Color(1.0, 0.96, 0.88, 0.45), 3.0, true)

func _button() -> void:
	var on: Control = $Shutter; var middle := on.size / 2.0; var wide := middle.x - 6.0
	on.draw_circle(middle, wide, Color(0.14, 0.07, 0.12, 0.55), true, -1.0, true); on.draw_circle(middle, wide - 4.0, Color(1.0, 0.95, 0.84), false, 8.0, true)
	on.draw_circle(middle, (wide - 16.0) * (1.0 - 0.14 * _pressed), Color(0.89, 0.29, 0.2).darkened(0.2 * _pressed), true, -1.0, true); on.draw_arc(middle, (wide - 27.0) * (1.0 - 0.14 * _pressed), PI * 1.08, PI * 1.5, 24, Color(1.0, 0.72, 0.58, 0.75), 6.0, true)

func _press(how: float) -> void: _pressed = how; $Shutter.queue_redraw()

func shoot() -> void:
	if not up or _busy: return
	_busy = true; Sound.play("camera"); _press(1.0); var view := window(); var wide := get_viewport_rect().size.x
	var image := await _glass(2); var part := image.get_region(Rect2i(Rect2(view.position * image.get_width() / wide, view.size * image.get_width() / wide))); _store(part, "")
	$Blink.color.a = 1.0; var tween := create_tween(); tween.tween_property($Blink, "color:a", 0.0, 0.35); tween.parallel().tween_method(_press, 1.0, 0.0, 0.25)

## The game keeps the big evenings by itself, without a sound, and you find them in the gallery later.
func take(words_: String) -> void:
	if ui.get_node("Fade").color.a > 0.1: return
	while _busy: await get_tree().process_frame
	_busy = true; _store(await _glass(0), words_)

func _store(image: Image, words_: String) -> void:
	var now := Time.get_datetime_string_from_system(false, true).replace(":", ".") + " "
	WorkerThreadPool.add_task(_keep.bind(image, (now + (words_ if words_ else _where())).validate_filename() + ".jpg", words_ == ""))

## One frame is drawn with nothing flat on it but the shell of the tablet (2), or not even that (0).
func _glass(layers: int) -> Image:
	var glass := get_viewport(); glass.canvas_cull_mask = layers; var image: Image = await eye.call(glass); glass.canvas_cull_mask = 0xFFFFFFFF; return image
static func _see(from: Viewport) -> Image: await RenderingServer.frame_post_draw; return from.get_texture().get_image()

## Beside the game: writing a picture takes a phone a quarter of a second.
func _keep(image: Image, file: String, shown: bool) -> void:
	image.convert(Image.FORMAT_RGB8); var tiny := image.duplicate() as Image; tiny.resize(SMALL, SMALL * image.get_height() / image.get_width(), Image.INTERPOLATE_LANCZOS)
	if shown: _show.call_deferred(tiny)
	DirAccess.make_dir_recursive_absolute(album + "small")
	var full := image.save_jpg_to_buffer(0.92); if image.get_width() > WIDE: image.resize(WIDE, WIDE * image.get_height() / image.get_width(), Image.INTERPOLATE_LANCZOS)
	var bad := image.save_jpg(album + file, 0.8) or tiny.save_jpg(album + "small/" + file, 0.9)
	for old: String in _read().slice(KEEP): _drop(old)
	_kept.call_deferred(bad, file, full)

func _kept(bad: bool, file: String, full: PackedByteArray) -> void:
	_share(file, full)
	_busy = false; _all = _read()
	if bad: ui.toast("Could not keep the picture. Is the disk full?")

## No room or no permission there: it is still on the tablet.
## Among the pictures of a phone Godot may not write a file, only make the folder. Android's own way is open to every app since Android 11; before that the picture is only on the tablet.
static func _share(file: String, full: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(gallery)
	if not OS.has_feature("android"):
		var there := FileAccess.open(gallery + file, FileAccess.WRITE)
		if there: there.store_buffer(full)
		return
	var out: JavaObject = JavaClassWrapper.wrap("java.io.FileOutputStream").FileOutputStream(gallery + file)
	if out:
		out.write(full); out.close()          # and the gallery shows it only when it has been told
		JavaClassWrapper.wrap("android.media.MediaScannerConnection").scanFile(Engine.get_singleton("AndroidRuntime").getApplicationContext(), PackedStringArray([gallery + file]), PackedStringArray(["image/jpeg"]), null)

## It shrinks into the small one beside the button, which leads to all of them.
func _show(image: Image) -> void:
	var one: Rounded = $Shot; one.texture = ImageTexture.create_from_image(image); one.position = Vector2.ZERO; one.size = size; one.modulate.a = 1.0; one.show()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT); tween.tween_property(one, "position", $Last.position, 0.5).set_delay(0.12); tween.tween_property(one, "size", $Last.size, 0.5).set_delay(0.12)
	tween.chain().tween_callback(func() -> void: one.hide(); _lay(); _say())

## The day, and the place if you are at one, or else the season.
func _where() -> String:
	var here := ui.player.global_position; var at: Array = ui._map.names.keys().filter(func(id: String) -> bool: return UI.place(id).distance_to(here) < 45.0)
	at.sort_custom(func(a: String, b: String) -> bool: return UI.place(a).distance_to(here) < UI.place(b).distance_to(here))
	return "Day %d, %s" % [Game.day, ui._map.names[at[0]].get_slice(",", 0) if at else Farm.data.words["is"][Farm.season()]]

# ---- all the pictures

static func newest() -> Array: return _all
static func _read() -> Array:
	if not DirAccess.dir_exists_absolute(album): return []
	var all := Array(DirAccess.get_files_at(album)).filter(func(file: String) -> bool: return file.ends_with(".jpg")); all.sort(); all.reverse(); return all

static func words(file: String) -> String: return file.trim_suffix(".jpg").substr(DATED)
static func small(file: String) -> Image: return Image.load_from_file(album + "small/" + file) if FileAccess.file_exists(album + "small/" + file) else null
static func shared(file: String) -> bool: return FileAccess.file_exists(gallery + file)
static func open(file: String) -> void: opener.call(ProjectSettings.globalize_path(album + file))
## Off the tablet. The copy in the gallery is hers: what is deleted here stays there, and the other way round.
static func forget(file: String) -> void: _drop(file); _all = _read()
static func _drop(file: String) -> void: DirAccess.remove_absolute(album + file); DirAccess.remove_absolute(album + "small/" + file)
