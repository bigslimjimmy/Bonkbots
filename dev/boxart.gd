extends SceneTree
## Dev only: covers painted by hand, near enough, the way boxes of video games looked in the late seventies: several scenes in one picture, gouache in layers
## from the broad brush to the fine one, on a box of one plain colour.  First tool/gs.sh dev/cutouts.gd (the models) and dev/view.gd (vista_00, vista_01).
## IN=<folder> OUT=<folder> [SHOT=box,wide,hero] [RAW=1: the sketch, unpainted] tool/gs.sh 640x400 dev/boxart.gd      The name goes on in dev/keyart.sh
const TEAL := Color("0f3d4a"); const CREAM := Color("f6e7c4")
const STRIPES := ["fbe9bd", "f9c23c", "f0812a", "d9402f", "a82a63", "5b2a78"]
## paper: where there is paint, [side it stops at, how far in]. photos: [file, part of it, where to, how strongly it is recoloured, soft edges l t r b]. figs: [model, middle, height, mirrored, fades out from, to (parts of its height)].
const SHOTS := {
	"box": {size = Vector2i(1200, 1800), top = 300.0, left = -999.0, zoom = 1.0, focus = Vector2(640, 1090), disc = [Vector2(600, 800), 520.0],
		trail = [Vector2(806, 1262), Vector2(770, 1060), Vector2(930, 900), Vector2(1078, 1040), 220.0], blast = [Vector2(806, 1240), 118.0, -78.0],
		photos = [["vista_00", Rect2(960, 120, 1400, 960), Rect2(-60, 1000, 1330, 850), 0.42, [0.0, 0.56, 0.0, 0.0]]],
		figs = [["xeno", Vector2(850, 690), 960.0, false, 0.50, 0.80], ["anthro", Vector2(330, 780), 1120.0, false, 0.52, 0.80], ["proto", Vector2(1052, 1580), 430.0, false, 9.0, 9.0], ["duel", Vector2(540, 1215), 1340.0, false, 9.0, 9.0], ["head", Vector2(1078, 1052), 350.0, false, 9.0, 9.0]]},
	"wide": {size = Vector2i(1840, 860), top = 262.0, left = -999.0, zoom = 0.9, focus = Vector2(920, 600), disc = [Vector2(900, 640), 400.0],
		trail = [Vector2(1075, 492), Vector2(1050, 330), Vector2(1140, 270), Vector2(1262, 372), 150.0], blast = [Vector2(1075, 484), 80.0, -72.0],
		photos = [["vista_00", Rect2(300, 330, 2260, 700), Rect2(-20, 440, 1880, 460), 0.42, [0.0, 0.50, 0.0, 0.0]]],
		figs = [["anthro", Vector2(330, 640), 1000.0, true, 0.60, 0.90], ["xeno", Vector2(1545, 620), 900.0, false, 0.62, 0.92], ["duel", Vector2(900, 470), 880.0, false, 9.0, 9.0], ["head", Vector2(1262, 380), 235.0, false, 9.0, 9.0]]},
	"hero": {size = Vector2i(3840, 1240), top = -999.0, left = 640.0, slant = 1500.0, zoom = 1.25, focus = Vector2(2560, 800), disc = [Vector2(2500, 620), 640.0],
		trail = [Vector2(2844, 540), Vector2(2790, 280), Vector2(2950, 130), Vector2(3150, 300), 250.0], blast = [Vector2(2844, 524), 135.0, -72.0],
		photos = [["vista_00", Rect2(100, 330, 2460, 760), Rect2(900, 480, 2960, 800), 0.42, [0.0, 0.50, 0.0, 0.0]]],
		figs = [["anthro", Vector2(1610, 590), 1330.0, true, 0.52, 0.80], ["xeno", Vector2(3480, 730), 1300.0, false, 0.62, 0.92], ["duel", Vector2(2550, 500), 1480.0, false, 9.0, 9.0], ["head", Vector2(3150, 312), 400.0, false, 9.0, 9.0]]},
}
var S: Dictionary; var w := 0; var h := 0; var R := RandomNumberGenerator.new(); var nz := FastNoiseLite.new()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func _initialize() -> void: go.call_deferred()
func go() -> void:
	nz.seed = 7; nz.frequency = 0.006; nz.fractal_octaves = 3
	for n: String in env("SHOT", ",".join(PackedStringArray(SHOTS.keys()))).split(","):
		S = SHOTS[n]; w = S.size.x; h = S.size.y; R.seed = 11; var t := Time.get_ticks_msec(); var raw := await sketch(true); var body := await sketch(false)
		if env("RAW", "") != "": raw.save_png("%s/raw_%s.png" % [env("OUT", "."), n]); continue
		var im := await paint(raw, body); im.save_png("%s/art_%s.png" % [env("OUT", "."), n]); print("BOXART ", n, " ", im.get_size(), " ", Time.get_ticks_msec() - t, " ms")
	quit()

