extends RefCounted
## Dev only: robots written down in a word. "xeno:stealth" is a whole one, "anthro:base/scout/stealth/proto" is put together from head,
## torso, arms and legs.
static func parts(s: String) -> Dictionary:
	var kind := s.get_slice(":", 0); var p := s.get_slice(":", 1).split("/") if s.contains(":") else PackedStringArray(["base"]); var o := {kind = kind}; var i := 0
	for q: String in ["head", "torso", "arms", "legs"]: o[q] = p[mini(i, p.size() - 1)]; i += 1
	return o
static func full(s: String, paint := "works", glow := "") -> Dictionary:
	var D: GDScript = load("res://src/defs.gd"); var o := parts(s); var c: Array = D.coat(o.kind, paint, o); o.a = c[0]; o.b = c[1]; o.glow = glow if glow != "" else ("7dff5a" if o.kind == "anthro" else "58ffe0"); return o
## Dresses the pilot of a career this way.
static func wear(game: Node, s: String, paint: String) -> void:
	var o := parts(s); game.data.kind = o.kind; for q: String in ["head", "torso", "arms", "legs"]: game.line.look[q] = o[q]
	game.line.look.paint = paint
static func all() -> Array:
	var o := []
	for k: String in ["anthro", "xeno"]: for q: String in ["base", "scout", "stealth", "proto"]: o.append(k + ":" + q)
	return o
