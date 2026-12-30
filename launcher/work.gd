extends RefCounted
## Checking, downloading, installing and verifying, on a thread of its own. The screen (or the command line) asks look() how it's going.
## Nothing here can stop the player from playing: a new version is built in a folder beside the others and only becomes the current
## one when it is complete, checked and safely on the disk.

const Store := preload("store.gd")
const Hub := preload("hub.gd")
const Manifest := preload("manifest.gd")
const API := "https://api.github.com/repos/"
const FILE := ["Accept: application/octet-stream"]
const FRESH := 600          # seconds an answer from GitHub counts as new
const SPARE := 80000000     # bytes to leave free on the disk
const STEPS := ["Download", "Check", "Unpack", "Prepare", "Switch over"]

var store: Store
var hub := Hub.new()
var _lock := Mutex.new()
var _th: Thread
var _s := {job = "", step = -1, line = "", part = 0.0, offer = {}, done = "", good = true, news = "none"}

func _init(s: Store) -> void: store = s
func look() -> Dictionary:
	_lock.lock(); var c := _s.duplicate(); _lock.unlock()
	if c.job != "" and not running(): c.job = ""; c.good = false; c.done = "Something went wrong inside the launcher. Nothing has changed. The details are in state/launcher.log."; _put(c) # its thread died
	return c
func _put(d: Dictionary) -> void: _lock.lock(); _s.merge(d, true); _lock.unlock()
func running() -> bool: return _th != null and _th.is_alive()
func halt() -> void: hub.stop = true
func finish() -> void:
	if _th and _th.is_started(): _th.wait_to_finish()
	_th = null

## job: "check", "force" (ask GitHub even if we just did), "install", "verify". When it's over look().done holds the sentence for the player.
func start(job: String) -> bool:
	if running(): return false
	finish(); hub.stop = false; _put({job = job, step = -1, line = "", part = 0.0, done = "", good = true}); _th = Thread.new(); _th.start(_run.bind(job)); return true

func _run(job: String) -> void:
	var say := ""; hub.key = store.key()
	match job:
		"check", "force": say = _check(job == "force")
		"install": say = _install()
		"verify": say = _verify()
	_put({job = "", done = say}); store.log_line("%s: %s" % [job, say.replace("\n", " ")])

func _fail(line: String) -> String: _put({good = false}); return line
func _step(i: int, line: String, part := 0.0) -> void:
	if int(_s.step) != i: print("STEP ", STEPS[i].to_lower())
	_put({step = i, line = line, part = part})

## Only dev/launchtest.sh uses this: stand still at a named moment so that it can pull the plug right there.
func _hold(at: String) -> void:
	if OS.get_environment("BONK_LAUNCHER_TEST") == "fakehub" and "--hold=" + at in OS.get_cmdline_user_args(): print("HOLD ", at); OS.delay_msec(20000)

static func mb(n: int) -> String: return "%d MB" % maxi(1, roundi(n / 1e6))

static func plain(r: Dictionary) -> String:
	match String(r.get("why", "")):
		"offline": return "GitHub can't be reached. Are you online?"
		"slow": return "The connection went quiet."
		"cut": return "The connection broke off."
		"secure": return "The connection to GitHub isn't secure, so the launcher hung up. Wi-Fi with a login page does this, and so does a wrong clock."
		"address", "sense", "big": return "GitHub's answer made no sense."
		"stopped": return "Stopped."
		"disk": return "The disk is full."
	var c := int(r.get("code", 0))
	if c >= 500: return "GitHub has a problem of its own right now (error %d)." % c
	return "GitHub answered with error %d." % c

