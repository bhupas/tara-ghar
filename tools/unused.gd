extends SceneTree
## Leaves out of the finished game what it never loads: models that are baked into scenes/village/places, and pictures that only our tools read.
## tools/export.sh runs it before every export; it writes the list into export_presets.cfg.
## ponytail: it finds names written out in scripts and data, and names put together in a script that loads "%s.glb". Put together elsewhere, a model would be missing: try new things once in the finished game.

const LOOK := ["res://art/models/village/", "res://art/tex/"]          ## only here; everywhere else all files go in
const NEVER := "tests/*,tools/*,build/*,art/ground/height.bin,art/ui/icon_phone.png,scenes/village/look.tscn,scenes/house/house_look.tscn"

var _text := ""          # all scripts and words: "boot" there keeps boot.glb
var _begin := {}         # how names begin that a script puts together: "square_" + crop keeps every square_*.glb

func _init() -> void:
	var seen := {}; var todo: Array[String] = []
	for path in _files("res://"):
		if path.begins_with("res://tests/") or path.begins_with("res://tools/") or path.begins_with("res://build/"): continue
		if path.get_extension() in ["gd", "json"]:
			var text := FileAccess.get_file_as_string(path); _text += text
			if "%s.glb" in text: for found in RegEx.create_from_string("\"(?:res://[\\w/]+/)?([a-z]\\w*_)(?:%s[^\"]*)?\"").search_all(text): _begin[found.get_string(1)] = true
		if path.get_extension() in ["tscn", "scn"] and not path.ends_with("look.tscn"): todo.append(path)
	for found in RegEx.create_from_string("res://[\\w/.]+").search_all(_text): todo.append(found.get_string())
	while todo:
		var path: String = todo.pop_back()
		if seen.has(path) or not ResourceLoader.exists(path): continue
		seen[path] = true
		for need in ResourceLoader.get_dependencies(path): todo.append(need.get_slice("::", need.get_slice_count("::") - 1))
	var out: Array[String] = []
	for folder: String in LOOK:
		for path in _files(folder):
			if not path.get_extension() in ["import", "uid", "tres"] and not seen.has(path) and not _named(path.get_file().get_basename()): out.append(path.trim_prefix("res://"))
	assert(seen.has("res://scenes/world.tscn") and seen.has("res://art/tex/clay_plaster_diff.jpg") and seen.size() > 500, "it must have found the game")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	FileAccess.open("res://export_presets.cfg", FileAccess.WRITE).store_string(RegEx.create_from_string("exclude_filter=\"[^\"]*\"").sub(presets, "exclude_filter=\"%s\"" % ",".join([NEVER] + out), true))
	print("names begin with ", _begin.keys())
	print("%d files stay out of the finished game" % out.size()); quit()

func _named(file: String) -> bool: return not file.begins_with("home_") and ("\"%s\"" % file) in _text or _begin.keys().any(func(start: String) -> bool: return file.begins_with(start))          # home_hari is also the name of a spot

func _files(folder: String) -> Array[String]:
	var all: Array[String] = []
	for file in DirAccess.get_files_at(folder): all.append(folder.path_join(file))
	for part in DirAccess.get_directories_at(folder): if not FileAccess.file_exists(folder.path_join(part).path_join(".gdignore")): all.append_array(_files(folder.path_join(part)))
	return all
