extends Node3D
## Puts the parts together: the opening, big story moments, sleeping, saving.

const START := 14          ## how far down the arrival road the story begins, in road points

@onready var player: Player = $Player
@onready var bike: Bike = $Bike
@onready var ui: UI = $UI

var _saving := 0.0
var _playing := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Settings.read()
	Settings.apply(get_tree())
	Story.moment.connect(_moment)
	Story.sound.connect(func(id: String, at: Variant) -> void: Sound.play(id, at))
	ui.new_story.connect(_new_story)
	ui.go_on.connect(_go_on)
	_title()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		keep()
		get_tree().quit()

func _process(delta: float) -> void:
	if not _playing: return
	_saving += delta
	if _saving > 120.0 and ui.mode == "play": keep()
	if Game.hour >= 23.8 and ui.mode == "play" and not Game.has_flag("late"):
		Game.set_flag("late")
		ui.toast("It is very late. Your bed is warm.")

	_call_out()

## People who want something from you say so when you come near.
func _call_out() -> void:
	for who: String in Story.called:
		if Game.has_flag("met_" + who) or Game.has_flag("called_" + who) or not _is_near(who, 16.0): continue
		Game.set_flag("called_" + who)
		ui.call_out(who, Story.called[who])

func _is_near(who: String, metres: float) -> bool:
	for person: Node3D in get_tree().get_nodes_in_group("villagers"):
		if person.name.to_lower() == who and person.global_position.distance_to(player.global_position) < metres: return true
	return false

## Remembers where you and the bicycle are, and writes everything down.
func keep() -> void:
	_saving = 0.0
	if not _playing: return
	Game.where = {"player": player.global_position, "yaw": player.yaw, "bike": bike.global_position, "bike_yaw": bike.rotation.y, "riding": player.bike != null}
	if Game.save() != OK: ui.toast("Could not save. Is the disk full?")

func _title() -> void:
	Game.hour = 17.6
	Game.clock_runs = false
	var house: Array = Ground.world.house
	player.put(Ground.on(house[0] - 24.0, house[2] + 16.0) + Vector3.UP * 0.1, -0.95)
	player.pitch = 0.12
	ui.mode = "menu"
	Sound.mood("home")
	ui.fade(0.0, 3.0)

func _new_story() -> void:
	Game.reset()
	Story.start()
	var road: Array = Ground.world.roads.arrival
	var from: Array = road[START]
	var to: Array = road[START + 6]
	place_bike(Vector3(from[0], from[1] + 0.1, from[2]), atan2(from[0] - to[0], from[2] - to[2]))
	await ui.fade(1.0, 1.0)
	player.stand_up()
	if not player.bike: player.get_on(bike)
	ui.show_letter()
	await ui.closed
	_play()
	Sound.mood("arrival")

func _go_on() -> void:
	await ui.fade(1.0, 1.0)
	if not Game.load_save():
		return _new_story()
	var w := Game.where
	place_bike(w.get("bike", bike.global_position), w.get("bike_yaw", 0.0))
	player.put(w.get("player", player.global_position), w.get("yaw", 0.0))
	if w.get("riding", false): player.get_on(bike)
	_play()
	Sound.mood("home")

func _play() -> void:
	_playing = true
	Game.clock_runs = true
	ui.mode = "play"
	ui.fade(0.0, 2.5)

func place_bike(at: Vector3, facing: float) -> void:
	bike.global_position = at
	bike.rotation = Vector3(0, facing, 0)
	bike.velocity = Vector3.ZERO
	bike.speed = 0.0
	bike.reset_physics_interpolation()

func _moment(id: String) -> void:
	match id:
		"door_falls":
			Game.set_flag("door_fell")
			Sound.play("door_fall")
			await get_tree().create_timer(1.6).timeout
			Story.say("kanchha_welcome")
		"cat_on_ridge": _cat_on_ridge()
		"sleep": _sleep()
		"rest":
			await ui.fade(1.0, 1.0)
			Game.hour = maxf(Game.hour, 18.3)
			ui.fade(0.0, 1.5)
		"path_stone": Story.count_stones()
		"cook":
			Game.set_flag("cooking")
			Sound.play("sizzle")
			await ui.fade(1.0, 1.0)
			Game.pass_time(0.7)
			Sound.play("stir")
			await get_tree().create_timer(1.5).timeout
			ui.fade(0.0, 1.5)
			Game.set_flag("cooked")

## Dusk becomes night while you sit; then, for a moment, somebody is on a roof across the valley.
func _cat_on_ridge() -> void:
	player.frozen = true
	if Game.hour < 19.6 and Game.hour > 12.0:
		create_tween().tween_property(Game, "hour", 19.6, 5.0)
	Sound.mood("kitler")
	await get_tree().create_timer(5.5).timeout
	Sound.purr(6.0)
	await get_tree().create_timer(2.0).timeout
	player.frozen = false
	Story.say("cat_seen")

func _sleep() -> void:
	player.frozen = true
	Sound.play("sleep")
	await ui.fade(1.0, 1.6)
	if Game.hour > 12.0: Game.day += 1
	Game.hour = 6.4
	Game.set_flag("late", false)
	Game.set_flag("cooking", false)
	var gate: Array = Ground.world.roads.arrival[-4]
	place_bike(Vector3(gate[0], gate[1] + 0.1, gate[2]), 0.8)
	await get_tree().create_timer(1.2).timeout
	Sound.play("wake")
	Sound.mood("home")
	player.frozen = false
	ui.fade(0.0, 2.5)
	Story.new_day()
	keep()
