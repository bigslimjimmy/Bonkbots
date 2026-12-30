extends Node
## Autoload "Net": plays with friends, Deck to Deck. There is no game server. On the same Wi-Fi a hosted game announces
## itself. Over the internet each side asks a public STUN server "what address do I have from outside?", the two players
## swap those addresses as short codes, and both Decks send to each other at once so both home routers let the other in.
## This file is the connection and the lobby; src/link.gd keeps a running match in step.

signal changed                       # lobby, nearby list or status text
signal started(pack: Dictionary)     # everyone builds this match now
signal heard(kind: String, args: Array, from: int)
signal state_in(data: PackedByteArray, from: int)
signal left(id: int)                 # host: this player is gone
signal ended(why: String)            # client: thrown back to the garage

const VERSION := 15                  # raise when the messages or arenas change: both Decks must match
const PORT := 27466
const FIND := 27467
const MAX := 4
const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ" # no I, L, O or U
var stun := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]

var role := ""                       # "", host, client
var me := 1
var code := ""                       # our own address from outside
var strict := false                  # this router hands out a new door for every visitor: punching mostly fails
var status := ""
var joined := false                  # client: the host has let us in
var playing := false
var people: Array = []               # {id, name, look, skin, loadout, traits}
var nearby: Dictionary = {}          # "ip:port" -> {ip, port, name, n, code, t}
var rules := {}
var conn: ENetConnection
var peers := {}                      # id -> ENetPacketPeer
var _ids := {}                       # ENetPacketPeer -> id
var _next := 2
var _beacon: PacketPeerUDP
var _ear: PacketPeerUDP
var _beat := 0.0
var _keep := 0.0
var _port := 0
var _targets: Array = []             # host: addresses being punched towards, {ip, port, t}
var _want := {}                      # client: {ip, port, t}
var _retry := 0.0
var _hop: ENetPacketPeer
var _job := 0                        # cancels an address lookup that is still running

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; process_physics_priority = -100
func on() -> bool: return role != ""
func hosting() -> bool: return role == "host"
func name_of(id: int) -> String:
	for p: Dictionary in people: if p.id == id: return p.name
	return "Someone"
