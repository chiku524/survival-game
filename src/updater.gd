extends Node
## Keeps an installed copy of the game up to date.
##
## On every start of an exported game (not the editor, not a server, not a
## test) this asks GitHub for the newest release's version. If it is newer than
## this game, the new game is downloaded, put in place of this one, and started,
## and this one ends. Anything going wrong (no internet, GitHub slow, a folder
## that can't be written) leaves the game as it is and goes on to the menu.
##
## How the new game is put in place depends on how this one was installed:
##   Windows installer   the new installer runs silently, then starts the game
##   Windows zip         SurvivalGame-Windows.zip is unpacked over this folder
##   Linux               SurvivalGame-Linux.tar.gz is unpacked over this file
##   macOS               SurvivalGame-macOS.zip replaces the .app
## Files in use can't be overwritten on Windows but can be renamed, so each one
## replaced is first moved aside as NAME.old; the next start deletes those.
##
## `--no-update` skips all of this. `--update-from=URL` asks another place than
## GitHub, for trying an update out: URL/version.txt and the files beside it.

const Ui := preload("res://src/ui.gd")

const RELEASES := "https://github.com/chiku524/survival-game/releases/latest/download"
## Seconds to wait for the version before giving up and playing this one.
const CHECK_SECONDS := 8.0
const DOWNLOAD_SECONDS := 900.0

var base := RELEASES
var window: VBoxContainer
var line: Label
var request: HTTPRequest
var folder := ""


## True if this start should look for a newer game.
static func wanted() -> bool:
	if OS.has_feature("editor") or DisplayServer.get_name() == "headless":
		return false
	for arg in OS.get_cmdline_user_args():
		if arg == "--no-update" or arg == "--server" or arg.begins_with("--test-") \
				or arg.begins_with("--crowd=") or arg.begins_with("--screenshot=") \
				or arg.begins_with("--shot-menu=") or arg.begins_with("--dump-"):
			return false
	return true


## The version this game is, such as "0.1.0".
static func current() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## True if version a is newer than version b. Both are numbers with dots;
## anything after a dash (a pre-release) is ignored.
static func newer(a: String, b: String) -> bool:
	var x: PackedStringArray = a.strip_edges().trim_prefix("v").get_slice("-", 0).split(".")
	var y: PackedStringArray = b.strip_edges().trim_prefix("v").get_slice("-", 0).split(".")
	for i in range(maxi(x.size(), y.size())):
		var p: int = x[i].to_int() if i < x.size() else 0
		var q: int = y[i].to_int() if i < y.size() else 0
		if p != q:
			return p > q
	return false


## Looks for a newer game and, if there is one, puts it in place and starts it.
## True if it did, and this game is about to end; false to carry on as usual.
func run() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--update-from="):
			base = arg.trim_prefix("--update-from=").trim_suffix("/")
	folder = OS.get_user_data_dir().path_join("update")
	_tidy()
	_show("Looking for a newer version...")
	var got: Array = await _fetch(base + "/version.txt", "", CHECK_SECONDS)
	if got[0] != 200:
		print("Update: no answer from %s (%s); playing %s" % [base, got[0], current()])
		_hide()
		return false
	var latest: String = (got[1] as PackedByteArray).get_string_from_utf8().strip_edges()
	var shape := RegEx.create_from_string("^\\d+(\\.\\d+)*$")
	if shape.search(latest) == null:
		print("Update: '%s' is not a version" % latest)
		_hide()
		return false
	if not newer(latest, current()):
		print("Update: %s is the newest" % current())
		_hide()
		return false
	print("Update: %s is out, this is %s" % [latest, current()])
	var done := false
	match OS.get_name():
		"Windows":
			done = await _windows(latest)
		"Linux", "FreeBSD":
			done = await _linux(latest)
		"macOS":
			done = await _macos(latest)
	if not done:
		_hide()
	return done


# --- Each kind of install --------------------------------------------------

