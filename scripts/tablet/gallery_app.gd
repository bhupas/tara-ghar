extends Control
## Your pictures: all of them side by side, or one as large as the screen, to share or to throw away.

var seen := ""                       ## the picture that is large, or ""
var sure := false                    ## Delete was pressed once
var _from := Vector2.INF             ## where a finger went down on it

func _ready() -> void:
	$One/Back.pressed.connect(func() -> void: Sound.play("press"); back()); $One/Tools/Row/Last.pressed.connect(turn.bind(-1)); $One/Tools/Row/Next.pressed.connect(turn.bind(1))
	$One/Tools/Row/Share.pressed.connect(func() -> void: Photos.open(seen)); $One/Tools/Row/Delete.pressed.connect(drop); $None/Camera.pressed.connect(func() -> void: owner.open("camera"))
	$One/Picture.gui_input.connect(_swipe)

func fill() -> void: see("")

## All of them, one after the other so that nothing waits for the disk.
func _lay() -> void:
	var grid: GridContainer = $All/Grid; Tablet.empty(grid); var wide := (size.x - 56.0 - 2.0 * 20.0 - 16.0) / 3.0; $None.visible = Photos.newest().is_empty()
	for file: String in Photos.newest():
		var one := Button.new(); one.theme_type_variation = "Tile"; one.custom_minimum_size = Vector2(wide, wide * 0.6); one.pressed.connect(func() -> void: Sound.play("press"); see(file)); grid.add_child(one)
		var picture := Rounded.new(); picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8); picture.mouse_filter = MOUSE_FILTER_IGNORE; one.add_child(picture)
	for one: Button in grid.get_children():
		await get_tree().process_frame
		if not is_instance_valid(one) or one.get_parent() != grid: return
		var image := Photos.small(Photos.newest()[one.get_index()]) if one.get_index() < Photos.newest().size() else null
		if image: one.get_child(0).texture = ImageTexture.create_from_image(image)

func see(file: String) -> void:
	seen = file; sure = false; $One.visible = file != ""; $All.visible = file == ""
	if file == "": _lay(); return
	var image := Image.load_from_file(Photos.album + file); $One/Picture.texture = ImageTexture.create_from_image(image) if image else null; $None.hide()
	var more := Photos.newest().size() > 1; $One/Tools/Row/Last.visible = more; $One/Tools/Row/Next.visible = more; _say(); $One/Tools/Row/Share.grab_focus()

func _say() -> void:
	var said: Dictionary = Tablet.words; $One/Words/Row/Text.text = said.stays[int(Touch.on)] if sure and Photos.shared(seen) else "%s     %d / %d" % [Photos.words(seen), Photos.newest().find(seen) + 1, Photos.newest().size()]; $One/Tools/Row/Delete.text = said.sure if sure else said.delete

func turn(by: int) -> void: Sound.play("paper"); var all := Photos.newest(); see(all[wrapi(all.find(seen) + by, 0, all.size())])

func back() -> bool:
	if seen == "": return false
	see(""); return true

## The first time it asks, the second time the picture is gone from the tablet. The copy in the gallery of the phone or computer stays.
func drop() -> void:
	if not sure: sure = true; Sound.play("press"); return _say()
	var i := Photos.newest().find(seen); Photos.forget(seen); Sound.play("paper"); var all := Photos.newest(); see(all[mini(i, all.size() - 1)] if all else "")

func _swipe(event: InputEvent) -> void:
	if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	if event.pressed: _from = event.position
	elif _from != Vector2.INF and absf(event.position.x - _from.x) > 120.0 and Photos.newest().size() > 1: turn(-1 if event.position.x > _from.x else 1)