# ---------------------------------------------------------------- the sketch: what goes where
class Sheet extends Node2D:
	var how: Callable
	func _draw() -> void: how.call(self)
func shader(code: String, p := {}) -> ShaderMaterial:
	var s := Shader.new(); s.code = "shader_type canvas_item;\n" + code; var m := ShaderMaterial.new(); m.shader = s
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m
func pic(n: String) -> Texture2D: var im := Image.load_from_file("%s/%s.png" % [env("IN", "."), n]); im.convert(Image.FORMAT_RGBA8); im.fix_alpha_edges(); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func stage(clear: bool, size: Vector2i) -> SubViewport: var v := SubViewport.new(); v.size = size; v.transparent_bg = clear; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_2d = Viewport.MSAA_4X; root.add_child(v); return v
func shot(v: SubViewport) -> Image:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); v.free(); return im
func sketch(all: bool) -> Image: # all: everything. else: the robots alone, so that the painter knows where to take care
	var v := stage(not all, S.size)
	if all: var bg := Sheet.new(); bg.how = ground; v.add_child(bg)
	var sd := Sheet.new(); sd.how = sun; v.add_child(sd)
	if all: for q: Array in S.photos: v.add_child(photo(q))
	var sw := Sheet.new(); sw.how = swing; v.add_child(sw)
	if not all: sd.material = shader("void fragment(){ COLOR.a = 0.36; }"); sw.material = shader("void fragment(){ COLOR.a = 0.40; }")
	for q: Array in S.figs:
		var s := Sprite2D.new(); s.texture = pic("cut_" + q[0]); s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; s.position = q[1]; s.scale = Vector2.ONE * float(q[2]) / s.texture.get_height(); s.flip_h = q[3]; s.rotation_degrees = q[6] if q.size() > 6 else 0.0; v.add_child(s)
		s.material = shader("uniform float a; uniform float b; void fragment(){ vec4 c = texture(TEXTURE, UV); float l = dot(c.rgb, vec3(.3,.59,.11)); c.rgb = mix(vec3(l), c.rgb, 1.35); c.rgb = pow(max(c.rgb, 0.0), vec3(0.86)) * 1.10; c.a *= 1.0 - smoothstep(a, b, UV.y + 0.05 * sin(UV.x * 23.0)); COLOR = c; }", {a = q[4], b = q[5]})
	if S.has("blast"): var fx := Sheet.new(); fx.how = blast; fx.material = null if all else sw.material; v.add_child(fx)
	return await shot(v)
func photo(q: Array) -> Node: # a place out of the game in the colours of a sunset poster: violet in the shade, then red, orange and cream
	var t := TextureRect.new(); var a := AtlasTexture.new(); var p := pic(q[0]); a.atlas = p; a.region = q[1]; t.texture = a; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.position = q[2].position; t.size = q[2].size; var r: Rect2 = Rect2(q[1].position / p.get_size(), q[1].size / p.get_size())
	t.material = shader("uniform float k; uniform vec4 e; uniform vec4 r; void fragment(){ vec4 c = mix(textureLod(TEXTURE, UV, 0.6), textureLod(TEXTURE, UV, 2.4), 0.45); vec2 u = (UV - r.xy) / r.zw; float l = smoothstep(0.10, 0.86, dot(c.rgb, vec3(.3,.59,.11))); vec3 g = mix(vec3(.20,.09,.30), vec3(.72,.16,.30), smoothstep(0.0,.35,l)); g = mix(g, vec3(.95,.50,.17), smoothstep(.30,.62,l)); g = mix(g, vec3(1.0,.90,.66), smoothstep(.62,.95,l)); vec3 o = mix(vec3(dot(c.rgb, vec3(.33))), c.rgb, 2.1); c.rgb = mix(clamp(o, 0.0, 1.0), g, k); c.rgb = mix(c.rgb, c.rgb * vec3(.56, .36, .60), 0.9 * smoothstep(0.50, 0.95, u.y)); float n = 0.06 * sin(u.x * 19.0) + 0.04 * sin(u.x * 47.0 + 2.0); c.a = (e.x > 0.0 ? smoothstep(0.0, e.x, u.x) : 1.0) * (e.y > 0.0 ? smoothstep(0.0, e.y, u.y + n) : 1.0) * (e.z > 0.0 ? smoothstep(0.0, e.z, 1.0 - u.x) : 1.0) * (e.w > 0.0 ? smoothstep(0.0, e.w, 1.0 - u.y) : 1.0); COLOR = c; }", {k = q[3], e = Vector4(q[4][0], q[4][1], q[4][2], q[4][3]), r = Vector4(r.position.x, r.position.y, r.size.x, r.size.y)}); return t
