extends Node3D
## The crows of the first day of Tihar. They come for the rice one by one, and look in again every day after that.

func _ready() -> void:
	Game.loaded.connect(_put)
	Game.flag_set.connect(func(f: String, on: Variant) -> void: if f == "crows_fed" and on: _come())
	_put()

func _put() -> void:
	for crow: Bird in get_children(): _there(crow, Game.has_flag("crows_fed"))

func _there(crow: Bird, on: bool) -> void: crow.visible = on; crow.set_process(on)

## High in the sky first, then down to the plate, a little after each other.
func _come() -> void:
	for crow: Bird in get_children():
		crow.away = crow.home + Vector3(-34.0, 16.0, 9.0 * crow.get_index() - 9.0)
		crow.air = 1.0; crow.flying = false; crow.global_position = crow.away; _there(crow, true)
		await get_tree().create_timer(2.2, false).timeout
