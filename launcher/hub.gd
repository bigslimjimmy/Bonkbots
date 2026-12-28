extends RefCounted
## Talks to GitHub and to nobody else: HTTPS with certificate checks, GitHub's own addresses, a plain User-Agent, nothing about
## the player. Runs on the worker's thread, so it may wait. Every answer has `why`: "" or a word that Work.plain() turns into a sentence.

const AGENT := "BonkBotsLauncher"
const QUIET := 20000        # ms without a single byte before the connection counts as dead
var quiet_ms := QUIET
var key := ""               # for a private project: shown to api.github.com and to nobody else, also not where that sends us on to
var stop := false
var _here := ""             # only in dev/launchtest.sh: a pretend GitHub on this same machine
var _port := 443
var _ca: X509Certificate

func _init() -> void:
	# The environment and the arguments have to agree, and the address is always this machine: a normal start can't end up here.
	if OS.get_environment("BONK_LAUNCHER_TEST") != "fakehub": return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hub="): _here = "127.0.0.1"; _port = int(a.get_slice("=", 1))
		elif a.begins_with("--hub-quiet="): quiet_ms = int(a.get_slice("=", 1))
		elif a.begins_with("--hub-cert="): _ca = X509Certificate.new(); _ca.load(a.trim_prefix("--hub-cert="))

static func split(url: String) -> Dictionary:
	var m := RegEx.create_from_string("^https://([a-z0-9.-]+)(/[!-~]*)?$").search(url); if m == null or url.length() > 4096: return {}
	var h := m.get_string(1); if not (h in ["github.com", "api.github.com"] or h.ends_with(".githubusercontent.com")): return {}
	return {host = h, path = m.get_string(2) if m.get_string(2) != "" else "/"}

## Fetches an address, following GitHub's redirects. Small answers come back in `body`; with `sink` ({file, have, size}) the bytes
## go to that file, from where it stopped last time if the server agrees.
func fetch(url: String, extra := PackedStringArray(), sink := {}, seen := Callable()) -> Dictionary:
	for hop in 6:
		var u := split(url); if u.is_empty(): return {why = "address", code = 0, head = {}}
		var r := _once(u.host, u.path, extra, sink, seen)
		if r.why != "" or not r.code in [301, 302, 303, 307, 308]: return r
		url = r.head.get("location", ""); if url.begins_with("/"): url = "https://" + String(u.host) + url
	return {why = "address", code = 0, head = {}}

func _once(host: String, path: String, extra: PackedStringArray, sink: Dictionary, seen: Callable) -> Dictionary:
	var c := HTTPClient.new(); var r := {why = "", code = 0, head = {}, body = PackedByteArray()}
	c.read_chunk_size = 262144; c.connect_to_host(_here if _here != "" else host, _port, TLSOptions.client(_ca, host))
	r.why = _wait(c, [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]); if r.why != "": return r
	var h := PackedStringArray(["User-Agent: " + AGENT, "Host: " + host]); h.append_array(extra); if key != "" and host == "api.github.com": h.append("Authorization: Bearer " + key)
	var from := int(sink.get("have", 0))
	if from > 0: h.append("Range: bytes=%d-" % from)
	if c.request(HTTPClient.METHOD_GET, path, h) != OK: r.why = "offline"; return r
	r.why = _wait(c, [HTTPClient.STATUS_REQUESTING]); if r.why != "": return r
	if not c.has_response(): r.why = "cut"; return r
	r.code = c.get_response_code(); for l in c.get_response_headers(): var at := l.find(":"); if at > 0: r.head[l.left(at).to_lower()] = l.substr(at + 1).strip_edges()
	var to_file: bool = sink.has("file") and r.code in [200, 206]; var f: FileAccess = sink.file if to_file else null; var cap := 4194304; var got := 0
	if to_file:
		cap = sink.size
		if r.code == 206 and String(r.head.get("content-range", "")).begins_with("bytes %d-" % from): got = from
		elif r.code == 206: r.why = "sense"; return r
		else: f.resize(0) # it sends the whole thing again
		f.seek(got)
	var want := c.get_response_body_length() + got if c.get_response_body_length() >= 0 else -1; var quiet := Time.get_ticks_msec()
	while c.get_status() == HTTPClient.STATUS_BODY:
		if stop: r.why = "stopped"; break
		c.poll(); var b := c.read_response_body_chunk()
		if b.is_empty():
			if Time.get_ticks_msec() - quiet > quiet_ms: r.why = "slow"; break
			OS.delay_msec(2); continue
		quiet = Time.get_ticks_msec(); got += b.size()
		if got > cap: r.why = "big"; break
		if f == null: r.body.append_array(b)
		elif not f.store_buffer(b): r.why = "disk"; break
		if seen.is_valid(): seen.call(got)
	if f: f.flush(); sink.have = got
	if r.why == "" and want >= 0 and got < want: r.why = "cut"
	c.close(); return r

func _wait(c: HTTPClient, states: Array) -> String:
	var t := Time.get_ticks_msec()
	while c.get_status() in states:
		if stop: return "stopped"
		if Time.get_ticks_msec() - t > quiet_ms: return "slow"
		c.poll(); OS.delay_msec(5)
	match c.get_status():
		HTTPClient.STATUS_CONNECTED, HTTPClient.STATUS_BODY: return ""
		HTTPClient.STATUS_TLS_HANDSHAKE_ERROR: return "secure"
		HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_DISCONNECTED: return "cut" if HTTPClient.STATUS_REQUESTING in states else "offline"
	return "offline"
