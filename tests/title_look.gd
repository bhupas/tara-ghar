extends Node
## Shows the loading walk without starting the game, for a picture.
func _ready() -> void:
	var title: Control = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	title.set_process(false)
	title._go(true)
	for i in 8: title.get_node("Paws").get_child(i).modulate.a = 0.9
