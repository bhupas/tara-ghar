class_name LampButton extends Button
## A choice on the start and on the pause page.

func _ready() -> void:
	if Touch.on: custom_minimum_size.y = maxf(custom_minimum_size.y, 104.0)          # room for a thumb
	mouse_entered.connect(grab_focus)
	focus_entered.connect(func() -> void: if not Touch.on: Sound.play("tick"))
	pressed.connect(func() -> void: Sound.play("press"))
