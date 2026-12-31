extends Node
## Autoload "Net": plays with friends, Deck to Deck. There is no game server. On the same Wi-Fi a hosted game announces
## itself. Over the internet each side asks a public STUN server "what address do I have from outside?", the two Decks tell each
## other over a notice board (src/meet.gd) that only the host's short code opens, and then both send to each other at once so that both
## home routers let the other in. The router is also asked to leave a door open (src/door.gd). Without the board the players swap
## their addresses themselves, as longer codes.
## This file is the connection and the lobby; src/link.gd keeps a running match in step.

signal changed                       # lobby, nearby list or status text
signal started(pack: Dictionary)     # everyone builds this match now
signal heard(kind: String, args: Array, from: int)
signal state_in(data: PackedByteArray, from: int)
signal left(id: int)                 # host: this player is gone
signal ended(why: String)            # client: thrown back to the garage

const VERSION := 19                  # raise when the messages or arenas change: both Decks must match
const PORT := 27466
const FIND := 27467
const MAX := 4
const SLOTS := 24                    # connections that may be half open at once; who plays is counted in people
const FAN := 128                     # doors to try from when the router gives every visitor another one
const KNOCK := [0xFE, 0xFE, 0xB0, 0x07] # not an ENet packet: ignored over there, but it opens our router
const LETTERS := Meet.LETTERS
var stun := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]

var role := ""                       # "", host, client
var me := 1
var code := ""                       # what a friend types in: room if the board is there, else direct
var room := ""                       # the page on the board
var direct := ""                     # our own address from outside as a code
var outside: Array = []              # and as [address, port]
var six: Array = []                  # the same for IPv6, where there are no doors to hand out
var strict := false                  # this router hands out a new door for every visitor
var meet: Meet
var door := Door.new()
var doors := true                    # false in the tests: they leave the router alone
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
var _targets := {}                   # who we're opening the way to: token -> see _aim()
var _more: Array[ENetConnection] = [] # host: connections that came about through one of the other doors
var _token := 0                      # client: what a connection has to bring along to be our host's
var _ask := {}                       # client: {t, next, found} while the board is asked
var _job := 0                        # cancels an address lookup that is still running

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; process_physics_priority = -100; meet = Meet.new(); add_child(meet); meet.heard.connect(_met)
func _exit_tree() -> void: close(); Door.done(true)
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
static func pretty(c: String) -> String: return "%s-%s-%s" % [c.substr(0, 4), c.substr(4, 4), c.substr(8, 4)] if c.length() == 12 else ("%s-%s" % [c.substr(0, 4), c.substr(4, 4)] if c.length() == Meet.LONG else c)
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
	close(); role = "host"; me = 1; _say("Opening the game…"); people = [card()]; var job := _job; room = Meet.fresh(); if meet.base != "": meet.open(room)
	await _look_outside(PORT)
	if job != _job: return
	if not _open(SLOTS): return
	_beacon = PacketPeerUDP.new(); _beacon.set_broadcast_enabled(true); _beacon.set_dest_address("255.255.255.255", FIND)
	for i in 50: # five more seconds for the board
		if meet.up or meet.fails > 2 or meet.base == "": break
		await get_tree().create_timer(0.1, true, false, true).timeout
		if job != _job: return
	code = room if meet.up else direct; _tell_log(); _say("")

## Client, step one of joining with a long code: learn our own, so the host can let us in.
func prepare() -> void:
	close(); role = "client"; _say("Looking up your code…"); var job := _job
	await _look_outside(PORT)
	if job == _job and _open(SLOTS): code = direct; _tell_log(); _say("")

func join(ip: String, port: int) -> void:
	if conn == null: close(); role = "client"; _port = 0; if not _open(SLOTS): return
	_token = 0; _targets.clear(); _targets[0] = _target([[ip, port]], 90.0); _say("Knocking on your friend's door…")

## Client: a short code. Looks for the host's page on the board and leaves a note there.
func seek(c: String) -> void:
	close(); role = "client"; room = c; _say("Looking for your friend's game…"); var job := _job; meet.open(c)
	await _look_outside(PORT)
	if job != _job or not _open(SLOTS): return
	_token = randi() & 0x3fffffff | 1; _ask = {t = 45.0, next = 0.0, found = false}; _tell_log(); changed.emit()

