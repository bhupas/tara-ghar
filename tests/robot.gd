extends Node
## Kanchha is there when he speaks: behind the door when it falls, before you wherever in the house or the garden he has something to say, and then he goes with you
## through the house, up the stairs too. At night he sleeps beside the stove and stays there.
## Run: bash tools/test.sh robot          (tools/shot.sh run=res://tests/robot.tscn size=1600x720 shots cat_bed clapper  makes pictures of these talks)

const TALKS := {      # talk: where you are when he says it, which way you look, the hour
	"cat_bed": [Vector3(329.98, 81.41, 112.2), 0.6, 17.6], "clapper": [Vector3(323.85, 81.41, 110.45), 1.5, 18.6], "cushion_warm": [Vector3(325.75, 84.31, 110.07), 2.0, 6.5], "kanchha_fire": [Vector3(327.9, 81.45, 110.6), -1.6, 17.5],
	"door_done": [Vector3(325.8, 81.41, 110.6), 1.5, 9.8], "bathroom_done": [Vector3(333.2, 81.41, 115.2), 3.0, 14.2], "balcony_done": [Vector3(330.03, 84.31, 117.4), 3.1, 14.2], "terrace_done": [Vector3(329.05, 87.21, 115.1), 3.0, 14.2],
	"kanchha_garden": [Vector3(328.4, 80.77, 131.65), 0.4, 9.0], "kanchha_morning": [Vector3(329.13, 84.31, 116.45), 0.0, 6.4], "library_done": [Vector3(333.6, 81.41, 107.4), -1.5, 10.1], "rooms_done": [Vector3(326.1, 84.31, 106.43), 1.0, 14.2],
	"guests_come": [Vector3(328.86, 87.21, 108.2), 1.5, 18.8], "bowls_done": [Vector3(326.04, 87.21, 108.13), 1.5, 9.6]}
const HOUSE := preload("res://tests/house_walk.gd")          # the way through it: from the arch up into the art room

var main: Main
var player: Player
var he: Kanchha
var shots := false
var wrong := 0
var popped := ""

func _ready() -> void:
	Game.save_path = "user://robot_save_%d" % OS.get_process_id(); Settings.path = Game.save_path + ".cfg"; Main.fresh = true; shots = "shots" in OS.get_cmdline_user_args(); if shots: Touch.on = true
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); player = main.player; he = main.get_node("People/Kanchha")
	while main.ui.mode != "letter": await get_tree().process_frame
	Game.flags.dreamt = true          # the dream of New Year's Day has a test of its own (moments.gd)
	for i in 2: main.ui.closed.emit()
	await _wait(1.0); player.get_off(); Game.weather = "clear"; Game.clock_runs = false
	await _door(); await _talks()
	if not shots or "along" in OS.get_cmdline_user_args(): await _along()
	await _asleep()
	print("ROBOT ", "PASS" if wrong == 0 else "FAIL: %d things wrong" % wrong)
	for ending: String in ["", ".bak", ".tmp", ".cfg"]: DirAccess.remove_absolute(Game.save_path + ending)
	get_tree().quit(1 if wrong else 0)

func _true(ok: bool, what: String) -> void: if not ok: wrong += 1; print("WRONG: ", what)
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
func _shot(what: String) -> void: if shots: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://build/shots/robot_%s.png" % what)
func _hush() -> void: while not Story.talk.is_empty(): Story.finish_talk(0 if "choose" in Story.talk else -1); await _wait(0.1)

## Does the player see him, and near?
func _there(what: String, most := 3.4) -> void:
	var eye := player.camera; var his := he.global_position + Vector3.UP * 0.85; var hit := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, his, 1))
	var far := he.global_position.distance_to(player.global_position)
	_true(he.visible and eye.is_position_in_frustum(his) and hit.is_empty() and far < most and far > 0.9, "%s: he stands before you (%.1f m, in the picture %s, behind %s)" % [what, far, eye.is_position_in_frustum(his), hit.get("collider")])

func _door() -> void:
	var door: Interactable = Story.find(player.global_position); player.put(Vector3(322.84, 81.55, 109.82), -PI / 2.0); await _wait(1.0); Story.use(door); await _wait(0.3)
	_true(main.ui.get_node("Talk/Speaker").text != "Kanchha", "nobody knows yet whose voice that is: " + main.ui.get_node("Talk/Speaker").text); await _shot("voice"); Story.finish_talk(); await _wait(0.9); _there("the door falls", 5.0); await _shot("door")
	await _wait(2.8); _there("the welcome"); _true(Story.talk == Story.talks.kanchha_welcome and Story.talk.lines.any(func(l: Array) -> bool: return "robot" in l[1]), "he says what he is"); await _shot("welcome"); await _hush()

