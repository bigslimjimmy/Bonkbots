extends SceneTree
## Dev only: the arena with a hole in it, sawn in half, like the sketch it was made from.
## tool/gs.sh 1000x1400 dev/cutaway.gd map=11 out=FILE [z=4] [cam="x,y,z,tx,ty,fov"] [flat=1] [bots=0] [arrows=0]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "11", out = "cut.png", z = "4", cam = "0,15,66,0,13.5,34", flat = "0", bots = "1", arrows = "1"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1]); var C: RefCounted = A.city; var cut := float(a.z); var top: float = C.R * C.T
	for n: Node in A._solid.get_children() + A.get_children():
		if not n is MeshInstance3D or n.mesh == null: continue
		var mid: Vector3 = n.global_transform * n.mesh.get_aabb().get_center(); var big: float = n.mesh.get_aabb().size.length()
		if big > 60.0: n.visible = n.visible and (big < 1500.0 or float(str(a.cam).split(",")[1]) < top); continue
		if mid.z > (cut + 0.02 if mid.y < top - 0.6 else cut + 4.4): n.visible = false
	var fill := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var row := int(floorf(cut / 4.0 + C.H * 0.5)) - 1
	var rect := func(x0: float, y0: float, x1: float, y1: float) -> void:
		for q: Vector2 in [Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1), Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y0)]: st.add_vertex(Vector3(q.x, q.y, cut + 0.03))
	var half: float = C.W * 2.0; rect.call(-900.0, -200.0, 900.0, 0.0); rect.call(-900.0, 0.0, -half, top - 0.03); rect.call(half, 0.0, 900.0, top - 0.03)
	for l in C.R: for x in C.W: if C.rock[l][C.ix(Vector2i(x, row))] == 1: rect.call(x * 4.0 - half, l * C.T, x * 4.0 - half + 4.0, minf((l + 1) * C.T, top - 0.03))
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("cfc7c3"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_fog = true; fill.mesh = st.commit(); fill.material_override = m; fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(fill)
	if a.arrows == "1":
		var ink := StandardMaterial3D.new(); ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ink.albedo_color = Color("2a2a30"); ink.disable_fog = true; ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		for r: Array in [[Vector2(-1.9, 2.4), Vector2(-2.3, 3.4), Vector2(-3.1, 3.8)], [Vector2(-3.0, 4.6), Vector2(-1.4, 6.2), Vector2(0.7, 6.5)], [Vector2(2.6, 7.0), Vector2(2.4, 8.0), Vector2(3.1, 8.7)], [Vector2(2.7, 10.1), Vector2(0.6, 11.5), Vector2(-1.3, 11.1)], [Vector2(-2.6, 11.7), Vector2(-2.0, 13.1), Vector2(-0.8, 13.7)], [Vector2(0.4, 14.6), Vector2(1.7, 20.2), Vector2(5.4, 19.4)]]:
			var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var pts := []
			for i in 25: var t := i / 24.0; pts.append((r[0] as Vector2).lerp(r[1], t).lerp((r[1] as Vector2).lerp(r[2], t), t))
			var end := func(p: Vector2, d: Vector2, w: float) -> Array: var n := d.normalized().orthogonal() * w; return [p + n, p - n]
			var stroke := func(p: Vector2, q: Vector2, w: float) -> void:
				var e: Array = end.call(p, q - p, w); var f: Array = end.call(q, q - p, w); for v: Vector2 in [e[0], e[1], f[1], e[0], f[1], f[0]]: s.add_vertex(Vector3(v.x, v.y, cut + 0.4))
			for i in 24: stroke.call(pts[i], pts[i + 1] + (pts[i + 1] - pts[i]) * 0.1, 0.055)
			var d: Vector2 = (pts[24] - pts[21]).normalized(); for an: float in [2.55, -2.55]: stroke.call(pts[24], pts[24] + d.rotated(an) * 0.75, 0.055)
			var mi := MeshInstance3D.new(); mi.mesh = s.commit(); mi.material_override = ink; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
	if a.bots == "1":
		var Look: GDScript = load("res://dev/look.gd")
		for q: Array in [["anthro:scout", Vector3(-1.9, 0.0, 2.6), 0.35], ["xeno:base", Vector3(3.0, 4.5, 2.6), 0.5]]:
			var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = true; root.add_child(rig); var k := String(q[0]).get_slice(":", 0); rig.build(Look.full(q[0], "works")); rig.hold("rifle", D.SKINS[k]["factory"], {make = k, sight = D.sight("rifle", "dot")}); rig.calm = 1.0; rig.position = q[1]; rig.rotation.y = PI + q[2]
			for i in 8: rig.animate(0.1, Vector3.ZERO, true, 0.0, false, 0.0)
	var c := Camera3D.new(); c.far = 1600.0; root.add_child(c); c.make_current(); root.msaa_3d = Viewport.MSAA_4X; root.use_occlusion_culling = false; for n in A.get_children(): if n is WorldEnvironment: n.environment.fog_density *= 0.25
	var f := str(a.cam).split_floats(",")
	c.position = Vector3(f[0], f[1], f[2]); c.look_at(Vector3(f[3], f[4], 0)); c.fov = f[5]
	if a.flat == "1": c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = f[5]
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a.out); print("CUT ", a.out); quit()