func ground(c: Node2D) -> void:
	var f: Vector2 = S.focus; var top := maxf(S.top, 0.0)
	for i in 60: var k := i / 59.0; var col := Color("2f8fa0").lerp(Color("f2a03a"), smoothstep(0.0, 0.42, k)).lerp(Color("c8386a"), smoothstep(0.40, 0.75, k)).lerp(Color("5a2670"), smoothstep(0.75, 1.0, k)); c.draw_rect(Rect2(0, top - 60 + (h - top + 60) * k, w, (h - top + 60) / 59.0 + 2.0), col)
	for i in 40: # light bursting out from behind it all
		var a := i * TAU / 40.0 + nz.get_noise_1d(i * 90.0); var b := a + TAU / 40.0 * R.randf_range(0.25, 0.6); var far := float(w + h); c.draw_colored_polygon(PackedVector2Array([f, f + Vector2.from_angle(a) * far, f + Vector2.from_angle(b) * far]), Color([Color("ffd98a"), Color("f06a3c"), Color("7fd0c8")][i % 3], 0.20))
func sun(c: Node2D) -> void:
	var d: Array = S.disc
	for i in 40: var k := i / 39.0; c.draw_circle(d[0] - Vector2(0.10, 0.12) * d[1] * k, d[1] * (1.0 - k * 0.96), Color("e2502c").lerp(Color("f9b23e"), smoothstep(0.0, 0.5, k)).lerp(Color("fff0c0"), smoothstep(0.45, 1.0, k)), true, -1.0, true)
	for i in 5: ring(c, d[0] + Vector2(0, 20), d[1] * (1.28 + i * 0.075), 0.30, -0.42, 9.0 if i % 2 else 17.0, Color(CREAM, 0.85) if i != 2 else Color("f0812a"))