func _talks() -> void:
	Game.set_flag("stove_lit"); await _wait(0.5); await _hush()
	var only := Array(OS.get_cmdline_user_args()).filter(func(word: String) -> bool: return word in TALKS)
	for id: String in only if only else TALKS.keys():
		var at: Array = TALKS[id]; Game.hour = at[2]; player.put(at[0] + Vector3.UP * 0.05, at[1]); he._left = 0.0; await _wait(1.6); await _hush(); he.free_again(); he._be_there(); await _wait(0.3)
		var was := he.global_position; var saw := he.visible and _sees(was); Story.say(id); while not Story.talk.is_empty() and main.ui.get_node("Talk/Speaker").text != "Kanchha": main.ui.line.visible_ratio = 1.0; main.ui._since = 1.0; main.ui._next(); await get_tree().process_frame
		_true(not he.global_position.distance_to(was) > 0.5 or not saw and not _sees(he.global_position), "%s: he does not appear out of nothing" % id)
		if only: print(id, " from ", was, " saw ", saw, " to ", he.steps, " now ", he.global_position, " borrowed ", he.borrowed, " comes ", he.comes, " up ", he.up)
		await _wait(3.2); if only: print("   then ", he.global_position, " steps ", he.steps, " place ", he.place)
		_there(id); await _shot(id); await _hush()

func _sees(at: Vector3) -> bool: return he.seen(at) or he.seen(at - Vector3.UP * 0.7)

func _along() -> void:
	for thing: Node in main.get_node("House").find_children("*", "Area3D", true, false): if thing is Moves and thing.prompt == "Open" and not thing.name.begins_with("Drawer"): thing.use()
	Game.hour = 9.0; player.put(Vector3(328.2, 81.46, 108.3), 0.0); await _wait(1.0); await _hush(); Story.say("kanchha_day"); await _wait(3.0); await _hush(); _even = true; var most := 0.0; var into := 0
	var names := HOUSE.PATH.map(func(p: Array) -> String: return p[0])
	for goal: Array in HOUSE.PATH.slice(names.find("arch"), names.find("arch") + 2) + HOUSE.PATH.slice(names.find("foot of the stairs"), names.find("through the thick wall") + 1):
		var to := Vector3(324.5 + goal[1], 80.91 + goal[2], 116.5 + goal[3]); var tries := 0
		while Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length() > 0.25 and tries < 900:
			var way := to - player.global_position; player.yaw = atan2(-way.x, -way.z); Input.action_press("forward"); await get_tree().physics_frame; tries += 1; most = maxf(most, he.global_position.distance_to(player.global_position)); into += int(_in_wall())
		_true(tries < 900, "you get past him to the " + goal[0])
	Input.action_release("forward"); await _wait(2.0); _even = false; print("he goes with you: %.1f s, %.1f times a second faster or slower, %.1f steps a second, %d of %d pictures without moving his feet" % [_time, _changes / _time, _quick, _slid, _went])
	_true(_changes / _time < 1.0, "he goes evenly"); _true(_quick < 5.5, "his feet do not whirl"); _true(_slid < _went * 0.05, "and do not slide")
	var far := he.global_position.distance_to(player.global_position)
	_true(most < 5.5 and far < 2.6 and absf(he.global_position.y - player.global_position.y) < 0.3, "he goes with you up the stairs into the art room (now %.1f m, never more than %.1f)" % [far, most]); _true(into < 6, "and not through the walls (%d)" % into)
	player.yaw += PI; await _wait(0.5); await _shot("along")
	player.yaw = 0.0; await _wait(Kanchha.STAYS); player.put(Vector3(328.4, 80.8, 131.6), PI); await _wait(6.0); _true(he.global_position.y < 81.6 and not he.borrowed, "later he is back at his work downstairs, %s" % he.global_position)

## How he goes: how often faster and slower by turns (from 0.15 m/s on), how quick his feet are, and whether they move when he does.
var _even := false; var _time := 0.0; var _changes := 0; var _quick := 0.0; var _slid := 0; var _went := 0; var _top := 0.0; var _up := true; var _at := Vector3.ZERO; var _drawn := 0.0
func _process(delta: float) -> void:
	if _even:
		_time += delta; _quick = maxf(_quick, 2.0 * he.speed / he._cycle())
		if he.speed > _top if _up else he.speed < _top: _top = he.speed
		elif absf(he.speed - _top) > 0.15: _up = not _up; _top = he.speed; _changes += 1
		if he.worth > 0.0 and _at.distance_to(he.global_position) > 0.15 * delta: _went += 1; _slid += int(he.posed == _drawn)
	if he: _at = he.global_position; _drawn = he.posed

func _in_wall() -> bool:
	var ask := PhysicsShapeQueryParameters3D.new(); ask.shape = SphereShape3D.new(); ask.shape.radius = 0.1; ask.collision_mask = 1; ask.transform.origin = he.global_position + Vector3.UP * 0.7
	var hit := main.get_world_3d().direct_space_state.intersect_shape(ask, 1)
	return not hit.is_empty()

func _asleep() -> void:
	Game.hour = 23.0; player.put(Vector3(328.6, 81.46, 110.4), 0.0); await _wait(3.5); var there := he.global_position; _true(he.pose == "nap", "at night he sleeps (%s)" % he.pose); player.yaw = atan2(player.global_position.x - there.x, player.global_position.z - there.z); player.pitch = -0.3; await _wait(0.6); await _shot("nap")
	Story.say("kanchha_day"); await _wait(2.5); await _hush(); player.put(Vector3(332.1, 81.46, 108.3), 0.0); await _wait(3.0); _true(he.global_position.distance_to(player.global_position) > 2.5 or he.pose == "nap", "and does not come after you"); await _wait(4.0); _true(he.global_position.distance_to(there) < 0.3 and he.pose == "nap", "but sleeps on (%s, %s)" % [he.global_position, he.pose])
