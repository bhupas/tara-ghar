extends "res://tests/test_logic.gd"
## Plays the whole story by its rules and keeps how the valley is on the last night of the year: the dream of New Year's Day (scripts/moments.gd).
## Run again when the story has grown: "$GODOT" --headless --path . res://tools/last_night.tscn     -> data/last_night.bin and, for a look, build/last_night and build/second_week

const SEAT := Vector3(325.0, 87.31, 111.95)          ## before the star seat on the roof

func _ready() -> void:
	Game.save_path = "user://test_save"; Game.reset()
	Story.moment.connect(func(moment: String) -> void:
		if moment == "passenger": _keep(["build/second_week"], 10.0, Ground.on(-84.0, 134.0) + Vector3.UP * 0.1, 0.4)
		if moment == "new_year": _keep(["data/last_night.bin", "build/last_night"], 19.7, SEAT, -1.45))
	await test_the_whole_story()
	get_tree().quit(1 if failed else 0)

func _keep(files: Array, hour: float, at: Vector3, yaw: float) -> void:
	var state := Game.now(); state.hour = hour; state.weather = "clear"
	for i in 3: state.flags["bed_%d" % (i + 1)] = {"step": "growing", "crop": "radish", "watered": true, "grown": 0.6, "at": state.day + 0.4, "wet": state.day + 1.5}          # the test writes them shorter
	state.where = {"player": at, "yaw": yaw, "bike": Ground.on(at.x - 7.0, at.z + 16.0) + Vector3.UP * 0.1, "bike_yaw": 0.4, "riding": false}
	for file: String in files: FileAccess.open("res://" + file, FileAccess.WRITE).store_var(state)
	print("%s: day %d, %d lamps, step %s" % [files, state.day, state.lamps.size(), Story.step.id])
