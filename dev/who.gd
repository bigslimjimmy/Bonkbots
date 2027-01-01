extends Node
## Dev only, for --stress --who: runs everybody's _process and _physics_process itself, with a stopwatch, and says who it was when a frame takes long.
var lim := 6.0; var L := [[], []]; var asleep := [{}, {}]; var seen := {}; var sum := [{}, {}]; var frames := [0, 0]

func _ready() -> void:
	process_priority = -90000; process_physics_priority = -90000; process_mode = PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_new); for n: Node in get_tree().root.find_children("*", "", true, false): _new(n)

func _new(n: Node) -> void:
	if n == self or n.get_script() == null or n.process_priority <= -90000 or n.process_priority >= 90000 or seen.has(n.get_instance_id()): return
	seen[n.get_instance_id()] = true
	if n.has_method("_process"): L[0].append(n)
	if n.has_method("_physics_process"): L[1].append(n)

func _name(n: Node) -> String:
	var s: Script = n.get_script(); var g := String(s.get_global_name()); return g if g != "" else (s.resource_path.get_file() + ":" + n.get_class())

func _go(k: int, dt: float) -> void:
	L[k] = L[k].filter(func(n: Variant) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
	var M: Array = L[k].filter(func(n: Node) -> bool: return n.is_inside_tree()); if k: M.sort_custom(func(a: Node, b: Node) -> bool: return a.process_physics_priority < b.process_physics_priority)
	else: M.sort_custom(func(a: Node, b: Node) -> bool: return a.process_priority < b.process_priority)
	var all := 0; var big := []; frames[k] += 1
	for v: Variant in M:
		if not is_instance_valid(v): continue
		var n: Node = v; var id := n.get_instance_id(); var going := n.is_physics_processing() if k else n.is_processing()
		if going: asleep[k].erase(id)
		elif not asleep[k].has(id): continue # it has put itself to sleep
		if not n.can_process(): continue
		if k: n.set_physics_process(true)
		else: n.set_process(true)
		var due := ""; if n is Fx and k == 0: for e: Array in n._later: if e[0] <= dt: due += " " + String((e[1] as Callable).get_method())
		if n is Sfx and k == 0: for e: Array in n._due: if e[0] <= dt: due += " %s%s" % [(e[1] as Callable).get_method(), (e[1] as Callable).get_bound_arguments()]
		var a := Time.get_ticks_usec()
		if k: n._physics_process(dt)
		else: n._process(dt)
		var us := Time.get_ticks_usec() - a; all += us; var w := _name(n); sum[k][w] = sum[k].get(w, 0) + us; if us > 1500: big.append([us, w, due, n])
		if not is_instance_valid(n): continue
		if (n.is_physics_processing() if k else n.is_processing()): asleep[k][id] = true
		else: asleep[k].erase(id)
		if k: n.set_physics_process(false)
		else: n.set_process(false)
	if all > lim * 1000.0:
		big.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("WHO %s %.1f ms, frame %d: %s" % ["tick" if k else "frame", all * 0.001, Engine.get_process_frames(), "  ".join(big.slice(0, 4).map(func(e: Array) -> String: return "%s %.1f%s" % [e[1], e[0] * 0.001, e[2]]))])

func _process(dt: float) -> void: _go(0, dt)
func _physics_process(dt: float) -> void: _go(1, dt)
func _exit_tree() -> void:
	for k in 2:
		var K: Array = sum[k].keys(); K.sort_custom(func(a: String, b: String) -> bool: return sum[k][a] > sum[k][b])
		print("STRESS WHO on average per %s: %s" % ["tick" if k else "frame", "  ".join(K.slice(0, 12).map(func(w: String) -> String: return "%s %.2f" % [w, sum[k][w] * 0.001 / maxi(1, frames[k])]))])
