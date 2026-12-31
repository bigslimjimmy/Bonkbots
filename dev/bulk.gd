extends SceneTree
## Dev only: measures the outline of every chest and every pair of hips, slice by slice, and writes src/bulk.gd. Run it again when a body has changed.
## $G --headless --path . --script dev/bulk.gd
const LOW := -0.16; const STEP := 0.04; const N := 24
func _initialize() -> void: go.call_deferred()
func rows(m: ArrayMesh, dy: float) -> PackedStringArray: # aerials, cables and spikes hardly count: a measure is what holds 98 of 100 parts of the surface
	var f := m.get_faces(); var sum := PackedFloat32Array(); var a := 0.0; var r := RandomNumberGenerator.new(); r.seed = 7; var X := []; var Z := []; for i in N: X.append([]); Z.append([])
	for i in f.size() / 3: a += (f[i * 3 + 1] - f[i * 3]).cross(f[i * 3 + 2] - f[i * 3]).length(); sum.append(a)
	for k in 60000:
		var i := mini(sum.bsearch(r.randf() * a), sum.size() - 1); var u := r.randf(); var v := r.randf(); if u + v > 1.0: u = 1.0 - u; v = 1.0 - v
		var p := f[i * 3] + (f[i * 3 + 1] - f[i * 3]) * u + (f[i * 3 + 2] - f[i * 3]) * v; var j := roundi((p.y + dy - LOW) / STEP); if j >= 0 and j < N: X[j].append(absf(p.x)); Z[j].append(p.z)
	var o := PackedStringArray()
	for j in N:
		X[j].sort(); Z[j].sort(); var n: int = X[j].size(); if n < 40: o.append_array(["0", "0", "0"]); continue
		o.append_array(["%.3f" % X[j][int((n - 1) * 0.98)], "%.3f" % Z[j][int((n - 1) * 0.02)], "%.3f" % Z[j][int((n - 1) * 0.98)]])
	return o
func go() -> void:
	var M: GDScript = load("res://src/models.gd"); var l := ["class_name Bulk", "## The outline of every chest and every pair of hips, so that its own arms and weapon can keep out of it. Written by dev/bulk.gd. Do not edit.", "## In the space of the chest, a slice every STEP from LOW up: how wide it is to one side, where its front is and where its back.", "const LOW := %.2f; const STEP := %.2f; const N := %d" % [LOW, STEP, N], "const T := {"]
	for k: String in M.KINDS: for s: String in M.SETS: for what: String in ["torso", "pelvis"]: l.append("\t\"%s %s %s\": [%s]," % [k, s, what, ", ".join(rows(M.part(k, s, what), -0.04 if what == "pelvis" else 0.0))])
	l.append("}"); FileAccess.open("res://src/bulk.gd", FileAccess.WRITE).store_string("\n".join(l) + "\n"); print("BULK written"); quit()
