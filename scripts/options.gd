class_name Options extends GridContainer
## The four settings, and one more on a phone, the same on the title and on the pause page.

const ROWS := [["Sound", "Master", 0.0, 1.0], ["Music", "Music", 0.0, 1.0], ["Mouse speed", "look", 0.3, 2.5], ["Picture", "quality"], ["Vibration", "vibration"]]

var _loud := 0.8          ## the music before it was switched off

func _ready() -> void:
	if Touch.on: add_theme_constant_override("v_separation", 6)
	for row: Array in ROWS:
		var key: String = row[1]
		if key == "vibration" and not Touch.on: continue
		var name_label := Label.new()
		name_label.text = "Turning speed" if Touch.on and row[1] == "look" else row[0]
		add_child(name_label)
		var control: Control
		if row.size() == 4:
			control = HSlider.new()
			control.min_value = row[2]; control.max_value = row[3]; control.step = (row[3] - row[2]) / 20.0
			control.value = Settings.values[key]
			control.value_changed.connect(func(v: float) -> void: Settings.put(key, v, get_tree()))
			if key == "Music": control = _with_switch(control)
		elif key == "vibration":
			control = _switch(Settings.values[key], func(yes: bool) -> void: Settings.put(key, yes, get_tree()); Touch.buzz(60, 0.6))
		else:
			control = OptionButton.new()
			for q: String in ["Fast", "Normal", "Beautiful"]: control.add_item(q)
			control.selected = Settings.values[key]
			if Touch.on: control.get_popup().add_theme_font_size_override("font_size", 44); control.get_popup().add_theme_constant_override("v_separation", 52)
			visibility_changed.connect(func() -> void: control.selected = Settings.values[key])          # the game may have chosen since
			control.item_selected.connect(func(i: int) -> void: Settings.put(key, i, get_tree()))
		control.custom_minimum_size = Vector2(380, 86 if Touch.on else 44); control.size_flags_horizontal = SIZE_SHRINK_BEGIN          # all of one length
		add_child(control)

func _switch(now: bool, does: Callable) -> Button:
	var button := Button.new(); button.toggle_mode = true; button.button_pressed = now; button.text = "On" if now else "Off"
	button.theme_type_variation = "Switch"; button.alignment = HORIZONTAL_ALIGNMENT_LEFT; button.custom_minimum_size.x = 110
	button.toggled.connect(func(yes: bool) -> void: button.text = "On" if yes else "Off"; does.call(yes))
	return button

## The slider and a switch beside it. Off is nothing but a volume of 0.
func _with_switch(slider: HSlider) -> HBoxContainer:
	var both := HBoxContainer.new(); var button := _switch(slider.value > 0.0, func(yes: bool) -> void:
		if yes == (slider.value > 0.0): return          # the slider did it
		if not yes: _loud = slider.value
		slider.value = _loud if yes else 0.0)
	slider.value_changed.connect(func(v: float) -> void: button.button_pressed = v > 0.0)
	slider.custom_minimum_size.x = 380; slider.size_flags_vertical = SIZE_FILL; both.add_theme_constant_override("separation", 24); both.add_child(slider); both.add_child(button)
	return both
