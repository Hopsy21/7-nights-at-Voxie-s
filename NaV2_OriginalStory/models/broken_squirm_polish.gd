extends SceneTree
var rng = RandomNumberGenerator.new()
func mat(c, r = 0.8, m = 0.0) -> StandardMaterial3D:
	var x = StandardMaterial3D.new(); x.albedo_color = c; x.roughness = r; x.metallic = m; return x
func burn(t: Texture2D) -> ImageTexture:
	var im: Image = t.get_image(); if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var n = FastNoiseLite.new(); n.seed = 7; n.frequency = 0.012; var n2 = FastNoiseLite.new(); n2.seed = 9; n2.frequency = 0.06
	for y in im.get_height():
		for x in im.get_width():
			var c = im.get_pixel(x, y); var v = (n.get_noise_2d(x, y) + 1) * 0.5; var g = (n2.get_noise_2d(x, y) + 1) * 0.5
			var ch = clampf((v - 0.25) * 3.0, 0, 1); var k = lerpf(0.55, 0.1, ch) * lerpf(0.8, 1.1, g)
			var b = Color(c.r * k * 1.15, c.g * k * 0.85, c.b * k * 0.7, c.a)
			if ch > 0.8 and g > 0.5: b = Color(0.04, 0.03, 0.02, c.a)
			im.set_pixel(x, y, b)
	return ImageTexture.create_from_image(im)
## ohebný kabel: řetěz válců po křivce (visí dolů, prohýbá se)
func cable(p: Node3D, a: Vector3, out: Vector3, length: float, r: float, m: Material):
	var segs = 8; var pts = []
	for i in segs + 1:
		var t = float(i) / segs
		pts.append(a + out * length * 0.45 * t + Vector3(0, -length * t * t, 0) + Vector3(sin(t * 5.0 + r * 300.0) * 0.03, 0, cos(t * 4.0 + r * 200.0) * 0.03))
	for i in segs:
		var s0 = pts[i]; var s1 = pts[i + 1]
		var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = s0.distance_to(s1) + r; c.radial_segments = 6; c.rings = 1; c.material = m; mi.mesh = c; mi.name = "Cable"
		p.add_child(mi); mi.global_position = (s0 + s1) / 2
		var d = (s1 - s0).normalized(); var ax = Vector3.UP.cross(d)
		if ax.length() > 0.001: mi.global_basis = Basis(ax.normalized(), Vector3.UP.angle_to(d))
	var tip = MeshInstance3D.new(); var cs = CylinderMesh.new(); cs.top_radius = r * 0.6; cs.bottom_radius = r * 0.6; cs.height = 0.04; cs.material = mat(Color(0.7, 0.55, 0.3), 0.3, 0.9); tip.mesh = cs; p.add_child(tip); tip.global_position = pts[segs]; tip.name = "CableTip"
func stump(p: Node3D, at: Vector3, out: Vector3, rad: float, bone: float):
	var torn = mat(Color(0.05, 0.035, 0.025), 1.0); var inside = mat(Color(0.015, 0.01, 0.01), 1.0)
	var endo = mat(Color(0.34, 0.32, 0.3), 0.45, 0.85); var dark = mat(Color(0.12, 0.11, 0.11), 0.6, 0.7)
	var basis = Basis(Vector3.UP.cross(out).normalized(), Vector3.UP.angle_to(out)) if Vector3.UP.cross(out).length() > 0.01 else Basis()
	# díra/ústí rukávu: tmavý disk + roztřepený okraj
	var h = MeshInstance3D.new(); var hc = CylinderMesh.new(); hc.top_radius = rad; hc.bottom_radius = rad * 1.05; hc.height = 0.03; hc.radial_segments = 20; hc.material = inside; h.mesh = hc; p.add_child(h); h.global_transform = Transform3D(basis, at); h.name = "StumpHole"
	for i in 14:
		var an = TAU * i / 14.0 + rng.randf_range(-0.1, 0.1)
		var f = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = Vector3(rad * rng.randf_range(0.35, 0.55), rng.randf_range(0.06, 0.16), 0.025); b.material = torn; f.mesh = b; p.add_child(f); f.name = "TornFlap"
		var lp = Vector3(cos(an) * rad, 0.04, sin(an) * rad)
		f.global_transform = Transform3D(basis * Basis(Vector3.UP, -an + PI / 2) * Basis(Vector3.RIGHT, rng.randf_range(0.2, 0.7)), at + basis * lp)
	# endoskelet: kloub + kost + píst
	var j = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = rad * 0.45; s.height = rad * 0.9; s.material = dark; j.mesh = s; p.add_child(j); j.global_position = at + out * rad * 0.15; j.name = "EndoJoint"
	if bone > 0:
		var bm = MeshInstance3D.new(); var bc = CylinderMesh.new(); bc.top_radius = rad * 0.18; bc.bottom_radius = rad * 0.2; bc.height = bone; bc.material = endo; bm.mesh = bc; p.add_child(bm)
		var bd = (out + Vector3(0, -0.35, 0)).normalized(); var bb = Basis(Vector3.UP.cross(bd).normalized(), Vector3.UP.angle_to(bd))
		bm.global_transform = Transform3D(bb, at + bd * bone * 0.5); bm.name = "EndoBone"
		var e2 = MeshInstance3D.new(); var es = SphereMesh.new(); es.radius = rad * 0.26; es.height = rad * 0.52; es.material = endo; e2.mesh = es; p.add_child(e2); e2.global_position = at + bd * bone; e2.name = "BrokenEnd"
	var cols = [Color(0.55, 0.06, 0.04), Color(0.04, 0.04, 0.04), Color(0.65, 0.52, 0.1), Color(0.12, 0.22, 0.55), Color(0.1, 0.4, 0.15)]
	for k in 10:
		var off = basis * Vector3(rng.randf_range(-rad, rad) * 0.6, 0, rng.randf_range(-rad, rad) * 0.6)
		cable(p, at + off, out + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), rng.randf_range(0.35, 0.9), rng.randf_range(0.014, 0.026), mat(cols[k % 5], 0.6))
