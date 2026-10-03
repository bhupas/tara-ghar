@tool
extends EditorScenePostImport
## Runs on every imported model: a surface whose material is called "brick" gets art/materials/brick.tres, and so on.

func _post_import(scene: Node) -> Object:
	for node: Node in [scene] + scene.find_children("*", "", true, false):
		var mesh: Mesh = node.mesh if node is MeshInstance3D else null
		for i in mesh.get_surface_count() if mesh else 0:
			var old := mesh.surface_get_material(i)
			var path := "res://art/materials/%s.tres" % (old.resource_name if old else "")
			if ResourceLoader.exists(path): mesh.surface_set_material(i, load(path))
	return scene