func ping(id := 1) -> int: return int((peers[id] as ENetPacketPeer).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if peers.has(id) else 0

func card() -> Dictionary: return {id = me, name = Game.data.callsign, look = Game.my_look(), skin = Game.line.skin, loadout = Game.my_loadout(), traits = Game.line.traits.duplicate()}

# ---------------------------------------------------------------- codes

static func to_code(ip: String, port: int) -> String:
	var q := ip.split("."); if q.size() != 4: return ""
	var a := 0; for s in q: a = a << 8 | (int(s) & 255)
	var v := (a << 16 | port) << 4 | VERSION & 15; v = v << 8 | _sum(v); var out := ""
	for i in 12: out = LETTERS[v & 31] + out; v >>= 5
	return out
static func _sum(v: int) -> int:
	var h := 173
	for i in 7: h = (h * 31 + (v >> (i * 8) & 255)) & 255
	return h
static func pretty(c: String) -> String: return "%s-%s-%s" % [c.substr(0, 4), c.substr(4, 4), c.substr(8, 4)] if c.length() == 12 else c
static func clean(s: String) -> String:
	var out := ""
	for ch in s.to_upper().replace("O", "0").replace("I", "1").replace("L", "1"): if ch in LETTERS: out += ch
	return out
## {} if it isn't a code; {old = true} if it comes from a different version of the game.
static func from_code(s: String) -> Dictionary:
	var c := clean(s); if c.length() != 12: return {}
	var v := 0; for ch in c: v = v << 5 | LETTERS.find(ch)
	if v & 255 != _sum(v >> 8): return {}
	v >>= 8; if v & 15 != VERSION & 15: return {old = true}
	v >>= 4; var a := v >> 16; return {ip = "%d.%d.%d.%d" % [a >> 24 & 255, a >> 16 & 255, a >> 8 & 255, a & 255], port = v & 65535}

# ---------------------------------------------------------------- opening up

func host() -> void:
	close(); role = "host"; me = 1; _say("Opening the game…"); people = [card()]; var job := _job
	await _look_outside(PORT)
	if job != _job: return
	if not _open(MAX): return
	_beacon = PacketPeerUDP.new(); _beacon.set_broadcast_enabled(true); _beacon.set_dest_address("255.255.255.255", FIND); _say("")

## Client, step one of joining by code: learn our own code, so the host can let us in.
func prepare() -> void:
	close(); role = "client"; _say("Looking up your code…"); var job := _job
	await _look_outside(PORT)
	if job == _job and _open(1): _say("")

func join(ip: String, port: int) -> void:
	if conn == null: close(); role = "client"; _port = 0; if not _open(1): return
	_want = {ip = ip, port = port, t = 90.0}; _retry = 0.0; _say("Knocking on your friend's door…")

## Takes a friend's code. Returns what went wrong, or "".
func use_code(s: String) -> String:
	var a := from_code(s)
	if a.is_empty(): return "That code doesn't look right. Check it letter by letter."
	if a.has("old"): return "That code is from a different version of Bonk Bots. You both need the same copy."
	if clean(s) == code: return "That's your own code. You need the one on your friend's screen."
	if hosting():
		_targets = _targets.filter(func(t: Dictionary) -> bool: return t.ip != a.ip or t.port != a.port); _targets.append({ip = a.ip, port = a.port, t = 120.0}); _say("Holding the door open for your friend…"); return ""
	for g: Dictionary in nearby.values(): if g.code == clean(s): join(g.ip, g.port); return "" # same house after all
	join(a.ip, a.port); return ""

func close() -> void:
	_job += 1
	if conn:
		for p: ENetPacketPeer in _ids: p.peer_disconnect_now()
		_drop_hop()
		conn.flush(); conn.destroy()
	if _beacon: _beacon.close()
	conn = null; _beacon = null; _hop = null; role = ""; me = 1; peers = {}; _ids = {}; people = []; _targets = []; _want = {}; joined = false; playing = false; code = ""; status = ""; _port = 0; changed.emit()

func _drop_hop() -> void: # an attempt that never got an answer
	if _hop and not _ids.has(_hop) and _hop.get_state() != ENetPacketPeer.STATE_DISCONNECTED: _hop.reset()
	_hop = null

func _say(s: String) -> void:
	status = s; changed.emit()
	if s != "": Game.note("friends: " + s)

func _open(n: int) -> bool:
	conn = ENetConnection.new(); var e := conn.create_host_bound("*", _port, n, 3)
	if e != OK and _port != 0: code = ""; e = conn.create_host_bound("*", 0, n, 3)
	if e != OK: conn = null; role = ""; _say("Couldn't open a network connection."); return false
	_port = conn.get_local_port(); return true

## Asks two STUN servers which address and port we appear to come from. The socket is then handed to the game on the same
## port, so the door in the router stays the same one.
func _look_outside(first: int) -> void:
	var job := _job; var u := PacketPeerUDP.new(); _port = 0; code = ""; strict = false
	for i in 10: if u.bind(first + i * 2, "*") == OK: _port = first + i * 2; break
	if _port == 0: if u.bind(0, "*") != OK: return
	_port = u.get_local_port(); var got := ["", ""]; var tag: Array = [_request(), _request()]; var look: Array = [-1, -1]
	for i in 2: look[i] = IP.resolve_hostname_queue_item(stun[i][0], IP.TYPE_IPV4)
	for k in 26: # 2.6 seconds at most
		if k % 4 == 0:
			for i in 2:
				if look[i] < 0 or got[i] != "" or IP.get_resolve_item_status(look[i]) != IP.RESOLVER_STATUS_DONE: continue
				var ip := IP.get_resolve_item_address(look[i]); if ip != "": u.set_dest_address(ip, stun[i][1]); u.put_packet(tag[i])
		await get_tree().create_timer(0.1, true, false, true).timeout
		if job != _job: break
		while u.get_available_packet_count() > 0:
			var b := u.get_packet(); for i in 2: if b.size() >= 20 and b.slice(8, 20) == tag[i].slice(8, 20): got[i] = _answer(b)
		if got[0] != "" and got[1] != "" or (k > 12 and got[0] + got[1] != ""): break
	u.close()
	for i in 2: if look[i] >= 0: _stun_ip = IP.get_resolve_item_address(look[i]) if got[i] != "" else _stun_ip; if got[i] != "": _stun_port = stun[i][1]
	for i in 2: if look[i] >= 0: IP.erase_resolve_item(look[i])
	if job != _job: return
	var a: String = got[0] if got[0] != "" else got[1]; strict = got[0] != "" and got[1] != "" and got[0] != got[1]
	if a != "": code = to_code(a.get_slice(":", 0), int(a.get_slice(":", 1)))
var _stun_ip := ""
var _stun_port := 0

static func _request() -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]); b.append_array(Crypto.new().generate_random_bytes(12)); return b
static func _answer(b: PackedByteArray) -> String:
	if b[0] != 1 or b[1] != 1: return ""
	var i := 20
	while i + 12 <= b.size():
		var kind := b[i] << 8 | b[i + 1]; var n := b[i + 2] << 8 | b[i + 3]
		if kind in [0x0020, 0x0001] and b[i + 5] == 1:
			var x: Array = [0x21, 0x12, 0xA4, 0x42] if kind == 0x0020 else [0, 0, 0, 0]
			return "%d.%d.%d.%d:%d" % [b[i + 8] ^ x[0], b[i + 9] ^ x[1], b[i + 10] ^ x[2], b[i + 11] ^ x[3], (b[i + 6] ^ x[0]) << 8 | (b[i + 7] ^ x[1])]
		i += 4 + (n + 3) / 4 * 4
	return ""

