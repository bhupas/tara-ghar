class_name Update extends LampButton
## Asks the release page at the start whether there is a newer version. Then one tap fetches it and puts it in place; the saved game stays. Without a network, or after sixty questions an hour from one address, nothing shows until the next start.
## Nothing is fetched without a tap: it is 120 MB. ponytail: leave the title and it stops, and it starts again from nothing; let it go on in the valley if that ever hurts.

const LATEST := "https://api.github.com/repos/bhupas/tara-ghar/releases/latest"
const PAGE := "https://github.com/bhupas/tara-ghar/releases/download/"
const PLACE := "user://update/"
const QUIET := 30.0                 ## so many seconds without a byte: the network is gone

var _word := ""
var _from := ""
var _sum := ""
var _file := ""
var _size := 1.0
var _busy := false
var _bytes := 0
var _still := 0.0

## Is "v0.10" newer than "0.9"?
static func newer(tag: String, have: String) -> bool:
	var numbers := func(version: String) -> Array: return Array(version.trim_prefix("v").split(".")).map(func(part: String) -> int: return int(part))
	return numbers.call(tag) > numbers.call(have)

func _ready() -> void:
	super()
	pressed.connect(_fetch)
	if not OS.has_feature("template"): return          # the editor and the tests ask nobody
	tidy(ProjectSettings.get_setting("application/config/version"))
	$Net.timeout = 15.0
	if $Net.request(LATEST) != OK: return
	var answer: Array = await $Net.request_completed
	if answer[1] != 200: return
	offer(JSON.parse_string(answer[3].get_string_from_utf8()))

## What was fetched and is in place now goes, with or without a network: it is 130 MB. The name says which version it is; have "": all goes.
static func tidy(have: String, place := PLACE) -> void:
	if not DirAccess.dir_exists_absolute(place): return
	for old in DirAccess.get_files_at(place): if have == "" or not newer(old.get_slice("-", 0), have): DirAccess.remove_absolute(place + old)

func offer(release: Variant) -> void:
	if not release is Dictionary or not newer(str(release.get("tag_name", "")), ProjectSettings.get_setting("application/config/version")): return
	var wanted := "TaraGhar.apk" if OS.has_feature("android") else "TaraGhar-Windows.zip"
	for one: Dictionary in release.get("assets", []):
		if one.name != wanted or not one.browser_download_url.begins_with(PAGE) or not str(one.digest).begins_with("sha256:"): continue
		_from = one.browser_download_url; _sum = one.digest.trim_prefix("sha256:"); _size = one.size; _file = PLACE + release.tag_name.trim_prefix("v").validate_filename() + "-" + wanted
		_word = "Update to " + release.tag_name.trim_prefix("v"); text = _word; show()

func _process(delta: float) -> void:
	super(delta)
	if not _busy: return
	var bytes: int = $Net.get_downloaded_bytes(); _still = _still + delta if bytes == _bytes else 0.0; _bytes = bytes
	text = "Loading  %d %%" % mini(int(100.0 * bytes / _size), 100)
	if _still > QUIET: _still = 0.0; $Net.cancel_request(); $Net.request_completed.emit(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())

func _fetch() -> void:
	if _busy: return
	if not _there():
		tidy(""); DirAccess.make_dir_recursive_absolute(PLACE); $Net.download_file = _file; $Net.timeout = 0.0; _still = 0.0
		if $Net.request(_from) == OK: _busy = true; await $Net.request_completed; _busy = false
	text = _word if _there() and _install() else "Try again"

## Only the very file that was published counts.
func _there() -> bool: return FileAccess.get_sha256(_file) == _sum

func _install() -> bool:
	if OS.has_feature("android"): return OS.shell_open(ProjectSettings.globalize_path(_file)) == OK          # the phone asks, and does the rest
	var zip := ZIPReader.new()
	if zip.open(_file) != OK: return false
	for path in zip.get_files():
		if path.ends_with("/"): continue
		var out := FileAccess.open(PLACE + path.get_file(), FileAccess.WRITE)
		if not out or not out.store_buffer(zip.read_file(path)): return false
	zip.close(); DirAccess.remove_absolute(_file)
	# Windows does not let a running game be written over. So Windows' own copier waits until it has closed, and then starts the new one. The names go round the command line, where a letter like é would break.
	var game := OS.get_executable_path()
	OS.set_environment("TG_FROM", ProjectSettings.globalize_path(PLACE).trim_suffix("/").replace("/", "\\")); OS.set_environment("TG_TO", game.get_base_dir().path_join(".").replace("/", "\\")); OS.set_environment("TG_GAME", game.replace("/", "\\"))
	var system := OS.get_environment("SystemRoot") + "\\System32\\"
	if OS.create_process(system + "cmd.exe", ["/c", system + "robocopy.exe \"%TG_FROM%\" \"%TG_TO%\" /MOV /R:20 /W:1 & start \"\" \"%TG_GAME%\""]) == -1: return false
	get_tree().quit()
	return true
