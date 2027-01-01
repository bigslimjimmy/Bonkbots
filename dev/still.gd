extends Node
## Dev only, for --stress --still [--moments=10] [--only=a,b]: stops the match at ten moments of a real fight, and with the picture standing still switches one thing
## off at a time. What is saved then is what that thing costs the graphics card, free of whatever else happens in a fight. Times are given for a chip at
## 1.6 GHz, because it changes its speed all the time. HZ=240 stress.sh "12" 60 --free --still
var boss: Node; var g: Match; var m: Node; var sum := {}; var cheap := {}; var draws := 0; var n := 0; var vp: RID; var clock := ""; var shots := ""
const Chip := preload("res://dev/chip.gd")
const COUNT := 40.0
const WHAT := ["the read-outs", "the glass over them", "lights in the visor", "the picture filter", "all layers on top", "other robots", "their shadows only", "my own arms and gun", "pickups", "effects", "marks on the walls", "crates and lines", "smoothing", "occlusion", "lamps",
	"sun shadows", "the arena", "soft edges", "glow", "ssao", "mist", "distance haze", "reflections", "all light", "everything"]

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; vp = get_viewport().get_viewport_rid(); m = boss.get_parent()
	clock = Chip.chip()
	go()

## --spin: the same still picture, while the processor is kept busy for so many ms a frame. Says what the work of the game itself takes away from the graphics card.
var spin := 0.0
func _process(_dt: float) -> void:
	if spin > 0.0:
		var to := Time.get_ticks_usec() + int(spin * 1000.0); var x := 0.0; var A := PackedFloat32Array(); A.resize(200000)
		while Time.get_ticks_usec() < to: x += 1.0; A[(int(x) * 7919) % 200000] = x
func _spins() -> void:
	for ms: float in [0.0, 3.0, 6.0, 9.0, 0.0]:
		spin = ms; var z := 0.0; var r := await _cost(); var t0 := Time.get_ticks_usec(); var a := 0.0
		for k in 30: await get_tree().process_frame; a += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 30.0; z += Chip.ghz(clock) / 30.0
		sum.get_or_add("spin %.0f%s" % [ms, " again" if ms == 0.0 and sum.has("spin 9") and sum["spin 9"].size() > sum.get("spin 0 again", []).size() else ""], []).append([a, (Time.get_ticks_usec() - t0) / 30000.0, r[2], z])
	spin = 0.0

## --flip=WHAT: the match runs on, and WHAT is off and on in turns of 24 frames, so both see the same fight, the same heat and the same clock. Two runs of a whole
## match differ by more than most things are worth; this doesn't. Given for each turn: the middle frame, the first eight after a change are left out.
func _flip(w: String) -> void:
	var T := [[], []]; var k := 0; var back := Callable()
	while g == null or g.state != "live" or boss.t < 5.0: await get_tree().process_frame; g = m.game
	while boss.t < float(boss.opt.secs):
		if k % 2 == 1: back = _off(w)
		elif back.is_valid(): back.call()
		for i in 8: await get_tree().process_frame
		var F := []; var t0 := Time.get_ticks_usec(); var w0: int = boss._busy()
		for i in 16: await get_tree().process_frame; var t1 := Time.get_ticks_usec(); F.append([(t1 - t0) * 0.001, RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp) * Chip.ghz(clock) / 1.6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]); t0 = t1
		var mid := func(i: int) -> float: var v := F.map(func(x: Array) -> float: return x[i]); v.sort(); return v[8]
		T[k % 2].append([mid.call(0), mid.call(1), mid.call(2), (boss._busy() - w0) * 0.000001 / 16.0, float(mid.call(3))]); k += 1
	if back.is_valid(): back.call()
	var n_: int = mini(T[0].size() - 1, T[1].size()); print("STRESS FLIP %s on %s, %d turns. What it is like without, against with:" % [w, g.arena.cfg.id, n_])
	for i in 5:
		var d := []; var a := 0.0; for j in n_: d.append(T[1][j][i] - (T[0][j][i] + T[0][j + 1][i]) * 0.5); a += T[0][j][i] / n_ # against the turns before and after
		d.sort(); var D := d.slice(int(n_ * 0.1), n_ - int(n_ * 0.1)); var av := 0.0; for x: float in D: av += x / D.size()
		var q := 0.0; for x: float in D: q += (x - av) * (x - av)
		print("STRESS FLIP    %-34s %7.2f  %+.2f  give or take %.2f" % [["whole frame, ms", "graphics, ms", "graphics at 1.6 GHz, ms", "main thread at work, ms", "draws"][i], a, av, 2.0 * sqrt(q / maxi(1, D.size() - 1) / D.size())])