# ---- is there something new?
func _check(force: bool) -> String:
	var repo := store.source(); var typed := store.source_text(); _put({offer = {}, news = "none"})
	if repo == "": return "No update source set yet. The game runs fine without one." if typed == "" else _fail("The update source \"%s\" isn't a GitHub project. It looks like owner/name." % typed.left(60))
	var test: bool = store.set_.channel == "test"; var p := store.root.path_join("state/github.json"); var memo := Store.read_json(p); var now := int(Time.get_unix_time_from_system())
	if memo.get("repo") != repo or memo.get("test") != test or not memo.get("at") is float: memo = {repo = repo, test = test, at = 0.0, etag = "", until = 0.0}
	var rl: Variant = memo.get("release"); var known: bool = rl is Dictionary and rl.get("version") is String and rl.get("zip") is String and rl.get("notes") is String and memo.get("raw") is String and memo.get("sig") is String
	var age := now - int(memo.at)
	if known and not force and age >= 0 and age < FRESH: return _judge(memo)
	_put({news = "looking"})
	var h := PackedStringArray(["Accept: application/vnd.github+json", "X-GitHub-Api-Version: 2022-11-28"])
	if known and memo.get("etag") is String and memo.etag != "" and not "\n" in memo.etag: h.append("If-None-Match: " + memo.etag)
	var wait := int(memo.get("until", 0.0)) - now; var r := {why = "", code = 429, head = {}, body = PackedByteArray()}
	if wait <= 0 or wait > 3700: r = hub.fetch(API + repo + ("/releases?per_page=20" if test else "/releases/latest"), h)
	if r.why != "": return _lost(memo, plain(r))
	match int(r.code):
		200: pass
		304: memo.at = float(now); _keep(p, memo); return _judge(memo)
		401: return _fail("GitHub doesn't take this copy's access key any more. It may have run out. Ask whoever makes the game for a new one.")
		403, 429 when hub.key != "" and not r.head.has("retry-after") and r.head.get("x-ratelimit-remaining", "0") != "0": return _fail("This copy's access key isn't allowed to read github.com/%s. It needs to be able to read the project's contents." % repo)
		403, 429: return _limited(repo, test, memo, r, now, p)
		404: return _nothing(repo)
		_: return _lost(memo, plain(r))
	var rel := _pick(r.body, test)
	if rel.why != "": return _fail(rel.why)
	memo.release = rel; memo.etag = String(r.head.get("etag", "")).left(200); memo.at = float(now); memo.until = 0.0
	var m := hub.fetch(rel.list, PackedStringArray(FILE)); if m.why != "" or m.code != 200: return _lost(memo, plain(m))
	memo.raw = Marshalls.raw_to_base64(m.body); memo.sig = ""
	if rel.sig != "": var g := hub.fetch(rel.sig, PackedStringArray(FILE)); if g.why != "" or g.code != 200: return _lost(memo, plain(g))
	else: memo.sig = String(g.body.get_string_from_ascii()).strip_edges().left(4000)
	_keep(p, memo); return _judge(memo)

func _keep(p: String, memo: Dictionary) -> void: if not store.busy: Store.write(p, JSON.stringify(memo))
func _lost(memo: Dictionary, line: String) -> String: _put({news = "lost"}); return _fail(line + (" You can play the version you have." if store.current() != "" else ""))

## The hourly limit is per internet address, so neighbours can use it up. The newest finished release also has a plain address that isn't limited.
func _limited(repo: String, test: bool, memo: Dictionary, r: Dictionary, now: int, p: String) -> String:
	var until := int(memo.get("until", 0.0))
	if r.head.has("retry-after"): until = now + int(r.head["retry-after"])
	elif r.head.has("x-ratelimit-reset"): until = int(r.head["x-ratelimit-reset"])
	until = clampi(until, now + 60, now + 3600); memo.until = float(until); memo.release = null
	if not test and hub.key == "":
		var base := "https://github.com/%s/releases/latest/download/" % repo; var m := hub.fetch(base + "manifest.json")
		if m.why == "" and m.code == 200:
			var d := Manifest.read(m.body)
			if d.why == "":
				var g := hub.fetch(base + "manifest.json.sig"); memo.sig = String(g.body.get_string_from_ascii()).strip_edges().left(4000) if g.why == "" and g.code == 200 else ""
				memo.release = {version = d.version, zip = base + d.zip, notes = d.notes}; memo.raw = Marshalls.raw_to_base64(m.body); memo.at = float(now); _keep(p, memo); return _judge(memo)
	memo.at = 0.0; _keep(p, memo); var t := Time.get_datetime_dict_from_unix_time(until + Time.get_time_zone_from_system().bias * 60)
	return _lost(memo, "GitHub is getting too many questions from this internet connection and wants a break until %02d:%02d." % [t.hour, t.minute])

