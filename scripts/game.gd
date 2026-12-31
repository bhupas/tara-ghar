extends Node
## What is true in the valley right now. Everything the game must remember lives here, and only here.

signal flag_set(flag: String, value: Variant)
signal item_changed(item: String, count: int)
signal lamp_lit(id: int)
signal weather_changed(weather: String)
signal loaded

const REAL_MINUTES_PER_DAY := 40.0
const KEPT := ["hour", "day", "weather", "flags", "items", "lamps", "where"]

var hour := 17.4            ## 0 to 24
var day := 1
var weather := "clear":     ## clear, mist, overcast, rain
	set(value):
		if value != weather:
			weather = value
			weather_changed.emit(value)
var flags := {}             ## anything that happened: "met_maya": true, "bed_3": "potato"
var items := {}             ## what you carry: "log": 2
var lamps: Array = []       ## numbers of the lit lamps, in the order they were lit
var where := {}             ## where things were left: "player", "bike"
var clock_runs := false     ## the story starts the clock
var save_path := "user://tara_ghar"
var dreaming := false       ## nothing of a dream is written down: it was saved when you fell asleep

## "TaraGhar.exe -- save=C:/somewhere/file" plays another save than your own.
func _ready() -> void:
	for word in OS.get_cmdline_user_args(): if word.begins_with("save="): save_path = word.trim_prefix("save=")

func _process(delta: float) -> void:
	if clock_runs:
		pass_time(delta * 24.0 / (REAL_MINUTES_PER_DAY * 60.0))

func pass_time(hours: float) -> void:
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
		day += 1

func set_flag(flag: String, value: Variant = true) -> void:
	if flags.get(flag) != value:
		flags[flag] = value
		flag_set.emit(flag, value)

func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))

func count(item: String) -> int:
	return items.get(item, 0)

func give(item: String, amount := 1) -> void:
	items[item] = count(item) + amount
	item_changed.emit(item, items[item])

func take(item: String, amount := 1) -> bool:
	if count(item) < amount:
		return false
	give(item, -amount)
	return true

func light(id: int) -> void:
	if id not in lamps:
		lamps.append(id)
		lamp_lit.emit(id)

func reset() -> void:
	hour = 17.4; day = 1; weather = "clear"; flags = {}; items = {}; lamps = []; where = {}; clock_runs = false

func now() -> Dictionary:
	var state := {}
	for key: String in KEPT: state[key] = get(key)
	return state.duplicate(true)

func be(state: Dictionary) -> void:
	for key: String in KEPT: set(key, state[key])
	loaded.emit()

## Writes beside the old save first, so a power cut can never lose more than the last save.
func save() -> Error:
	if dreaming: return OK
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(now())
	file.close()
	if _read(save_path + ".tmp").is_empty(): return ERR_FILE_CANT_WRITE          # a full disk takes half of it: that must not push out the good one and then its backup
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	return DirAccess.rename_absolute(save_path + ".tmp", save_path)

func load_save() -> bool:
	var state := written()
	if state: be(state)
	return not state.is_empty()

## The saved story, or {} if there is none.
func written() -> Dictionary:
	var state := _read(save_path); return state if state else _read(save_path + ".bak")

func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8 or file.get_32() > file.get_length(): return {}
	file.seek(0)
	var state: Variant = file.get_var()
	return state if state is Dictionary and state.has_all(KEPT) else {}
