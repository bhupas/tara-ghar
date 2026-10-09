extends Interactable
## A stone of the lower footpath. It lies beside its place until its flag is set, then it is lifted in.

@export var aside := Vector3(1.0, 0.1, 0.5)     ## where it lies, seen from its place
@export var tilt := Vector3(0.3, 1.1, 0.25)
@onready var stone: Node3D = $Stone

func _ready() -> void:
	Game.flag_set.connect(func(flag: String, _v: Variant) -> void: if flag == id: _lay())
	Game.loaded.connect(_show)
	_show()

func _show() -> void:
	var laid := Game.has_flag(id)
	position = get_meta("place") + (Vector3.ZERO if laid else aside)
	stone.rotation = Vector3.ZERO if laid else tilt
	enabled = not laid

func _lay() -> void:
	enabled = false
	var place: Vector3 = get_meta("place")
	var t := create_tween()
	t.tween_property(self, "position", position + Vector3.UP * 0.45, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(stone, "rotation", Vector3.ZERO, 0.6)
	t.tween_property(self, "position", place + Vector3.UP * 0.35, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "position", place, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
