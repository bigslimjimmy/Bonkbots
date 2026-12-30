class_name Meet extends Node
## Two players who only share a short code find each other here. Both look at the same page of a public notice board on the internet (ntfy.sh)
## and pin up where they can be reached. The page's address and the key to what's written on it are both made from the code: the board sees that
## two devices left each other scrambled notes, not what for. Once the two are talking to each other nothing goes through here any more.

signal heard(m: Dictionary)
const BOARD := "https://ntfy.sh"
const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ" # no I, L, O or U
const LONG := 8                      # letters in a code: seven at random and one that shows typing mistakes
var base := BOARD
var up := false                      # somebody would hear us now
var fails := 0
var _page := ""
var _key: PackedByteArray
var _sign: PackedByteArray
var _get: HTTPClient
var _asked := false
var _buf := PackedByteArray()
var _quiet := 0.0
var _wait := 0.0
var _out: Array = []                 # notes on their way: {c, body, t, asked, go}
var _seen := {}

static func fresh() -> String:
	var b := Crypto.new().generate_random_bytes(LONG - 1); var s := ""; for i in b: s += LETTERS[i & 31]
	return s + _mark(s)
static func _mark(s: String) -> String:
	var h := 7; for ch in s: h = (h * 33 + LETTERS.find(ch) + 1) % 1021
	return LETTERS[h & 31]
static func good(s: String) -> bool: return s.length() == LONG and s.right(1) == _mark(s.left(-1))

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS

func open(code: String) -> void:
	close(); var k := code.to_utf8_buffer()
	for i in 3000: k = _hash(k + PackedByteArray([i & 255])) # slow on purpose for whoever tries all of them
	_page = _hash(k + "page".to_utf8_buffer()).hex_encode().left(32); _key = _hash(k + "key".to_utf8_buffer()); _sign = _hash(k + "sign".to_utf8_buffer())

func close() -> void:
	if _get: _get.close()
	for n: Dictionary in _out: if n.c: n.c.close()
	_get = null; _page = ""; up = false; fails = 0; _out = []; _seen = {}; _wait = 0.0; _asked = false; _buf.clear()

func post(m: Dictionary) -> void: if _page != "" and _out.size() < 6: _out.append({c = null, body = _seal(m), t = 0.0, asked = false, go = 0})

static func _hash(b: PackedByteArray) -> PackedByteArray: var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(b); return h.finish()
func _seal(m: Dictionary) -> String:
	var raw := JSON.stringify(m).to_utf8_buffer(); var n := 16 - raw.size() % 16; for i in n: raw.append(n)
	var iv := Crypto.new().generate_random_bytes(16); var a := AESContext.new(); a.start(AESContext.MODE_CBC_ENCRYPT, _key, iv); var c := iv + a.update(raw); a.finish()
	return Marshalls.raw_to_base64(c + Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _sign, c).slice(0, 16))
func _unseal(s: String) -> Dictionary:
	if s.length() > 4096 or not RegEx.create_from_string("^[A-Za-z0-9+/]+=*$").search(s): return {}
	var b := Marshalls.base64_to_raw(s); if b.size() < 48 or b.size() % 16: return {}
	var c := b.slice(0, -16); if not Crypto.new().constant_time_compare(b.slice(-16), Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _sign, c).slice(0, 16)): return {}
	var a := AESContext.new(); a.start(AESContext.MODE_CBC_DECRYPT, _key, c.slice(0, 16)); var raw := a.update(c.slice(16)); a.finish()
	var n := raw[-1]; if n < 1 or n > 16: return {}
	var j := JSON.new(); return j.data if j.parse(raw.slice(0, -n).get_string_from_utf8()) == OK and j.data is Dictionary else {}

func _process(dt: float) -> void:
	if _page == "": return
	_listen(dt); if _page == "": return
	for i in range(_out.size() - 1, -1, -1): if _send(_out[i], dt): _out.remove_at(i)

func _dial() -> HTTPClient:
	var c := HTTPClient.new(); var tls := base.begins_with("https://"); var h := base.get_slice("://", 1); c.read_chunk_size = 16384
	c.connect_to_host(h.get_slice(":", 0), int(h.get_slice(":", 1)) if ":" in h else (443 if tls else 80), TLSOptions.client() if tls else null); return c
const HEAD := ["User-Agent: game", "Firebase: no"]

## The page stays open and every new note arrives by itself. What was pinned up in the last minute comes first.
func _listen(dt: float) -> void:
	if _get == null:
		_wait -= dt; if _wait > 0.0: return
		_get = _dial(); _asked = false; _quiet = 0.0; _buf.clear()
	_get.poll(); _quiet += dt; var s := _get.get_status()
	match s:
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING: if _quiet > 10.0: _again()
		HTTPClient.STATUS_CONNECTED:
			if _asked or _get.request(HTTPClient.METHOD_GET, "/%s/json?since=60s" % _page, HEAD) != OK: _again()
			_asked = true
		HTTPClient.STATUS_BODY:
			if _get.get_response_code() != 200: _again(); return
			if not up: up = true; fails = 0
			for i in 16:
				var b := _get.read_response_body_chunk(); if b.is_empty(): break
				_buf.append_array(b); _quiet = 0.0
			if _buf.size() > 200000: _again(); return
			while true:
				var at := _buf.find(10); if at < 0: break
				var l := _buf.slice(0, at).get_string_from_utf8(); _buf = _buf.slice(at + 1); _note(l); if _page == "": return
			if _quiet > 100.0: _again() # the board says something every 45 seconds
		_: _again()
func _again() -> void: _get.close(); _get = null; up = false; fails += 1; _wait = minf(30.0, 1.0 * pow(1.7, fails))
func _note(l: String) -> void:
	var j := JSON.new(); if j.parse(l) != OK or not j.data is Dictionary or j.data.get("event") != "message" or not j.data.get("message") is String or _seen.has(j.data.get("id")): return
	_seen[j.data.get("id")] = true; var m := _unseal(j.data.message); if not m.is_empty(): heard.emit(m)

## True when this note is done with. A lost one is tried twice more.
func _send(n: Dictionary, dt: float) -> bool:
	if n.c == null: n.c = _dial(); n.t = 0.0; n.asked = false
	var c: HTTPClient = n.c; c.poll(); n.t += dt; var bad: bool = n.t > 10.0
	match c.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING: pass
		HTTPClient.STATUS_CONNECTED, HTTPClient.STATUS_BODY:
			if c.has_response():
				bad = bad or c.get_response_code() != 200; if not bad: c.close(); return true
			elif not n.asked:
				n.asked = true; bad = c.request(HTTPClient.METHOD_POST, "/" + _page, HEAD, n.body) != OK
		_: bad = true
	if not bad: return false
	c.close(); n.c = null; n.go += 1; return n.go > 2