## Listens for games on the same Wi-Fi while the page is open.
func listen(yes: bool) -> void:
	if not yes: if _ear: _ear.close(); _ear = null; return
	if yes and _ear == null: _ear = PacketPeerUDP.new(); if _ear.bind(FIND, "*") != OK: _ear = null

# ---------------------------------------------------------------- every tick

func _physics_process(dt: float) -> void:
	_hear_beacons(dt)
	if conn == null: return
	_beat -= dt; _keep -= dt; _retry -= dt; _look -= dt
	if _look <= 0.0: _look = 2.0; var was_up := up; up = online(); if up != was_up: Game.note("network is %s" % ("back" if up else "gone")); if up: _keep = 0.0
	if _beacon and up and _beat <= 0.0: _beacon.put_packet(var_to_bytes(["BONK", VERSION, _port, String(Game.data.callsign), people.size(), code, playing]))
	if _beat <= 0.0:
		_beat = 0.35 if _targets.size() else 1.0
		if _targets.size() and _beacon: _beat = 0.35
		for t: Dictionary in _targets if up else []: conn.socket_send(t.ip, t.port, PackedByteArray([0xFE, 0xFE, 0xB0, 0x07])) # not an ENet packet: ignored over there, but it opens our router
	for i in range(_targets.size() - 1, -1, -1): _targets[i].t -= dt; if _targets[i].t <= 0.0: _targets.remove_at(i); _say("Your friend didn't get through. Check both codes and try again." if people.size() < 2 else "")
	if _keep <= 0.0 and up and code != "" and _stun_ip != "": _keep = 12.0; conn.socket_send(_stun_ip, _stun_port, _request()) # keeps the door in the router from closing
	if role == "client" and not joined and not _want.is_empty():
		_want.t -= dt
		if _want.t <= 0.0: _want = {}; _say("Couldn't get through. " + ("Did your friend type in your code too? If yes, one of your routers blocks direct links: try another connection, like a phone hotspot." if code != "" else "Is your friend still hosting?"))
		elif _retry <= 0.0 and _hop: _drop_hop(); _retry = 0.05 # the old attempt has to clear first
		elif _retry <= 0.0:
			_retry = 2.5; _hop = conn.connect_to_host(_want.ip, _want.port, 3)
	for k in 400:
		var e := conn.service(0)
		if e[0] == ENetConnection.EVENT_NONE: break
		if e[0] == ENetConnection.EVENT_ERROR: break
		_event(e[0], e[1], e[3])
		if conn == null: return

