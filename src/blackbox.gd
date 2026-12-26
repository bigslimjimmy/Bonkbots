class_name BlackBox extends Node
## Remembers what the game was doing, so that a crash or a freeze leaves something to read.
## While the game runs, user://session.txt holds the latest notes. A clean exit deletes it. If it is still there at the next
## start, it is moved to user://reports together with the end of that run's log, and the garage says so.

const LIVE := "user://session.txt"
const KEEP := 12
const FROZEN := 12000           # ms without a frame before it counts as frozen (arenas build in well under that)
var found := ""                 # the report of a run that didn't close properly
var crumbs: PackedStringArray = []
var on := false
var where := func() -> String: return ""
var _next := 0.0
var _beat := 0
var _stop := false
var _lock := Mutex.new()
var _dog: Thread

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; var args := OS.get_cmdline_user_args()
	on = not "--sandbox" in args or "--reports" in args
	if not on: return
	if FileAccess.file_exists(LIVE): _rescue()
	note("started %s, %s, %s" % [ProjectSettings.get_setting("application/config/version", "?"), OS.get_distribution_name(), RenderingServer.get_video_adapter_name()])
	_beat = Time.get_ticks_msec(); _dog = Thread.new(); _dog.start(_watch, Thread.PRIORITY_LOW)

func note(s: String) -> void:
	var l := "[%s] %s" % [Time.get_time_string_from_system(), s]; print(l); if not on: return
	_lock.lock(); crumbs.append(l); if crumbs.size() > 60: crumbs = crumbs.slice(crumbs.size() - 60)
	_lock.unlock(); _write()

func _write(extra := "") -> void:
	_lock.lock(); var f := FileAccess.open(LIVE, FileAccess.WRITE)
	if f: f.store_string("\n".join(crumbs) + "\n" + extra + "\n"); f.close()
	_lock.unlock()

func _process(dt: float) -> void:
	_beat = Time.get_ticks_msec()
	if not on: return
	_next -= dt
	if _next <= 0.0: _next = 5.0; _write("last seen %s: %s, %d fps, %d MB" % [Time.get_time_string_from_system(), where.call(), Engine.get_frames_per_second(), OS.get_static_memory_usage() / 1048576])

## Its own thread: the only one left to write anything when the game itself is stuck.
func _watch() -> void:
	var told := false
	while not _stop:
		OS.delay_msec(500); var stuck := Time.get_ticks_msec() - _beat
		if stuck > FROZEN and not told: told = true; _write("FROZEN: no frame for %d seconds" % (stuck / 1000))
		elif stuck < 1000 and told: told = false; note.call_deferred("unfroze")

func _rescue() -> void:
	DirAccess.make_dir_recursive_absolute("user://reports"); var last := FileAccess.get_file_as_string(LIVE); var tail := ""
	var logs := Array(DirAccess.get_files_at("user://logs")).filter(func(n: String) -> bool: return n != "godot.log"); logs.sort()
	if logs.size(): var t := FileAccess.get_file_as_string("user://logs/" + logs[-1]); tail = "\n--- end of %s ---\n%s" % [logs[-1], t.right(6000)]
	found = "user://reports/%s.txt" % Time.get_datetime_string_from_system().replace(":", "."); var f := FileAccess.open(found, FileAccess.WRITE)
	if f: f.store_string(last + tail); f.close()
	var old := Array(DirAccess.get_files_at("user://reports")); old.sort(); for n: String in old.slice(0, maxi(0, old.size() - KEEP)): DirAccess.remove_absolute("user://reports/" + n)
	DirAccess.remove_absolute(LIVE)

func close() -> void:
	if not on: return
	on = false; _stop = true; if _dog and _dog.is_started(): _dog.wait_to_finish()
	DirAccess.remove_absolute(LIVE)
func _exit_tree() -> void: close()