func _windows(latest: String) -> bool:
	var here: String = OS.get_executable_path().get_base_dir()
	if FileAccess.file_exists(here.path_join("Uninstall.exe")):
		# Installed: the installer knows where everything goes (it wrote that down
		# last time), waits for this game to end, and starts the new one.
		var setup: String = folder.path_join("SurvivalGame-Windows-Setup.exe")
		if not await _download("SurvivalGame-Windows-Setup.exe", setup, latest):
			return false
		_show("Installing version %s..." % latest)
		if OS.create_process(setup, ["/S", "/UPDATE"]) <= 0:
			return _failed("The installer would not start.")
		_quit()
		return true
	var zip: String = folder.path_join("SurvivalGame-Windows.zip")
	if not await _download("SurvivalGame-Windows.zip", zip, latest):
		return false
	_show("Installing version %s..." % latest)
	if not _unzip_over(zip, here):
		return false
	return _restart(OS.get_executable_path())


func _linux(latest: String) -> bool:
	var exe: String = OS.get_executable_path()
	var pack: String = folder.path_join("SurvivalGame-Linux.tar.gz")
	if not await _download("SurvivalGame-Linux.tar.gz", pack, latest):
		return false
	_show("Installing version %s..." % latest)
	var unpacked: String = folder.path_join("new")
	_erase(unpacked)
	DirAccess.make_dir_recursive_absolute(unpacked)
	if OS.execute("tar", ["-xzf", pack, "-C", unpacked]) != 0:
		return _failed("The download would not unpack.")
	var fresh: String = unpacked.path_join("SurvivalGame.x86_64")
	if not FileAccess.file_exists(fresh):
		return _failed("The download had no game in it.")
	# A running program's file can be moved aside and replaced; the old one
	# keeps running from the moved file until it ends.
	if not _swap(fresh, exe):
		return false
	OS.execute("chmod", ["+x", exe])
	return _restart(exe)


func _macos(latest: String) -> bool:
	# The game is .../<name>.app/Contents/MacOS/<name>. An update keeps the
	# bundle's folder name, so installs from before the rename stay put.
	var app: String = OS.get_executable_path().get_base_dir().get_base_dir().get_base_dir()
	if not app.ends_with(".app"):
		return _failed("This game is not in an app bundle.")
	var zip: String = folder.path_join("SurvivalGame-macOS.zip")
	if not await _download("SurvivalGame-macOS.zip", zip, latest):
		return false
	_show("Installing version %s..." % latest)
	var unpacked: String = folder.path_join("new")
	_erase(unpacked)
	DirAccess.make_dir_recursive_absolute(unpacked)
	# ditto keeps the bundle's permissions and signature as they were made.
	if OS.execute("ditto", ["-x", "-k", zip, unpacked]) != 0:
		return _failed("The download would not unpack.")
	var fresh: String = ""
	for name in DirAccess.get_directories_at(unpacked):
		if name.ends_with(".app"):
			fresh = unpacked.path_join(name)
	if fresh == "":
		return _failed("The download had no game in it.")
	var old: String = app + ".old"
	OS.execute("rm", ["-rf", old])
	if OS.execute("mv", [app, old]) != 0:
		return _failed("The game's folder can't be changed (%s)." % app.get_base_dir())
	if OS.execute("mv", [fresh, app]) != 0:
		OS.execute("mv", [old, app])
		return _failed("The new version could not be put in place.")
	OS.execute("rm", ["-rf", old])
	if OS.create_process("open", ["-n", app, "--args"] + _args()) <= 0:
		return _failed("The new version would not start; open the game again.")
	_quit()
	return true


# --- Pieces -----------------------------------------------------------------

## Every file in a zip, written into a folder over what is there.
func _unzip_over(zip_path: String, into: String) -> bool:
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return _failed("The download would not open.")
	var names: PackedStringArray = zip.get_files()
	if not names.has("SurvivalGame.exe"):
		zip.close()
		return _failed("The download had no game in it.")
	var unpacked: String = folder.path_join("new")
	_erase(unpacked)
	for name in names:
		if name.ends_with("/"):
			continue
		var to: String = unpacked.path_join(name)
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		var file := FileAccess.open(to, FileAccess.WRITE)
		if file == null:
			zip.close()
			return _failed("The update could not be written.")
		file.store_buffer(zip.read_file(name))
		file.close()
	zip.close()
	for name in names:
		if not name.ends_with("/") and not _swap(unpacked.path_join(name), into.path_join(name)):
			return false
	return true


