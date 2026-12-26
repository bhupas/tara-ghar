extends Interactable
## Something that lies on a sleeping room: a sheet, a web, boards, a creeper. One press takes it off for good. When the room wakes, the rest goes by itself (room.gd).

@export var what: NodePath
@onready var thing: Node3D = get_node(what)

func _ready() -> void:
	add_to_group("clear")
	Game.flag_set.connect(func(flag: String, _on: Variant) -> void: if flag == "off_" + thing.name: _off() elif flag.begins_with("room_"): _look())
	Game.loaded.connect(_at_once)
	_at_once()

func _at_once() -> void:
	thing.visible = not Game.has_flag("off_" + thing.name); _look()

func _look() -> void: collision_layer = 0 if Story.rule(id).is_empty() else 4

## It lets go at the top, slides down and is gone in its own dust.
func _off() -> void:
	collision_layer = 0; Bed.puff(self, "dust", global_position)
	var size := thing.scale; var fall := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fall.tween_property(thing, "scale", size * Vector3(1.04, 0.02, 1.04), 0.55)
	fall.chain().tween_callback(func() -> void: thing.visible = false; thing.scale = size)
