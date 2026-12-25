extends Node3D
## What you made yourself has its place in the house: the pot on the kitchen shelf, the cloth over the bench, and for one day the momo on their plate.

@export_enum("pot", "cloth", "momos") var what := "pot"

func _ready() -> void:
	Game.flag_set.connect(func(f: String, _on: Variant) -> void: if f == what: _put() elif what == "momos": visible = visible and _fresh())
	Game.loaded.connect(_put)
	_put()

func _fresh() -> bool: return Game.flags.get("momo_day", 0) == Game.day

func _put() -> void:
	visible = what in Game.flags and (what != "momos" or _fresh())
	if not visible: return
	match what:
		"pot": $Pot.mesh = Pottery.shape(Game.flags.pot, ArrayMesh.new(), 1.3)          # fired, so darker and redder
		"cloth":
			var rows: Array = Game.flags.cloth; var back := rows.duplicate(); back.reverse()
			$Cloth.material_override.albedo_texture = ImageTexture.create_from_image(Weaving.picture(rows + back))
		"momos": for n in 5: get_child(n).mesh = MomoCraft.shape(Game.flags.momos[n], 9.5)