## Puts a new file where an old one is, moving the old one aside first.
func _swap(fresh: String, at: String) -> bool:
	DirAccess.make_dir_recursive_absolute(at.get_base_dir())
	var old: String = at + ".old"
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	var had: bool = FileAccess.file_exists(at)
	if had and DirAccess.rename_absolute(at, old) != OK:
		return _failed("The game's folder can't be changed (%s)." % at.get_base_dir())
	if DirAccess.copy_absolute(fresh, at) != OK:
		if had:
			DirAccess.rename_absolute(old, at)
		return _failed("The new version could not be put in place.")
	return true


## Starts the game again from its (new) file, with what this one was given.
func _restart(exe: String) -> bool:
	if OS.create_process(exe, _args()) <= 0:
		return _failed("The new version would not start; open the game again.")
	_quit()
	return true


## What this game was started with, to start the new one the same way.
func _args() -> Array:
	var args: Array = Array(OS.get_cmdline_args())
	var mine: PackedStringArray = OS.get_cmdline_user_args()
	if not mine.is_empty():
		args.append("--")
		args.append_array(Array(mine))
	return args


func _quit() -> void:
	print("Update: handing over to the new version")
	get_tree().quit()


## What was left from the last update: downloads, and old files moved aside.
func _tidy() -> void:
	_erase(folder)
	var here: String = OS.get_executable_path().get_base_dir()
	for name in DirAccess.get_files_at(here):
		if name.ends_with(".old"):
			DirAccess.remove_absolute(here.path_join(name))
	if OS.get_name() == "macOS":
		var app: String = here.get_base_dir().get_base_dir()
		if DirAccess.dir_exists_absolute(app + ".old"):
			OS.execute("rm", ["-rf", app + ".old"])


func _erase(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for name in DirAccess.get_directories_at(path):
		_erase(path.path_join(name))
	for name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)


func _download(asset: String, to: String, latest: String) -> bool:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	_show("Downloading version %s..." % latest)
	var got: Array = await _fetch(base + "/" + asset, to, DOWNLOAD_SECONDS, latest)
	if got[0] != 200 or not FileAccess.file_exists(to):
		return _failed("The download did not finish (%s)." % got[0])
	return true


## [status code, body] from a GET; the body goes to a file instead if one is
## named. The code is 0 if nothing came back in time.
func _fetch(url: String, to: String, seconds: float, latest: String = "") -> Array:
	request = HTTPRequest.new()
	request.timeout = seconds
	request.max_redirects = 8
	request.download_file = to
	add_child(request)
	if request.request(url) != OK:
		request.queue_free()
		return [0, PackedByteArray()]
	# The request ends by itself: answered, failed, or out of time.
	var answer: Array = [-1, PackedByteArray()]
	request.request_completed.connect(func(result: int, code: int, _headers, body: PackedByteArray):
		answer[0] = code if result == HTTPRequest.RESULT_SUCCESS else 0
		answer[1] = body, CONNECT_ONE_SHOT)
	while answer[0] == -1:
		await get_tree().process_frame
		if to != "" and request.get_body_size() > 0:
			_show("Downloading version %s...  %d%%" % [latest, 100 * request.get_downloaded_bytes() / request.get_body_size()])
	request.queue_free()
	return answer


func _failed(why: String) -> bool:
	push_warning("Update: " + why)
	print("Update failed: " + why)
	return false


func _show(text: String) -> void:
	if window == null:
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		var back := ColorRect.new()
		back.color = Color(0.05, 0.07, 0.07)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(back)
		window = Ui.window(layer, "Hollowmere")
		window.get_meta("root").visible = true
		line = Ui.hint(window, "", 420.0)
		Ui.hint(window, "Version %s" % current())
	line.text = text


func _hide() -> void:
	if window != null:
		window.get_meta("root").get_parent().queue_free()
		window = null