## Is there any network to send into? While the Deck sleeps or changes Wi-Fi there isn't.
var up := true
var _look := 2.0
static func online() -> bool:
	for a: String in IP.get_local_addresses(): if a.contains(".") and not a.begins_with("127.") and not a.begins_with("169.254."): return true
	return false

func _hear_beacons(dt: float) -> void:
	if _ear == null: return
	var was := nearby.size()
	while _ear.get_available_packet_count() > 0:
		var b := _ear.get_packet(); var ip := _ear.get_packet_ip().trim_prefix("::ffff:"); if b.size() > 300 or _ear.get_packet_error() != OK: continue
		var m: Variant = bytes_to_var(b)
		if not m is Array or m.size() != 7 or not _types(m, [TYPE_STRING, TYPE_INT, TYPE_INT, TYPE_STRING, TYPE_INT, TYPE_STRING, TYPE_BOOL]) or m[0] != "BONK": continue
		if role == "host" and m[5] == code and m[2] == _port: continue
		var k := "%s:%d" % [ip, m[2]]; var g := {ip = ip, port = m[2], name = String(m[3]).left(16), n = m[4], code = m[5], busy = m[6], old = m[1] != VERSION, t = 4.0}
		if not nearby.has(k) or nearby[k].n != g.n or nearby[k].busy != g.busy: nearby[k] = g; changed.emit()
		else: nearby[k] = g
	for k: String in nearby.keys(): nearby[k].t -= dt; if nearby[k].t <= 0.0: nearby.erase(k)
	if nearby.size() < was: changed.emit()

static func _types(a: Array, t: Array) -> bool:
	for i in t.size(): if typeof(a[i]) != t[i]: return false
	return true

func _event(what: int, p: ENetPacketPeer, channel: int) -> void:
	match what:
		ENetConnection.EVENT_CONNECT:
			p.set_timeout(32, 12000, 25000) # building an arena stops everything for a few seconds
			if role == "client": _hop = p; _ids[p] = 1; peers[1] = p; _put(p, ["hi", [VERSION, card()], 1])
		ENetConnection.EVENT_DISCONNECT:
			var id: int = _ids.get(p, 0); _ids.erase(p)
			if role == "client":
				peers = {}
				if joined: _gone("The host left.")
				elif p == _hop: _hop = null
			elif id: peers.erase(id); var who := name_of(id); people = people.filter(func(q: Dictionary) -> bool: return q.id != id); left.emit(id); _lobby(); _say("%s left." % who)
		ENetConnection.EVENT_RECEIVE:
			while p.get_available_packet_count() > 0:
				var b := p.get_packet(); var from: int = _ids.get(p, 0)
				if channel == 2:
					if from: state_in.emit(b, from)
					continue
				if b.size() > 60000: continue
				var m: Variant = bytes_to_var(b)
				if m is Array and m.size() == 3 and _types(m, [TYPE_STRING, TYPE_ARRAY, TYPE_INT]): _message(p, from, m)
				if conn == null: return

func _gone(why: String) -> void: Game.note("game with friends ended: " + why); close(); status = why; ended.emit(why); changed.emit()

