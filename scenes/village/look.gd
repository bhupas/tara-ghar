extends Node3D
## Village and farm in the real valley, without story or player: for pictures and for measuring what each part costs.
## flags=grown shows the beds in full growth; flags=no_village,no_farm leave a part out.

func _ready() -> void:
	if Game.has_flag("grown"):
		var crops := ["mustard", "chilli", "radish", "potato", "pumpkin", "maize", "mustard", "maize"]
		for i in 8: Game.set_flag("bed_%d" % (i + 1), {"step": "growing", "crop": crops[i], "watered": i % 3 != 0, "grown": 1.0 if i != 6 else 0.5, "at": 0.0, "wet": 9.0})
	if Game.has_flag("no_village"): $Village.free()
	if Game.has_flag("no_farm"): $Farm.free()
