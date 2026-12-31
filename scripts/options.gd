class_name Options extends PanelContainer
## The four settings, and one more on a phone, the same on the title and on the pause page. Each row is a node with the name of its setting. Below them the game goes along to another device.

signal shut                ## the cross
signal brought             ## the story of another device is here now

const ROWS := [["Sound", "Master", "speaker_high", 0.0, 1.0], ["Music", "Music", "music_notes", 0.0, 1.0], ["Mouse speed", "look", "arrows_clockwise", 0.3, 2.5], ["Picture", "quality", "mountains"], ["Vibration", "vibration", "vibrate"]]
const WIDE := 480.0

## On or off, as phones have it: a knob in a small track, golden while it is on.
class Switch extends Button:
	var _way := 0.0
	func _init() -> void: toggle_mode = true; custom_minimum_size = Vector2(108, 0)
	func _ready() -> void: _way = float(button_pressed); focus_entered.connect(queue_redraw); focus_exited.connect(queue_redraw)
	func _process(delta: float) -> void: if _way != float(button_pressed): _way = move_toward(_way, float(button_pressed), delta * 7.0); queue_redraw()
	func _draw() -> void:
		var track := StyleBoxFlat.new(); track.set_corner_radius_all(29); track.anti_aliasing_size = 1.2; track.bg_color = Color(0.91, 0.845, 0.735).lerp(Color(1.0, 0.72, 0.25), _way); track.set_border_width_all(4); track.border_color = Color(0.86, 0.5, 0.16) if has_focus() else Color(0.227, 0.071, 0.157)
		var box := Rect2(0.0, size.y / 2.0 - 29.0, 108.0, 58.0); draw_style_box(track, box); draw_circle(box.position + Vector2(lerpf(29.0, 79.0, _way), 29.0), 19.0, Color(0.227, 0.071, 0.157), true, -1.0, true); draw_circle(box.position + Vector2(lerpf(29.0, 79.0, _way), 29.0), 15.0, Color(1.0, 0.98, 0.94), true, -1.0, true)

func _ready() -> void:
	for row: Array in ROWS:
		var key: String = row[1]
		if key == "vibration" and not Touch.on: continue
		var line := _line(key, row[2], "Turning speed" if Touch.on and key == "look" else row[0])
		if row.size() == 5:
			var slider := HSlider.new(); slider.name = "Slider"; slider.min_value = row[3]; slider.max_value = row[4]; slider.step = (row[4] - row[3]) / 20.0; slider.value = Settings.values[key]
			slider.custom_minimum_size.x = WIDE; slider.size_flags_vertical = SIZE_FILL; slider.value_changed.connect(func(v: float) -> void: Settings.put(key, v, get_tree()); Sound.play("tick")); line.add_child(slider)
			if key != "look": _with_switch(slider)
		elif key == "vibration": _switch(line, Settings.values[key], func(yes: bool) -> void: Settings.put(key, yes, get_tree()); Touch.buzz(60, 0.6))
		else:
			var parts := _parts(line); var one_of := ButtonGroup.new()
			for i in 3:
				var part := _part(parts, ["Fast", "Normal", "Beautiful"][i], func() -> void: Settings.put(key, i, get_tree())); part.toggle_mode = true; part.button_group = one_of; part.button_pressed = Settings.values[key] == i
			visibility_changed.connect(func() -> void: (parts.get_child(Settings.values[key]) as Button).button_pressed = true)          # the game may have chosen since
	$Rows/Head.visible = not owner is Tablet          # there it stands above
	$Rows/Head/Name.draw.connect(func() -> void: Stripes.head($Rows/Head/Name, "Settings")); $Rows/Head/Away.pressed.connect(func() -> void: Sound.play("press"); shut.emit())
	_devices(); visibility_changed.connect(_light)

## While it is open its own button is the golden one, and no other.
func _light() -> void:
	var keys := get_parent().get_node_or_null("Buttons"); if keys == null: return
	for key: Node in keys.get_children(): if key is Button: for state: String in ["normal", "hover", "focus"]:
		key.remove_theme_stylebox_override(state)
		if visible: var look := key.get_theme_stylebox("normal" if Touch.on else state).duplicate() as StyleBoxFlat; look.bg_color = KeyLine.GOLD if key.name == "Settings" else KeyLine.PAPER; key.add_theme_stylebox_override(state, look)

