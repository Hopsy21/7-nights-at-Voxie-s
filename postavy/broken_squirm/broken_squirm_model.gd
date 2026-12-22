extends SceneTree
## Broken Squirm (7NaV2): upravená textura (ohořelá, vyrvané oči), díry v očích přímo v síti hlavy,
## pomačkaná/promáčknutá hlava, kytara vražená do hlavy, rudá světla v důlcích. -> models/squirm_broken.glb
const OUT := "res://models/squirm_broken/"

func burn_img(im: Image, seed: int, amt: float) -> Image:
	if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var n = FastNoiseLite.new(); n.seed = seed; n.frequency = 0.01
	var n2 = FastNoiseLite.new(); n2.seed = seed + 5; n2.frequency = 0.05
	for y in im.get_height():
		for x in im.get_width():
			var c = im.get_pixel(x, y)
			var v = (n.get_noise_2d(x, y) + 1) * 0.5
			var g = (n2.get_noise_2d(x, y) + 1) * 0.5
			var ch = clampf((v - (1.0 - amt)) * 3.0, 0, 1)
			var k = lerpf(0.6, 0.12, ch) * lerpf(0.8, 1.1, g)
			var b = Color(c.r * k * 1.15, c.g * k * 0.85, c.b * k * 0.7, c.a)
			if ch > 0.8 and g > 0.5: b = Color(0.05, 0.035, 0.025, c.a)
			im.set_pixel(x, y, b)
	return im

func subdivide(arr: Array) -> ArrayMesh:
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var UV: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var B = arr[Mesh.ARRAY_BONES]; var Wt = arr[Mesh.ARRAY_WEIGHTS]
	var I = arr[Mesh.ARRAY_INDEX]
	var bc = 4
	if B != null and V.size() > 0: bc = B.size() / V.size()
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri = I if I != null and I.size() > 0 else range(V.size())
	for t in range(0, tri.size(), 3):
		var a = tri[t]; var b = tri[t + 1]; var c = tri[t + 2]
		var pts = [[V[a], UV[a], a], [V[b], UV[b], b], [V[c], UV[c], c]]
		var mids = [[(V[a] + V[b]) / 2, (UV[a] + UV[b]) / 2, a], [(V[b] + V[c]) / 2, (UV[b] + UV[c]) / 2, b], [(V[c] + V[a]) / 2, (UV[c] + UV[a]) / 2, c]]
		for q in [[pts[0], mids[0], mids[2]], [mids[0], pts[1], mids[1]], [mids[2], mids[1], pts[2]], [mids[0], mids[1], mids[2]]]:
			for vtx in q:
				st.set_uv(vtx[1])
				if B != null:
					var bb = PackedInt32Array(); var ww = PackedFloat32Array()
					for k in bc: bb.append(B[vtx[2] * bc + k]); ww.append(Wt[vtx[2] * bc + k])
					st.set_bones(bb); st.set_weights(ww)
				st.add_vertex(vtx[0])
	st.generate_normals()
	var out = st.commit()
	return out