## For whoever has to find out why it didn't work. No addresses.
func _tell_log() -> void: Game.note("network: outside address %s, %s doors, IPv6 %s, board %s" % ["known" if outside.size() else "unknown", "a new one for every visitor," if strict else "steady", "yes" if six.size() else "no", "up" if meet.up else "not up"])

## Takes a friend's code. Returns what went wrong, or "".
func use_code(s: String) -> String:
	var short := clean(s)
	if short.length() == Meet.LONG:
		if not Meet.good(short): return "That code doesn't look right. Check it letter by letter."
		if hosting(): return "That's your own code. Your friend types it in on their device." if short == room else "That's the code of another game. Close yours to join it."
		for g: Dictionary in nearby.values(): if g.code == short: join(g.ip, g.port); return ""
		seek(short); return ""
	var a := from_code(s)
	if a.is_empty(): return "That code doesn't look right. Check it letter by letter."
	if a.has("old"): return "That code is from a different version of Bonk Bots. You both need the same copy."
	if short == direct: return "That's your own code. You need the one on your friend's screen."
	if hosting():
		_targets[-hash(short)] = _target([[a.ip, a.port]], 120.0); _say("Holding the door open for your friend…"); return ""
	if conn == null: return "The connection is still being opened. Try again in a moment."
	for g: Dictionary in nearby.values(): if g.code == clean(s): join(g.ip, g.port); return "" # same house after all
	join(a.ip, a.port); return ""

func close() -> void:
	_job += 1
	for p: ENetPacketPeer in _ids: if p.is_active(): p.peer_disconnect_now()
	for k: int in _targets.keys(): _give_up(k)
	for c in _more: c.flush(); c.destroy()
	if conn: conn.flush(); conn.destroy()
	if _beacon: _beacon.close()
	meet.close(); door.close(); door = Door.new()
	conn = null; _beacon = null; _more = []; role = ""; me = 1; peers = {}; _ids = {}; people = []; _token = 0; _ask = {}; joined = false; playing = false; code = ""; room = ""; direct = ""; outside = []; six = []; status = ""; _port = 0; changed.emit()

# ---------------------------------------------------------------- opening the way

## to: where they appear to be, seen from outside; reached from our own door only, the one they know. side: doors that are open to anybody or in
## the same house; each gets a connection of its own, because one can only call one address at a time. data: what our connections say to be
## recognised by. fan: also from many other doors, because ours gives every visitor another one. spray: knock on doors at random over there,
## because theirs does. One of a hundred is soon found.
func _target(to: Array, secs: float, data := 0, side := [], fan := false, spray := false) -> Dictionary: return {to = to, side = side, t = secs, data = data, fan = fan, spray = spray, conns = [] as Array[ENetConnection], at = [], hops = [], beat = 0.0, dial = 0.0, shots = 0, go = 0}

## Stop trying to reach that one. What came of it stays.
func _give_up(k: int) -> void:
	if not _targets.has(k): return
	var T: Dictionary = _targets[k]; _targets.erase(k); _hang_up(T)
	for c: ENetConnection in T.conns: if not c in _more: c.destroy()
func _hang_up(T: Dictionary) -> void: # attempts that never got an answer
	for p: ENetPacketPeer in T.hops: if p and p.is_active() and not _ids.has(p) and p.get_state() != ENetPacketPeer.STATE_CONNECTED: p.reset()
	T.hops = []

