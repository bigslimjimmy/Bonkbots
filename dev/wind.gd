extends SceneTree
## Dev only: counts triangles whose front points away from their own normals, for every solid mesh of every arena.   map=0 is all of them
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "0"}; for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd")
	for i in D.MAPS.size():
		if int(a.map) and int(a.map) != i + 1: continue
		var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[i]); var seen := {}; var names := {}; for k: String in A._cache: for q: String in ["base", "det"]: if A._cache[k].get(q): names[A._cache[k][q]] = k + "." + q
		for x: Node in A.find_children("*", "GeometryInstance3D", true, false):
			var g := x as GeometryInstance3D; var o: Material = g.material_override; var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D else null)
			if mesh == null or seen.has(mesh): continue
			seen[mesh] = true
			for s in mesh.get_surface_count():
				var m := o if o else mesh.surface_get_material(s); if not (m is ShaderMaterial and m.shader.resource_path.get_file() in ["build.gdshader", "ground.gdshader"]): continue
				var r := mesh.surface_get_arrays(s); var V: PackedVector3Array = r[0]; var N: PackedVector3Array = r[1]; var I: Variant = r[Mesh.ARRAY_INDEX]; var bad := 0; var n: int = (I.size() if I != null and I.size() else V.size()) / 3; var box := AABB(); var kinds := {}
				for t in n:
					var ia: int = I[t * 3] if I != null and I.size() else t * 3; var ib: int = I[t * 3 + 1] if I != null and I.size() else t * 3 + 1; var ic: int = I[t * 3 + 2] if I != null and I.size() else t * 3 + 2
					var f := (V[ic] - V[ia]).cross(V[ib] - V[ia]); if f.length_squared() < 1e-12: continue
					if f.normalized().dot((N[ia] + N[ib] + N[ic]).normalized()) < -0.2: bad += 1; box = AABB(V[ia], Vector3.ZERO) if bad == 1 else box.expand(V[ia]).expand(V[ib]).expand(V[ic]); var u: PackedVector2Array = r[Mesh.ARRAY_TEX_UV] if r[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array(); if u.size(): kinds[int(u[ia].x + 0.5)] = kinds.get(int(u[ia].x + 0.5), 0) + 1
				if bad: print("WIND %s  %d of %d wrong  %s  mesh %s  wrong in %s  kinds %s" % [A.cfg.id, bad, n, names.get(mesh, g.name), mesh.get_aabb().size.snapped(Vector3.ONE * 0.1), box.size.snapped(Vector3.ONE * 0.1), kinds])
		A.queue_free(); print("WIND %s done, %d meshes" % [A.cfg.id, seen.size()])
	quit()