func ring(c: Node2D, m: Vector2, r: float, flat_: float, tilt: float, wide: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 121: p.append(m + (Vector2.from_angle(i * TAU / 120.0) * Vector2(r, r * flat_)).rotated(tilt))
	c.draw_polyline(p, col, wide, true)
## Six bands behind the head that has just come off, from nothing at the neck to their full width; and the smoke behind it.
func swing(c: Node2D) -> void:
	for q: Array in [S.trail]:
		var n := 80; var P := []
		for i in n + 1:
			var t := i / float(n); var p := (q[0] as Vector2).bezier_interpolate(q[1], q[2], q[3], t); var d := (q[0] as Vector2).bezier_derivative(q[1], q[2], q[3], t).normalized(); P.append([p, d.orthogonal(), float(q[4]) * (0.05 + 0.95 * pow(t, 0.8))])
		for b in STRIPES.size(): for i in n:
			var u: Array = P[i]; var v: Array = P[i + 1]; var k0 := b / 6.0 - 0.5; var k1 := (b + 1.04) / 6.0 - 0.5; c.draw_colored_polygon(PackedVector2Array([u[0] + u[1] * u[2] * k0, v[0] + v[1] * v[2] * k0, v[0] + v[1] * v[2] * k1, u[0] + u[1] * u[2] * k1]), Color(STRIPES[b]))
	if S.has("blast"):
		var m: Vector2 = S.blast[0]; var r: float = S.blast[1]; var L := []; R.seed = 9
		for i in 13: var a := deg_to_rad(float(S.blast[2])) + R.randfn(0.0, 0.8); L.append([m + Vector2.from_angle(a) * r * R.randf_range(0.45, 1.15), r * R.randf_range(0.20, 0.38)])
		for k in 3: for q: Array in L: c.draw_circle(q[0] + Vector2(-0.16, -0.20) * q[1] * k, q[1] * (1.0 - 0.27 * k), Color(["8c4a74", "e79a7c", "ffe2b4"][k]), true, -1.0, true)
## What comes out of the neck: a flash with ragged points that leans the way the head went, sparks, bolts and two wires.
func blast(c: Node2D) -> void:
	var m: Vector2 = S.blast[0]; var r: float = S.blast[1]; var to := deg_to_rad(float(S.blast[2])); R.seed = 5
	for k in 4: # from the outside in
		var p := PackedVector2Array(); var n := 15 - k * 2; var far: float = r * [1.25, 0.98, 0.70, 0.40][k]
		for i in n * 2: var a := to + PI + (i + 0.35 * R.randf_range(-1, 1)) * PI / n; var up := 0.62 + 0.38 * cos(a - to); p.append(m + Vector2.from_angle(a) * far * up * (R.randf_range(0.80, 1.15) if i % 2 else 0.50))
		c.draw_colored_polygon(p, Color(["d9402f", "f0812a", "fbd05a", "fffbe6"][k]))
	for i in 16: # sparks
		var a := to + R.randfn(0.0, 0.62); var d := Vector2.from_angle(a); var x := r * R.randf_range(0.95, 1.35); var l := r * R.randf_range(0.18, 0.55); var side := d.orthogonal() * r * 0.022
		c.draw_colored_polygon(PackedVector2Array([m + d * x - side, m + d * (x + l), m + d * x + side]), Color(["fff3c4", "f9c23c", "d9a2ff"][i % 3]))
	for i in 9: # bolts and nuts
		var a := to + R.randfn(0.0, 0.85); var o := m + Vector2.from_angle(a) * r * R.randf_range(1.0, 1.7); var b := R.randf_range(0.0, TAU); var z := r * R.randf_range(0.035, 0.065); var p := PackedVector2Array()
		for j in 6: p.append(o + Vector2.from_angle(b + j * TAU / 6.0) * z * (1.0 if i % 2 else (1.7 if j % 3 == 0 else 0.7)))
		c.draw_colored_polygon(p, Color("2a1230"))
# ---------------------------------------------------------------- the painter
var _tx := PackedFloat32Array(); var _ty := PackedFloat32Array(); var _ts := PackedFloat32Array(); var tw := 0; var th := 0
func small(im: Image, times: int) -> Image:
	var o := im.duplicate() as Image
	for i in times: o.shrink_x2()
	return o
func at(im: Image, p: Vector2) -> Color: # p in the whole picture
	var q := Vector2(p.x / w * im.get_width() - 0.5, p.y / h * im.get_height() - 0.5); var x := clampi(int(floorf(q.x)), 0, im.get_width() - 2); var y := clampi(int(floorf(q.y)), 0, im.get_height() - 2); var f := Vector2(clampf(q.x - x, 0, 1), clampf(q.y - y, 0, 1))
	return im.get_pixel(x, y).lerp(im.get_pixel(x + 1, y), f.x).lerp(im.get_pixel(x, y + 1).lerp(im.get_pixel(x + 1, y + 1), f.x), f.y)
## Which way the forms run at every place, smoothed; where nothing is going on the brush goes round the middle of the action.
func lie(im: Image) -> void:
	tw = im.get_width(); th = im.get_height(); var L := PackedFloat32Array(); L.resize(tw * th)
	for y in th: for x in tw: L[y * tw + x] = im.get_pixel(x, y).get_luminance()
	var A := PackedFloat32Array(); var B := PackedFloat32Array(); A.resize(tw * th); B.resize(tw * th); _ts.resize(tw * th)
	for y in range(1, th - 1): for x in range(1, tw - 1): var i := y * tw + x; var gx := L[i + 1] - L[i - 1] + 0.5 * (L[i + 1 - tw] - L[i - 1 - tw] + L[i + 1 + tw] - L[i - 1 + tw]); var gy := L[i + tw] - L[i - tw] + 0.5 * (L[i + tw - 1] - L[i - tw - 1] + L[i + tw + 1] - L[i - tw + 1]); A[i] = gx * gx - gy * gy; B[i] = 2.0 * gx * gy
	for i in 2: A = blur(A, 3); B = blur(B, 3)
	_tx = A; _ty = B
func blur(a: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var b := PackedFloat32Array(); b.resize(tw * th); var o := PackedFloat32Array(); o.resize(tw * th); var n := 2.0 * r + 1.0
	for y in th:
		var s := 0.0
		for x in range(-r, tw): s += (a[y * tw + x + r] if x + r < tw else 0.0) - (a[y * tw + x - r - 1] if x - r - 1 >= 0 else 0.0); if x >= 0: b[y * tw + x] = s / n
	for x in tw:
		var s := 0.0
		for y in range(-r, th): s += (b[(y + r) * tw + x] if y + r < th else 0.0) - (b[(y - r - 1) * tw + x] if y - r - 1 >= 0 else 0.0); if y >= 0: o[y * tw + x] = s / n
	return o
func way(p: Vector2, care := false) -> float: # the angle a stroke takes here: that of the form, else that of a hand hatching from the lower left to the upper right
	var i := clampi(int(p.y / h * th), 0, th - 1) * tw + clampi(int(p.x / w * tw), 0, tw - 1); var a := deg_to_rad(-34.0) + 0.55 * nz.get_noise_2dv(p * 0.35); var k := 0.0015 if care else 0.006
	return 0.5 * atan2(-_ty[i] + sin(2.0 * a) * k, -_tx[i] + cos(2.0 * a) * k)
## Gouache: few steps between light and dark, violet in the shade, cream in the light.
func mixed(c: Color, wild: float) -> Color:
	var l := c.get_luminance(); var st := 7.0; var q := (floorf(l * st) + smoothstep(0.25, 0.75, l * st - floorf(l * st))) / st; var k := q / maxf(l, 0.02); c = Color(c.r * k, c.g * k, c.b * k); c = c.lerp(Color("2a1038"), 0.42 * pow(1.0 - clampf(q, 0, 1), 3.0)); c = c.lerp(Color("fff3d6"), 0.35 * smoothstep(0.62, 1.0, q)); var hs := c.h + R.randfn(0.0, 0.010) * wild
	return Color.from_hsv(fposmod(hs, 1.0), clampf(c.s * 1.12 + R.randfn(0.0, 0.05) * wild, 0, 1), clampf(c.v * (1.0 + R.randfn(0.0, 0.055) * wild), 0, 1))
func painted(p: Vector2, more := 0.0) -> bool: # inside the ragged edge of the paint
	return p.y > float(S.top) - more + 46.0 * nz.get_noise_1d(p.x * 1.1) + 26.0 * nz.get_noise_1d(p.x * 7.0 + 900.0) and p.x > float(S.left) + float(S.get("slant", 0.0)) * pow(clampf(p.y / h, 0.0, 1.0), 2.5) - more + 90.0 * nz.get_noise_1d(p.y * 1.1 + 400.0) + 40.0 * nz.get_noise_1d(p.y * 7.0)
const BRUSH := "varying float z; varying vec4 col; void vertex(){ col = COLOR; z = INSTANCE_CUSTOM.y; VERTEX.y += INSTANCE_CUSTOM.x * (VERTEX.x * VERTEX.x - 0.08); }
float h1(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1,0)), f.x), mix(h1(i + vec2(0,1)), h1(i + vec2(1,1)), f.x), f.y); }
void fragment(){ vec2 u = UV; float b = nn(vec2(u.x * 2.2 + z * 91.0, u.y * 9.0 + z * 37.0)) * 0.6 + nn(vec2(u.x * 5.0 + z * 17.0, u.y * 23.0 + z * 71.0)) * 0.4; float side = min(u.y, 1.0 - u.y); float a = smoothstep(0.02, 0.16, side + 0.10 * (b - 0.5)); a *= smoothstep(0.0, 0.05 + 0.06 * b, u.x) * smoothstep(0.0, 0.34, 1.0 - u.x - 0.30 * (1.0 - b)); vec3 c = col.rgb * (0.90 + 0.20 * b); c += 0.05 * smoothstep(0.30, 0.10, u.y) - 0.05 * smoothstep(0.72, 0.95, u.y); COLOR = vec4(c, a * col.a * (0.78 + 0.22 * b)); }"
func strip_() -> ArrayMesh: # a stroke of length and width 1, in eight pieces so that it can bend
	var V := PackedVector2Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
	for i in 9: for j in 2: V.append(Vector2(i / 8.0 - 0.5, j - 0.5)); U.append(Vector2(i / 8.0, j))
	for i in 8: var k := i * 2; I.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func lay(v: SubViewport, T: Array) -> void: # T: [place, angle, length, width, bend, colour]
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_2D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = strip_(); mm.instance_count = T.size()
	for i in T.size(): var q: Array = T[i]; mm.set_instance_transform_2d(i, Transform2D(q[1], Vector2(q[2], q[3]), 0.0, q[0])); mm.set_instance_color(i, q[5]); mm.set_instance_custom_data(i, Color(q[4] * q[2] / q[3], R.randf(), 0, 0))
	var n := MultiMeshInstance2D.new(); n.multimesh = mm; n.material = shader(BRUSH); v.add_child(n)