func _open_the_way(dt: float) -> void:
	for k: int in _targets.keys():
		var T: Dictionary = _targets[k]; T.t -= dt; T.beat -= dt; T.dial -= dt
		if T.t <= 0.0: _give_up(k); _not_through(T); continue
		if T.beat <= 0.0: T.beat = 0.35; for a: Array in T.to + T.side: conn.socket_send(a[0], a[1], PackedByteArray(KNOCK))
		if T.spray: for i in (2 if T.shots < 2400 else 1): T.shots += 1; conn.socket_send(T.to[0][0], randi_range(1024, 65535), PackedByteArray(KNOCK))
		if T.dial > 0.0: continue
		if T.hops.size(): _hang_up(T); T.dial = 0.05; continue # the old attempts have to clear first
		T.dial = 2.5 if T.to.size() < 2 else 1.6
		if role == "client" and T.to.size(): var a: Array = T.to[T.go % T.to.size()]; T.go += 1; if conn.get_peers().is_empty(): T.hops.append(conn.connect_to_host(a[0], a[1], 3, T.data))
		if T.conns.is_empty(): for a: Array in T.side + (range(FAN).map(func(_i: int) -> Array: return T.to[0]) if T.fan else []): var c := ENetConnection.new(); if c.create_host_bound("*", 0, 1, 3) == OK: T.conns.append(c); T.at.append(a)
		for i in T.conns.size(): if T.conns[i].get_peers().is_empty(): T.hops.append(T.conns[i].connect_to_host(T.at[i][0], T.at[i][1], 3, T.data))

func _not_through(T: Dictionary) -> void:
	if hosting(): _say("A friend's device didn't get through. Let them host instead and join with their code." if people.size() < 2 else ""); return
	if T.data == 0 and code != "": _say("Couldn't get through. Did your friend type in your code too? If yes, one of your routers blocks direct links: try another connection, like a phone hotspot."); return
	if T.data == 0: _say("Couldn't get through. Is your friend still hosting?"); return
	_ask = {}; meet.close(); _say("Found your friend's game, but both of your internet connections turn visitors away. One of you needs another one, like a different Wi-Fi or a phone hotspot, or has to switch on UPnP in the router." if strict and T.get("strict", false) else "Found your friend's game, but there's no way through. Let your friend join your game instead, or try another Wi-Fi.")

## Where we can be reached, for the other side.
func _where() -> Dictionary:
	var l := []; for a: String in IP.get_local_addresses(): if _home(a) and l.size() < 4: l.append([a, _port])
	return {o = outside, d = door.at, l = l, x = six, s = strict and door.at.is_empty()}
static func _home(a: String) -> bool: return a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32))
static func _address(v: Variant) -> Array:
	if not v is Array or v.size() != 2 or not v[0] is String or not (v[1] is float or v[1] is int) or not (v[0] as String).is_valid_ip_address(): return []
	return [v[0], int(v[1])] if int(v[1]) > 0 and int(v[1]) < 65536 else []

## Starts opening the way to where the other side says it is.
func _aim(token: int, w: Dictionary) -> void:
	var o := _address(w.get("o")); var d := _address(w.get("d")); var x := _address(w.get("x")); var theirs: bool = w.get("s") == true; var mine: bool = strict and door.at.is_empty(); var to := []; var side := []
	var same: bool = o.size() > 0 and outside.size() > 0 and o[0] == outside[0]
	if o.size() and not ":" in o[0]: to.append(o)
	if x.size() and ":" in x[0] and six.size(): to.append(x)
	if d.size() and not ":" in d[0]: side.append(d)
	if same and w.get("l") is Array: for v: Variant in w.l.slice(0, 4): var a := _address(v); if a.size() and _home(a[0]): side.append(a) # the same house
	if to.is_empty() and side.is_empty(): return
	if _targets.has(token): _targets[token].t = 45.0; if _targets[token].to == to and _targets[token].side == side: return
	var known: bool = to.size() > 0 and to[0] == o; _give_up(token); var T := _target(to, 45.0, token, side, mine and not theirs and known, theirs and not mine and known); T.strict = theirs; _targets[token] = T
	Game.note("network: opening the way, over there %s doors%s%s%s" % ["changing" if theirs else "steady", ", one kept open" if d.size() else "", ", same house" if same else "", ", IPv6" if x.size() and six.size() else ""])

## The router opened a door after we had said where we are: say it again.
func _tell_where() -> void:
	if hosting():
		for k: int in _targets: if k > 0: meet.post(_note("h", k))
	elif _ask.size() and _token: meet.post(_note("j", _token))
func _note(what: String, id: int, full := false) -> Dictionary: return {r = what, id = id, v = VERSION, g = ProjectSettings.get_setting("application/config/version", ""), w = {} if full else _where(), full = full}

