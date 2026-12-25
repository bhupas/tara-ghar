extends Node
## What everybody together costs the processor: times each frame with the people and again without them.
## Run: "$GODOT" --headless --fixed-fps 60 --path . res://tests/people_speed.tscn

const LIMIT := 0.25                        ## ms in the middle frame
const STAND := {                           # where you stand, what you look at, hour
	"market": [Vector3(-72.5, 1.6, 119.5), Vector3(-69, 1.1, 115), 10.0],
	"market from the road": [Vector3(-84, 1.7, 134), Vector3(-62, 1.5, 118), 10.0],
	"chautari": [Vector3(-114.5, 1.7, 53), Vector3(-116, 1.2, 46), 17.5],
	"tea shop": [Vector3(-117, 1.7, 22), Vector3(-123, 1.5, 18), 17.0],
	"Holi": [Vector3(-66, 1.7, 131), Vector3(-65, 1.2, 136), 12.0, "holi_day"],
	"the last lamp": [Vector3(324.6, 1.7, 111), Vector3(328, 1.2, 111.8), 17.6, "eve_ready"],
	"the farm, everything bought": [Vector3(341.5, 1.7, 107), Vector3(342.5, 0.6, 98), 10.0]}

var people: Node3D
var you := Node3D.new()
var eye := Camera3D.new()

func _ready() -> void:
	Game.save_path = "user://people_speed"
	Game.day = 3
	Game.set_flag("dog_friend")
	for kind: String in Bed.FARM.animals: Game.items[kind] = Market.goods.animals[kind].most; Game.flags["born_" + kind] = 1
	you.add_to_group("player"); add_child(you)
	you.add_child(eye); eye.fov = 70.0; eye.make_current()
	people = load("res://scenes/people.tscn").instantiate()
	add_child(people)
	var with := {}
	for title: String in STAND: with[title] = await _stand(STAND[title])
	with["riding"] = await _ride()
	people.free()
	var slow := 0
	for title: String in with:
		var without: Array
		if title == "riding": without = await _ride()
		else: without = await _stand(STAND[title])
		var a: Array = with[title]
		var cost: float = a[0] - without[0]
		if cost > LIMIT: slow += 1
		print("%-22s %.3f ms   (99 of 100 frames under %.2f, worst %.2f; empty: %.3f, %.2f, %.2f)" % [title, cost, a[1], a[2], without[0], without[1], without[2]])
	print("PEOPLE SPEED ", "PASS" if slow == 0 else "FAIL: %d over %.2f ms" % [slow, LIMIT])
	get_tree().quit(1 if slow else 0)

func _stand(view: Array) -> Array:
	for flag: String in ["holi_day", "eve_ready"]: Game.set_flag(flag, flag in view)
	Game.hour = view[2]; Game.loaded.emit()
	you.global_position = _spot(view[0]) - Vector3.UP * view[0].y
	eye.position = Vector3.UP * view[0].y; eye.look_at(_spot(view[1]))
	return await _time(600, func() -> void: pass)

func _ride() -> Array:
	Game.hour = 9.0; Game.loaded.emit()
	var road := PackedVector3Array()
	for p: Array in Ground.world.roads.valley:
		if Vector2(p[0] + 100.0, p[2] - 50.0).length() < 170.0: road.append(Vector3(p[0], p[1], p[2]))
	var at := [0, 0.0]
	return await _time(1500, func() -> void:
		at[1] += 9.0 / 60.0
		while at[1] > road[at[0]].distance_to(road[at[0] + 1]) and at[0] < road.size() - 2:
			at[1] -= road[at[0]].distance_to(road[at[0] + 1]); at[0] += 1
		you.global_position = road[at[0]].move_toward(road[at[0] + 1], at[1])
		eye.position = Vector3.UP * 1.6
		eye.look_at(road[mini(at[0] + 4, road.size() - 1)] + Vector3.UP * 1.6))

func _spot(p: Vector3) -> Vector3: return Vector3(p.x, Ground.height(p.x, p.z) + p.y, p.z)

## Milliseconds from one frame to the next: the middle one, the 99th of 100, and the worst.
func _time(frames: int, move: Callable) -> Array:
	for i in 30: await get_tree().process_frame
	var times := []
	for i in frames:
		move.call()
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
	times.sort()
	return [times[frames / 2], times[frames * 99 / 100], times[-1]]
