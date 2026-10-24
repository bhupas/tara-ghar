class_name Quads
## Makes one mesh out of many loose squares. The shader puts them in place, so all four corners start at the same point.

## each entry: [middle, Vector2 for UV2, Color]
static func mesh(all: Array) -> ArrayMesh:
	var at := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var colour := PackedColorArray(); var index := PackedInt32Array()
	for one: Array in all:
		var n := at.size()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: at.append(one[0]); uv.append(c); uv2.append(one[1]); colour.append(one[2])
		index.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
	var parts := []; parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = at; parts[Mesh.ARRAY_TEX_UV] = uv; parts[Mesh.ARRAY_TEX_UV2] = uv2; parts[Mesh.ARRAY_COLOR] = colour; parts[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return out