func _nothing(repo: String) -> String:
	var r := hub.fetch(API + repo, PackedStringArray(["Accept: application/vnd.github+json"]))
	if r.why == "" and r.code == 200: return "github.com/%s has no finished release yet." % repo
	if r.why != "": return _lost({}, plain(r))
	if hub.key != "": return _fail("This copy's access key doesn't open github.com/%s. Check the spelling, or ask whoever makes the game for a new key." % repo)
	_put({news = "locked"}); return _fail("There's no public project at github.com/%s. If it's a private one, this copy needs an access key. Whoever makes the game has it." % repo)

## Finds the release in GitHub's answer: one for the stable channel, the highest of a list for the test channel.
func _pick(raw: PackedByteArray, test: bool) -> Dictionary:
	var j := JSON.new(); if j.parse(raw.get_string_from_utf8()) != OK: return {why = "GitHub's answer made no sense. Try again later."}
	var best := {why = "There's no finished release yet."}; var list: Array = j.data if j.data is Array else [j.data]
	for e: Variant in list:
		if not e is Dictionary or e.get("draft") == true or not e.get("tag_name") is String: continue
		var v: String = e.tag_name.trim_prefix("v")
		if not Store.is_version(v):
			if not test: best.why = "The newest release is called \"%s\". The launcher only knows names like v1.2.3." % String(e.tag_name).left(40)
			continue
		if best.why == "" and Store.compare(v, best.version) <= 0: continue
		var link := {}; var files: Array = e.assets if e.get("assets") is Array else []
		for a: Variant in files: if a is Dictionary and a.get("name") is String and _link(a) != "": link[a.name] = _link(a)
		var zip := "BonkBots-%s.zip" % v
		if not link.has("manifest.json") or not link.has(zip):
			if best.why != "": best.why = "Release %s isn't complete: %s is missing. Whoever made it has to add the file." % [e.tag_name, "manifest.json" if not link.has("manifest.json") else zip]
			continue
		best = {why = "", version = v, list = link["manifest.json"], zip = link[zip], sig = link.get("manifest.json.sig", ""), notes = Manifest.plain_text(e.body) if e.get("body") is String else ""}
	return best

## Where a file of a release is fetched: at its plain address, or with a key through the API, which sends us on to the same place.
func _link(a: Dictionary) -> String:
	var u: Variant = a.get("browser_download_url" if hub.key == "" else "url"); if not u is String or Hub.split(u).is_empty(): return ""
	return u if hub.key == "" or Store.rx("^https://api\\.github\\.com/repos/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+/releases/assets/[0-9]+$").search(u) else ""

## Is that release newer than what's here, and could we install it?
func _judge(memo: Dictionary) -> String:
	var rel: Dictionary = memo.release; var raw := Marshalls.base64_to_raw(memo.raw); var m := Manifest.read(raw); var cur := store.current(); var have := Store.number_of(cur)
	if m.why == "newer": return _fail("The newest release needs a newer launcher than this one. Get the new %s from github.com/%s." % [Store.SETUP, store.source()])
	if m.why != "": return _fail("The newest release can't be used: %s. Whoever made it should build it again." % m.why)
	if m.version != rel.get("version"): return _fail("Release %s says inside that it's %s. That's a mistake in the release, so it was left alone." % [rel.get("version"), m.version])
	var o := {version = m.version, size = m.size, total = m.total, zip = rel.zip, m = m, raw = raw, sig = memo.get("sig", ""), stop = "", notes = rel.notes if String(rel.get("notes", "")) != "" else m.notes}
	var way := Store.compare(m.version, have) if have != "" else 1; var mine: String = ProjectSettings.get_setting("application/config/version")
	if Store.compare(m.min_launcher, mine) > 0: o.stop = "%s needs a newer launcher than this one. Get the new %s from github.com/%s." % [m.version, Store.SETUP, store.source()]
	elif engine(m.engine) == "": o.stop = "%s needs Godot %s, which isn't in this copy. Get the new %s from github.com/%s." % [m.version, m.engine, Store.SETUP, store.source()]
	else: o.stop = _signed(o)
	_put({offer = o, news = "new" if way > 0 else ("same" if way == 0 else "older")})
	if way == 0: return "You have the newest version."
	if way < 0: return "You have %s, which is newer than the newest release (%s)." % [have, m.version]
	if o.stop != "": return _fail(o.stop)
	if m.version == store.set_.skip: return "%s is out, but you went back from it. The next one will be offered as usual." % m.version
	return "%s is out. %s to download." % [m.version, mb(m.size)]

