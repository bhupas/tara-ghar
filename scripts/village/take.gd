extends Interactable
## Something you pick up or find. The story says when; while the flag gone:<id> is set it is not there.

@export var hide_itself := false        ## things the story does not know set the flag themselves
@export var only_while := ""            ## a flag without which it is not there

func _ready() -> void:
	Game.flag_set.connect(func(flag: String, _v: Variant) -> void: if flag in ["gone:" + id, only_while]: _show())
	Game.loaded.connect(_show)
	if hide_itself: used.connect(func() -> void: Game.set_flag("gone:" + id))
	_show()

func _show() -> void:
	visible = not Game.has_flag("gone:" + id) and (only_while == "" or Game.has_flag(only_while))
	enabled = visible
