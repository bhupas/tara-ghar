extends VBoxContainer
## On the dark between the title and the valley. A phone needs seconds for it (12 at the very first start), and nobody shall think that the game has stopped.
## It stands on both pages at the same place; while the graphics get ready nothing can move.

func _ready() -> void:
	if not FileAccess.file_exists(Settings.path): $Words.text += "\nThe first time takes a little longer"
