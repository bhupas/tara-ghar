@tool
class_name PaperKite extends MeshInstance3D
## A Nepali kite: lokta paper, a diamond without a tail. The one you fly, and with a string of its own those of the village at Dashain.

@export var upper := Color(0.80, 0.10, 0.08): set = _set_upper
@export var lower := Color(0.10, 0.22, 0.52): set = _set_lower
@export var string := 0.0: set = _set_string           ## metres; 0: somebody else holds it

const PAPER := preload("res://art/materials/kite.tres")
const FACE := Basis(Vector3.RIGHT, 0.79)               ## with a string of its own it looks down along it

func _ready() -> void:
	material_override = PAPER; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _make()

func _set_upper(c: Color) -> void: upper = c; set_instance_shader_parameter("colour_a", c)
func _set_lower(c: Color) -> void: lower = c; set_instance_shader_parameter("colour_b", c)
func _set_string(metres: float) -> void:
	string = metres
	if is_node_ready(): _make()

func _make() -> void:
	set_instance_shader_parameter("dance", string * 0.10 / scale.x); set_instance_shader_parameter("phase", fposmod(position.x * 0.37 + position.z * 0.11, 9.0))
	var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES); var turn := FACE if string > 0.0 else Basis()
	const N := 6
	for i in N: for j in N: for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		var uv := (Vector2(i, j) + c) / N; var x := uv.x - uv.y
		tool.set_uv(uv); tool.set_uv2(Vector2(1, 0)); tool.set_normal(turn * Vector3(x * 0.5, 0, 1).normalized())          # the wind bends the cross stick back
		tool.add_vertex(turn * Vector3(x * 0.46, (uv.x + uv.y - 1.0) * 0.44 - 0.06, -0.13 * x * x))
	mesh = tool.commit()
	if string <= 0.0: return
	var line := SurfaceTool.new(); line.begin(Mesh.PRIMITIVE_LINE_STRIP); var long := string / scale.x
	for i in 17:
		var t := i / 16.0; line.set_uv(Vector2(2, 0)); line.set_uv2(Vector2(1.0 - t, 0)); line.set_normal(Vector3.UP)
		line.add_vertex(Vector3(0, -0.71, 0.70) * long * t + Vector3.DOWN * long * 0.22 * t * (1.0 - t))
	line.commit(mesh)
	custom_aabb = mesh.get_aabb().grow(long * 0.12)