func damage_body(b: MeshInstance3D):
	var bx: Transform3D = b.global_transform
	var am2 = subdivide(b.mesh.surface_get_arrays(0)); am2 = subdivide(am2.surface_get_arrays(0))
	var md = MeshDataTool.new(); md.create_from_surface(am2, 0)
	var nz = FastNoiseLite.new(); nz.seed = 21; nz.frequency = 2.2
	for i in md.get_vertex_count():
		var w = bx * md.get_vertex(i)
		w += (bx.basis * md.get_vertex_normal(i)).normalized() * nz.get_noise_3dv(w) * 0.12
		# promáčknutí na hrudi a rameni
		for dc in [[Vector3(0.45, 2.4, 1.6), 0.55, 0.35], [Vector3(-0.9, 2.8, 1.0), 0.45, 0.3]]:
			var d = w.distance_to(dc[0]) / dc[1]
			if d < 1.0: w -= (w - Vector3(0, w.y, 0)).normalized() * (1.0 - d * d) * dc[2]
		md.set_vertex(i, bx.affine_inverse() * w)
	# díry: břicho, bok, pahýly ramen
	var holes = []
	var front_v = []; var side_r = []; var side_l = []
	for i in md.get_vertex_count():
		var w = bx * md.get_vertex(i); var n = (bx.basis * md.get_vertex_normal(i)).normalized()
		if w.y > 1.0 and w.y < 3.0 and n.z > 0.7: front_v.append(w)
		if w.y > 2.2 and w.y < 3.2 and n.x > 0.7: side_r.append(w)
		if w.y > 2.2 and w.y < 3.2 and n.x < -0.7: side_l.append(w)
	print("cand ", front_v.size(), " ", side_r.size(), " ", side_l.size())
	var r0 = RandomNumberGenerator.new(); r0.seed = 5
	if front_v.size() > 0:
		holes.append([front_v[r0.randi() % front_v.size()], 0.4]); holes.append([front_v[r0.randi() % front_v.size()], 0.28])
	for sd in [side_r, side_l]:
		if sd.size() > 0:
			var top = sd[0]
			for v in sd: if v.y > top.y: top = v
			holes.append([top, 0.38])
	print("holes ", holes)
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng = RandomNumberGenerator.new(); rng.seed = 8
	for f in md.get_face_count():
		var c = Vector3.ZERO
		for j in 3: c += bx * md.get_vertex(md.get_face_vertex(f, j))
		c /= 3.0
		var cut = false
		for h in holes:
			if c.distance_to(h[0]) < h[1] * (0.85 + rng.randf() * 0.3): cut = true
		if cut: continue
		for j in 3:
			var vi = md.get_face_vertex(f, j)
			st.set_uv(md.get_vertex_uv(vi)); st.set_bones(md.get_vertex_bones(vi)); st.set_weights(md.get_vertex_weights(vi)); st.add_vertex(md.get_vertex(vi))
	st.generate_normals()
	var nm: ArrayMesh = st.commit()
	var mt: StandardMaterial3D = b.mesh.surface_get_material(0).duplicate(); mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	nm.surface_set_material(0, mt); b.mesh = nm
	# uvnitř: tmavá dutina + dráty z pahýlů
	var dark = StandardMaterial3D.new(); dark.albedo_color = Color(0.02, 0.012, 0.01); dark.cull_mode = BaseMaterial3D.CULL_FRONT
	var cav = MeshInstance3D.new(); var cs = SphereMesh.new(); cs.radius = 1.25; cs.height = 2.6; cs.material = dark; cav.mesh = cs; cav.position = Vector3(0, 1.9, 0.3); b.get_parent().get_parent().add_child(cav)
	var cols = [Color(0.6, 0.08, 0.05), Color(0.1, 0.1, 0.1), Color(0.7, 0.6, 0.1), Color(0.15, 0.25, 0.6)]
	var endo = StandardMaterial3D.new(); endo.albedo_color = Color(0.35, 0.33, 0.31); endo.metallic = 0.8
	for sx in [-1, 1]:
		var base = Vector3(sx * 1.3, 2.65, 0.4)
		var j = MeshInstance3D.new(); var jm = CylinderMesh.new(); jm.top_radius = 0.07; jm.bottom_radius = 0.07; jm.height = 0.5; jm.material = endo; j.mesh = jm
		j.position = base + Vector3(sx * 0.15, 0, 0); j.rotation = Vector3(0, 0, PI / 2 + sx * 0.3); cav.get_parent().add_child(j)
		for k in 4:
			var wm = StandardMaterial3D.new(); wm.albedo_color = cols[k]
			var w = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = 0.02; c.bottom_radius = 0.02; c.height = rng.randf_range(0.4, 0.8); c.material = wm; w.mesh = c
			w.position = base + Vector3(sx * 0.2, -c.height * 0.4, rng.randf_range(-0.1, 0.1)); w.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, sx * rng.randf_range(0.2, 0.6)); cav.get_parent().add_child(w)

