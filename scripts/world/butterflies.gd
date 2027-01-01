extends MultiMeshInstance3D
## Butterflies over the meadows by day, when it is warm and dry: one in most squares round you, always at home in the same one. How they fly is in butterfly.gdshader.
const SQUARE := 7.0
const AROUND := 3
const COLOURS := [Color(1.0, 0.62, 0.18), Color(0.98, 0.96, 0.88), Color(1.0, 0.88, 0.35), Color(0.45, 0.72, 0.98), Color(0.98, 0.60, 0.72)]
var _at := Vector2i(1 << 30, 0)
var _wait := 0.0
var _out := 0.0            ## 0: all of them sleep under a leaf
@onready var _paint: ShaderMaterial = material_override

func _ready() -> void:
	var made := SurfaceTool.new(); made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:          # x to the side, y how near the dark tip, z along the body: the shader puts it together
		for corner: Vector3 in [Vector3(0, 0, -0.4), Vector3(1, 1, -0.95), Vector3(0.9, 0.9, -0.1), Vector3(0, 0, -0.4), Vector3(0.9, 0.9, -0.1), Vector3(0, 0, 0.3), Vector3(0, 0, 0.0), Vector3(0.75, 0.8, 0.1), Vector3(0.5, 0.75, 0.75)]:
			made.set_uv(Vector2(corner.x * side, corner.y)); made.set_uv2(Vector2(corner.z, 0)); made.set_normal(Vector3.UP); made.add_vertex(Vector3(corner.x * side, 0, corner.z))
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.use_custom_data = true; multimesh.mesh = made.commit()
	multimesh.instance_count = (AROUND * 2 + 1) ** 2
	_paint.set_shader_parameter("height_map", Land.picture); custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0: return
	_wait = 0.1
	var fine := Season.now() != "winter" and Game.weather == "clear" and Game.hour > 7.0 and Game.hour < 17.7
	_out = move_toward(_out, float(fine), 0.05); visible = _out > 0.0
	var camera := Land.camera(self)
	if not visible or camera == null: return
	_paint.set_shader_parameter("awake", _out)
	var here := Vector2i((Vector2(camera.global_position.x, camera.global_position.z) / SQUARE).floor())
	if here == _at: return
	_at = here
	var rows := PackedFloat32Array()          # all in one go: one by one the graphics chip hands its data back first
	for i in multimesh.instance_count:
		var square := here + Vector2i(i % (AROUND * 2 + 1) - AROUND, i / (AROUND * 2 + 1) - AROUND); var dice := RandomNumberGenerator.new(); dice.seed = hash(square)
		var at := (Vector2(square) + Vector2(dice.randf(), dice.randf())) * SQUARE; var kind := Ground.kind(at.x, at.y)
		var lives := dice.randf() < lerpf(0.6, 0.12, kind.b) * (1.0 - kind.a) and Ground.water_depth(at.x, at.y) <= 0.0
		var big := float(lives); var tint: Color = COLOURS[dice.randi() % COLOURS.size()]
		rows.append_array([big, 0, 0, at.x, 0, big, 0, 0, 0, 0, big, at.y, tint.r, tint.g, tint.b, 1.0, dice.randf(), dice.randf(), dice.randf(), big])
	multimesh.buffer = rows