func _line(called: String, picture: String, text: String) -> HBoxContainer:
	var line := HBoxContainer.new(); line.name = called; line.custom_minimum_size.y = 106 if Touch.on else 80; line.add_theme_constant_override("separation", 24); $Rows.add_child(line)
	line.draw.connect(func() -> void: line.draw_rect(Rect2(0.0, -3.0, line.size.x, 2.0), Color(Stripes.INK, 0.14)))
	var icon := TextureRect.new(); icon.texture = load("res://art/ui/icons/%s.svg" % picture); icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; icon.custom_minimum_size.x = 42; icon.modulate = Color(0.227, 0.071, 0.157); line.add_child(icon)
	var words := Label.new(); words.text = text; words.theme_type_variation = "Plain"; words.size_flags_horizontal = SIZE_EXPAND_FILL; line.add_child(words)
	return line

func _parts(line: HBoxContainer) -> HBoxContainer:
	var parts := HBoxContainer.new(); parts.name = "Parts"; parts.add_theme_constant_override("separation", 10); parts.custom_minimum_size.x = WIDE; line.add_child(parts)
	return parts

func _part(parts: HBoxContainer, text: String, does: Callable) -> Button:
	var part := Button.new(); part.text = text; part.theme_type_variation = "Part"; part.size_flags_horizontal = SIZE_EXPAND_FILL; part.size_flags_vertical = SIZE_SHRINK_CENTER; part.custom_minimum_size = Vector2(142, 100 if Touch.on else 62)
	part.pressed.connect(func() -> void: Sound.play("press"); does.call()); parts.add_child(part)
	return part

# ---- the game goes along to another device (scripts/game.gd): the player says once where the copy lies

var _other := {}          ## a story from another device, waiting for your yes because there is one here
var _from := ""
var _open: Button
@onready var _say := Label.new()

func _devices() -> void:
	var parts := _parts(_line("devices", "devices", "Other device"))
	var copy := _part(parts, "Save a copy", func() -> void: DisplayServer.file_dialog_show("", "", "Tara Ghar day %d.taraghar" % Game.written().day, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, ["*.taraghar;Tara Ghar"], _took))
	_open = _part(parts, "", func() -> void:
		if _other: bring(_other, _from)
		else: DisplayServer.file_dialog_show("", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*.taraghar;Tara Ghar"], _chose))
	_say.name = "Say"; _say.theme_type_variation = "Plain"; _say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; $Rows.add_child(_say)
	_open.visible = not (owner is UI or owner is Tablet)          # on the title only: in the middle of a story the one you play would be written over it
	var fresh := func() -> void: copy.visible = not Game.written().is_empty(); _tell("You choose where, Google Drive for example." if Game.twin.is_empty() else "The copy is out of reach. Save it again." if Game.twin.get("lost") else "Every save goes into your copy too.\nSave it again to choose another place.")
	fresh.call(); visibility_changed.connect(fresh)

func _tell(words: String, other := {}, from := "") -> void: _other = other; _from = from; _open.text = "Replace" if other else "Open a copy"; _say.text = words; _say.visible = words != ""

func _took(ok: bool, files: PackedStringArray, _filter: int) -> void:
	if ok: _tell("Saved. From now on every save goes there too.\nStart it on the other device: Settings, Open a copy." if Game.copy_to(files[0]) else "Could not save it there.")

func _chose(ok: bool, files: PackedStringArray, _filter: int) -> void:
	if not ok: return
	var other := Game.read(files[0])
	if other.is_empty(): _tell("This is not a game of Tara Ghar.")
	elif Game.written(): ask(other, files[0])
	else: bring(other, files[0])

func ask(other: Dictionary, from: String) -> void: _tell("The copy:  %s\nHere now:  %s" % [Game.short(other), Game.short(Game.written())], other, from)

func bring(other: Dictionary, from: String) -> void:
	if Game.bring(other, from): brought.emit()
	else: _tell("Could not save. Is the disk full?")

func _switch(line: HBoxContainer, now: bool, does: Callable) -> Switch:
	var one := Switch.new(); one.name = "Switch"; one.button_pressed = now; one.toggled.connect(does); one.pressed.connect(func() -> void: Sound.play("press")); line.add_child(one)
	return one

## Beside the slider. Off is nothing but a volume of 0.
func _with_switch(slider: HSlider) -> void:
	slider.custom_minimum_size.x -= 132.0
	var before := [0.8]          # how loud it was before it was switched off
	var one := _switch(slider.get_parent(), slider.value > 0.0, func(yes: bool) -> void:
		if yes == (slider.value > 0.0): return          # the slider did it
		if not yes: before[0] = slider.value
		slider.value = before[0] if yes else 0.0)
	slider.value_changed.connect(func(v: float) -> void: one.button_pressed = v > 0.0)
