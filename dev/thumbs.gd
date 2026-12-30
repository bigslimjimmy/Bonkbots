extends SceneTree
## The pictures in the menu's tables, photographed from the models themselves: tool/gs.sh 1280x800 dev/thumbs.gd [-- anthro]
## -> tex/thumb_anthro.res and tex/thumb_xeno.res, laid out by Menu.thumb(). Run again when a model or its colours change.
const PART := Vector2i(160, 170); const GUN := Vector2i(400, 100); const SMALL := Vector2i(100, 88)
## How long each gun is drawn, of 190: true to life the pistols would be specks.
const LONG := {"anthro": [152, 170, 187, 176, 108, 64, 80, 66], "xeno": [142, 154, 190, 176, 100, 66, 86, 72]}
var vp: SubViewport; var w: Node3D; var c: Camera3D; var M: GDScript; var D: GDScript; var Mn: GDScript; var at: Image
const Look := preload("res://dev/look.gd")
func _initialize() -> void: go.call_deferred()
func snap() -> Image:
	for k in 5: await process_frame
	return vp.get_texture().get_image()
## Cut out, made to fit, inked round the edge, and put in its place.
var last := [] # how the last picture was cut and moved
func put(im: Image, cell: Rect2i, room: Vector2i, low := false) -> void:
	im.convert(Image.FORMAT_RGBA8); var u := im.get_used_rect(); if u.size.x < 2: print("EMPTY ", cell); return
	im = im.get_region(u); var k := minf(float(room.x) / u.size.x, float(room.y) / u.size.y); im.resize(maxi(1, int(u.size.x * k)), maxi(1, int(u.size.y * k)), Image.INTERPOLATE_LANCZOS)
	var o := cell.position + Vector2i((cell.size.x - im.get_width()) / 2, (cell.size.y - im.get_height()) - (0 if low else (cell.size.y - im.get_height()) / 2)); var W := cell.size.x; var H := cell.size.y; var a := PackedFloat32Array(); a.resize(W * H); var px := Image.create(W, H, false, Image.FORMAT_RGBA8); px.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), o - cell.position)
	last = [Vector2(u.position), k, Vector2(o - cell.position), Vector2(cell.size)]
	for y in H: for x in W: a[y * W + x] = px.get_pixel(x, y).a
	for y in H:
		for x in W:
			var p := px.get_pixel(x, y); var e := p.a
			for d: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(0, 1, 1), Vector3(0, -1, 1), Vector3(2, 0, 0.85), Vector3(-2, 0, 0.85), Vector3(0, 2, 0.85), Vector3(0, -2, 0.85), Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, -1, 1), Vector3(-1, -1, 1)]:
				var X := x + int(d.x); var Y := y + int(d.y); if X >= 0 and Y >= 0 and X < W and Y < H: e = maxf(e, a[Y * W + X] * d.z)
			if e > 0.004: at.set_pixel(cell.position.x + x, cell.position.y + y, Color(lerpf(0.015, p.r, p.a), lerpf(0.02, p.g, p.a), lerpf(0.03, p.b, p.a), e))
func eye(from: Vector3, to: Vector3, fov: float) -> void: c.projection = Camera3D.PROJECTION_PERSPECTIVE; c.fov = fov; c.position = from; c.look_at(to)
func rig(kind: String, set_: String) -> Node3D:
	var r: Node3D = load("res://src/rig.gd").new(); w.add_child(r); r.clean = true; r.build(Look.full("%s:%s" % [kind, set_])); r.calm = 1.0; r.hold("rifle", {}, {make = kind}); for k in 8: r.animate(0.1, Vector3.ZERO, true, 0.0, false, 0.0)
	r.gun.visible = false; return r
func only(r: Node3D, keep: Array) -> void:
	for m: MeshInstance3D in r.meshes: m.layers = 1 if m in keep else 2
	for g in r.head.get_children(): if g is MeshInstance3D: g.layers = r.head.layers
