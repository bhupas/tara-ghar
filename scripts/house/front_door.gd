extends Moves
## The front door. It falls flat the first time anybody knocks, and lies there as the thing "hang_door". With the flag
## door_hung it stands in its frame again, and opens and shuts like the others; for villagers who walk in it opens by itself.

func _ready() -> void:
	super()
	Game.flag_set.connect(func(f: String, on: Variant) -> void: if f == "door_hung" and on: _hang())
	$"../Threshold".body_entered.connect(func(_who: Node3D) -> void: if flag == "" and not moved: go(true))

func _at_once() -> void:
	var hung := Game.has_flag("door_hung")
	flag = "" if hung else "door_fell"
	falls = not hung
	turn = Vector3(0, 88, 0) if hung else Vector3(0, 0, -90)
	seconds = 0.9 if hung else 1.1
	sound = "door" if hung else ""
	_prompt = "Open" if hung else "Knock"
	$Model/CatDoor.visible = hung
	super()

func _settle() -> void:
	super()
	id = "" if flag == "" else "hang_door" if moved else "front_door"

func _hang() -> void:
	if _tween: _tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(_pose, 1.0, 0.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void: _at_once(); Sound.play("door", global_position))
