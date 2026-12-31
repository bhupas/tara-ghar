class_name Dog extends Beast
## The friendly one. He comes to say hello, and after the first pat he goes where you go: always along your own way, so he
## uses doors and bridges as you do. He runs beside the bicycle, sits when you sit, and lies down when you stay.

const DOG := {
	"stand": {"tail": Vector3(-42, 0, 0), "curl": Vector3(-30, 0, 0), "eyes": Vector3(68, 0, -5)},
	"sit": {"hip_at": Vector3(0, -0.24, -0.02), "hips": Vector3(37, 0, 0), "spine": Vector3(4, 0, 0), "foot_l": Vector3(-0.02, -0.1, -0.07), "foot_r": Vector3(0.02, -0.1, -0.07), "toes": Vector3(62, 0, 0.32), "head": Vector3(4, 0, 0),
		"tail": Vector3(18, 0, 0), "curl": Vector3(-14, 0, -8), "eyes": Vector3(66, 0, -6)},
	"lie": {"hip_at": Vector3(0, -0.275, 0), "hand_l": Vector3(0, -0.012, -0.13), "hand_r": Vector3(0, -0.012, -0.17), "turn_l": Vector3(82, 0, 0), "turn_r": Vector3(82, 0, 0), "foot_l": Vector3(-0.03, -0.1, -0.09), "foot_r": Vector3(0.03, -0.1, -0.09), "toes": Vector3(68, 0, 0.5),
		"head": Vector3(-14, 0, 0), "tail": Vector3(20, 30, 0), "curl": Vector3(0, 16, -10), "eyes": Vector3(30, 0, -4)},
	"happy": {"hip_at": Vector3(0, -0.24, -0.02), "hips": Vector3(37, 0, 0), "spine": Vector3(4, 0, 0), "foot_l": Vector3(-0.02, -0.1, -0.07), "foot_r": Vector3(0.02, -0.1, -0.07), "toes": Vector3(62, 0, 0.32), "head": Vector3(26, 0, 9),
		"tail": Vector3(18, 0, 0), "curl": Vector3(-14, 0, -8), "eyes": Vector3(10, 0, -10)},
}
const NEAR := 2.4

var trail: Array[Vector3] = []       ## where you have walked, oldest first
var warm := 0.0                      ## running makes him pant
var _stood := 0.0
var _petted := 0.0
var _wag := 0.0
var _pace := 0.0                     ## how fast you go
var _you := Vector3.ZERO

func _poses() -> Dictionary: return DOG
func _unit() -> float: return 1.0
func _still() -> bool: return false          # the tail
func _gaits() -> Array: return [0.0, 0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0]

func replay(delta: float) -> bool:
	if not super(delta): return false
	if walking == 1.0:                       # these two do not keep step with the feet
		bones.set_bone_pose_rotation(tail[0], _loop.whole[tail[0]] * Quaternion(Vector3.UP, _swing() * 0.0175))
		_pant()
	return true

func _swing() -> float: return sin(clock * lerpf(5.0, 17.0, _wag)) * 32.0 * _wag * (1.0 - minf(gait, 1.0) * 0.6)

func _pant() -> void:
	var open := maxf(smoothstep(0.15, 0.5, warm) * (0.75 + 0.25 * sin(clock * 15.0)), 0.55 * _wag * smoothstep(0.6, 1.0, sin(clock * 0.5) + 0.6))
	bones.set_bone_pose_rotation(part.mouth, Quaternion.from_euler(Vector3(-0.42 * open, 0, 0)))

func _ready() -> void:
	habits = ["stand", "sit"]
	super()
	$Use.used.connect(pet)

## He leans into it, and is yours from then on.
func pet() -> void:
	Game.set_flag("dog_friend")
	trail = []; to = null
	_petted = 3.5; Joy.rise(self, "heart", global_position + Vector3.UP * 0.8, 6); Joy.hop($Model)
	Sound.play("dog_happy", global_position); Sound.play("fond", global_position)