## A note on the board.
func _met(m: Dictionary) -> void:
	if not (m.get("v") is float and m.get("w") is Dictionary and m.get("id") is float): return
	var id := int(m.id); var other := str(m.get("g", "")).left(12); var own: String = ProjectSettings.get_setting("application/config/version", "")
	if hosting():
		if m.get("r") != "j" or id < 1 or conn == null: return
		var old := int(m.v) != VERSION; var full := people.size() >= MAX
		meet.post(_note("h", id, full))
		if old: _say("A friend with version %s tried to join. You both need the same one, and this is %s." % [other, own])
		elif not full: _aim(id, m.w); if people.size() < 2: _say("Your friend's device is there. Opening the way…")
	elif role == "client" and m.get("r") == "h" and id == _token and not joined and _ask.size():
		if int(m.v) != VERSION: _stop("Your friend has version %s of Bonk Bots and this is %s. You both need the same one: look for updates in the launcher." % [other, own])
		elif m.get("full") == true: _stop("That game is full.")
		else: _ask.found = true; _aim(id, m.w); _say("Found it. Opening the way…")
func _stop(why: String) -> void: close(); status = why; Game.note("friends: " + why); changed.emit()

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
	var job := _job; var u := PacketPeerUDP.new(); _port = 0; direct = ""; outside = []; six = []; strict = false
	for i in 10: if u.bind(first + i * 2, "*") == OK: _port = first + i * 2; break
	if _port == 0: if u.bind(0, "*") != OK: return
	_port = u.get_local_port(); var got := ["", "", ""]; var tag: Array = [_request(), _request(), _request()]; var look: Array = [-1, -1, -1]; if doors: door.open(_port)
	for i in 2: look[i] = IP.resolve_hostname_queue_item(stun[i][0], IP.TYPE_IPV4)
	if Array(IP.get_local_addresses()).any(func(a: String) -> bool: return ":" in a and a[0] in ["2", "3"]): look[2] = IP.resolve_hostname_queue_item(stun[0][0], IP.TYPE_IPV6)
	for k in 26: # 2.6 seconds at most
		if k % 4 == 0:
			for i in 3:
				if look[i] < 0 or got[i] != "" or IP.get_resolve_item_status(look[i]) != IP.RESOLVER_STATUS_DONE: continue
				var ip := IP.get_resolve_item_address(look[i]); if ip != "": u.set_dest_address(ip, stun[i % 2][1]); u.put_packet(tag[i])
		await get_tree().create_timer(0.1, true, false, true).timeout
		if job != _job: break
		while u.get_available_packet_count() > 0:
			var b := u.get_packet(); for i in 3: if b.size() >= 20 and b.slice(8, 20) == tag[i].slice(8, 20): got[i] = _answer(b)
		if got[0] != "" and got[1] != "" or (k > 12 and got[0] + got[1] != ""): break
	u.close()
	for i in 2: if look[i] >= 0: _stun_ip = IP.get_resolve_item_address(look[i]) if got[i] != "" else _stun_ip; if got[i] != "": _stun_port = stun[i][1]
	for i in 3: if look[i] >= 0: IP.erase_resolve_item(look[i])
	if job != _job: return
	var a: String = got[0] if got[0] != "" else got[1]; strict = got[0] != "" and got[1] != "" and got[0] != got[1]
	if a != "": outside = [a.get_slice(":", 0), int(a.get_slice(":", 1))]; direct = to_code(outside[0], outside[1])
	if got[2] != "": six = [got[2].get_slice("|", 0), int(got[2].get_slice("|", 1))]
var _stun_ip := ""
var _stun_port := 0

