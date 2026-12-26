class_name Mend extends Interactable
## A broken place in the house. "Broken" is what you see first; each press puts the next child of "Whole" in place, and with the last one the damage is gone.
## Which place needs what is in data/home.json, the rules are in home.gd.

@onready var parts: Array[Node] = $Whole.get_children()
var _places: Array[Transform3D] = []

func _ready() -> void:
	add_to_group("mends"); Home.pieces[id.trim_prefix("home_mend_")] = parts.size()
	for part: Node3D in parts: _places.append(part.transform)
	Game.flag_set.connect(func(flag: String, _n: Variant) -> void: if flag == id.trim_prefix("home_"): _next())
	Game.loaded.connect(_at_once)
	_at_once()

func done() -> int: return parts.size() if Game.has_flag("mended_" + id.trim_prefix("home_mend_")) else mini(Game.flags.get(id.trim_prefix("home_"), 0), parts.size())

func _at_once() -> void:
	for i in parts.size(): parts[i].visible = i < done(); parts[i].transform = _places[i]
	$Broken.visible = done() < parts.size(); collision_layer = 4 if $Broken.visible else 0

## The new piece comes from your side and settles.
func _next() -> void:
	var i := done() - 1; var part: Node3D = parts[i]; var from := _places[i]
	var eye := get_viewport().get_camera_3d(); var way := (eye.global_position - part.global_position).normalized() * 0.25 if eye else Vector3.UP * 0.25
	from.origin += part.get_parent().global_basis.inverse() * way; from.basis *= 0.9
	part.visible = true; part.transform = from
	var put := create_tween(); put.tween_property(part, "transform", _places[i], 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	put.tween_callback(func() -> void: Bed.puff(self, "dust", part.global_position, 0.1); if done() == parts.size(): $Broken.visible = false; collision_layer = 0)
