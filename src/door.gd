class_name Door extends RefCounted
## Asks the router at home to keep a door open for friends while a game is on (UPnP). Many do, many don't. It takes a few seconds and may
## come to nothing, so it runs beside everything else. The door is shut again afterwards, and shuts by itself after four hours.

var at: Array = []                   # [address, port] friends can knock on, or []
var _th: Thread
var _got: Array = []
var _gate: UPNPDevice
static var _late: Array[Thread] = [] # still busy shutting something

func open(port: int) -> void: UPNPDevice.new(); _th = Thread.new(); _th.start(_ask.bind(port, UPNP.new())) # both made here once: the engine wants to meet a class on the main thread first
func _ask(port: int, u: UPNP) -> void:
	if u.discover(2000, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS: return
	var g := u.get_gateway(); if g == null or not g.is_valid_gateway(): return
	var ip := g.query_external_address(); if not ip.is_valid_ip_address() or ":" in ip or inside(ip): return
	for p: int in [port, 20000 + randi() % 30000]:
		for secs: int in [14400, 0]: # some only know doors that stay open
			if g.add_port_mapping(p, port, "Bonk Bots", "UDP", secs) == UPNP.UPNP_RESULT_SUCCESS: _gate = g; _got = [ip, p]; return

## Many providers put a router of their own in front of ours. Then our router's "outside" is still inside, and a door there leads nowhere.
static func inside(ip: String) -> bool: var a := int(ip.get_slice(".", 0)); var b := int(ip.get_slice(".", 1)); return a in [0, 10, 127] or (a == 100 and b >= 64 and b < 128) or (a == 172 and b >= 16 and b < 32) or (a == 192 and b == 168) or (a == 169 and b == 254)

## Call now and then. True once, when there's something new.
func look() -> bool:
	if _th == null or _th.is_alive(): return false
	_th.wait_to_finish(); _th = null; at = _got; return at.size() > 0

func close() -> void:
	at = []; var th := _th; _th = null; if th == null and _gate == null: return
	var t := Thread.new(); _late.append(t); t.start(func() -> void:
		if th: th.wait_to_finish()
		if _gate: _gate.delete_port_mapping(_got[1], "UDP"))
static func done(all := false) -> void:
	for i in range(_late.size() - 1, -1, -1): if all or not _late[i].is_alive(): _late[i].wait_to_finish(); _late.remove_at(i)
