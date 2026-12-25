extends Node3D
## Where Kitler walked before he came home (data/trails.json). The prints lie there from the race on until their lamp burns (to the stone beside Gopal: from his rod on);
## what he keeps at the end of a trail (trail_82) lights the lamp and stays.

func _ready() -> void:
	for secret: Interactable in find_children("trail_*", "Interactable", false, false): secret.used.connect(_found.bind(secret.id))
	Game.flag_set.connect(func(flag: String, _v: Variant) -> void: if flag in ["trails", "has_rod"]: _show())
	Game.lamp_lit.connect(func(_lamp: int) -> void: _show(1.5))
	Game.loaded.connect(_show)
	_show()

func _found(id: String) -> void:
	var lamp := id.trim_prefix("trail_")
	Story.run(["say:" + id] if int(lamp) in Game.lamps else ["lamp:" + lamp, "say:" + id])

## A trail that is no longer needed fades in so many seconds.
func _show(seconds := 0.0) -> void:
	for prints: MultiMeshInstance3D in find_children("Prints_*", "", false, false):
		var on: bool = Game.has_flag("has_rod" if prints.name == "Prints_78" else "trails") and int(prints.name.get_slice("_", 1)) not in Game.lamps
		if prints.visible and not on and seconds:
			var fade := create_tween(); fade.tween_property(prints, "instance_shader_parameters/there", 0.0, seconds); fade.tween_callback(_show)
		else: prints.visible = on; prints.set_instance_shader_parameter("there", 1.0)
