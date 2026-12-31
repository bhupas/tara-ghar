extends Node
## Plays the start like a person: title, New story, loading, letter, riding off. Takes pictures on the way when there is a window.
## Run: "$GODOT" --path . res://tests/start.tscn

func _ready() -> void:
	Game.save_path = "user://start_save"
	Settings.path = "user://start_settings.cfg"
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)          # or whoever types meanwhile plays along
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
	var words: Label = main.ui.get_node("Letter/Sheet/Words"); var paw: Control = main.ui.get_node("Letter/Sheet/Paw")
	await _wait(2.0); await _picture("start0")
	if "New Year" not in words.text or paw.visible: return _end(false, "his letter does not come first")
	await _press("use"); await _wait(2.0); await _picture("start1")
	if "Bring fish" not in words.text or not paw.visible or main.ui.mode != "letter": return _end(false, "the letter from the cat does not follow")
	await _press("use")
	await _wait(4.0)
	if main.ui.mode != "play": return _end(false, "the letter does not go away")
	var from := main.bike.global_position
	Input.action_press("forward")
	await _wait(1.5); await _picture("start2"); var hint: KeyLine = main.ui.get_node("Hud/Guide/Hint"); var first := hint.text
	await _wait(4.0); await _picture("start3")
	Input.action_release("forward")
	var gone := main.bike.global_position.distance_to(from)
	if gone < 5.0 or not first or hint.text == first: return _end(false, "rode %.0f m, and the hints said '%s', then '%s'" % [gone, first, hint.text])
	main.player.get_off(); var door: Interactable = Story.find(main.player.global_position)
	if door == null or door.id != "front_door": return _end(false, "no spark over the front door")
	var out: Vector3 = (door.global_position - UI.place("tara_ghar")) * Vector3(1, 0, 1); var yard := door.global_position + out.normalized() * 9.0
	main.player.put(Vector3(yard.x, Ground.height(yard.x, yard.z) + 0.3, yard.z), 0.0); main.player.yaw = atan2(out.x, out.z)
	await _wait(3.0); await _picture("start4")
	await _press("notebook"); await _wait(0.5)
	var map: Control = main.ui.get_node("Book/Page/Map"); var note: Label = main.ui.get_node("Book/Page/Note")
	var cup: Vector2 = map.get_global_rect().position + main.ui.things().filter(func(thing: Dictionary) -> bool: return "tea shop" in thing.words)[0].drawn          # its picture: that is what one sees and clicks
	await _click(cup + Vector2(5, 3))
	await _picture("start5")
	if not Game.flags.get("mark") or Vector2(Game.flags.mark[0], Game.flags.mark[1]).distance_to(Vector2(UI.place("tea").x, UI.place("tea").z)) > 1.0: return _end(false, "a click on the tea shop does not mark it: " + note.text)
	var said := note.text; await _click(cup)
	if Game.flags.get("mark"): return _end(false, "a second click does not take the mark away")
	await _click(map.get_global_rect().position + map.size * 0.3); await _click(Vector2(12, 500))
	if main.ui.mode != "play": return _end(false, "a click beside the book does not close it")
	await _wait(1.0); await _picture("start6")
	_end(main.ui.get_node("Hud/Minimap/Mark").visible, "rode %.0f m; %s" % [gone, said])

func _click(at: Vector2) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = at; e.global_position = at
	get_viewport().push_input(e, true); await _wait(0.2)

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
