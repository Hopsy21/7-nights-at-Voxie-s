extends SceneTree
## Připraví modely, které se v požáru rozpadnou: každý trojúhelník dostane střed svého kousku (CUSTOM0 = střed xyz + náhoda).
## godot --headless --path . -s tools/drceni.gd -- vstup.glb res://models/vystup.res velikost_kousku
func _initialize(): go()
func go():
	await process_frame
	var a = OS.get_cmdline_user_args()
	for i in range(0, a.size(), 3): kus(a[i], a[i + 1], a[i + 2].to_float())
	quit()
func kus(src: String, out: String, g: float):
	var st = GLTFState.new(); var d = GLTFDocument.new(); d.append_from_file(src, st); var r = d.generate_scene(st); root.add_child(r)
	var fn = FastNoiseLite.new(); fn.frequency = 0.9 / g * 0.35
	var by = {}; var tex = {}
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		var x: Transform3D = mi.global_transform; var nb = x.basis.inverse().transposed()
		for s in mi.mesh.get_surface_count():
			var m = mi.get_active_material(s); var ar = mi.mesh.surface_get_arrays(s); var key = m.resource_name if m else "x"; var flat = Color.WHITE
			if m is StandardMaterial3D and m.albedo_texture == null: flat = m.albedo_color; key = "%.1f %.1f %s" % [m.roughness, m.metallic, m.emission if m.emission_enabled else 0]   # jednobarevné plochy sloučit, barva jde do vrcholů
			if not by.has(key): by[key] = {"m": m, "flat": m is StandardMaterial3D and m.albedo_texture == null, "v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "k": PackedFloat32Array()}
			var B = by[key]; var V = ar[0]; var N = ar[1]; var C = ar[3]; var U = ar[4]; var I = ar[12]
			for t in range(0, I.size(), 3):
				var p = [x * V[I[t]], x * V[I[t + 1]], x * V[I[t + 2]]]; var c = (p[0] + p[1] + p[2]) / 3.0
				var w = c + Vector3(fn.get_noise_3dv(c), fn.get_noise_3dv(c + Vector3(9, 0, 0)), fn.get_noise_3dv(c + Vector3(0, 9, 0))) * g * 0.8
				var q = (w / g).floor(); var h = float(hash(q) & 0xffff) / 65535.0; var cc = (q + Vector3.ONE * 0.5) * g
				for j in 3:
					B.v.append(p[j]); B.n.append((nb * N[I[t + j]]).normalized()); B.c.append((C[I[t + j]] if C and not (m is StandardMaterial3D and not m.vertex_color_use_as_albedo) else Color.WHITE) * (flat.srgb_to_linear() if B.flat else Color.WHITE)); B.u.append(U[I[t + j]] if U else Vector2.ZERO); B.k.append_array([cc.x, cc.y, cc.z, h])
	var me = ArrayMesh.new(); var sh = load("res://scripts/rozpad.gdshader")
	for key in by:
		var B = by[key]; var ar = []; ar.resize(Mesh.ARRAY_MAX); ar[0] = B.v; ar[1] = B.n; ar[3] = B.c; ar[4] = B.u; ar[Mesh.ARRAY_CUSTOM0] = B.k
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var o = B.m; var m = ShaderMaterial.new(); m.shader = sh
		if o is StandardMaterial3D:
			m.set_shader_parameter("base", Color.WHITE if B.flat else o.albedo_color); m.set_shader_parameter("ro", o.roughness); m.set_shader_parameter("me", o.metallic); m.set_shader_parameter("vc", 1.0 if o.vertex_color_use_as_albedo or B.flat else 0.0)
			if o.emission_enabled: m.set_shader_parameter("emi", Vector3(o.emission.r, o.emission.g, o.emission.b) * minf(o.emission_energy_multiplier, 1.6))
			if o.albedo_texture:
				if not tex.has(o.albedo_texture):
					var im = o.albedo_texture.get_image()
					if im.is_compressed(): im.decompress()
					if im.get_width() > 1024: im.resize(1024, 1024)
					im.generate_mipmaps(); var pt = PortableCompressedTexture2D.new(); pt.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.85); tex[o.albedo_texture] = pt
				m.set_shader_parameter("tx", tex[o.albedo_texture])
		me.surface_set_material(me.get_surface_count() - 1, m)
	print(out, " ", me.get_aabb(), " ploch ", me.get_surface_count(), " chyba ", ResourceSaver.save(me, out, ResourceSaver.FLAG_COMPRESS)); r.queue_free()
