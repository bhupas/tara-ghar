extends Node3D
## Is there only while a flag is set ("!flag": until it is set), or a lamp is lit: Maya's wood, the fire in her stove. Grows in and shrinks away, so nothing pops.

@export var flag := ""
@export var lamp := 0
var _size := Vector3.ONE

func _ready() -> void:
	_size = scale
	Game.flag_set.connect(func(f: String, _v: Variant) -> void: if f == flag.trim_prefix("!"): _change())
	Game.lamp_lit.connect(func(l: int) -> void: if l == lamp: _change())
	Game.loaded.connect(func() -> void: visible = _on(); scale = _size)
	visible = _on()

func _on() -> bool:
	return Story.holds(flag) if flag else lamp in Game.lamps

func _change() -> void:
	if _on() and not visible:
		visible = true
		create_tween().tween_property(self, "scale", _size, 0.5).from(_size * 0.01).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif not _on() and visible:
		var going := create_tween(); going.tween_property(self, "scale", _size * 0.01, 0.5); going.tween_callback(func() -> void: visible = _on(); scale = _size)