## The Godot for a version: ours, one that came in the package, or one in the home folder. launcher/run.sh looks in the same places.
## On Windows there is one, the program itself.
func engine(want: String) -> String:
	if not Store.WINDOWS: for p in [store.root.path_join("engine/%s/godot" % want), OS.get_environment("HOME").path_join(".local/share/godot-%s/godot" % want)]: if FileAccess.file_exists(p): return p
	var v := Engine.get_version_info(); return OS.get_executable_path() if want == "%d.%d" % [v.major, v.minor] else ""

## Optional signature. With a key (it came with this copy, or with the first signed update) only releases signed by it are accepted.
func _signed(o: Dictionary) -> String:
	var pin := Store.read_text(store.root.path_join("update-key.pub"), 8192); var pem: String = pin if pin.strip_edges() != "" else o.m.key
	if pem == "": return ""
	if o.sig == "": return "%s isn't signed, and this copy only takes signed updates. It was left alone. Ask whoever makes the game." % o.version if pin != "" else ""
	var key := CryptoKey.new(); var hc := HashingContext.new(); hc.start(HashingContext.HASH_SHA256); hc.update(o.raw)
	if key.load_from_string(pem, true) == OK and Crypto.new().verify(HashingContext.HASH_SHA256, hc.finish(), Marshalls.base64_to_raw(o.sig), key): return ""
	return "%s has the wrong signature, so it was left alone. Ask whoever makes the game before you go on." % o.version

# ---- download and install
func _install() -> String:
	var o: Dictionary = _s.offer; if o.is_empty(): return _fail("There's nothing to install.")
	if store.busy: return _fail("Another copy of the launcher is busy. Close it first.")
	if o.stop != "": return _fail(o.stop)
	var m: Dictionary = o.m; var text: String = o.raw.get_string_from_utf8(); store.tidy()
	for f in [m.version] + range(2, 100).map(func(i: int) -> String: return "%s+r%d" % [m.version, i]): # it may be here already: stepped back from, or a cut just before the switch
		if store.ready(f) and Store.read_text(store.dir(f) + "/manifest.json") == text:
			_step(1, "It's on this device already. Checking it.")
			if store.damaged(f, func(x: float) -> void: _put({part = x})).is_empty(): return _switch(f, o)
	var down := store.root.path_join("downloads"); var zip := down.path_join("%s-%s.zip" % [m.version, String(m.sha).left(12)]); var part := zip + ".part"; DirAccess.make_dir_recursive_absolute(down)
	for n in DirAccess.get_files_at(down): if down.path_join(n) != zip and down.path_join(n) != part: DirAccess.remove_absolute(down.path_join(n))
	var have := FileAccess.get_size(zip) if FileAccess.file_exists(zip) else (FileAccess.get_size(part) if FileAccess.file_exists(part) else 0)
	var need: int = m.size - mini(have, m.size) + m.total + SPARE; var free := store.room()
	if free < need: return _fail("Not enough room: this needs %s free and there's %s. Make some room and try again." % [mb(need), mb(free)])
	var bad := ""
	for go in 2: # a download that was picked up again and doesn't add up gets one fresh start
		if not FileAccess.file_exists(zip):
			bad = _download(o, part, zip); if bad != "": return _fail(bad)
		_step(1, "Checking what arrived.")
		_hold("check"); bad = ""
		if FileAccess.get_size(zip) != m.size or FileAccess.get_sha256(zip) != m.sha: bad = "What arrived isn't what the release says it should be, so it was thrown away. Try again. If it keeps happening, tell whoever makes the game."; DirAccess.remove_absolute(zip); continue
		break
	if bad != "": return _fail(bad)
	bad = Manifest.check_zip(zip, m.files)
	if bad != "": DirAccess.remove_absolute(zip); return _fail("The archive was thrown away: %s. Tell whoever makes the game." % bad)
	var fresh := store.dir(".new-" + m.version); bad = _unpack(zip, fresh, m, text)
	if bad == "": bad = _prepare(fresh, m.engine)
	if bad != "": store._rm(fresh); return _fail(bad)
	if hub.stop: store._rm(fresh); return _fail("Stopped.")
	var name: String = m.version; var k := 2
	while DirAccess.dir_exists_absolute(store.dir(name)): name = "%s+r%d" % [m.version, k]; k += 1
	store.sync(); _hold("rename")
	if not Store.move(fresh, store.dir(name)): store._rm(fresh); return _fail("The new version couldn't be put in its place. Nothing has changed.")
	DirAccess.remove_absolute(zip); return _switch(name, o)

