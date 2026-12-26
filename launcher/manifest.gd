extends RefCounted
## Reads the list that comes with a release and trusts none of it: names, sizes and hashes are checked before anything is downloaded,
## and the archive's own table of contents has to say exactly the same before anything is unpacked.

const Store := preload("res://store.gd")
const MOST_FILES := 20000
const MOST_BYTES := 4294967296
const MUST := ["project.godot", "bonk-bots.sh", "launcher/project.godot", "launcher/run.sh"]

static func whole(v: Variant, most: int) -> bool: return (v is float or v is int) and v >= 0 and v <= most and float(v) == floorf(v)
static func hash_ok(v: Variant) -> bool: return v is String and Store.rx("^[0-9a-f]{64}$").search(v) != null

## A name that stays inside its folder: plain letters, no "..", no leading slash, nothing hidden, nothing in our own temporary names.
static func name_ok(p: String) -> bool:
	if p.length() > 200 or Store.rx("^[A-Za-z0-9_@+()#,. -]+(/[A-Za-z0-9_@+()#,. -]+){0,9}$").search(p) == null: return false
	for s in p.split("/"): if (s.begins_with(".") and s != ".gdignore") or s.ends_with(".") or s != s.strip_edges(): return false
	return p != "manifest.json"

## Returns {why = ""} plus the useful parts, or {why = "what's wrong"}.
static func read(raw: PackedByteArray) -> Dictionary:
	var j := JSON.new(); if raw.size() > 4194304 or j.parse(raw.get_string_from_utf8()) != OK or not j.data is Dictionary: return {why = "it isn't a list at all"}
	var d: Dictionary = j.data; var a: Variant = d.get("archive")
	if d.get("name") != "BonkBots" or not whole(d.get("format"), 1000000): return {why = "it isn't a Bonk Bots list"}
	if int(d.format) != 1: return {why = "newer"} # made for a launcher that doesn't exist yet
	for k: String in ["version", "min_launcher"]: if not d.get(k) is String or not Store.is_version(d[k]): return {why = "the %s is missing" % k}
	if not d.get("engine") is String or Store.rx("^[0-9]{1,2}\\.[0-9]{1,2}$").search(d.engine) == null: return {why = "the engine version is missing"}
	if not a is Dictionary or a.get("name") != "BonkBots-%s.zip" % d.version or not whole(a.get("size"), MOST_BYTES) or not hash_ok(a.get("sha256")): return {why = "the archive's size or hash is missing"}
	if not d.get("files") is Dictionary or d.files.is_empty() or d.files.size() > MOST_FILES: return {why = "the list of files is missing"}
	var total := 0; var low := {}
	for p: Variant in d.files:
		var e: Variant = d.files[p]
		if not p is String or not name_ok(p): return {why = "it has a file name that isn't allowed"}
		if not e is Array or e.size() != 2 or not whole(e[0], 1073741824) or not hash_ok(e[1]): return {why = "a file has no size or hash"}
		if low.has(p.to_lower()): return {why = "it has the same file twice"}
		low[p.to_lower()] = true; total += int(e[0])
	if total > MOST_BYTES: return {why = "it's far too big"}
	for m: String in MUST: if not d.files.has(m): return {why = m + " is missing"}
	return {why = "", version = d.version, engine = d.engine, min_launcher = d.min_launcher, files = d.files, total = total, zip = a.name, size = int(a.size), sha = a.sha256,
		notes = plain_text(d.get("notes") if d.get("notes") is String else ""), key = d.get("key") if d.get("key") is String else ""}

## Compares the zip's table of contents with the list. "" when they're the same and every entry is an ordinary file.
static func check_zip(path: String, files: Dictionary) -> String:
	var f := FileAccess.open(path, FileAccess.READ); if f == null: return "it can't be opened"
	var size := f.get_length(); var tail := mini(size, 65557); f.seek(size - tail); var b := f.get_buffer(tail); var at := -1
	for i in range(b.size() - 22, -1, -1): if b[i] == 0x50 and b.decode_u32(i) == 0x06054b50: at = i; break
	if at < 0: return "it's cut short"
	var n := b.decode_u16(at + 10); var dir_size := b.decode_u32(at + 12); var dir_at := b.decode_u32(at + 16)
	if n != files.size() or dir_at + dir_size > size: return "it doesn't hold the files it should"
	f.seek(dir_at); b = f.get_buffer(dir_size); at = 0; var seen := {}
	for i in n:
		if at + 46 > b.size() or b.decode_u32(at) != 0x02014b50: return "its table of contents is broken"
		var flags := b.decode_u16(at + 8); var how := b.decode_u16(at + 10); var big := b.decode_u32(at + 24); var ln := b.decode_u16(at + 28); var mode := b.decode_u32(at + 38) >> 16 & 0xF000
		var p := b.slice(at + 46, at + 46 + ln).get_string_from_ascii(); at += 46 + ln + b.decode_u16(at + 30) + b.decode_u16(at + 32)
		if not files.has(p) or seen.has(p): return "it holds something that isn't on the list"
		if mode != 0 and mode != 0x8000: return "it holds a link or something else that isn't a plain file"
		if flags & 1 or not how in [0, 8] or big != int(files[p][0]): return "a file in it isn't what the list says"
		seen[p] = true
	return ""

## Release notes are written for a web page. This keeps the words and drops the decoration; nothing in them is ever interpreted.
## What comes out has three kinds of lines: "# heading", "• point" and plain text.
static func plain_text(t: String) -> String:
	t = t.left(20000).replace("\r", ""); var out := PackedStringArray()
	for e: Array in [["(?s)<!--.*?-->", ""], ["[\\x00-\\x08\\x0b-\\x1f\\x7f-\\x9f\\x{200b}-\\x{200f}\\x{202a}-\\x{202e}\\x{2060}-\\x{2069}\\x{feff}]", ""], ["!\\[[^\\]\n]*\\]\\([^)\n]*\\)", ""], ["\\[([^\\]\n]*)\\]\\([^)\n]*\\)", "$1"], ["<[^>\n]{0,300}>", ""], ["\\*\\*|__|`", ""], ["(?<![\\w*])[*_](?=\\S)([^*_\n]{1,200})(?<=\\S)[*_](?![\\w*])", "$1"]]: t = Store.rx(e[0]).sub(t, e[1], true)
	var head := Store.rx("^ {0,3}#{1,6}\\s+(.*?)[# ]*$"); var point := Store.rx("^\\s*[*+-]\\s+(.*)$"); var rule := Store.rx("^\\s*[-=*_]{3,}\\s*$")
	for l in t.split("\n"):
		l = l.strip_edges(false, true); var h := head.search(l); var p := point.search(l); var last := out[-1] if out.size() else ""
		if rule.search(l): l = ""
		elif h: l = "# " + h.get_string(1)
		elif p: l = "• " + p.get_string(1)
		if l == "" and (last == "" or last.begins_with("# ")): continue
		if h and last != "": out.append("")
		out.append(l)
	return "\n".join(out).strip_edges().left(8000)
