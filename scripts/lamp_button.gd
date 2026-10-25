@tool
class_name LampButton extends Button
## A choice with a clay oil lamp beside it. The lamp you are on is the one that burns.

var _flame: TextureRect
var _glow := 0.0

func _ready() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	for part: Array in [["lamp", Vector2(4, 40), Vector2(56, 35)], ["flame", Vector2(38, 11), Vector2(26, 44)]]:
		var picture := TextureRect.new()
		picture.texture = load("res://art/ui/title/%s.png" % part[0])
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.position = part[1]
		picture.size = part[2]
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(picture)
		_flame = picture
	_flame.pivot_offset = Vector2(13, 40)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(func() -> void: if not Engine.is_editor_hint(): Sound.play("match", null, -14.0))

func _process(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if has_focus() else 0.0, delta * 5.0)
	var t := Time.get_ticks_msec() * 0.001 + position.y
	_flame.modulate.a = _glow
	_flame.scale = Vector2(1.0 + 0.05 * sin(t * 11.0), _glow * (1.0 + 0.09 * sin(t * 7.3) * sin(t * 3.1)))
	_flame.rotation = 0.06 * sin(t * 2.7)