func _download(o: Dictionary, part: String, zip: String) -> String:
	var size: int = o.m.size; var bad := ""
	for go in 5: # Wi-Fi hiccups: carry on where it stopped. The fifth turn is only there to pick up what the fourth finished
		var have := FileAccess.get_size(part) if FileAccess.file_exists(part) else 0
		if have > size: DirAccess.remove_absolute(part); have = 0
		if have == size: return "" if Store.move(part, zip) else "The download couldn't be saved."
		if go == 4: break
		var f := FileAccess.open(part, FileAccess.READ_WRITE if have > 0 else FileAccess.WRITE); if f == null: return "The download couldn't be saved. Is the disk full, or the folder locked?"
		var sink := {file = f, have = have, size = size}; var t0 := Time.get_ticks_msec(); var from := have; _step(0, "Asking GitHub for it.", float(have) / size); _hold("download")
		var r := hub.fetch(o.zip, PackedStringArray(FILE), sink, func(got: int) -> void:
			var s := (Time.get_ticks_msec() - t0) / 1000.0; if got < from: from = 0
			var rate := (got - from) / maxf(s, 0.2); _step(0, "%.1f of %.1f MB" % [got / 1e6, size / 1e6] + ("   %.1f MB/s, %s left" % [rate / 1e6, _time((size - got) / maxf(rate, 1.0))] if s > 1.0 else ""), float(got) / size))
		f.close()
		if r.why == "" and r.code == 416: DirAccess.remove_absolute(part); continue
		if r.why == "" and not r.code in [200, 206]: return plain(r) + " Nothing has changed."
		if r.why == "stopped": return "Stopped. What's already here is kept for next time."
		if r.why == "disk" or (r.why == "" and FileAccess.get_size(part) != int(sink.have)): DirAccess.remove_absolute(part); return "The disk is full, so the download was thrown away. Make some room and try again."
		if r.why == "big": DirAccess.remove_absolute(part); return "More arrived than the release says, so it was thrown away. Tell whoever makes the game."
		if r.why == "" and int(sink.have) == size: continue
		bad = plain(r) + " What's already here is kept, so trying again carries on from there." if r.why != "" else "The download ended too early. Try again."
		if go == 3: continue
		_put({line = plain(r) + " Trying again."})
		for i in 20 * (go + 1): if not hub.stop: OS.delay_msec(100)
	return bad
static func _time(s: float) -> String: return "%d s" % maxi(1, int(s)) if s < 90 else "%d min" % roundi(s / 60.0)

## Only names from the checked list are ever written, as plain files we make ourselves, and each is read back from the disk.
func _unpack(zip: String, to: String, m: Dictionary, text: String) -> String:
	_step(2, "Unpacking."); store._rm(to); if DirAccess.make_dir_recursive_absolute(to) != OK: return "The new version's folder couldn't be made. Is the folder locked?"
	var z := ZIPReader.new(); if z.open(zip) != OK: return "The archive can't be opened."
	var i := 0; var n: int = m.files.size()
	for p: String in m.files:
		if hub.stop: z.close(); return "Stopped. What's already here is kept for next time."
		var out := to + "/" + p; var b := z.read_file(p); DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var f := FileAccess.open(out, FileAccess.WRITE); if f == null: z.close(); return _full()
		f.store_buffer(b); f.close()
		if FileAccess.get_size(out) != int(m.files[p][0]): z.close(); return _full()
		if FileAccess.get_sha256(out) != m.files[p][1]: z.close(); return "One of the files (%s) isn't what the release says it should be. Nothing has changed." % p
		if p.ends_with(".sh") and not Store.WINDOWS: FileAccess.set_unix_permissions(out, 493) # rwxr-xr-x
		i += 1; _step(2, "%d of %d files" % [i, n], float(i) / n); if i == n / 2: _hold("unpack")
	z.close(); return "" if Store.write(to + "/manifest.json", text) else _full()
