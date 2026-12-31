class_name Photos extends Control
## The camera. One press takes a picture of what you see, without the words and buttons on it. It goes into the album of the notebook, and a copy into the pictures of the phone or computer:
## from there she can send it. Pictures belong to the player, not to the story: a new story keeps them, and the copy for other devices leaves them out.

const KEEP := 24                     ## so many are in the album: about 4 MB. The older ones are still in the gallery
const WIDE := 1600                   ## the album has them no wider than this; the gallery gets them as large as the glass
const PAGE := 12                     ## and so many on one page of it
const SMALL := 480                   ## how wide the small one for the album is
const DATED := 20                    ## letters of the date at the beginning of a file name; the rest is what stands below the picture

static var album := "user://photos/":          ## the tests put their own here, as everywhere below
	set(value): album = value; _all = _read()
static var _all := _read()           ## the notebook asks in every frame how many there are
static var gallery := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) + "/Tara Ghar/"
static var eye: Callable = _see
static var opener: Callable = OS.shell_open

@export var ui: UI
var _busy := false

## Without words: you pressed it, so it flashes, clicks and shows you the print. With words: the game keeps the big evenings by itself, and you find them in the album later.
func take(words_ := "") -> void:
	if _busy or ui.get_node("Fade").color.a > 0.1: return
	_busy = true; var image: Image = await eye.call(get_viewport())
	if words_ == "":
		Sound.play("camera"); $Flash.color.a = 0.6; create_tween().tween_property($Flash, "color:a", 0.0, 0.45)
	var now := Time.get_datetime_string_from_system(false, true).replace(":", ".") + " "
	WorkerThreadPool.add_task(_keep.bind(image, (now + (words_ if words_ else _where())).validate_filename() + ".jpg", words_ == ""))

## One frame is drawn without anything flat on it. The flash hides that the words were gone.
static func _see(from: Viewport) -> Image:
	RenderingServer.viewport_set_disable_2d(from.get_viewport_rid(), true); await RenderingServer.frame_post_draw
	var image := from.get_texture().get_image(); RenderingServer.viewport_set_disable_2d(from.get_viewport_rid(), false)
	return image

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

## The print lies at the right for a moment and then flies up into the notebook.
func _show(image: Image, below: String) -> void:
	var one := card(image, below); add_child(one); one.reset_size(); one.pivot_offset = one.size / 2.0
	var toasts: Control = ui.get_node("Hud/Toasts"); one.position = Vector2(size.x - one.size.x - 70.0, toasts.position.y + 14.0 + (toasts.get_combined_minimum_size().y if toasts.is_visible_in_tree() else 0.0))
	var tween := one.create_tween().set_parallel(); one.scale = Vector2.ONE * 1.5; one.modulate.a = 0.0; one.rotation = -0.12
	tween.tween_property(one, "modulate:a", 1.0, 0.15); tween.tween_property(one, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tween.tween_property(one, "rotation", 0.05, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(1.5); tween.chain().tween_property(one, "position", Vector2(size.x - 200.0, 80.0) - one.pivot_offset, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(one, "scale", Vector2.ONE * 0.12, 0.45).set_ease(Tween.EASE_IN); tween.tween_property(one, "modulate:a", 0.0, 0.12).set_delay(0.35); tween.chain().tween_callback(one.queue_free)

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

static func card(image: Image, below: String) -> Control:
	var one: Control = load("res://scenes/print.tscn").instantiate(); one.get_node("Rows/Picture").texture = ImageTexture.create_from_image(image); one.get_node("Rows/Words").text = below; return one