func go() -> void:
	M = load("res://src/models.gd"); D = load("res://src/defs.gd"); Mn = load("res://src/menu.gd"); vp = SubViewport.new(); vp.size = Vector2i(1200, 1000); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_8X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); w = Node3D.new(); vp.add_child(w)
	var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("aeb8c0"); pm.sky_horizon_color = Color("f2f4f6"); pm.ground_horizon_color = Color("8c98a0"); pm.ground_bottom_color = Color("3a4650"); sk.sky_material = pm; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.sky = sk
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.85; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 3.0; e.ssao_enabled = true; e.ssao_radius = 0.12; e.ssao_intensity = 3.0
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-44, 152, 0); s.light_energy = 2.1; s.light_color = Color("fff4e4"); s.shadow_enabled = true; s.directional_shadow_max_distance = 6.0; w.add_child(s); var r2 := DirectionalLight3D.new(); r2.rotation_degrees = Vector3(-16, -50, 0); r2.light_color = Color("a8e0ff"); r2.light_energy = 0.7; w.add_child(r2)
	c = Camera3D.new(); c.cull_mask = 1; c.near = 0.02; w.add_child(c); var only_kind := OS.get_cmdline_user_args()
	for kind: String in ["anthro", "xeno"]:
		if only_kind.size() and not kind in only_kind: continue
		at = Image.create(800, 1268, false, Image.FORMAT_RGBA8); var X := kind == "xeno"
		for j in M.SETS.size():
			var set_: String = M.SETS[j]; var r := rig(kind, set_); r.rotation.y = -0.62; r.position = Vector3.ZERO; var B: Basis = r.global_basis; var R: Dictionary = r.R
			# the head, on its shoulders
			only(r, [r.head, r.stem, r.torso] if r.stem else [r.head, r.torso]); await process_frame; var h: Vector3 = r.head.global_position + Vector3(0, 0.10, 0)
			if X: h += B * Vector3(0, -0.02, 0.10)
			var d := 0.30 if not X else 0.36; eye(h + Vector3(0, 0.10, -2.4), h + Vector3(0, -0.02, 0), rad_to_deg(2.0 * atan(d * 0.5 / 2.4)) * 1.36); var im: Image = await snap(); im.convert(Image.FORMAT_RGBA8)
			for y in range(780, 1000): for x in 1200: var p := im.get_pixel(x, y); p.a *= clampf((1000.0 - y) / 200.0, 0.0, 1.0); im.set_pixel(x, y, p)
			put(im, Rect2i(Vector2i(j * PART.x, 0), PART), PART - Vector2i(6, 6), true)
			# the torso, empty shoulder towards us
			only(r, [r.torso]); r.rotation.y = -0.50; var t: Vector3 = r.torso.global_position + Vector3(0, 0.26, 0); eye(t + Vector3(0, 0.75, -2.6), t, 22.0); im = await snap(); im.convert(Image.FORMAT_RGBA8); var ur := im.get_used_rect(); var low := ur.position.y + int(ur.size.y * (0.80 if not X else 0.84)); im.fill_rect(Rect2i(0, low, 1200, 1000 - low), Color(0, 0, 0, 0)); put(im, Rect2i(Vector2i(j * PART.x, PART.y), PART), PART - Vector2i(20, 10))
			# one arm, bent
			var q_ := 0 if X else 1; var u: Node3D = r.arms[q_][0]; var l: Node3D = r.arms[q_][1]; only(r, [u, l]); r.rotation.y = 1.30 if not X else -1.30
			r.aim.rotation = Vector3.ZERO; r.torso.rotation = Vector3.ZERO; r.hips.rotation = Vector3.ZERO; u.rotation = Vector3(-0.12, 0, 0); l.rotation = Vector3(1.18 if not X else 1.05, 0, 0); await process_frame; var a: Vector3 = l.global_position; eye(a + Vector3(0, 0.35, -2.6), a, 26.0); put(await snap(), Rect2i(Vector2i(j * PART.x, PART.y * 2), PART), PART - Vector2i(16, 14))
			# hips and legs
			r.rotation.y = -0.20 if not X else -0.55; var L := [r.pelvis]; for q in 2: L += r.legs[q]; if q < r.hocks.size(): L.append(r.hocks[q])
			only(r, L); eye(Vector3(0, 0.75, -4.2), Vector3(0, 0.5, 0), 20.0); put(await snap(), Rect2i(Vector2i(j * PART.x, PART.y * 3), PART), PART - Vector2i(10, 10)); r.free()
		var i := 0
		for id: String in Mn.GUNS:
			var r := MeshInstance3D.new(); w.add_child(r); var key: String = M.key(id, kind); r.mesh = M.gun(key); M.skin(r, D.SKINS[kind].factory); M.fit(r, key, "scope" if id == "sniper" else "iron", true); r.position = Vector3(0, 0, 0); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 1.12; c.position = Vector3(2.0, 0.42, -0.10); c.look_at(Vector3(0, 0, -0.10))
			var z: float = LONG[kind][i] / 190.0; put(await snap(), Rect2i(Vector2i(i % 2 * GUN.x, PART.y * 4 + i / 2 * GUN.y), GUN), Vector2i(int((GUN.x - 12) * z), GUN.y - 6)); r.free(); i += 1
		i = 0
		for id: String in D.ARMS: # hammer and sword, the head to the left as the muzzles are
			var r := MeshInstance3D.new(); w.add_child(r); var key: String = M.key(id, kind); r.mesh = M.gun(key); M.skin(r, D.SKINS[kind].factory); M.fit(r, key, "", false); var b: AABB = r.mesh.get_aabb()
			for q: Node in (r.get_node("lit").get_children() if r.has_node("lit") else []):
				if q is MeshInstance3D and not q.mesh.resource_path.contains("_air"): b = b.merge(q.mesh.get_aabb())
				elif q is MeshInstance3D: q.visible = false
			var mid := b.position.z + b.size.z * 0.5
			c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = b.size.z / 1.08; c.position = Vector3(2.0, 0.42, mid); c.look_at(Vector3(0, 0, mid)); put(await snap(), Rect2i(Vector2i(i * GUN.x, PART.y * 4 + GUN.y * 4 + 88), GUN), GUN - Vector2i(12, 6)); r.free(); i += 1
		i = 0; var marks := {}
		for id: String in Mn.SMALLS:
			var m: MeshInstance3D; var cell := Rect2i(Vector2i(i * SMALL.x, PART.y * 4 + GUN.y * 4), SMALL)
			s.rotation_degrees = Vector3(-46, 30, 0); var mid := Vector3.INF
			if id in ["explosive", "stun"]: s.rotation_degrees = Vector3(-44, 152, 0); m = MeshInstance3D.new(); w.add_child(m); m.mesh = M.grenade(kind, id); M.skin(m, D.SKINS[kind].factory); m.set_instance_shader_parameter("finish", 1.2 if X else 0.7); m.rotation = Vector3(0.1, 0.5, -0.35); eye(Vector3(0, 0.12, -1.0), Vector3.ZERO, 16.0)
			else:
				m = MeshInstance3D.new(); w.add_child(m); var key: String = M.key("pistol" if id == "notch" else ("sniper" if X and id == "scope" else "rifle"), kind); M.skin(m, D.SKINS[kind].factory); M.fit(m, key, "iron" if id == "notch" else id, true); var G: Array = M.GUNS[key].mount; var z: float = G[1] if id in ["iron", "notch"] else G[3]; if id in ["iron", "notch"] and not X: m.get_node("sight1").position.z = z - 0.10
				var y: float = M.eye(key, "iron" if id == "notch" else id); mid = Vector3(0, y, z); eye(Vector3(0, y + (0.10 if id != "notch" else 0.055), z + 0.62), Vector3(0, y - 0.012, z), 14.0)
			var im: Image = await snap(); im.convert(Image.FORMAT_RGBA8); if X and mid != Vector3.INF and id != "notch": var cut := int(c.unproject_position(mid + Vector3(0, -0.0475, 0)).y); im.fill_rect(Rect2i(0, cut, 1200, 1000 - cut), Color(0, 0, 0, 0))
			put(im, cell, SMALL - Vector2i(8, 6)); if mid != Vector3.INF: marks[id] = ((c.unproject_position(mid) - last[0]) * last[1] + last[2]) / last[3]
			m.free(); i += 1
		s.rotation_degrees = Vector3(-44, 152, 0)
		at.save_png("user://thumb_%s.png" % kind); var tx := PortableCompressedTexture2D.new(); tx.keep_compressed_buffer = true; tx.create_from_image(at, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS); tx.set_meta("marks", marks); print("THUMBS ", kind, " ", ResourceSaver.save(tx, "res://tex/thumb_%s.res" % kind), " ", ProjectSettings.globalize_path("user://thumb_%s.png" % kind))
	quit()
