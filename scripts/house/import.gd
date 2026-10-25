@tool
extends "res://tools/import_model.gd"
## Imported house models: also looks for materials in art/models/house/, and lets small things fade out far away.

func _post_import(scene: Node) -> Object:
	super(scene)
	var thing := get_source_file().contains("/things/")
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = node.mesh
		for i in mesh.get_surface_count():
			var old := mesh.surface_get_material(i)
			var path := "res://art/models/house/%s.tres" % (old.resource_name if old else "")
			if ResourceLoader.exists(path): mesh.surface_set_material(i, load(path))
		if thing and not node.name.contains("Far"):
			node.visibility_range_end = 42.0
			node.visibility_range_end_margin = 6.0
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var leafy := false
		for i in mesh.get_surface_count(): leafy = leafy or mesh.surface_get_material(i).resource_path.ends_with("leaf.tres")
		if node.name.ends_with("Door") or node.name in ["Arches", "Stairs"]: node.layers = 1 << 17      # lit by the lamps on both sides
		if leafy or get_source_file().ends_with("outside.glb"): node.layers = 1 << 19        # outside, and leaves everywhere: they move, so lamps would redraw their shadows every frame
		if node.name.contains("Lamp"):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # the light is inside it
	return scene
