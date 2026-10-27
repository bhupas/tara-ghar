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
		if node.name == "Far":
			node.visibility_range_begin = 80.0
			node.visibility_range_begin_margin = 6.0
		elif node.name != "Shade":                    # from the valley only "Far" is left; it is there before the rest goes
			node.visibility_range_end = 42.0 if thing else 60.0 if get_source_file().contains("room_") else 100.0
			node.visibility_range_end_margin = 6.0
		if node.name != "Shade":
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var leafy := false
		for i in mesh.get_surface_count(): leafy = leafy or mesh.surface_get_material(i).resource_path.ends_with("leaf.tres")
		if node.name == "Shade" or node.name.ends_with("Door") or node.name in ["Arches", "Stairs"]: node.layers = 1 << 17      # between rooms: lit by the lamps on both sides
		if leafy or not thing and get_source_file().get_file() in ["outside.glb", "roof.glb"] and node.name != "Shade": node.layers = 1 << 19        # outside
		# Shadows are the dearest part of a frame, so only big plain things throw one. Finely made ones have a "Shade" of plain boxes instead.
		if node.name == "Shade": node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif not node.name.ends_with("Door") and node.name != "Lattice" and (not thing or leafy or node.name.contains("Lamp") or mesh.get_aabb().get_longest_axis_size() < 0.6 or scene.has_node("Shade")):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return scene
