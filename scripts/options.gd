class_name Options extends PanelContainer
## The four settings, and one more on a phone, the same on the title and on the pause page. Each row is a node with the name of its setting.

const ROWS := [["Sound", "Master", "speaker_high", 0.0, 1.0], ["Music", "Music", "music_notes", 0.0, 1.0], ["Mouse speed", "look", "arrows_clockwise", 0.3, 2.5], ["Picture", "quality", "mountains"], ["Vibration", "vibration", "vibrate"]]
const WIDE := 450.0

## On or off, as phones have it: a knob in a small track, golden while it is on.
class Switch extends Button:
	var _way := 0.0
	func _init() -> void: toggle_mode = true; custom_minimum_size = Vector2(108, 0)
	func _ready() -> void: _way = float(button_pressed); focus_entered.connect(queue_redraw); focus_exited.connect(queue_redraw)
	func _process(delta: float) -> void: if _way != float(button_pressed): _way = move_toward(_way, float(button_pressed), delta * 7.0); queue_redraw()
	func _draw() -> void:
		var track := StyleBoxFlat.new(); track.set_corner_radius_all(29); track.anti_aliasing_size = 1.2; track.bg_color = Color(1.0, 0.85, 0.7, 0.16).lerp(Color(1.0, 0.72, 0.34), _way)
		if has_focus(): track.set_border_width_all(3); track.border_color = Color(1.0, 0.97, 0.86)
		var box := Rect2(0.0, size.y / 2.0 - 29.0, 108.0, 58.0); draw_style_box(track, box); draw_circle(box.position + Vector2(lerpf(29.0, 79.0, _way), 29.0), 22.0, Color(1.0, 0.95, 0.85), true, -1.0, true)

var _loud := 0.8          ## the music before it was switched off

func _ready() -> void:
	for row: Array in ROWS:
		var key: String = row[1]
		if key == "vibration" and not Touch.on: continue
		var line := HBoxContainer.new(); line.name = key; line.custom_minimum_size.y = 106 if Touch.on else 80; line.add_theme_constant_override("separation", 24); $Rows.add_child(line)
		var icon := TextureRect.new(); icon.texture = load("res://art/ui/icons/%s.svg" % row[2]); icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; icon.custom_minimum_size.x = 42; icon.modulate = Color(1.0, 0.8, 0.48); line.add_child(icon)
		var words := Label.new(); words.text = "Turning speed" if Touch.on and key == "look" else row[0]; words.theme_type_variation = "Plain"; words.size_flags_horizontal = SIZE_EXPAND_FILL; line.add_child(words)
		if row.size() == 5:
			var slider := HSlider.new(); slider.name = "Slider"; slider.min_value = row[3]; slider.max_value = row[4]; slider.step = (row[4] - row[3]) / 20.0; slider.value = Settings.values[key]
			slider.custom_minimum_size.x = WIDE; slider.size_flags_vertical = SIZE_FILL; slider.value_changed.connect(func(v: float) -> void: Settings.put(key, v, get_tree()); Sound.play("tick")); line.add_child(slider)
			if key == "Music": _with_switch(slider)
		elif key == "vibration": _switch(line, Settings.values[key], func(yes: bool) -> void: Settings.put(key, yes, get_tree()); Touch.buzz(60, 0.6))
		else:
			var parts := HBoxContainer.new(); parts.name = "Parts"; parts.add_theme_constant_override("separation", 10); parts.custom_minimum_size.x = WIDE; line.add_child(parts); var one_of := ButtonGroup.new()
			for i in 3:
				var part := Button.new(); part.text = ["Fast", "Normal", "Beautiful"][i]; part.theme_type_variation = "Part"; part.toggle_mode = true; part.button_group = one_of; part.size_flags_horizontal = SIZE_EXPAND_FILL; part.size_flags_vertical = SIZE_SHRINK_CENTER
				part.custom_minimum_size = Vector2(142, 100 if Touch.on else 62); part.button_pressed = Settings.values[key] == i; part.pressed.connect(func() -> void: Settings.put(key, i, get_tree()); Sound.play("press")); parts.add_child(part)
			visibility_changed.connect(func() -> void: (parts.get_child(Settings.values[key]) as Button).button_pressed = true)          # the game may have chosen since

func _switch(line: HBoxContainer, now: bool, does: Callable) -> Switch:
	var one := Switch.new(); one.name = "Switch"; one.button_pressed = now; one.toggled.connect(does); one.pressed.connect(func() -> void: Sound.play("press")); line.add_child(one)
	return one

## Beside the slider. Off is nothing but a volume of 0.
func _with_switch(slider: HSlider) -> void:
	slider.custom_minimum_size.x -= 132.0
	var one := _switch(slider.get_parent(), slider.value > 0.0, func(yes: bool) -> void:
		if yes == (slider.value > 0.0): return          # the slider did it
		if not yes: _loud = slider.value
		slider.value = _loud if yes else 0.0)
	slider.value_changed.connect(func(v: float) -> void: one.button_pressed = v > 0.0)
