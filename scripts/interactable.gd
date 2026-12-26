class_name Interactable extends Area3D
## Anything you can look at and use. Give it a CollisionShape3D. The player finds it, shows the prompt and calls use().

signal used

@export var id := ""        ## what the story calls it
@export var prompt := ""    ## one or two words: "Open", "Light the stove"
@export var enabled := true

func _init() -> void:
	add_to_group("things")
	collision_layer = 4      # layer 3, "things to use"
	collision_mask = 0
	monitoring = false

## where its body is: a door hangs beside its hinge
func centre() -> Vector3:
	for part in get_children(): if part is CollisionShape3D: return part.global_position
	return global_position

## true while its prompt only tells you something and there is nothing to do
func rests() -> bool: return false

func use() -> void:
	used.emit()
