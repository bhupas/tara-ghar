extends Node3D
## Is there only while a flag is set, or a lamp is lit: Maya's wood, the fire in her stove. Grows in, so nothing pops.

@export var flag := ""
@export var lamp := 0
var _size := Vector3.ONE

func _ready() -> void:
	_size = scale
	Game.flag_set.connect(func(f: String, _v: Variant) -> void: if f == flag: _change())
	Game.lamp_lit.connect(func(l: int) -> void: if l == lamp: _change())
	Game.loaded.connect(func() -> void: visible = _on(); scale = _size)
	visible = _on()

func _on() -> bool:
	return Game.has_flag(flag) if flag else lamp in Game.lamps

func _change() -> void:
	if _on() and not visible:
		visible = true
		create_tween().tween_property(self, "scale", _size, 0.5).from(_size * 0.01).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif not _on():
		visible = false