func _think(delta: float) -> void:
	var player := _player()
	if player == null: return
	var you := player.global_position
	var away := you.distance_to(global_position)
	_wag = move_toward(_wag, 1.0 if _petted > 0.0 or away < 4.0 else 0.25, delta * 1.5)
	warm = clampf(warm + delta * (0.12 if speed > 2.5 else -0.05), 0.0, 1.0)
	look_at_point = you + Vector3(0, 1.5, 0) if away < 9.0 and (_petted > 0.0 or fposmod(clock, 12.0) < 7.0) else null
	if trail.is_empty() or trail[-1].distance_to(you) > 0.7:
		trail.append(you)
		if trail.size() > 200: trail.remove_at(0)
	_pace = lerpf(_pace, minf(you.distance_to(_you) / maxf(delta, 0.001), 12.0), minf(1.0, delta * 3.0)); _you = you
	if away > 4.0: _petted = 0.0
	if _petted > 0.0:
		_petted -= delta
		pose = "happy" if _petted > 0.0 else "sit"
		speed = 0.0; _legs(delta)
		return
	if not Game.has_flag("dog_friend"):
		var place := get_parent().get_node_or_null("Places/dog_village") as Node3D
		if Game.day > 1 and place and home != place.global_position and not seen(global_position) and not seen(place.global_position):      # he waits at the tree for a second chance
			home = place.global_position; global_position = home; to = null
		return super(delta)
	always = true
	_follow(delta, player, you, away)

func _follow(delta: float, player: Node3D, you: Vector3, away: float) -> void:
	if away > 45.0 and not seen(global_position):                 # you slept, or took a lift: he found a short cut
		while trail.size() > 24: trail.remove_at(0)
		if trail[0].distance_to(you) > 45.0: trail = [you]
		global_position = trail[0]
	var riding: bool = player is Player and player.bike != null
	var side := 1.3 if riding else 0.7                            # beside your way, not on it
	while trail.size() > 1 and Vector2(trail[0].x - global_position.x, trail[0].z - global_position.z).length() < side + 0.5: trail.remove_at(0)
	var goal := trail[0]
	if trail.size() > 1: goal += (trail[1] - trail[0]).cross(Vector3.UP).normalized() * side
	var way := goal - global_position; way.y = 0.0
	var left := maxf(away, trail.size() * 0.6) - (1.6 if riding and _pace > 1.5 else NEAR)
	var want := clampf(_pace + left * 1.5, 0.0, 10.0) if left > (0.0 if speed > 0.1 else 0.9) else 0.0
	speed = move_toward(speed, want, delta * (5.0 if want > speed else 7.0))
	gait = move_toward(gait, clampf(remap(speed, 0.9, 4.0, 0.0, 2.0), 0.0, 2.0), delta * 3.0)
	if speed > 0.05 and way.length() > 0.05:
		var heading := atan2(-way.x, -way.z)
		rotation.y = rotate_toward(rotation.y, heading, delta * 6.0)
		global_position += way.normalized() * speed * delta
		_stood = 0.0; pose = "stand"
	else:
		_stood += delta
		var seated: bool = player is Player and player.seat != null
		pose = "lie" if _stood > 40.0 else ("sit" if seated or _stood > 4.0 else "stand")
		if pose == "stand" and away < 5.0: rotation.y = lerp_angle(rotation.y, atan2(global_position.x - you.x, global_position.z - you.z), delta * 2.0)
	var ground := Ways.height(global_position.x, global_position.z)
	var floor_here := trail[0].y if trail[0].y > Ways.height(trail[0].x, trail[0].z) + 0.3 and trail[0].distance_to(global_position) < 2.5 else ground
	if riding: floor_here = ground
	global_position.y = move_toward(global_position.y, floor_here, delta * maxf(2.0, speed))
	_legs(delta)

func _motion(delta: float) -> void:
	super(delta)
	add[TAIL].y += _swing()
	if pose == "happy": add[HEAD].z += sin(clock * 3.0) * 6.0; add[HIPS].z += sin(clock * 17.0) * 1.5
	add[CHEST].x += sin(clock * 15.0) * smoothstep(0.15, 0.5, warm) * 0.8
	_pant()