func go() -> void:
	if boss.opt.flip != "": await _flip(str(boss.opt.flip)); get_tree().quit(); return
	var want := int(boss.opt.moments); var only: PackedStringArray = str(boss.opt.only).split(",", false)
	while n < want:
		await get_tree().process_frame; g = m.game
		if g == null or g.state != "live" or g.arena == null or boss.t < 5.0 + n * 5.0 or not g.player.alive: continue
		if boss.opt.spin:
			get_tree().paused = true; await _spins(); get_tree().paused = false; n += 1; continue
		if boss.opt.same != "":
			get_tree().paused = true; await _same(str(boss.opt.same)); get_tree().paused = false; n += 1; continue
		if "panes" in only: m.hud.process_mode = PROCESS_MODE_DISABLED # or it puts its panes back at once
		get_tree().paused = true; var base := await _cost(); var cpu0: float = base[2]; draws += base[3]
		for w: String in (WHAT if only.find("panes") < 0 else m.hud._panes.keys().map(func(k: String) -> String: return "pane " + k) + ["pane (own)", "the chart", "the read-outs"]):
			if only.size() and not w in only and not "panes" in only: continue
			var back := _off(w); var c := await _cost(); back.call(); var b2 := await _cost(); var was: Array = [(base[0] + b2[0]) * 0.5, (base[1] + b2[1]) * 0.5]; base = b2
			sum.get_or_add(w, []).append(was[0] - c[0]); var s2: Array = cheap.get_or_add(w, [0.0, 0]); s2[0] += (cpu0 + b2[2]) * 0.5 - c[2]; s2[1] += b2[3] - c[3]; cpu0 = b2[2]
		sum.get_or_add("", []).append(base[0]); sum.get_or_add("frame", []).append(base[1]); sum.get_or_add("cpu", []).append(base[2]); n += 1
		print("STILL %d at t=%.0f: %.2f ms (frame %.2f)  at %s, %d robots in front" % [n, boss.t, base[0], base[1], g.player.global_position.round(), _seen()]); get_tree().paused = false; m.hud.process_mode = PROCESS_MODE_INHERIT
	if boss.opt.same != "": get_tree().quit(); return
	if boss.opt.spin:
		for k: String in sum:
			var v: Array = sum[k]; var av := func(i: int) -> float: return v.reduce(func(q: float, x: Array) -> float: return q + x[i], 0.0) / v.size()
			print("STRESS SPIN %-14s graphics %.2f ms at %.0f MHz, frame %.2f, drawing %.2f" % [k, av.call(0), av.call(3) * 1000.0, av.call(1), av.call(2)])
		get_tree().quit(); return
	var mean := func(k: String) -> float: return sum[k].reduce(func(a: float, x: float) -> float: return a + x, 0.0) / sum[k].size()
	print("STRESS STILL %s: %.2f ms on the graphics card at 1.6 GHz, frame %.2f, main thread %.2f, %d draws" % [g.arena.cfg.id, mean.call(""), mean.call("frame"), mean.call("cpu"), draws / n])
	print("STRESS STILL    %-26s graphics  processor  draws" % "what it costs")
	var K: Array = sum.keys().filter(func(k: String) -> bool: return not k in ["", "frame", "cpu"]); K.sort_custom(func(a: String, b: String) -> bool: return mean.call(a) > mean.call(b))
	for k: String in K: print("STRESS STILL    %-26s %6.2f    %6.2f   %5d     %s" % [k, mean.call(k), cheap[k][0] / n, cheap[k][1] / n, " ".join(sum[k].map(func(x: float) -> String: return "%.1f" % x))])
	get_tree().quit()

func _seen() -> int:
	var c := get_viewport().get_camera_3d(); return g.robots.filter(func(r: Robot) -> bool: return r != g.player and r.alive and c.is_position_in_frustum(r.chest())).size()

func _cost() -> Array: # [graphics ms at 1.6 GHz, whole frame ms at 1.6 GHz, processor ms]
	for k in 7: await get_tree().process_frame
	var a := 0.0; var f := 0.0; var c := 0.0; var t0 := Time.get_ticks_usec(); var w0: int = boss._busy()
	for k in int(COUNT):
		await get_tree().process_frame; var z := Chip.ghz(clock) / 1.6 / COUNT; var t1 := Time.get_ticks_usec()
		a += RenderingServer.viewport_get_measured_render_time_gpu(vp) * z; f += (t1 - t0) * 0.001 * z; c += RenderingServer.viewport_get_measured_render_time_cpu(vp) / COUNT; t0 = t1
	c = (boss._busy() - w0) * 0.000001 / COUNT # the main thread's own time on the processor: all of the drawing, not only what the engine's counter sees
	return [a, f, c, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]

