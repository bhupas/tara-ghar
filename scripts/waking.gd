extends Control
## On the dark between the title and the valley. A phone needs seconds for it (12 at the very first start), and nobody shall think that the game has stopped.
## It stands on both pages at the same place; while the graphics get ready nothing can move.

func _ready() -> void:
	var sparks: CPUParticles2D = $Candlelight/Middle/Sparks; sparks.use_fixed_seed = true; sparks.seed = 11; sparks.speed_scale = 0.0          # so they hang where they hung on the page before
	if not FileAccess.file_exists(Settings.path): $Lines/Words.text += "\nThe first time takes a little longer"
