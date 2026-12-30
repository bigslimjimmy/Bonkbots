extends RefCounted
## The installed copy on disk: which versions are there, which one is current, and the settings.
## Every change is written beside the old file and renamed over it, so a power cut leaves the old one or the new one, never half of one.
## Saves live somewhere else (the game's own user folder). Nothing here knows or touches that place.

const NUMBER := "(0|[1-9][0-9]{0,3})\\.(0|[1-9][0-9]{0,3})\\.(0|[1-9][0-9]{0,3})(-(test|beta|rc)([0-9]{1,3})?)?"
const SOURCE := "^(?:(?:https://)?(?:www\\.)?github\\.com/)?([A-Za-z0-9](?:[A-Za-z0-9-]{0,38}))/([A-Za-z0-9._-]{1,100}?)(?:\\.git)?(?:/releases(?:/latest)?)?/?$"
const HOWTO := "# Where Bonk Bots gets its updates: the project's name on github.com, as owner/name.\n# Example (without the #):   some-person/bonk-bots\n"

static var WINDOWS := OS.get_name() == "Windows"
static var SETUP := "BonkBots-Windows zip" if WINDOWS else "BonkBots-Setup" # what a friend needs when an update alone won't do
var root := ""              # the folder with bonk-bots.sh, versions/ and current
var state := ""             # its folder for settings and logs, normally root/state
var busy := false           # another copy is open, or the folder is locked: look, but don't change anything
var set_ := {check = true, channel = "stable", skip = "", seen = "", key_from = ""}

func _init(where: String, taken := false) -> void:
	root = where.simplify_path(); busy = taken; state = OS.get_environment("BONK_STATE") if OS.has_environment("BONK_STATE") else root.path_join("state")
	var d := read_json(root.path_join("state/settings.json"))
	for k: String in set_: if typeof(d.get(k)) == typeof(set_[k]): set_[k] = d[k]
	if not set_.channel in ["stable", "test"]: set_.channel = "stable"

# ---- versions
static func rx(p: String) -> RegEx: return RegEx.create_from_string(p)
static func is_version(v: String) -> bool: return rx("^%s$" % NUMBER).search(v) != null
static func is_folder(v: String) -> bool: return rx("^%s(\\+r[0-9]{1,3})?$" % NUMBER).search(v) != null
static func number_of(folder: String) -> String: return folder.get_slice("+", 0)

## -1, 0 or 1. A test version comes before the finished one: 0.7.0-test2 < 0.7.0.
static func compare(a: String, b: String) -> int:
	var x := _parts(a); var y := _parts(b)
	for i in 5: if x[i] != y[i]: return -1 if x[i] < y[i] else 1
	return 0
static func _parts(v: String) -> Array[int]:
	var m := rx("^%s" % NUMBER).search(v); if m == null: return [0, 0, 0, 0, 0]
	return [int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)), ["test", "beta", "rc", ""].find(m.get_string(5)), int(m.get_string(6))]

func dir(folder: String) -> String: return root.path_join("versions").path_join(folder)
func ready(folder: String) -> bool: return is_folder(folder) and FileAccess.file_exists(dir(folder) + "/project.godot") and FileAccess.file_exists(dir(folder) + "/manifest.json")
func current() -> String: var p := _pointer(0); var v := OS.get_environment("BONK_VERSION"); return p if p != "" else (v if ready(v) else "")
func previous() -> String: var p := _pointer(1); return p if p != current() else ""
## The file `current` holds two lines, the version to play and the way back, so that both change in one rename.
func _pointer(line: int) -> String: var l := read_text(root.path_join("current"), 200).split("\n"); var v := l[line].strip_edges() if l.size() > line else ""; return v if ready(v) else ""
func manifest(folder: String) -> Dictionary: return read_json(dir(folder) + "/manifest.json")

## Makes a complete folder the current one. Everything it needs is on the disk before the pointer moves.
func switch_to(folder: String) -> bool:
	if busy or not ready(folder): return false
	var was := current(); if was == folder or number_of(was) == number_of(folder): was = previous() # a repaired copy: the broken one is no way back
	sync(); var ok := write(root.path_join("current"), folder + "\n" + was + "\n"); sync(); return ok

func go_back() -> bool:
	var p := previous(); var c := current(); if p == "" or busy: return false
	if not switch_to(p): return false
	set_.skip = number_of(c); save(); DirAccess.remove_absolute(state.path_join("last-run")); log_line("went back from %s to %s" % [c, p]); return true

## Leftovers of interrupted work, and versions older than the way back.
func tidy(old_too := false) -> void:
	if busy: return
	var d := DirAccess.open(root.path_join("versions")); if d == null: return
	d.include_hidden = true; var keep := [current(), previous()]
	if keep[0] == "": return
	for n in d.get_directories():
		if n.begins_with(".new-") or n.begins_with(".trash-"): _rm(dir(n))
		elif old_too and is_folder(n) and not n in keep and d.rename(n, ".trash-" + n) == OK: _rm(dir(".trash-" + n)) # renamed first: a half deleted version must not look like one

## Deletes one thing inside versions/ or downloads/, and nothing anywhere else.
func _rm(path: String) -> void:
	if path != path.simplify_path() or not (path.begins_with(root + "/versions/") or path.begins_with(root + "/downloads/")): return
	var d := DirAccess.open(path)
	if d == null: DirAccess.remove_absolute(path); return
	d.include_hidden = true
	for f in d.get_files(): d.remove(f)
	for s in d.get_directories(): if d.is_link(s): d.remove(s)
	for s in d.get_directories(): if not d.is_link(s): _rm(path + "/" + s)
	DirAccess.remove_absolute(path)