func _same(w: String) -> void:
	m.layer.visible = false; var was := Engine.time_scale; Engine.time_scale = 0.0; var a := await _shot(); var b := await _shot(); var back := _off(w); var c := await _shot(); back.call(); var d := await _shot(); Engine.time_scale = was; m.layer.visible = true
	var r0 := _unlike(a, b); var r := _unlike(a, c); var r1 := _unlike(a, d)
	print("STRESS SAME %s at t=%.0f %s: alike %d, with and without %d dots of %d differ (by at most %d of 255, %d by more than 8), and back again %d" % [w, boss.t, g.player.global_position.round(), r0[0], r[0], a.get_width() * a.get_height(), r[1], r[2], r1[0]])
	if boss.opt.rows != "": a.save_png("%s-%d-a.png" % [boss.opt.rows, n]); c.save_png("%s-%d-b.png" % [boss.opt.rows, n])
func _shot() -> Image:
	for k in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); return i
func _unlike(a: Image, b: Image) -> Array:
	var A := a.get_data(); var B := b.get_data(); if A == B: return [0, 0, 0]
	var n_ := 0; var most := 0; var big := 0
	for i in range(0, A.size(), 3):
		var d := maxi(absi(A[i] - B[i]), maxi(absi(A[i + 1] - B[i + 1]), absi(A[i + 2] - B[i + 2]))); if d > 0: n_ += 1; most = maxi(most, d); big += int(d > 8)
	return [n_, most, big]

func _plain() -> ShaderMaterial: # a layer that is only laid over the picture
	var x := ShaderMaterial.new(); x.shader = Shader.new(); x.shader.code = "shader_type canvas_item; render_mode unshaded, blend_premul_alpha; uniform sampler2D s : hint_screen_texture, filter_nearest; void fragment() { COLOR = textureLod(s, SCREEN_UV, 0.0); }"; return x
func _hide(L: Array) -> Callable:
	L = L.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.visible)
	for x: Variant in L: x.visible = false
	return func() -> void:
		for x: Variant in L: x.visible = true
func _swap(o: Object, k: String, v: Variant) -> Callable:
	var was: Variant = o.get(k); o.set(k, v); return func() -> void: o.set(k, was)
func _off(w: String) -> Callable:
	var A := g.arena; var e: Environment = A.find_children("*", "WorldEnvironment", true, false)[0].environment; var others := g.robots.filter(func(r: Robot) -> bool: return r != g.player)
	if w == "the chart": return _hide([m.hud.chart])
	if w == "pane (own)": RenderingServer.canvas_item_clear(m.hud.get_canvas_item()); return func() -> void: m.hud.queue_redraw()
	if w.begins_with("pane "): return _hide([m.hud._panes[w.trim_prefix("pane ")]])
	match w:
		"the read-outs": return _hide([m.hud])
		"the glass over them": return _swap(m.glass, "material", _plain())
		"lights in the visor": return _hide([m.rim])
		"the picture filter": return _hide([m.feed])
		"all layers on top": return _hide([m.layer])
		"other robots": return _hide(others)
		"their shadows only":
			var L := []; for r: Robot in others: L.append_array(r.find_children("*", "GeometryInstance3D", true, false).filter(func(x: GeometryInstance3D) -> bool: return x.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON))
			for x: GeometryInstance3D in L: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			return func() -> void:
				for x: GeometryInstance3D in L: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		"my own arms and gun": return _hide([g.player])
		"pickups": return _hide(g.pickups.map(func(q: Dictionary) -> Node: return q.node))
		"effects": return _hide([g.fx])
		"marks on the walls": return _hide(g.find_children("*", "Decal", true, false))
		"crates and lines": return _hide(A.get_children().filter(func(x: Node) -> bool: return x is AssemblyLine or x is Overhead))
		"smoothing": get_tree().physics_interpolation = false; return func() -> void: get_tree().physics_interpolation = true
		"occlusion": return _swap(get_viewport(), "use_occlusion_culling", false)
		"lamps": return _hide(g.find_children("*", "OmniLight3D", true, false) + g.find_children("*", "SpotLight3D", true, false))
		"sun shadows": return _swap(A.sun, "shadow_enabled", false)
		"gravity places": # the loose stones, their shadows and the dust (src/lull.gd)
			var l: Node3D = A.get("lull"); l.visible = false; l.process_mode = Node.PROCESS_MODE_DISABLED; return func() -> void: l.visible = true; l.process_mode = Node.PROCESS_MODE_INHERIT
		"the arena": return _hide(A.find_children("*", "GeometryInstance3D", true, false))
		"soft edges": return _swap(get_viewport(), "msaa_3d", 0)
		"glow": return _swap(e, "glow_enabled", false)
		"ssao": return _swap(e, "ssao_enabled", false)
		"mist": return _swap(e, "volumetric_fog_enabled", false)
		"distance haze": return _swap(e, "fog_enabled", false)
		"reflections": return _swap(e, "ssr_enabled", false)
		"all light": return _swap(get_viewport(), "debug_draw", Viewport.DEBUG_DRAW_UNSHADED)
		"everything": return _hide(g.find_children("*", "GeometryInstance3D", true, false))
	return func() -> void: pass

