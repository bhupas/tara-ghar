class_name Bird extends Node3D
## A sparrow or a crow. It hops and pecks where it was put, flies up when you come near, and comes back when you are gone.

@export var shy := 6.0
@export var roams := 1.6
@export var flap := 13.0                ## beats per second times two

var bones: Skeleton3D
var home := Vector3.ZERO
var away := Vector3.ZERO                ## where it flies to: high and far enough to be a dot
var air := 0.0                          ## 0 on the ground, 1 gone
var flying := false
var busy := false                       ## pecks where you can see it
var flies := false                      ## on the way up or down
var lived := 0.0                        ## when people.gd last called live()
var _wings: PackedInt32Array
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hop := 1.0
var _wait := randf() * 2.0
var _clock := randf() * 20.0

func _ready() -> void:
	bones = $Model/Skeleton3D
	_wings = [bones.find_bone("wing_l"), bones.find_bone("wing_r")]
	home = global_position
	_from = home; _to = home
	add_to_group("animals")

func _process(delta: float) -> void: live(delta)

func shade(on: bool) -> void:
	($Model/Skeleton3D/Shape as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func live(delta: float) -> void:
	if not is_instance_valid(Puppet.rider): Puppet.rider = get_tree().get_first_node_in_group("player")
	var player := Puppet.rider
	if player == null: return
	var far := player.global_position.distance_to(home)
	var night := Game.hour > 19.0 or Game.hour < 5.5 or Game.weather == "rain"
	busy = far < 45.0
	if air == 0.0 and not busy and not night: return
	if air == 1.0 and flying and (night or far < shy + 10.0): return            # gone, and not coming back yet
	_clock += delta
	if not flying and air == 0.0 and (far < shy or night):
		var out := (home - player.global_position).normalized().rotated(Vector3.UP, randf_range(-0.8, 0.8))
		away = home + Vector3(out.x, 0, out.z).normalized() * 42.0 + Vector3.UP * randf_range(13.0, 20.0)
		_from = global_position; flying = true
		if far < shy: Sound.play("wings", global_position)
	elif flying and air >= 1.0 and far > shy + 10.0 and not night: flying = false
	var before := global_position
	air = move_toward(air, 1.0 if flying else 0.0, delta / 5.0)
	visible = air < 1.0
	flies = air > 0.0 and air < 1.0
	if air > 0.0:
		var t := smoothstep(0.0, 1.0, air)
		global_position = _from.lerp(away, t) + Vector3.UP * sin(t * PI) * 3.0
		_heading(global_position - before, delta)
	else: _peck(delta)
	var open := smoothstep(0.0, 0.03, air)
	var beat := sin(_clock * flap) * open
	for side in 2:
		var q := 1.0 if side else -1.0
		bones.set_bone_pose_rotation(_wings[side], Quaternion.from_euler(Vector3(0, q * 1.35 * open, q * beat * 0.95)))
		bones.set_bone_pose_scale(_wings[side], Vector3.ONE.lerp(Vector3(3.2, 0.7, 2.1), open))

func _heading(way: Vector3, delta: float) -> void:
	if Vector2(way.x, way.z).length() > 0.0005: rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), minf(1.0, delta * 9.0))

func _peck(delta: float) -> void:
	_wait -= delta
	if _wait < 0.0:
		_wait = randf_range(0.5, 2.8)
		if randf() < 0.1 and name.begins_with("Sparrow"): Sound.play("chirp", global_position, -3.0)
		if randf() < 0.6:
			_from = global_position
			var spot := home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * roams
			_to = _from + (spot - _from).limit_length(0.3 * bones.get_bone_global_rest(0).origin.y / 0.07)
			_to.y = home.y + Ways.height(_to.x, _to.z) - Ways.height(home.x, home.z)
			_hop = 0.0
	if _hop < 1.0:
		var before := global_position
		_hop = minf(1.0, _hop + delta * 5.0)
		global_position = _from.lerp(_to, _hop) + Vector3.UP * sin(_hop * PI) * 0.05
		_heading(global_position - before, delta)
	var down := maxf(0.0, sin(_clock * 7.0)) * smoothstep(0.2, 0.5, sin(_clock * 0.9))
	bones.set_bone_pose_rotation(0, Quaternion.from_euler(Vector3(-0.7 * down, 0, 0)))
	bones.set_bone_pose_rotation(1, Quaternion.from_euler(Vector3(-0.8 * down, 0.7 * signf(sin(_clock * 1.7)) * smoothstep(0.1, 0.0, down), 0)))