func paint(raw: Image, body: Image) -> Image:
	var v := stage(false, S.size); var base := ColorRect.new(); base.color = TEAL; base.size = S.size; v.add_child(base); var lv: Array[Image] = [raw]
	for i in 4: lv.append(small(lv[-1], 1))
	var bs := small(body, 1); lie(lv[2]); var T := []; var z: float = S.zoom
	for i in int(w * h / 1100.0 / z / z): var p := Vector2(R.randf() * w, R.randf() * h); if painted(p, 34.0): T.append([p, deg_to_rad(-34.0) + 0.55 * nz.get_noise_2dv(p * 0.35) + R.randfn(0, 0.07), R.randf_range(120, 230) * z, R.randf_range(16, 34) * z, 0.0, Color(CREAM).darkened(R.randf() * 0.10)]) # the ground coat shows at the edges
	lay(v, T); var sum := T.size()
	## width of the brush, how far apart, how long against its width, the picture it looks at, how much must be going on: in the background, on a robot
	for q: Array in [[44.0, 24.0, 4.6, 4, -1.0, -1.0], [23.0, 13.0, 4.4, 3, 0.020, -1.0], [12.0, 7.4, 4.2, 2, 0.045, 0.012], [6.4, 4.2, 4.0, 1, 0.070, 0.022], [3.3, 2.5, 3.8, 0, 0.170, 0.040], [2.2, 1.7, 4.2, 0, 9.0, 0.070]]:
		T = []; var step: float = q[1] * z; var im: Image = lv[q[3]]; var up: Image = lv[mini(int(q[3]) + 1, 4)]; var ny := int(h / step); var nx := int(w / step)
		for y in ny: for x in nx:
			var p := Vector2((x + R.randf()) * step, (y + R.randf()) * step); var solid := at(bs, p).a; var care := solid > 0.35; if solid < 0.72 and not painted(p): continue
			var c := at(im, p); var e := c - at(up, p) if q[4] >= 0.0 else Color.BLACK; var much := absf(e.r) + absf(e.g) + absf(e.b); if much < (q[5] if care else q[4]): continue
			var a := way(p, care); var len_: float = q[0] * z * q[2] * R.randf_range(0.65, 1.25); var d := Vector2.from_angle(a) * len_ * 0.4; var a1 := way(p + d, care); var a0 := way(p - d, care); var turn := clampf(angle_difference(a0 * 2.0, a1 * 2.0) * 0.5, -0.9, 0.9)
			if care: len_ *= 0.72
			T.append([p, a + R.randfn(0, 0.05 if care else 0.13), len_, q[0] * z * R.randf_range(0.75, 1.2), turn * 0.5, mixed(c, 0.6 if care else 1.5)])
		T.shuffle(); lay(v, T); sum += T.size()
	T = [] # the pencil: dark lines along the edges of the robots, not quite everywhere
	var st := 3.2 * z; var e2 := 3.0 * z
	for y in int(h / st): for x in int(w / st):
		var p := Vector2((x + R.randf()) * st, (y + R.randf()) * st); var b0 := at(bs, p).a; if b0 < 0.2: continue
		var g := Vector2(at(bs, p + Vector2(e2, 0)).a - at(bs, p - Vector2(e2, 0)).a, at(bs, p + Vector2(0, e2)).a - at(bs, p - Vector2(0, e2)).a)
		if g.length() > 0.575 and R.randf() < 0.75: T.append([p, g.angle() + PI * 0.5 + R.randfn(0, 0.035), R.randf_range(12, 24) * z, R.randf_range(2.0, 3.6) * z, 0.0, Color("2a1230", 0.80)])
	lay(v, T); print("BOXART strokes ", sum + T.size()); return await shot(v)
