class_name LandBake
## Dev only: works out the heights of a country on the graphics card (dev/land.gdshader) and keeps them in models/vista/<name>.res, 2 MB each.
const S := Vector2i(2048, 512)
static func bake(tree: SceneTree, name_: String, v: Dictionary) -> void:
	var vp := SubViewport.new(); vp.size = S; vp.use_hdr_2d = true; vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; tree.root.add_child(vp); var r := ColorRect.new(); r.size = S; var m := ShaderMaterial.new(); m.shader = load("res://dev/land.gdshader"); r.material = m; vp.add_child(r)
	m.set_shader_parameter("kind", ["peaks", "dunes", "canyon", "plain"].find(v.land)); m.set_shader_parameter("seed", Vector2(float(v.get("seed", 1)) * 1.37, float(v.get("seed", 1)) * 0.71)); m.set_shader_parameter("p_from", float(v.get("from", 0.0)))
	for k: String in ["high", "calm", "wide", "rough"]: if v.has(k): m.set_shader_parameter(k, float(v[k]))
	var K := []; for i in 4: var c: Array = v.get("cones", []); K.append(Vector4(c[i][0], c[i][1], c[i][2], c[i][3]) if i < c.size() else Vector4.ZERO)
	var Q := []; for i in 8: var c: Array = v.get("heaps", []); Q.append(Vector4(c[i][0], c[i][1], c[i][2], c[i][3]) if i < c.size() else Vector4.ZERO)
	m.set_shader_parameter("heaps", Q); m.set_shader_parameter("cones", K); for i in 3: await tree.process_frame
	await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBF); var d := im.get_data().to_float32_array(); var o := PackedFloat32Array(); o.resize(S.x * S.y); for i in o.size(): o[i] = roundf(d[i * 3] * 1024.0) + d[i * 3 + 1] - 1024.0
	var h := Image.create_from_data(S.x, S.y, false, Image.FORMAT_RF, o.to_byte_array()); h.convert(Image.FORMAT_RH); DirAccess.make_dir_recursive_absolute("res://models/vista"); ResourceSaver.save(h, "res://models/vista/%s.res" % name_, ResourceSaver.FLAG_COMPRESS); vp.queue_free()