func _message(p: ENetPacketPeer, from: int, m: Array) -> void:
	var a: Array = m[1]
	if hosting():
		if from == 0: # strangers may only introduce themselves
			if m[0] != "hi" or a.size() != 2 or not _types(a, [TYPE_INT, TYPE_DICTIONARY]): return
			if a[0] != VERSION: _put(p, ["no", ["Your copies of Bonk Bots are different versions. You both need the same one."], 0]); p.peer_disconnect_later(); return
			if people.size() >= MAX: _put(p, ["no", ["That game is full."], 0]); p.peer_disconnect_later(); return
			var id := _next; _next += 1; _ids[p] = id; peers[id] = p; var c := safe(a[1]); c.id = id; people.append(c); _targets = []
			_put(p, ["welcome", [id], 0]); _lobby(); _say("%s is in." % c.name); Sfx.play("pickup"); return
		if m[0] == "card" and a.size() == 1 and a[0] is Dictionary:
			for i in people.size(): if people[i].id == from: people[i] = safe(a[0]); people[i].id = from
			_lobby(); return
		if m[2] == 0: # pass it on
			for id: int in peers: if id != from: _put(peers[id], m, not m[0] in ["shot", "snd", "ring", "zap"])
		elif m[2] != 1:
			if peers.has(m[2]): _put(peers[m[2]], m)
			return
		heard.emit(m[0], a, from); return
	match m[0]:
		"welcome": if a.size() == 1 and a[0] is int: me = a[0]; joined = true; _want = {}; _say("You're in."); Sfx.play("pickup")
		"no": if a.size() == 1: _gone(str(a[0]).left(120))
		"people":
			if a.size() == 3 and _types(a, [TYPE_ARRAY, TYPE_DICTIONARY, TYPE_BOOL]):
				people = []; for c: Variant in a[0]: if c is Dictionary: var s := safe(c); s.id = int(c.get("id", 0)); people.append(s)
				rules = a[1]; playing = a[2]; changed.emit()
		"start": if a.size() == 1 and a[0] is Dictionary: var pack := safe_pack(a[0]); if not pack.is_empty(): playing = true; started.emit(pack)
		_: heard.emit(m[0], a, from)

func _put(p: ENetPacketPeer, m: Array, sure := true) -> void: p.send(0 if sure else 1, var_to_bytes(m), ENetPacketPeer.FLAG_RELIABLE if sure else ENetPacketPeer.FLAG_UNSEQUENCED)
func _lobby() -> void:
	if not hosting(): return
	people[0] = card(); for id: int in peers: _put(peers[id], ["people", [people, _rules(), playing], 0])
	changed.emit()
func refresh() -> void: # loadout, paint or rules changed in the garage
	if hosting(): _lobby()
	elif joined: _put(peers[1], ["card", [card()], 1])

## to: 0 everyone else, 1 the host, or one player.
func send(kind: String, args: Array, to := 0, sure := true) -> void:
	for id: int in ([1] if role == "client" else ([to] if to else peers.keys())):
		if peers.has(id): _put(peers[id], [kind, args, to], sure)
func send_state(b: PackedByteArray, to: int) -> void: if peers.has(to): (peers[to] as ENetPacketPeer).send(2, b, ENetPacketPeer.FLAG_UNSEQUENCED)

# ---------------------------------------------------------------- setting up a match

func _rules() -> Dictionary: var r: Dictionary = Game.data.rules.duplicate(); r.merge(Game.data.net, true); return r

func begin() -> void:
	people[0] = card(); var pack := Match.pack(_rules(), people); playing = true; _targets = []
	for id: int in peers: _put(peers[id], ["start", [pack], 0])
	started.emit(pack); _lobby()
func over() -> void: if hosting() and playing: playing = false; send("lobby", []); _lobby()

