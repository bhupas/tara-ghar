extends Node
## What is true in the valley right now. Everything the game must remember lives here, and only here.

signal flag_set(flag: String, value: Variant)
signal item_changed(item: String, count: int)
signal lamp_lit(id: int)
signal weather_changed(weather: String)
signal loaded
signal looked(other: Dictionary)          ## what lies in the copy for another device, {} when it is out of reach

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
var save_path := "user://tara_ghar":
	set(value): save_path = value; twin = _noted()
var twin := {}              ## the copy for another device: where it lies ("at"), which story both devices had last ("same"), and whether it was out of reach ("lost")
var dreaming := false       ## nothing of a dream is written down: it was saved when you fell asleep

## "TaraGhar.exe -- save=C:/somewhere/file" plays another save than your own.
func _ready() -> void:
	for word in OS.get_cmdline_user_args(): if word.begins_with("save="): save_path = word.trim_prefix("save=")
	twin = _noted()

func _process(delta: float) -> void:
	if clock_runs:
		pass_time(delta * 24.0 / (REAL_MINUTES_PER_DAY * 60.0))
	if busy() and WorkerThreadPool.is_task_completed(_job): _settle()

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
## Who stops playing here may go on elsewhere: then the copy for the other device is brought up to date too, and now and then in between.
func save(stops := false) -> Error:
	if dreaming: return OK
	var state := now(); var done := _write(state)
	if done == OK and (stops or Time.get_ticks_msec() - _went > SELDOM): _along(state)
	return done

func _write(state: Dictionary) -> Error:
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(state)
	file.close()
	if read(save_path + ".tmp").is_empty(): return ERR_FILE_CANT_WRITE          # a full disk takes half of it: that must not push out the good one and then its backup
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	return DirAccess.rename_absolute(save_path + ".tmp", save_path)

func load_save() -> bool:
	var state := written()
	if state: be(state)
	return not state.is_empty()

## The saved story, or {} if there is none.
func written() -> Dictionary:
	var state := read(save_path); return state if state else read(save_path + ".bak")

# ---- the copy for another device: a file where the player wants it, in Google Drive or on a stick. The game itself sends nothing

const SELDOM := 300000          ## milliseconds between two copies while you play. With many paintings one is nearly a megabyte, and a phone pays for it

var _job := -1                  ## a copy may lie in the network: nobody waits for it
var _result: Callable
var _went := 0

func copy_to(path: String) -> bool:
	var state := written(); return _put(path, state) and _remember(path, state)

## A story from another device takes the place of the one here, which is kept beside it as ".before".
func bring(state: Dictionary, from: String) -> bool:
	if FileAccess.file_exists(save_path): DirAccess.copy_absolute(save_path, save_path + ".before")
	return _write(state) == OK and _remember(from, state)

func look() -> void:
	if twin and not busy(): var at: String = twin.at; _aside(func() -> void: var other := read(at); _result = func() -> void: looked.emit(other))

## What it means for the story here: "" no news, "take" the player went on elsewhere, "ask" both went on.
## ponytail: devices that were offline are told apart by the day and the lamps alone; ".before" is there if that ever takes the wrong one.
func weigh(other: Dictionary) -> String:
	var here := written()
	if other.is_empty() or other.hash() == twin.get("same"): return ""
	if other.hash() == here.hash(): _note({"same": other.hash()}); return ""
	return "take" if here.is_empty() or here.hash() == twin.get("same") and other.day * 24.0 + other.hour >= here.day * 24.0 + here.hour and other.lamps.size() >= here.lamps.size() else "ask"

func busy() -> bool: return _job != -1

## A place the phone chose ("content://") says at once when something is wrong, and need not be readable yet.
func _put(path: String, state: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null or not file.store_var(state): return false
	file.close()
	return path.begins_with("content://") or not read(path).is_empty()

func _along(state: Dictionary) -> void:
	if twin.is_empty() or busy() or state.hash() == twin.get("same"): return
	var at: String = twin.at; _went = Time.get_ticks_msec()
	_aside(func() -> void: var there := _put(at, state); _result = func() -> void: _note({"same": state.hash(), "lost": false} if there else {"lost": true}))

func _aside(work: Callable) -> void: _result = Callable(); _job = WorkerThreadPool.add_task(work)

func _settle() -> void:
	WorkerThreadPool.wait_for_task_completion(_job); _job = -1
	if _result: _result.call()

func _exit_tree() -> void: if busy(): _settle()          # the last copy is on its way

func _remember(at: String, state: Dictionary) -> bool:
	if at.begins_with("content://"): Engine.get_singleton("AndroidRuntime").updatePersistableUriPermission(at, true)          # or the phone forgets at the next start that we may
	twin = {}; _note({"at": at, "same": state.hash()}); return true

func _note(news: Dictionary) -> void:
	twin.merge(news, true)
	var file := FileAccess.open(save_path + ".copy", FileAccess.WRITE); if file: file.store_var(twin)

func _noted() -> Dictionary:
	var file := FileAccess.open(save_path + ".copy", FileAccess.READ); var known: Variant = file.get_var() if file and file.get_length() > 8 else null
	return known if known is Dictionary and known.get("at") is String else {}

static func short(state: Dictionary) -> String: return "Day %d,  %d of 108 lamps" % [state.day, state.lamps.size()]

## {} when it is not a saved story, whoever wrote it.
func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8 or file.get_32() > file.get_length(): return {}
	file.seek(0)
	var state: Variant = file.get_var()
	return state if state is Dictionary and state.has_all(KEPT) and KEPT.all(func(key: String) -> bool: return typeof(state[key]) == typeof(get(key))) else {}
