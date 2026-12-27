extends Node
## Keeps the game up to date. The exe holds a complete game. Each later build is a small pack of the files that changed since that exe, and it
## is laid over them here before anything else loads, so this has to stay the first autoload. While the title screen is up, the newest build is
## looked for on GitHub. A download is only kept once it matches its checksum, and one that fails to start is not tried again.
signal changed
const SHELL := 2 ## raise this with every new exe: a pack only fits the exe it was made against
const FROM := "https://raw.githubusercontent.com/Gorf-Game/Golfing-With-Gorf/godot-updates"
const BIGGEST := 250_000_000
const DIR := "user://update"
var build := 0 ## the one that is running
var ready_build := 0 ## downloaded, and starts with the next launch
var state := "" ## "", "getting", "ready" or "exe" when only a new exe will do
var share := 0.0
var from := FROM
var on := not OS.has_feature("editor")
var _ask: HTTPRequest
var _get: HTTPRequest
var _new := {}

func _init() -> void:
	if not on: # when run from the editor there is nothing to update, except in tests/update.sh
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--update-from="):
				from = a.trim_prefix("--update-from=")
				on = true
	build = int(_json("res://build.json").get("build", 0))
	if not on: return
	var m := _json(DIR + "/build.json")
	if not _fits(m) or int(m.build) <= build: return
	var tries := int(_json(DIR + "/starting.json").get("tries", 0)) # starts with this pack that never got as far as the title screen
	if tries >= 2:
		_bad(int(m.build))
		return
	if FileAccess.get_sha256(_pack(m)) != m.sha256: return
	_write(DIR + "/starting.json", JSON.stringify({"tries": tries + 1}))
	if ProjectSettings.load_resource_pack(_pack(m)): build = int(m.build)

## Called by the game once it is up and running.
func started() -> void:
	if not on: return
	DirAccess.remove_absolute(DIR + "/starting.json")
	if _ask: return
	for f in DirAccess.get_files_at(DIR): # packs from earlier builds
		if f.begins_with("game-") and f != "game-%d.pck" % maxi(build, int(_json(DIR + "/build.json").get("build", 0))): DirAccess.remove_absolute(DIR + "/" + f)
	look()

func look() -> void:
	_ask = HTTPRequest.new()
	_ask.timeout = 10
	_ask.body_size_limit = 10000
	add_child(_ask)
	_ask.request_completed.connect(_answer)
	_ask.request(from + "/latest.json")

func _answer(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != OK or code != 200: return
	var m: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not m is Dictionary or not m.get("shell") is float: return
	if m.shell > SHELL:
		_say("exe")
		return
	if not _fits(m) or int(m.build) <= build or int(m.build) == int(_json(DIR + "/bad.json").get("build", 0)): return
	_new = m
	if _json(DIR + "/build.json").get("sha256") == m.sha256 and FileAccess.get_sha256(_pack(m)) == m.sha256:
		_kept()
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	_get = HTTPRequest.new()
	_get.download_file = DIR + "/new.pck"
	_get.body_size_limit = BIGGEST
	_get.use_threads = true
	add_child(_get)
	_get.request_completed.connect(_got)
	if _get.request(from + "/" + str(m.file)) == OK: _say("getting")

func _got(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	_get.queue_free()
	_get = null
	if result != OK or code != 200 or FileAccess.get_sha256(DIR + "/new.pck") != _new.sha256:
		DirAccess.remove_absolute(DIR + "/new.pck")
		_say("")
		return
	# every build keeps its own file name: the running game may be reading the old one, and Windows will not replace a file in use
	if DirAccess.rename_absolute(DIR + "/new.pck", _pack(_new)) != OK:
		_say("")
		return
	_write(DIR + "/build.json", JSON.stringify(_new))
	_kept()

func _kept() -> void:
	ready_build = int(_new.build)
	_say("ready")

func restart() -> void:
	OS.set_restart_on_exit(true)
	get_tree().quit()

func _process(_dt: float) -> void:
	if state != "getting" or not _get: return
	var s := _get.get_downloaded_bytes() / maxf(1, float(_new.get("size", 1)))
	if absf(s - share) > .01:
		share = minf(s, 1)
		changed.emit()

func _say(s: String) -> void:
	state = s
	changed.emit()

func _bad(b: int) -> void:
	_write(DIR + "/bad.json", JSON.stringify({"build": b}))
	DirAccess.remove_absolute(DIR + "/starting.json")
	DirAccess.remove_absolute(DIR + "/build.json")

func _fits(m: Dictionary) -> bool:
	return m.get("build") is float and m.get("shell") is float and int(m.shell) == SHELL and m.get("sha256") is String and m.sha256.length() == 64 \
		and m.get("file") is String and m.file.is_valid_filename()

func _pack(m: Dictionary) -> String:
	return DIR + "/game-%d.pck" % int(m.build)

func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}

func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(text)