static func _request() -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]); b.append_array(Crypto.new().generate_random_bytes(12)); return b
static func _answer(b: PackedByteArray) -> String:
	if b[0] != 1 or b[1] != 1: return ""
	var i := 20
	while i + 12 <= b.size():
		var kind := b[i] << 8 | b[i + 1]; var n := b[i + 2] << 8 | b[i + 3]
		if kind == 0x0020 and n >= 20 and i + 24 <= b.size() and b[i + 5] == 2: # IPv6
			var h := PackedStringArray(); var y := b.slice(4, 20); for q in 8: h.append("%x" % ((b[i + 8 + q * 2] ^ y[q * 2]) << 8 | (b[i + 9 + q * 2] ^ y[q * 2 + 1])))
			return "%s|%d" % [":".join(h), (b[i + 6] ^ 0x21) << 8 | (b[i + 7] ^ 0x12)]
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
	_beat -= dt; _keep -= dt; _look -= dt
	if _look <= 0.0: _look = 2.0; var was_up := up; up = online(); if up != was_up: Game.note("network is %s" % ("back" if up else "gone")); if up: _keep = 0.0
	if _beacon and up and _beat <= 0.0: _beacon.put_packet(var_to_bytes(["BONK", VERSION, _port, String(Game.data.callsign), people.size(), code, playing]))
	if _beat <= 0.0:
		_beat = 1.0; Door.done(); _tidy()
		if door.look(): Game.note("network: the router keeps a door open"); _tell_where()
		if hosting() and meet.up and code != room and room != "" and status == "": code = room; changed.emit() # the board came later than hoped
	if _ask.size(): _asking(dt)
	if up: _open_the_way(dt)
	if conn == null: return
	if _keep <= 0.0 and up and outside.size() and _stun_ip != "": _keep = 12.0; conn.socket_send(_stun_ip, _stun_port, _request()) # keeps the door in the router from closing
	if not _serve(conn): return
	for c in _more.duplicate(): if not _serve(c): return
	for T: Dictionary in _targets.values(): for c: ENetConnection in T.conns.duplicate(): if not c in _more and c != conn and not _serve(c): return

## False once everything is closed, or when this was the last word of a connection that is gone now.
func _serve(c: ENetConnection) -> bool:
	for k in 400:
		var e := c.service(0)
		if e[0] == ENetConnection.EVENT_NONE or e[0] == ENetConnection.EVENT_ERROR: break
		var n := _targets.size(); var was := conn; _event(e[0], e[1], e[2], e[3], c)
		if conn == null or conn != was or (n > 0 and _targets.is_empty() and c != conn and not c in _more): return false
	return true

## Doors that led to somebody who has left.
func _tidy() -> void: for i in range(_more.size() - 1, -1, -1): if not _more[i].get_peers().any(func(p: ENetPacketPeer) -> bool: return p.get_state() != ENetPacketPeer.STATE_DISCONNECTED): _more[i].destroy(); _more.remove_at(i)

## The client asks on the board every few seconds until somebody answers.
func _asking(dt: float) -> void:
	_ask.t -= dt; if _ask.found: return
	if meet.up: _ask.next -= dt; if _ask.next <= 0.0: _ask.next = 5.0; meet.post(_note("j", _token))
	if _ask.t <= 0.0 or (meet.fails > 4 and not meet.up): _stop("Nobody answers to that code. Check it, and whether your friend's game is still open." if meet.up else "Couldn't look up that code: this device doesn't reach the internet properly. Friends on the same Wi-Fi can still join.")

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

