extends Interactable
## A thing the story speaks about only now and then. The rest of the time it is not in the way of what stands behind it.

func _ready() -> void:
	for told: Signal in [Game.flag_set, Game.item_changed, Game.lamp_lit, Game.loaded]: told.connect(func(_a: Variant = null, _b: Variant = null) -> void: look())
	look()

func look() -> void: collision_layer = 0 if Story.rule(id).is_empty() else 4
