class_name Photos extends CanvasLayer
## An instant camera. The first press lifts it to your eye, the red button takes what is in its window, the print comes out of the slot and develops. The camera shows the pictures again, in the same window. A copy goes into the pictures of the phone
## or computer: from there she can send it. Pictures belong to the player, not to the story: a new story keeps them, and the copy for other devices leaves them out.

const KEEP := 24                     ## so many are in the album: about 4 MB. The older ones are still in the gallery
const WIDE := 1600                   ## the album has them no wider than this; the gallery gets them as large as the glass
const SMALL := 640                   ## how wide the small one for the album is, and the print
const DATED := 20                    ## letters of the date at the beginning of a file name; the rest is what stands below the picture
enum {DOWN, UP, SHOT}

static var album := "user://photos/":          ## the tests put their own here, as everywhere below
	set(value): album = value; _all = _read()
static var _all := _read()           ## the buttons ask in every frame how many there are
static var gallery := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) + "/Tara Ghar/"
static var eye: Callable = _see
static var opener: Callable = OS.shell_open

@export var ui: UI
@onready var room: Control = $Room
@onready var body: ColorRect = $Room/Body
@onready var look: ShaderMaterial = body.material
var state := DOWN
var up: bool: get = _is_up
var seen := ""                      ## the picture in the window (the mode is "album"), or ""
var sure := false                   ## Delete was pressed once
var _busy := false
var _moves: Tween
var _paper := Color.WHITE           ## white paper is not white at night

func _is_up() -> bool: return state != DOWN

## Its shader is built behind the black of the beginning, not when you first lift it.
func _ready() -> void:
	room.resized.connect(_fit); _fit(); body.position.y = room.size.y - 2.0; body.modulate.a = 0.01
	for i in 3: await get_tree().process_frame
	body.modulate.a = 1.0; if state == DOWN: body.visible = false; set_process(false)

## Your hands are free and nobody is talking.
func can() -> bool: return ui.get_node("Fade").color.a < 0.1 and (ui.mode == "album" or ui.mode == "play" and not ui.player.frozen or ui.mode == "game" and ui.aside == 0.0 and not (ui.player.seat and ui.player.seat.get_parent() is Craft))
func _process(_delta: float) -> void: if up and not can(): lower()

func press() -> void:
	if state == DOWN: raise()
	else: shoot()

func raise() -> void:
	if up or not can(): return
	state = UP; ui.hud(); set_process(true); Sound.play("cloth"); _fit(); _lay()
	if not body.visible: body.position.y = room.size.y
	body.visible = true; $Room/Body/Keys.visible = true; _say()
	var light := lerpf(0.42, 1.0, smoothstep(5.0, 7.5, Game.hour) * smoothstep(20.0, 17.0, Game.hour)); look.set_shader_parameter("light", light); _paper = Color.WHITE * lerpf(light, 1.0, 0.25); _paper.a = 1.0; $Room/Body/Last.modulate = _paper
	_slide(0.0, 0.42).set_trans(Tween.TRANS_BACK)

