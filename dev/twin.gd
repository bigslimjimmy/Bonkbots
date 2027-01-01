extends SceneTree
## Dev only: writes down everything an arena is made of, bit for bit, so that a faster way of building it can be held against the old one.
## The arena's own print only knows where people start and what lies around; this knows every mesh, shape, material, colour and path.
## xvfb-run godot --rendering-driver opengl3 --path . --script dev/twin.gd -- map=6 out=FILE      one line per thing in FILE; dev/twin.sh does all arenas and compares
var seen := {}   # object -> its number: a thing used twice is written once
var lines: PackedStringArray = []
var blind := false
const TOOLS := ["_mats", "_cache", "_late", "_heaps", "_laid", "_soon", "_banks", "_banked", "_high", "_tone", "_wide", "_step", "_reach", "_track", "_worn", "_ball", "_ball_r", "_even", "_evens", "_amp"] # what an arena only needs while it is built: how it gets there may change
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "1", out = ""}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var S: GDScript = load("res://src/arena.gd"); var A: Node3D = S.new(); root.add_child(A); var cfg: Dictionary = D.MAPS[int(a.map) - 1]
	seed(1); load("res://src/dolls.gd").since = -1e18 # some of what only decorates is left to chance, and parked robots move by the clock: it stands still here
	var t0 := Time.get_ticks_usec(); A.setup(cfg); var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if a.out != "":
		_node(A, "0"); var f := FileAccess.open(a.out, FileAccess.WRITE); f.store_string("\n".join(lines) + "\n"); f.close()
	print("TWIN %s %s built in %.0f ms, %d things, %s, print %d" % [a.map, cfg.id, ms, lines.size(), "\n".join(lines).md5_text(), A.fingerprint()])
	if blind: print("TWIN BLIND: no display, so grass and plants were not looked at")
	quit()

func _node(n: Node, at: String) -> void:
	seen[n] = at; var h := _props(n); lines.append("%s %s %s" % [at, n.get_class(), h])
	for i in n.get_child_count(true): _node(n.get_child(i, true), "%s/%d" % [at, i])

## Everything about an object that is kept in a file, and what its script remembers.
func _props(o: Object) -> String:
	var l: PackedStringArray = []
	for p: Dictionary in o.get_property_list():
		if not p.usage & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE) or p.name in ["script", "name", "resource_name", "resource_scene_unique_id"] or (at_work(o) and p.name in TOOLS): continue
		l.append("%s=%s" % [p.name, _value(o.get(p.name))])
	if o is ShaderMaterial and o.shader: # by name from the source: a shader this display can't compile lists none
		var names := RegEx.create_from_string("\\buniform\\s+(?:(?:lowp|mediump|highp)\\s+)?\\w+\\s+(\\w+)")
		for m in names.search_all(_source(o.shader.code)): var u := m.get_string(1); l.append("%s=%s" % [u, _value(o.get_shader_parameter(u))])
	if o is RandomNumberGenerator: l.append(str(o.state)) # as many numbers drawn as before
	if o is AStar3D:
		for id: int in o.get_point_ids(): var c: PackedInt64Array = o.get_point_connections(id); l.append(_raw([id, o.get_point_position(id), o.get_point_weight_scale(id), c, o.is_point_disabled(id)]))
	if o is Texture and (o as Texture).resource_path == "": var g: Variant = o.get_image() if o is Texture2D else (o.get_data() if o is Texture3D else null); l.append(_value(g))
	if o is MultiMesh and o.instance_count > 0 and o.buffer.is_empty(): blind = true # without a display the engine forgets where the copies stand
	if o is GeometryInstance3D or o is MultiMesh: l.append(_raw(o.get_aabb()))
	return "\n".join(l).md5_text()

func at_work(o: Object) -> bool: return o.get_script() != null and (o.get_script() as Script).resource_path == "res://src/arena.gd"

func _source(code: String) -> String: # with what it includes
	var out := code
	for m in RegEx.create_from_string('#include\\s+"([^"]+)"').search_all(code): var f := m.get_string(1); out += "\n" + _source(FileAccess.get_file_as_string(f if f.begins_with("res://") else "res://shaders/" + f))
	return out

func _raw(v: Variant) -> String: var c := HashingContext.new(); c.start(HashingContext.HASH_MD5); c.update(var_to_bytes(v)); return c.finish().hex_encode()

func _value(v: Variant) -> String:
	match typeof(v):
		TYPE_RID, TYPE_CALLABLE, TYPE_SIGNAL: return "-"
		TYPE_ARRAY:
			var l: PackedStringArray = []
			for e: Variant in v: l.append(_value(e))
			return "[%s]" % _raw(l)
		TYPE_DICTIONARY: # the order counts: whoever walks through it gets the same things in the same order
			var l: PackedStringArray = []
			for k: Variant in v: l.append(_value(k) + ":" + _value(v[k]))
			return "{%s}" % _raw(l)
		TYPE_OBJECT:
			if not is_instance_valid(v): return "null"
			if v is Resource and v.resource_path != "": return v.resource_path
			if v is Node and not seen.has(v): return "node" # has a line of its own
			if seen.has(v): return "#%s" % seen[v]
			var at := "r%d" % seen.size(); seen[v] = at; var h := _props(v); lines.append("%s %s %s" % [at, v.get_class(), h]); return at
	return _raw(v)