func _init():
	rng.seed = 11
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file("/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/broken_squirm.glb", s); var m: Node3D = d.generate_scene(s); root.add_child(m)
	await process_frame
	# odstranit staré rovné kabely a plovoucí klouby
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var nm = String(n.name)
		if nm.begins_with("Cable") or nm.begins_with("ShoulderJoint") or nm.begins_with("EyeWire"): n.get_parent().remove_child(n); n.free()
	# vrátit tělo s ohořelou texturou (místo černé výplně)
	var o: Node3D = load("res://models/squirm.glb").instantiate(); root.add_child(o); await process_frame
	var body: MeshInstance3D = o.find_child("Object_29", true, false)
	var nb = MeshInstance3D.new(); nb.name = "Body"; var bm: Mesh = body.mesh.duplicate()
	var bmat: StandardMaterial3D = bm.surface_get_material(0).duplicate(); bmat.albedo_texture = burn(bmat.albedo_texture); bmat.roughness = 1.0; bmat.metallic = 0.0; bmat.albedo_color = Color(0.5, 0.42, 0.36); bmat.emission_enabled = false; bm.surface_set_material(0, bmat)
	nb.mesh = bm; m.add_child(nb); nb.global_transform = body.global_transform
	o.queue_free()
	# obličej do černa, zornice čistě rudé
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var nm = String(n.name)
		for i in n.mesh.get_surface_count():
			var mt = n.get_surface_override_material(i); if mt == null: mt = n.mesh.surface_get_material(i)
			if not (mt is BaseMaterial3D): continue
			if nm.begins_with("Object_15") and not nm.ends_with("vnitrek"):
				var x: StandardMaterial3D = mt.duplicate(); x.albedo_color = Color(0.13, 0.11, 0.1); x.emission_enabled = false; x.roughness = 1.0; n.set_surface_override_material(i, x)
			elif nm.begins_with("Ruda"):
				var x: StandardMaterial3D = mt.duplicate(); x.albedo_color = Color(0.6, 0.0, 0.0); x.emission = Color(1, 0.02, 0.0); x.emission_energy_multiplier = 1.6; n.set_surface_override_material(i, x)
	for n in m.find_children("Bulva*", "MeshInstance3D", true, false):
		var bb = n.global_transform * n.get_aabb(); var c = bb.get_center(); var r = bb.size.x * 0.5
		var em = StandardMaterial3D.new(); em.albedo_color = Color(0.02, 0.02, 0.02); em.roughness = 0.15; em.metallic = 0.3; n.set_surface_override_material(0, em)
		for sib in n.get_parent().get_children():
			if String(sib.name).begins_with("Ruda"): sib.global_position = c + Vector3(0, 0, r * 0.88)
			if sib is OmniLight3D: sib.global_position = c + Vector3(0, 0, r * 1.4)
	# zjistit konce rukou
	var stubX = -2.25
	for n in m.find_children("*", "MeshInstance3D", true, false):
		if String(n.name).begins_with("Object_23") and not String(n.name).ends_with("vnitrek"):
			var b = n.global_transform * n.get_aabb(); stubX = b.position.x
	print("half arm end x ", stubX)
	stump(m, Vector3(1.12, 2.66, 0.38), Vector3(1, 0, 0), 0.24, 0.5)      # chybějící ruka: rameno
	stump(m, Vector3(stubX + 0.02, 2.66, 0.42), Vector3(-1, 0, 0), 0.2, 0.32) # napůl utržená
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/broken_squirm.glb")
	root.size = Vector2i(1280, 720)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.05, 0.03, 0.04)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.8, 0.75, 0.75); e.environment.ambient_light_energy = 0.55; e.environment.glow_enabled = true; e.environment.glow_intensity = 0.5; root.add_child(e)
	var k = DirectionalLight3D.new(); k.rotation = Vector3(-0.5, 0.35, 0); k.light_energy = 1.3; root.add_child(k)
	var rim = OmniLight3D.new(); rim.light_color = Color(1, 0.25, 0.15); rim.light_energy = 3; rim.omni_range = 10; rim.position = Vector3(-3, 5, -3); root.add_child(rim)
	var cam = Camera3D.new(); cam.fov = 38; root.add_child(cam)
	var i = 0
	for v in [[Vector3(3, 4.2, 10.5), Vector3(0, 3.4, 0), 40], [Vector3(3.6, 3.3, 3.6), Vector3(1.3, 2.5, 0.3), 35], [Vector3(-4.6, 3.3, 3.4), Vector3(-2.1, 2.5, 0.3), 35], [Vector3(1.0, 5.0, 6.5), Vector3(0, 4.4, 1), 30]]:
		cam.fov = v[2]; cam.look_at_from_position(v[0], v[1])
		for q in 5: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_finale_%d.png" % i); i += 1
	quit()