## Out of the pictures you come back to the camera first.
func lower() -> void:
	if ui.mode == "album": ui.mode = "play"; return
	if not up: return
	state = DOWN; ui.hud(); Sound.play("cloth"); _slide(room.size.y, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_moves.tween_callback(func() -> void: body.visible = false; set_process(false))

func _slide(to: float, seconds: float) -> PropertyTweener:
	if _moves: _moves.kill()
	_moves = create_tween(); return _moves.tween_property(body, "position:y", to, seconds).set_ease(Tween.EASE_OUT)

## Where you look through, and the red button beside it. Every glass has its own shape.
func window() -> Rect2: var wide := minf(1360.0, room.size.x - 560.0); var high := wide / 1.7; return Rect2((room.size.x - wide) / 2.0, 90.0 + (800.0 - high) / 2.0, wide, high)
func knob() -> Vector2: return Vector2(room.size.x - minf(200.0, (room.size.x - window().end.x) / 2.0), window().get_center().y - 50.0)
func _fit() -> void:
	var view := window(); body.size = room.size + Vector2(0.0, 130.0)          # it comes up with a little too much swing
	look.set_shader_parameter("size", body.size); look.set_shader_parameter("window", Vector4(view.position.x, view.position.y, view.size.x, view.size.y)); look.set_shader_parameter("knob", Vector3(knob().x, knob().y, 95.0))

## Your newest picture, stuck to the camera. A tap on it shows all of them in the window.
func _lay() -> void:
	var last: Control = $Room/Body/Last; for old in last.get_children(): last.remove_child(old); old.queue_free()
	var image := small(_all[0]) if _all else null; if image == null: return
	var one := card(image, ""); last.add_child(one); one.reset_size(); one.position = -one.size / 2.0
	var side := window().position.x > 420.0; last.position = Vector2(170.0, 470.0) if side else Vector2(180.0, 1002.0); last.scale = Vector2.ONE * (0.75 if side else 0.5); last.rotation = -0.05
func last_room() -> Rect2: return $Room/Body/Last.get_child(0).get_global_rect() if up and $Room/Body/Last.get_child_count() else Rect2()

func browse() -> void: if state == UP and ui.mode == "play" and _all: ui.mode = "album"; Sound.play("paper"); see(_all[0])
func turn(by: int) -> void: Sound.play("paper"); see(_all[wrapi(_all.find(seen) + by, 0, _all.size())])
func tap(at: Vector2) -> void: if window().has_point(at): turn(-1 if at.x < window().get_center().x else 1)

## This picture is in the window now. "": what is before you.
func see(file: String) -> void:
	seen = file; sure = false; var image := Image.load_from_file(album + file) if file else null
	look.set_shader_parameter("picture", ImageTexture.create_from_image(image) if image else null); look.set_shader_parameter("shows", float(file != "")); $Room/Body/Last.visible = file == ""; _say()

## The first time it asks, the second time the picture is gone from the album.
func drop() -> void:
	if not sure: sure = true; return _say()
	var i := _all.find(seen); forget(seen); Sound.play("paper"); _lay()
	if _all: see(_all[mini(i, _all.size() - 1)])
	else: ui.mode = "play"

## The line on the leather. The keys are only for whoever has some.
func _say() -> void:
	var says: Dictionary = Home.data.words; var said: String = "" if seen == "" else says.stays[int(Touch.on)] if sure and shared(seen) else "%s      %d / %d" % [words(seen), _all.find(seen) + 1, _all.size()]
	var keys: String = says.picture_sure if sure else says.picture_keys if seen else (says.camera_look if _all else "") + says.camera_keys
	$Room/Body/Keys.text = said if Touch.on else said + "      " + keys if said else keys

func shoot() -> void:
	if ui.mode == "album": ui.mode = "play"; return
	if state != UP or _busy: return
	state = SHOT; _busy = true; Sound.play("camera"); $Room/Body/Keys.visible = false
	look.set_shader_parameter("pressed", 1.0); look.set_shader_parameter("clear", 1.0); var view := window(); var wide := room.size.x
	var image := await _glass(2); look.set_shader_parameter("clear", 0.0)
	_store(image.get_region(Rect2i(Rect2(view.position * image.get_width() / wide, view.size * image.get_width() / wide))), "")
	var tween := create_tween(); tween.tween_method(_shut, 0.0, 1.0, 0.05); tween.tween_callback(func() -> void: $Room/Flash.color.a = 0.6); tween.tween_method(_shut, 1.0, 0.0, 0.1)
	tween.tween_property($Room/Flash, "color:a", 0.0, 0.45); tween.parallel().tween_callback(func() -> void: look.set_shader_parameter("pressed", 0.0))
func _shut(how: float) -> void: look.set_shader_parameter("shut", how)

## The game keeps the big evenings by itself, without a sound, and you find them in the album later.
func take(words_: String) -> void:
	if ui.get_node("Fade").color.a > 0.1: return
	while _busy: await get_tree().process_frame
	_busy = true; _store(await _glass(0), words_)

func _store(image: Image, words_: String) -> void:
	var now := Time.get_datetime_string_from_system(false, true).replace(":", ".") + " "
	WorkerThreadPool.add_task(_keep.bind(image, (now + (words_ if words_ else _where())).validate_filename() + ".jpg", words_ == ""))

## One frame is drawn with nothing flat on it but the camera (2), or not even that (0).
func _glass(layers: int) -> Image:
	var glass := get_viewport(); glass.canvas_cull_mask = layers; var image: Image = await eye.call(glass); glass.canvas_cull_mask = 0xFFFFFFFF; return image
static func _see(from: Viewport) -> Image: await RenderingServer.frame_post_draw; return from.get_texture().get_image()

## Beside the game: writing a picture takes a phone a quarter of a second.
func _keep(image: Image, file: String, shown: bool) -> void:
	image.convert(Image.FORMAT_RGB8); var tiny := image.duplicate() as Image; tiny.resize(SMALL, SMALL * image.get_height() / image.get_width(), Image.INTERPOLATE_LANCZOS)
	if shown: _show.call_deferred(tiny, words(file))
	DirAccess.make_dir_recursive_absolute(album + "small")
	var full := image.save_jpg_to_buffer(0.92); if image.get_width() > WIDE: image.resize(WIDE, WIDE * image.get_height() / image.get_width(), Image.INTERPOLATE_LANCZOS)
	var bad := image.save_jpg(album + file, 0.8) or tiny.save_jpg(album + "small/" + file, 0.9)
	for old: String in _read().slice(KEEP): _drop(old)
	_kept.call_deferred(bad, file, full)

func _kept(bad: bool, file: String, full: PackedByteArray) -> void:
	_share(file, full)
	_busy = false; _all = _read()
	if bad: ui.toast("Could not keep the picture. Is the disk full?")

## No room or no permission there: it is still in the album.
## Among the pictures of a phone Godot may not write a file, only make the folder. Android's own way is open to every app since Android 11; before that the picture is only in the album.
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

## The print comes out of the slot and develops.
func _show(image: Image, below: String) -> void:
	var one := card(image, below, 640.0); var wet: ShaderMaterial = one.get_node("Rows/Picture").material.duplicate(); wet.set_shader_parameter("done", 0.0); one.get_node("Rows/Picture").material = wet
	var slot: Control = $Room/Body/Slot; one.modulate = _paper; slot.add_child(one); one.reset_size(); one.position = Vector2((slot.size.x - one.size.x) / 2.0, slot.size.y)
	one.create_tween().tween_property(wet, "shader_parameter/done", 1.0, 3.0).set_delay(0.7)
	var tween := one.create_tween(); tween.tween_interval(0.3); tween.tween_callback(Sound.play.bind("print_out")); tween.tween_property(one, "position:y", slot.size.y - one.size.y + 8.0, 1.1)
	tween.tween_interval(0.9); tween.tween_callback(_pull.bind(one))

## You take it: the camera goes down, the print lies at the right until it is done, and then flies up to the round button of the camera.
func _pull(one: Control) -> void:
	one.reparent(room); one.name = "Print"; one.pivot_offset = one.size / 2.0; if state == SHOT: lower()
	var toasts: Control = ui.get_node("Hud/Toasts"); var there := Vector2(room.size.x - 70.0 - one.size.x * 0.25, toasts.position.y + 20.0 + one.size.y * 0.25 + (toasts.get_combined_minimum_size().y if toasts.is_visible_in_tree() else 0.0))
	var tween := one.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(one, "position", there - one.pivot_offset, 0.55); tween.tween_property(one, "scale", Vector2.ONE * 0.5, 0.55); tween.tween_property(one, "rotation", 0.05, 0.55)
	tween.chain().tween_interval(0.9); tween.chain().tween_property(one, "position", Vector2(room.size.x - 320.0, 80.0) - one.pivot_offset, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(one, "scale", Vector2.ONE * 0.06, 0.45).set_ease(Tween.EASE_IN); tween.tween_property(one, "modulate:a", 0.0, 0.12).set_delay(0.35); tween.chain().tween_callback(one.queue_free)

## The day, and the place if you are at one, or else the season.
func _where() -> String:
	var here := ui.player.global_position; var at: Array = ui._map.names.keys().filter(func(id: String) -> bool: return UI.place(id).distance_to(here) < 45.0)
	at.sort_custom(func(a: String, b: String) -> bool: return UI.place(a).distance_to(here) < UI.place(b).distance_to(here))
	return "Day %d, %s" % [Game.day, ui._map.names[at[0]].get_slice(",", 0) if at else Farm.data.words["is"][Farm.season()]]

# ---- the album

static func newest() -> Array: return _all
static func _read() -> Array:
	if not DirAccess.dir_exists_absolute(album): return []
	var all := Array(DirAccess.get_files_at(album)).filter(func(file: String) -> bool: return file.ends_with(".jpg")); all.sort(); all.reverse(); return all

static func words(file: String) -> String: return file.trim_suffix(".jpg").substr(DATED)
static func small(file: String) -> Image: return Image.load_from_file(album + "small/" + file) if FileAccess.file_exists(album + "small/" + file) else null
static func shared(file: String) -> bool: return FileAccess.file_exists(gallery + file)
static func open(file: String) -> void: opener.call(ProjectSettings.globalize_path(album + file))
## Out of the album. The copy in the gallery is hers: what is deleted here stays there, and the other way round.
static func forget(file: String) -> void: _drop(file); _all = _read()
static func _drop(file: String) -> void: DirAccess.remove_absolute(album + file); DirAccess.remove_absolute(album + "small/" + file)

static func card(image: Image, below: String, wide := 300.0) -> Control:
	var one: Control = load("res://scenes/print.tscn").instantiate(); image.generate_mipmaps(); one.get_node("Rows/Picture").texture = ImageTexture.create_from_image(image); var line: Label = one.get_node("Rows/Words"); line.text = below
	if wide != 300.0:
		var larger := wide / 300.0; line.label_settings = line.label_settings.duplicate(); line.label_settings.font_size = roundi(line.label_settings.font_size * larger)
		for part: Control in [one.get_node("Rows/Picture"), line]: part.custom_minimum_size *= larger
	return one
