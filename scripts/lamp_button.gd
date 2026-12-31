@tool
class_name LampButton extends Button
## A choice on the title and on the pause page. The one you are on comes forward a little, and a flame burns beside it.

var _flame := TextureRect.new()
var _glow := 0.0

func _ready() -> void:
	if Engine.is_editor_hint(): return
	if Touch.on: custom_minimum_size.y = maxf(custom_minimum_size.y, 104.0)          # room for a thumb
	_flame.texture = load("res://art/ui/title/flame.png"); _flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _flame.size = Vector2(28, 47); _flame.pivot_offset = Vector2(14, 43); _flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flame); offset_transform_enabled = true
	mouse_entered.connect(grab_focus)
	focus_entered.connect(func() -> void: Sound.play("match", null, -14.0))
	pressed.connect(func() -> void: Sound.play("press"))

func _process(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if has_focus() else 0.0, delta * 5.0)
	var t := Time.get_ticks_msec() * 0.001 + position.y
	offset_transform_position.x = 14.0 * ease(_glow, 0.4)          # not position: the list puts that back for one picture whenever the words change, and the button flickers
	_flame.position = Vector2(-48.0, size.y / 2.0 - 28.0); _flame.modulate.a = _glow
	_flame.scale = Vector2(1.0 + 0.05 * sin(t * 11.0), _glow * (1.0 + 0.09 * sin(t * 7.3) * sin(t * 3.1)))
	_flame.rotation = 0.06 * sin(t * 2.7)