func _init():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var m: Node3D = load("res://models/squirm.glb").instantiate(); root.add_child(m)
	await process_frame
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var head: MeshInstance3D = m.find_child("Object_15", true, false)
	var mat0: StandardMaterial3D = head.mesh.surface_get_material(0)
	var src: Image = mat0.albedo_texture.get_image()
	if src.is_compressed(): src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var W = src.get_width(); var H = src.get_height()
	var am = subdivide(head.mesh.surface_get_arrays(0))
	am = subdivide(am.surface_get_arrays(0))
	am = subdivide(am.surface_get_arrays(0))
	var mdt = MeshDataTool.new()
	mdt.create_from_surface(am, 0)
	var xf: Transform3D = head.global_transform
	# 1) najít oči podle textury (bílá barva očí)
	var white = []
	for f in mdt.get_face_count():
		var uv = Vector2.ZERO; var c = Vector3.ZERO
		for j in 3:
			var vi = mdt.get_face_vertex(f, j); uv += mdt.get_vertex_uv(vi); c += mdt.get_vertex(vi)
		uv /= 3.0; c /= 3.0
		var px = src.get_pixel(clampi(int(fposmod(uv.x, 1.0) * W), 0, W - 1), clampi(int(fposmod(uv.y, 1.0) * H), 0, H - 1))
		if px.r > 0.85 and px.g > 0.85 and px.b > 0.85:
			white.append(c)
	print("white faces ", white.size())
	var mn = white[0]; var mx = white[0]
	for c in white: mn = Vector3(min(mn.x, c.x), min(mn.y, c.y), min(mn.z, c.z)); mx = Vector3(max(mx.x, c.x), max(mx.y, c.y), max(mx.z, c.z))
	var span = mx - mn
	var ax = 0
	if span.y > span[ax]: ax = 1
	if span.z > span[ax]: ax = 2
	var mid = (mn + mx) / 2.0
	var cl = [[], []]
	for c in white: cl[0 if c[ax] < mid[ax] else 1].append(c)
	var eyes = []; var er = []
	for k in 2:
		var cc = Vector3.ZERO
		for c in cl[k]: cc += c
		cc /= cl[k].size()
		var r = 0.0
		for c in cl[k]: r = max(r, cc.distance_to(c))
		eyes.append(cc); er.append(r)
	var right = (eyes[1] - eyes[0]).normalized()
	var center = (eyes[0] + eyes[1]) / 2.0
	var aabb = head.mesh.get_aabb()
	var front = (center - aabb.get_center()); front -= right * front.dot(right); front = front.normalized()
	var up = front.cross(right).normalized()
	var above = 0; var below = 0
	for i in mdt.get_vertex_count():
		if (mdt.get_vertex(i) - center).dot(up) > 0: above += 1
		else: below += 1
	if below > above: up = -up
	var ed = eyes[0].distance_to(eyes[1])
	print("eyes ", eyes, " r ", er, " ed ", ed)
	# 2) pomačkat: šum po normálách + promáčknutí pod očima + natržení kolem důlků
	var arrs = am.surface_get_arrays(0)
	var nz = FastNoiseLite.new(); nz.seed = 9; nz.frequency = 3.0 / ed
	var dent = center - up * ed * 0.55 + right * ed * 0.2
	for i in mdt.get_vertex_count():
		var v = mdt.get_vertex(i); var nrm = mdt.get_vertex_normal(i)
		v += nrm * nz.get_noise_3dv(v) * ed * 0.07
		var rel = v - dent
		var d = Vector2(rel.dot(right) / (ed * 0.75), rel.dot(up) / (ed * 0.5)).length()
		if (v - aabb.get_center()).dot(front) > 0 and d < 1.0:
			v -= front * (1.0 - d * d) * ed * 0.45
		mdt.set_vertex(i, v)
	# 3) díry v očích (vyrvané) + trhlina v promáčknutí
	var rng = RandomNumberGenerator.new(); rng.seed = 4
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var removed = 0
	for f in mdt.get_face_count():
		var c = Vector3.ZERO
		for j in 3: c += mdt.get_vertex(mdt.get_face_vertex(f, j))
		c /= 3.0
		var hole = false
		if (c - aabb.get_center()).dot(front) > 0:
			for k in 2:
				var rel = c - eyes[k]
				if Vector2(rel.dot(right), rel.dot(up)).length() < er[k] * (0.92 + rng.randf_range(-0.1, 0.1)): hole = true
			var rd = c - dent
			if Vector2(rd.dot(right) / (ed * 0.3), rd.dot(up) / (ed * 0.13)).length() < 1.0: hole = true
		if hole:
			removed += 1; continue
		for j in 3:
			var vi = mdt.get_face_vertex(f, j)
			st.set_uv(mdt.get_vertex_uv(vi)); st.set_bones(mdt.get_vertex_bones(vi)); st.set_weights(mdt.get_vertex_weights(vi)); st.add_vertex(mdt.get_vertex(vi))
	print("removed faces ", removed)
	st.generate_normals()
	var nm: ArrayMesh = st.commit()
	# 4) nová textura: ohořelá + spálené okraje důlků (uloženo jako PNG)
	var bt = burn_img(src.duplicate(), 11, 0.8)
	for y in H:
		for x in W:
			var p = src.get_pixel(x, y)
			if p.r > 0.72 and p.g > 0.72 and p.b > 0.72: bt.set_pixel(x, y, Color(0.04, 0.02, 0.015))  # bílé oči -> spálený okraj
	bt.save_png(ProjectSettings.globalize_path(OUT + "squirm_broken_head.png"))
	var hm: StandardMaterial3D = mat0.duplicate()
	hm.albedo_texture = ImageTexture.create_from_image(bt); hm.cull_mode = BaseMaterial3D.CULL_DISABLED; hm.roughness = 1.0
	nm.surface_set_material(0, hm)
	head.mesh = nm
	for an in ["Object_17", "Object_23"]:
		var arm = m.find_child(an, true, false); arm.get_parent().remove_child(arm); arm.free()
	damage_body(m.find_child("Object_29", true, false))
	# ostatní díly: upravená textura
	var sd = 20
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi == head: continue
		var mesh: Mesh = mi.mesh.duplicate()
		for i in mesh.get_surface_count():
			var o = mesh.surface_get_material(i)
			if not (o is BaseMaterial3D): continue
			var n: StandardMaterial3D = o.duplicate()
			if n.albedo_texture:
				var im = burn_img(n.albedo_texture.get_image(), sd, 0.8)
				n.albedo_texture = ImageTexture.create_from_image(im)
				if mi.name.begins_with("Object_"): im.save_png(ProjectSettings.globalize_path(OUT + "squirm_broken_" + mi.name + ".png"))
			else: n.albedo_color = n.albedo_color * Color(0.35, 0.28, 0.24)
			n.roughness = 1.0
			mesh.surface_set_material(i, n); sd += 1
		mi.mesh = mesh
	# 5) kytara vražená do hlavy (bez skinningu, otočená krkem do hlavy)
	var gt: MeshInstance3D = m.find_child("Guitar", true, false)
	var gb = gt.get_aabb()
	var gxf = gt.global_transform
	var gnd = Node3D.new(); gnd.name = "GuitarStuck"; m.add_child(gnd)
	gt.get_parent().remove_child(gt); gnd.add_child(gt); gt.skeleton = NodePath(""); gt.skin = null
	var hs = Vector3(2.7, 3.97, 1.87); var bodyp = Vector3(-1.48, 0.46, 1.87)
	var dirv = (hs - bodyp).normalized()
	gt.transform = Transform3D(gxf.basis, gxf.origin - bodyp)
	var hw = xf * center
	var outd = Vector3(0.45, 0.85, -0.25).normalized()
	gnd.transform = Transform3D(Basis(Quaternion(dirv, outd)), hw + Vector3(0.35, 1.15, -0.35) - outd * 0.55)
	var hf = Vector3(0, 0, 1); var hu = Vector3.UP; var hr = Vector3.RIGHT
	var strap = m.find_child("GuitarStrap", true, false); if strap: strap.visible = false
	# 6) rudá světla v důlcích
	var glow = StandardMaterial3D.new(); glow.albedo_color = Color(1, 0.05, 0.02); glow.emission_enabled = true; glow.emission = Color(1, 0.05, 0.02); glow.emission_energy_multiplier = 9
	var socket = StandardMaterial3D.new(); socket.albedo_color = Color(0.02, 0.01, 0.01); socket.cull_mode = BaseMaterial3D.CULL_FRONT
	var inner = Node3D.new(); inner.name = "EyeGlow"; m.add_child(inner)
	var cav = MeshInstance3D.new(); var cs = SphereMesh.new(); cs.radius = ed * 0.55; cs.height = ed * 0.9; cs.material = socket; cav.mesh = cs; cav.position = xf * (center - front * ed * 0.55); inner.add_child(cav)
	for k in 2:
		var p = MeshInstance3D.new(); var ps = SphereMesh.new(); ps.radius = er[k] * 0.14; ps.height = er[k] * 0.28; ps.material = glow; p.mesh = ps
		p.position = xf * (eyes[k] - front * er[k] * 0.7); inner.add_child(p)
		var l = OmniLight3D.new(); l.name = "EyeLight"; l.light_color = Color(1, 0.08, 0.03); l.light_energy = 0.8; l.omni_range = er[k] * 1.6; l.position = xf * (eyes[k] + front * er[k] * 0.4); inner.add_child(l)
	m.find_child("PartyHat", true, false).visible = false
	var doc = GLTFDocument.new(); var gs = GLTFState.new()
	doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "res://models/squirm_broken.glb")
	# náhledy
	root.size = Vector2i(1280, 720)
	var e2 = WorldEnvironment.new(); e2.environment = Environment.new()
	e2.environment.background_mode = Environment.BG_COLOR; e2.environment.background_color = Color(0.02, 0.008, 0.012)
	e2.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e2.environment.ambient_light_color = Color(0.5, 0.42, 0.45); e2.environment.ambient_light_energy = 0.55
	e2.environment.glow_enabled = true
	root.add_child(e2)
	var key = SpotLight3D.new(); key.spot_range = 25; key.spot_angle = 30; key.light_energy = 5; key.light_color = Color(1, 0.85, 0.7); root.add_child(key)
	var rim = OmniLight3D.new(); rim.light_color = Color(0.9, 0.15, 0.1); rim.light_energy = 4; rim.omni_range = 9; rim.position = Vector3(-2.5, 6, -2.5); root.add_child(rim)
	var cam = Camera3D.new(); root.add_child(cam)
	var hwp = xf * center
	cam.fov = 45
	cam.look_at_from_position(hwp + Vector3(5.5, 0.5, 13), hwp + Vector3(0, -0.5, 0))
	key.look_at_from_position(hwp + Vector3(3, 4, 7), hwp)
	for k in 5: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_cele.png")
	cam.fov = 32
	cam.look_at_from_position(hwp + hf * 4.5 + hr * 1.0 + hu * 0.4, hwp)
	key.look_at_from_position(hwp + hf * 4 + hu * 2.5 + hr * 1.5, hwp)
	for k in 5: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_oblicej.png")
	cam.fov = 38; key.light_energy = 9
	cam.look_at_from_position(Vector3(2.5, 3.0, 7.5), Vector3(0, 2.0, 0.5))
	key.look_at_from_position(Vector3(2, 5, 6), Vector3(0, 2, 0.5))
	for k in 5: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_telo.png")
	quit()