func _event(what: int, p: ENetPacketPeer, data: int, channel: int, by: ENetConnection) -> void:
	match what:
		ENetConnection.EVENT_CONNECT:
			p.set_timeout(32, 12000, 25000) # building an arena stops everything for a few seconds
			if role != "client": # it waits for a "hi" like any other
				if by != conn and not by in _more: _more.append(by)
			elif peers.has(1) or not (_targets.values().any(func(T: Dictionary) -> bool: return p in T.hops) or (_token != 0 and data == _token)): p.peer_disconnect_now() # the second way through is one too many, and strangers don't host our game
			else:
				if by != conn: conn.destroy(); conn = by; _port = by.get_local_port(); for T: Dictionary in _targets.values(): T.conns.erase(by); T.at.clear(); T.hops.clear()
				_ids[p] = 1; peers[1] = p; for k: int in _targets.keys(): _give_up(k)
				var c := card(); c.token = _token; _put(p, ["hi", [VERSION, c], 1])
		ENetConnection.EVENT_DISCONNECT:
			var id: int = _ids.get(p, 0); _ids.erase(p)
			if role == "client":
				if peers.get(1) != p: return
				peers = {}; if joined: _gone("The host left.")
				else: _stop("The connection broke off again. Try once more.")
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
			var id := _next; _next += 1; _ids[p] = id; peers[id] = p; var c := safe(a[1]); c.id = id; people.append(c); var t: Variant = a[1].get("token"); if t is int and t > 0: _give_up(t)
			else: for k: int in _targets.keys(): if k <= 0: _give_up(k)
			_put(p, ["welcome", [id], 0]); _lobby(); _say("%s is in." % c.name); Sfx.play("pickup"); return
		if m[0] == "card" and a.size() == 1 and a[0] is Dictionary:
			for i in people.size(): if people[i].id == from: people[i] = safe(a[0]); people[i].id = from
			_lobby(); return
		if m[2] == 0: # pass it on
			for id: int in peers: if id != from: _put(peers[id], m, not m[0] in ["shot", "snd", "ring", "zap", "dash"])
		elif m[2] != 1:
			if peers.has(m[2]): _put(peers[m[2]], m)
			return
		heard.emit(m[0], a, from); return
	match m[0]:
		"welcome": if a.size() == 1 and a[0] is int: me = a[0]; joined = true; _ask = {}; meet.close(); _say("You're in."); Sfx.play("pickup")
		"no": if a.size() == 1: _gone(str(a[0]).left(120))
		"people":
			if a.size() == 3 and _types(a, [TYPE_ARRAY, TYPE_DICTIONARY, TYPE_BOOL]):
				people = []; for c: Variant in a[0]: if c is Dictionary: var s := safe(c); s.id = int(c.get("id", 0)); people.append(s)
				rules = a[1]; playing = a[2]; changed.emit()
		"start": if a.size() == 1 and a[0] is Dictionary: var pack := safe_pack(a[0]); if not pack.is_empty(): playing = true; started.emit(pack)
		_: heard.emit(m[0], a, from)

func _put(p: ENetPacketPeer, m: Array, sure := true) -> void: if p.get_state() == ENetPacketPeer.STATE_CONNECTED: p.send(0 if sure else 1, var_to_bytes(m), ENetPacketPeer.FLAG_RELIABLE if sure else ENetPacketPeer.FLAG_UNSEQUENCED)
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
func send_state(b: PackedByteArray, to: int) -> void: if peers.has(to) and peers[to].get_state() == ENetPacketPeer.STATE_CONNECTED: (peers[to] as ENetPacketPeer).send(2, b, ENetPacketPeer.FLAG_UNSEQUENCED)

# ---------------------------------------------------------------- setting up a match

func _rules() -> Dictionary: var r: Dictionary = Game.data.rules.duplicate(); r.merge(Game.data.net, true); return r

func begin() -> void:
	people[0] = card(); var pack := Match.pack(_rules(), people); playing = true; for k: int in _targets.keys(): if k <= 0: _give_up(k)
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
	for t: String in Defs.TRAITS: out.traits[t] = int(clampf(float(tr[t]), 0.0, 99.0)) if tr.get(t) is int or tr.get(t) is float else 0
	out.traits = Defs.fitted(out.traits)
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
	for k: Array in [["mode", 0, 2, 0], ["bots", 0, 11, 7], ["rounds", 1, 9, 1], ["cap", 0, 999, 0], ["diff", 0, Defs.TIERS.size() - 1, 1], ["map", -1, Defs.MAPS.size(), 0], ["mallet", 0, 2, 1], ["arms", 0, 2, 0], ["start", 0, Defs.STARTS.size() - 1, 0], ["pals", 0, 1, 0], ["even", 0, 1, 0]]: out.rules[k[0]] = int(num.call(r.get(k[0]), k[1], k[2], k[3]))
	out.rules.minutes = num.call(r.get("minutes"), 0.1, 60, 5)
	for i: Variant in p.order: if i is int and i >= 0 and i < Defs.MAPS.size(): out.order.append(i)
	for e: Variant in p.roster: if e is Dictionary: var s := safe(e); s.id = int(num.call(e.get("id"), 0, 9999, 0)); s.team = int(num.call(e.get("team"), 0, 1, 0)); out.roster.append(s)
	return out if out.order.size() and out.roster.size() and out.roster.size() <= 16 else {}
