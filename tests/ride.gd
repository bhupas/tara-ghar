extends Node3D
## A bot rides the real bicycle down the arrival road to the gate, then once around the ring road, with real collisions.
## Run: "$GODOT" --headless --path . --fixed-fps 60 res://tests/ride.tscn

@onready var bike: Bike = $Bike
@onready var player: Player = $Player

func _ready() -> void:
	var shape := HeightMapShape3D.new()          # the bare ground, without the world scene
	shape.map_width = Ground.SIZE; shape.map_depth = Ground.SIZE; shape.map_data = Ground.heights
	var body := StaticBody3D.new(); var c := CollisionShape3D.new()
	c.shape = shape; c.position = Vector3(-0.5, 0, -0.5); body.add_child(c); add_child(body)
	for b: Array in Ground.world.bridges.values():       # and plain planks for bridges
		var plank := CollisionShape3D.new(); plank.shape = BoxShape3D.new()
		var from := Vector3(b[0][0], b[0][1], b[0][2]); var to := Vector3(b[1][0], b[1][1], b[1][2])
		plank.shape.size = Vector3(4, 0.4, from.distance_to(to) + 3.0)
		body.add_child(plank); plank.look_at_from_position((from + to) / 2.0 - Vector3.UP * 0.2, to - Vector3.UP * 0.2)
	var ok := await _ride("arrival", 8, 90.0)
	ok = await _ride("ring", 0, 1100.0) and ok
	print("RIDE ", "PASS" if ok else "FAIL")
	Input.action_release("forward")
	get_tree().quit(0 if ok else 1)

func _ride(road_name: String, first: int, limit: float) -> bool:
	var road: Array = Ground.world.roads[road_name]
	bike.global_position = Vector3(road[first][0], road[first][1] + 0.3, road[first][2])
	bike.look_at(Vector3(road[first + 3][0], bike.global_position.y, road[first + 3][2]))
	bike.reset_physics_interpolation()
	if not player.bike: player.get_on(bike)
	var i := first; var time := 0.0; var top := 0.0; var air := 0.0; var off := 0.0; var slow := 0.0
	while i < road.size() - 3:
		await get_tree().physics_frame
		time += 1.0 / 60.0
		var at := bike.global_position
		while i < road.size() - 3 and Vector2(road[i][0] - at.x, road[i][2] - at.z).length() < 3.0 + bike.speed * 0.5: i += 1
		var aim := bike.global_transform.affine_inverse() * Vector3(road[i][0], at.y, road[i][2])
		var turn := clampf(atan2(-aim.x, -aim.z) * 2.5, -1.0, 1.0)
		Input.action_press("left", maxf(turn, 0.0)); Input.action_press("right", maxf(-turn, 0.0))
		Input.action_press("forward", 0.0 if absf(turn) > 0.7 and bike.speed > 5.0 else 1.0)
		Input.action_press("back", 0.7 if absf(turn) > 0.6 and bike.speed > 6.5 else 0.0)
		top = maxf(top, bike.speed); air += 0.0 if bike.is_on_floor() else 1.0 / 60.0
		off = maxf(off, Vector2(road[i][0] - at.x, road[i][2] - at.z).length()); slow = slow + 1.0 / 60.0 if bike.speed < 0.4 else 0.0
		if time > limit or slow > 8.0 or at.y < Ground.height(at.x, at.z) - 2.0:
			print("%s: stopped at point %d of %d, %s, speed %.1f, after %.0f s" % [road_name, i, road.size(), at, bike.speed, time])
			return false
	print("%s: %.0f s, top speed %.1f m/s, %.1f s in the air, furthest from the road %.1f m" % [road_name, time, top, air, off])
	return true