func _full() -> String: return "The disk is full, so the new version was thrown away. Make some room and try again." if store.room() < 5000000 else "The new version couldn't be written to the disk. Nothing has changed."

## Godot's import cache, made now so that the first start is as quick as any other. It gets a throwaway home: the player's folders stay out of it.
func _prepare(d: String, want: String) -> String:
	_step(3, "Getting it ready for this device. This takes a few seconds."); var home := d + "/.godot/home"; DirAccess.make_dir_recursive_absolute(home); _hold("prepare")
	var a := PackedStringArray(["XDG_DATA_HOME=" + home, "XDG_CONFIG_HOME=" + home, "XDG_CACHE_HOME=" + home, "timeout", "-k", "5", "280", engine(want), "--headless", "--path", d, "--import"])
	var pid := OS.create_process("env", a) if not Store.WINDOWS else _alone(home, engine(want), PackedStringArray(["--headless", "--path", d, "--import"])); var gone := false; if pid <= 0: return "Godot couldn't be started to get the new version ready. Nothing has changed."
	var t := Time.get_ticks_msec()
	while OS.is_process_running(pid):
		OS.delay_msec(100); _put({part = 1.0 - exp((t - Time.get_ticks_msec()) / 5000.0)})
		var late := Store.WINDOWS and Time.get_ticks_msec() - t > 280000
		if (hub.stop or late) and not gone:
			gone = true
			if Store.WINDOWS: OS.kill(pid)
			else: OS.execute("kill", ["-TERM", str(pid)]) # `timeout` passes it on to Godot
	if gone: return "Stopped." if hub.stop else "The new version couldn't be made ready in time. You keep the one you have."
	var code := OS.get_process_exit_code(pid); store._rm(home)
	if store.room() < 5000000: return _full()
	if code != 0 or not _imported(d): return "The new version couldn't be made ready on this device (code %d). You keep the one you have." % code
	return ""

## The same on Windows, which has no `env`: a new process takes over what ours has at that moment.
func _alone(home: String, exe: String, a: PackedStringArray) -> int:
	var was := {}; for k: String in ["APPDATA", "LOCALAPPDATA", "TEMP"]: was[k] = OS.get_environment(k); OS.set_environment(k, home.replace("/", "\\"))
	var pid := OS.create_process(exe, a); for k: String in was: OS.set_environment(k, was[k])
	return pid

func _switch(folder: String, o: Dictionary) -> String:
	_step(4, "Switching over.", 1.0); var was := Store.number_of(store.current()); _hold("switch")
	if not store.switch_to(folder): return _fail("The switch to the new version didn't work. You still have the one from before.")
	_hold("tidy")
	if store.set_.skip == o.version: store.set_.skip = ""
	if o.m.key != "" and o.sig != "" and not FileAccess.file_exists(store.root.path_join("update-key.pub")) and Store.write(store.root.path_join("update-key.pub"), o.m.key): store.set_.key_from = "first use"
	store.save(); DirAccess.remove_absolute(store.state.path_join("last-run")); store.tidy(true); _put({news = "same"})
	return "%s is installed." % o.version if was != o.version else "%s was put back in order." % o.version

## Godot says "fine" even when it couldn't write everything, so look: every imported file has to be there and hold something.
func _imported(d: String) -> bool:
	if FileAccess.get_size(d + "/.godot/global_script_class_cache.cfg") <= 0: return false
	for p: String in Store.read_json(d + "/manifest.json").get("files", {}):
		if not p.ends_with(".import") or p.begins_with("launcher/"): continue
		var c := ConfigFile.new(); if c.load(d + "/" + p) != OK: return false
		var to := String(c.get_value("remap", "path", "")); if to != "" and FileAccess.get_size(d + "/" + to.trim_prefix("res://")) <= 0: return false
	return true

func _verify() -> String:
	var c := store.current(); if c == "": return _fail("There's no complete version here.")
	_put({line = "Reading every file of %s." % c, part = 0.0}); var bad := store.damaged(c, func(x: float) -> void: _put({part = x})); _put({damaged = bad.size()})
	if bad.is_empty(): return "All %d files of %s are exactly as they were released." % [store.manifest(c).files.size(), Store.number_of(c)]
	return _fail("%d of the files in %s are damaged or missing, for example %s." % [bad.size(), Store.number_of(c), bad[0]])