## Compares every file with the list it came with. Returns the names of those that are missing or different.
func damaged(folder: String, step := Callable()) -> PackedStringArray:
	var bad := PackedStringArray(); var files: Dictionary = manifest(folder).get("files", {}); var i := 0
	for p: String in files:
		if FileAccess.get_sha256(dir(folder) + "/" + p) != String(files[p][1]): bad.append(p)
		i += 1; if step.is_valid(): step.call(float(i) / files.size())
	if files.is_empty(): bad.append("manifest.json")
	return bad

func room() -> int: var d := DirAccess.open(root); return d.get_space_left() if d else 0

# ---- where updates come from
## "owner/name", or "" when the text isn't a GitHub project.
static func clean_source(t: String) -> String:
	var m := rx(SOURCE).search(t.strip_edges()); if m == null: return ""
	var n := m.get_string(2); return "" if n in [".", ".."] or n.to_lower() == ".git" else m.get_string(1) + "/" + n
func source_text() -> String:
	for l in read_text(root.path_join("update-source.txt"), 4096).split("\n"): if l.strip_edges() != "" and not l.strip_edges().begins_with("#"): return l.strip_edges().left(200)
	return ""
func source() -> String: return clean_source(source_text())
func set_source(repo: String) -> bool:
	if busy: return false
	var was := source(); if repo.to_lower() != was.to_lower(): drop_key() # it opened the other project
	if repo.to_lower() != was.to_lower() and set_.key_from == "first use": DirAccess.remove_absolute(root.path_join("update-key.pub")); set_.key_from = ""; save() # that key belonged to the other project
	return write(root.path_join("update-source.txt"), HOWTO + (repo + "\n" if repo != "" else ""))

# ---- the access key: only a private project needs one. Whoever makes the game hands it out. It stays in a file that only this
# user can read, is never written to a log, and never comes with a package (dev/package.sh looks for that).
const KEY := "^(github_pat_[A-Za-z0-9_]{20,240}|gh[pousr]_[A-Za-z0-9_]{20,240})$"
static func clean_key(t: String) -> String: var k := t.strip_edges(); return k if rx(KEY).search(k) else ""
func key() -> String: return clean_key(read_text(root.path_join("state/access-key"), 4096))
func set_key(t: String) -> bool:
	var k := clean_key(t); if busy or k == "": return false
	var p := root.path_join("state/access-key"); DirAccess.make_dir_recursive_absolute(p.get_base_dir()); var f := FileAccess.open(p + ".new", FileAccess.WRITE); if f == null: return false
	f.close(); if not WINDOWS and FileAccess.set_unix_permissions(p + ".new", 384) != OK: DirAccess.remove_absolute(p + ".new"); return false # rw------- before anything is in it
	DirAccess.remove_absolute(root.path_join("state/github.json")); return write(p, k + "\n")
func drop_key() -> void: if not busy: for n in ["access-key", "github.json"]: if FileAccess.file_exists(root.path_join("state/" + n)): DirAccess.remove_absolute(root.path_join("state/" + n))
## A file access-key.txt beside bonk-bots.sh is taken in and removed: easier than typing ninety letters. "": there was none.
func take_key() -> String:
	var p := root.path_join("access-key.txt"); if busy or not FileAccess.file_exists(p): return ""
	for l in read_text(p, 4096).split("\n"): if clean_key(l) != "": if set_key(l): DirAccess.remove_absolute(p); return "The access key from access-key.txt is saved."
	return "There's no access key in access-key.txt. It starts with github_pat_."

# ---- files
func save() -> void: if not busy: write(root.path_join("state/settings.json"), JSON.stringify(set_, "\t") + "\n")
static func read_text(path: String, most := 8388608) -> String:
	var f := FileAccess.open(path, FileAccess.READ); if f == null or f.get_length() > most: return ""
	return f.get_buffer(f.get_length()).get_string_from_utf8()
static func read_json(path: String) -> Dictionary:
	var j := JSON.new(); return j.data if j.parse(read_text(path)) == OK and j.data is Dictionary else {}
static func write(path: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir()); var raw := text.to_utf8_buffer()
	var f := FileAccess.open(path + ".new", FileAccess.WRITE); if f == null: return false
	f.store_buffer(raw); f.close()
	if FileAccess.get_file_as_bytes(path + ".new") != raw: DirAccess.remove_absolute(path + ".new"); return false # a full disk shows here
	return move(path + ".new", path)
## Windows doesn't let a file go while somebody reads it, and a virus scanner reads everything new. A moment later it works.
static func move(from: String, to: String) -> bool:
	for i in 40 if WINDOWS else 1:
		if DirAccess.rename_absolute(from, to) == OK: return true
		if WINDOWS: OS.delay_msec(250)
	return false
func sync() -> void: if not WINDOWS: OS.execute("sync", ["-f", root])
func log_line(s: String) -> void:
	print(s); if busy: return
	var p := root.path_join("state/log.txt"); DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	if FileAccess.file_exists(p) and FileAccess.get_size(p) > 200000: DirAccess.rename_absolute(p, p + ".old")
	var f := FileAccess.open(p, FileAccess.READ_WRITE if FileAccess.file_exists(p) else FileAccess.WRITE); if f == null: return
	f.seek_end(); f.store_line("%s  %s" % [Time.get_datetime_string_from_system(false, true), s])