## Whatever arrives from outside is cut down to things the game knows, so nothing odd is ever loaded or drawn.
static func safe(d: Dictionary) -> Dictionary:
	var look: Dictionary = d.look if d.get("look") is Dictionary else {}; var lo: Dictionary = d.loadout if d.get("loadout") is Dictionary else {}; var tr: Dictionary = d.traits if d.get("traits") is Dictionary else {}
	var pick := func(v: Variant, from: Variant, other: Variant) -> Variant: return v if v is String and v in from else other
	var tint := func(v: Variant, other: String) -> String: return v if v is String and Color.html_is_valid(v) else other
	var kind: String = pick.call(look.get("kind"), Defs.KINDS, "anthro"); var out := {id = 0, name = str(d.get("name", "PILOT")).strip_edges().left(16), skin = pick.call(d.get("skin"), Defs.SKINS[kind], "factory"), traits = {}}
	if out.name == "": out.name = "PILOT"
	out.look = {kind = kind, a = [], b = [], glow = tint.call(look.get("glow"), "36e0ff")}
	for i in 4:
		out.look[Models.SLOTS[i]] = pick.call(look.get(Models.SLOTS[i]), Defs.SETS, "base")
		for k: String in ["a", "b"]: var c: Variant = look.get(k); out.look[k].append(tint.call(c[i] if c is Array and c.size() == 4 else null, "d8d2c2" if k == "a" else "34383a"))
	out.loadout = safe_kit(lo, kind)
	for t: String in Defs.TRAITS: out.traits[t] = clampi(int(tr[t]) if tr.get(t) is int or tr.get(t) is float else 0, Defs.TRAIT_MIN, Defs.TRAIT_MAX)
	return out

## What a robot of this kind takes along. A robot may carry the other kind's weapons; whether it has learnt to is up to its own Deck.
static func safe_kit(lo: Dictionary, kind: String) -> Dictionary:
	var pick := func(v: Variant, from: Variant, other: Variant) -> Variant: return v if v is String and v in from else other
	var out := {main = pick.call(lo.get("main"), Defs.MAINS, "rifle"), side = pick.call(lo.get("side"), Defs.SIDES, "pistol"), mun = pick.call(lo.get("mun"), Defs.MUNITIONS, "explosive"), arm = pick.call(lo.get("arm"), Defs.ARMS, "hammer"), blade = pick.call(lo.get("blade"), Defs.BLADES, "works")}
	for k: String in ["main", "side"]: out["sight_" + k] = Defs.sight(out[k], lo.get("sight_" + k))
	for k: String in ["main", "side", "hammer", "sword"]: out["make_" + k] = pick.call(lo.get("make_" + k), Defs.KINDS, kind)
	return out

static func safe_pack(p: Dictionary) -> Dictionary:
	if not p.get("rules") is Dictionary or not p.get("order") is Array or not p.get("roster") is Array: return {}
	var num := func(v: Variant, lo: float, hi: float, other: float) -> float: return clampf(float(v), lo, hi) if v is int or v is float else other
	var r: Dictionary = p.rules; var out := {rules = {}, order = [], roster = [], mallet_round = int(num.call(p.get("mallet_round"), -1, 99, -1))}
	for k: Array in [["mode", 0, 1, 0], ["bots", 0, 11, 7], ["rounds", 1, 9, 1], ["cap", 0, 999, 0], ["diff", 0, Defs.TIERS.size() - 1, 1], ["map", -1, Defs.MAPS.size(), 0], ["mallet", 0, 2, 1], ["arms", 0, 2, 0], ["pals", 0, 1, 0], ["even", 0, 1, 0]]: out.rules[k[0]] = int(num.call(r.get(k[0]), k[1], k[2], k[3]))
	out.rules.minutes = num.call(r.get("minutes"), 0.1, 60, 5)
	for i: Variant in p.order: if i is int and i >= 0 and i < Defs.MAPS.size(): out.order.append(i)
	for e: Variant in p.roster: if e is Dictionary: var s := safe(e); s.id = int(num.call(e.get("id"), 0, 9999, 0)); s.team = int(num.call(e.get("team"), 0, 1, 0)); out.roster.append(s)
	return out if out.order.size() and out.roster.size() and out.roster.size() <= 16 else {}
