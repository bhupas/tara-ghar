extends Node
## Plays the start like a person: title, New story, loading, letter, riding off. Takes pictures on the way when there is a window.
## Run: "$GODOT" --path . res://tests/start.tscn

func _ready() -> void:
	Game.save_path = "user://start_save"
	Settings.path = "user://start_settings.cfg"
	get_tree().current_scene = null          # so that changing the scene does not remove this test
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().create_timer(2.5).timeout
	var asked := Time.get_ticks_msec()
	get_tree().current_scene.get_node("Buttons/New").pressed.emit()
	while not (get_tree().current_scene is Main):
		await get_tree().process_frame
		if Time.get_ticks_msec() - asked > 60000: return _end(false, "the valley never opened")
	var main: Main = get_tree().current_scene
	print("from New story to the letter: %.1f s" % ((Time.get_ticks_msec() - asked) / 1000.0))
	for i in 20:                    # the first start also looks how fast this computer is
		if main.ui.mode == "letter": break
		await _wait(0.5)
	if main.ui.mode != "letter": return _end(false, "no letter")
	await _wait(2.0); await _picture("start1")
	await _press("use")
	await _wait(4.0)
	if main.ui.mode != "play": return _end(false, "the letter does not go away")
	var from := main.bike.global_position
	Input.action_press("forward")
	await _wait(3.0); await _picture("start2")
	Input.action_release("forward")
	var gone := main.bike.global_position.distance_to(from)
	_end(gone > 5.0, "rode %.0f m" % gone)

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _press(action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new(); e.action = action; e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.1)

func _picture(picture: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/shots/%s.png" % picture)

func _end(ok: bool, what: String) -> void:
	print(what, "\nSTART ", "PASS" if ok else "FAIL")
	for ending: String in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(Game.save_path + ending)
	DirAccess.remove_absolute(Settings.path)
	get_tree().quit(0 if ok else 1)
