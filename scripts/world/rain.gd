@tool
extends MeshInstance3D
## The falling rain round the camera. It stays out of the boxes in group "indoors".

const DROPS := 2200
const SPECKS := 700
var _wait := 0.0

func _ready() -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = 5; var all := []
	for i in DROPS + SPECKS:
		all.append([Vector3.ZERO, Vector2(dice.randf(), dice.randf()), Color(dice.randf(), dice.randf(), dice.randf(), 0.0 if i < DROPS else 1.0)])
	mesh = Quads.mesh(all)
	material_override.set_shader_parameter("height_map", Land.picture)

func _process(delta: float) -> void:
	visible = float(material_override.get_shader_parameter("rain")) > 0.0
	_wait -= delta
	if not visible or _wait > 0.0: return
	_wait = 0.5
	var camera := Land.camera(self)
	if camera == null: return
	var shapes := []
	for area in get_tree().get_nodes_in_group("indoors"):
		for shape in area.find_children("*", "CollisionShape3D", true, false):
			if (shape as CollisionShape3D).shape is BoxShape3D: shapes.append(shape)
	var eye := camera.global_position
	shapes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	var rows := PackedVector4Array(); rows.resize(48)
	for i in mini(shapes.size(), 16):
		var one: CollisionShape3D = shapes[i]; var into := one.global_transform.scaled_local((one.shape as BoxShape3D).size * 0.5).affine_inverse()
		for k in 3: rows[i * 3 + k] = Vector4(into.basis.x[k], into.basis.y[k], into.basis.z[k], into.origin[k])
	material_override.set_shader_parameter("rooms", rows)
