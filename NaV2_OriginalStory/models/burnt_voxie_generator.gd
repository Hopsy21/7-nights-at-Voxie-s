extends SceneTree
## Burnt Voxie v2 (7NaV2) – nový model od základu: zaoblené tvary, ohořelá popraskaná srst se žhavými prasklinami,
## otevřená čelist se zuby, vypálené oko s endo-bulvou, díra v hrudi s endo žebry a kabely, chybějící předloktí s endo rukou,
## uhořelé ucho, roztavený motýlek, loupající se materiál.
var rng = RandomNumberGenerator.new()
var root3: Node3D
var nz := FastNoiseLite.new()
var holes = []   # [center, radius]

func tex(base: Color, seed: int) -> ImageTexture:
	var S = 512; var im = Image.create(S, S, false, Image.FORMAT_RGBA8)
	var n1 = FastNoiseLite.new(); n1.seed = seed; n1.frequency = 0.01
	var n2 = FastNoiseLite.new(); n2.seed = seed + 1; n2.frequency = 0.05
	var fur = FastNoiseLite.new(); fur.seed = seed + 3; fur.frequency = 0.25
	var cr = FastNoiseLite.new(); cr.seed = seed + 2; cr.noise_type = FastNoiseLite.TYPE_CELLULAR; cr.frequency = 0.02; cr.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	for y in S:
		for x in S:
			var a = (n1.get_noise_2d(x, y) + 1) * 0.5; var g = (n2.get_noise_2d(x, y) + 1) * 0.5; var f = (fur.get_noise_2d(x * 0.3, y) + 1) * 0.5
			var crack = 1.0 - clampf(cr.get_noise_2d(x, y) * 6.0 + 0.5, 0, 1)
			var charc = Color(0.035, 0.03, 0.025)
			var c = charc.lerp(base * 0.7, clampf((a - 0.45) * 2.5, 0, 1) * 0.85)      # zbytky původní barvy
			c = c.lerp(Color(0.3, 0.29, 0.27), clampf((g - 0.75) * 3.0, 0, 1) * 0.5)  # popel
			c *= lerpf(0.8, 1.15, f)                                                # struktura srsti
			if crack > 0.9:
				var h = clampf((crack - 0.9) * 10.0, 0, 1)
				c = Color(0.015, 0.01, 0.005).lerp(Color(0.95, 0.32, 0.04), h * clampf((a - 0.5) * 3.0, 0, 1) * 0.8)
			im.set_pixel(x, y, Color(c.r, c.g, c.b, 1))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func mat_tex(t: Texture2D) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_texture = t; m.uv1_triplanar = true; m.uv1_scale = Vector3(2.2, 2.2, 2.2); m.roughness = 1.0; return m
func mat(c: Color, r = 0.8, met = 0.0, em = Color.BLACK, ee = 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; m.metallic = met
	if ee > 0: m.emission_enabled = true; m.emission = em; m.emission_energy_multiplier = ee
	return m

## zaoblený kvádr: jemně dělená krychle -> zaoblení hran -> šum (ohořelé hrboly, propadliny) -> vyřezání děr
func rbox(name: String, center: Vector3, size: Vector3, round: float, m: Material, dent := 0.03, rot := Vector3.ZERO, sag := 0.0) -> MeshInstance3D:
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N = 10; var h = size / 2; var r = min(round, min(h.x, min(h.y, h.z)) * 0.95); var inner = h - Vector3(r, r, r)
	var xf = Transform3D(Basis.from_euler(rot), center)
	var faces = [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	var P = func(n: Vector3, u: Vector3, v: Vector3, i: int, j: int) -> Vector3:
		var p = (n + u * (2.0 * i / N - 1.0) + v * (2.0 * j / N - 1.0)) * h
		var q = p.clamp(-inner, inner); var d = p - q
		var w = q + (d.normalized() * r if d.length() > 0.0001 else Vector3.ZERO)
		var wn = (d.normalized() if d.length() > 0.0001 else n)
		var gw = xf * w
		var dd = nz.get_noise_3dv(gw * 5.0) * dent + nz.get_noise_3dv(gw * 17.0) * dent * 0.3
		w += wn * dd
		w.y -= sag * (1.0 - (w.y + h.y) / (2 * h.y)) * abs(wn.x + wn.z) * (nz.get_noise_3dv(gw * 3.0) + 1.0)
		return xf * w
	for f in faces:
		for i in N:
			for j in N:
				var a = P.call(f[0], f[1], f[2], i, j); var b = P.call(f[0], f[1], f[2], i + 1, j); var c = P.call(f[0], f[1], f[2], i + 1, j + 1); var d = P.call(f[0], f[1], f[2], i, j + 1)
				for tri in [[a, c, b], [a, d, c]]:
					var cen = (tri[0] + tri[1] + tri[2]) / 3; var cut = false
					for hl in holes:
						if cen.distance_to(hl[0]) < hl[1] * (1.0 + nz.get_noise_3dv(cen * 20.0) * 0.35): cut = true
					if cut: continue
					for p in tri: st.add_vertex(p)
	st.index(); st.generate_normals()
	var mi = MeshInstance3D.new(); mi.name = name; mi.mesh = st.commit(); mi.material_override = m; root3.add_child(mi); return mi

func cyl(name: String, a: Vector3, b: Vector3, r: float, m: Material, r2 := -1.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r if r2 < 0 else r2; c.height = a.distance_to(b); c.radial_segments = 10; c.rings = 1; mi.mesh = c; mi.material_override = m; mi.name = name; root3.add_child(mi)
	var d = (b - a).normalized(); var ax = Vector3.UP.cross(d); var bs = Basis(ax.normalized(), Vector3.UP.angle_to(d)) if ax.length() > 0.001 else (Basis() if d.y > 0 else Basis(Vector3.RIGHT, PI))
	mi.global_transform = Transform3D(bs, (a + b) / 2); return mi
func sph(name: String, p: Vector3, r: float, m: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 16; s.rings = 8; mi.mesh = s; mi.material_override = m; mi.name = name; root3.add_child(mi); mi.global_position = p; return mi
func box(name: String, p: Vector3, s: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; mi.name = name; root3.add_child(mi); mi.global_transform = Transform3D(Basis.from_euler(rot), p); return mi

func cable(a: Vector3, out: Vector3, length: float, r: float, m: Material):
	var segs = 7; var pts = []
	var ph = rng.randf() * 10
	for i in segs + 1:
		var t = float(i) / segs
		pts.append(a + out * length * 0.5 * t + Vector3(sin(t * 4 + ph) * 0.02, -length * t * t, cos(t * 3 + ph) * 0.02))
	for i in segs: cyl("Cable", pts[i], pts[i + 1], r, m)
	sph("CableTip", pts[segs], r * 1.1, mat(Color(0.7, 0.5, 0.3), 0.3, 0.9))

func rim(center: Vector3, normal: Vector3, rad: float, m: Material):
	var bs = Basis(Vector3.UP.cross(normal).normalized(), Vector3.UP.angle_to(normal)) if Vector3.UP.cross(normal).length() > 0.01 else Basis()
	var inside = mat(Color(0.012, 0.008, 0.006), 1.0)
	var back = MeshInstance3D.new(); var cm = CylinderMesh.new(); cm.top_radius = rad * 0.95; cm.bottom_radius = rad * 0.95; cm.height = 0.01; back.mesh = cm; back.material_override = inside; back.name = "HoleBack"; root3.add_child(back)
	back.global_transform = Transform3D(bs, center - normal * rad * 0.9)
	for i in 16:
		var an = TAU * i / 16.0 + rng.randf_range(-0.12, 0.12)
		var f = box("TornEdge", Vector3.ZERO, Vector3(rad * rng.randf_range(0.25, 0.4), 0.008, rad * rng.randf_range(0.18, 0.32)), m)
		var lp = Vector3(cos(an), 0, sin(an)) * rad
		f.global_transform = Transform3D(bs * Basis(Vector3.UP, -an) * Basis(Vector3.FORWARD, rng.randf_range(-0.9, -0.3)), center + bs * lp - normal * 0.01)

func flakes(target: MeshInstance3D, count: int, outm: Material, inm: Material):
	var a = target.mesh.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var Nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for c in count:
		var i = rng.randi() % V.size(); var w = V[i]; var n = Nn[i].normalized()
		var f = Node3D.new(); f.name = "PeelFlake"; root3.add_child(f)
		var t = n.cross(Vector3.UP); if t.length() < 0.1: t = n.cross(Vector3.RIGHT)
		t = t.normalized().rotated(n, rng.randf() * TAU); f.global_transform = Transform3D(Basis(t, n, n.cross(t).normalized()), w)
		var L = rng.randf_range(0.05, 0.11); var W = L * rng.randf_range(0.5, 0.85); var curl = rng.randf_range(1.0, 2.4); var segs = 5
		var z = 0.0; var y = 0.0
		for k in segs:
			var ang = curl * float(k) / segs
			var sl = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = Vector3(W * (1.0 - 0.12 * k), 0.004, L / segs * 1.05); sl.mesh = bm; sl.material_override = outm if k < 3 else inm
			f.add_child(sl); sl.position = Vector3(0, y + 0.002, z + L / segs * 0.5); sl.rotation = Vector3(-ang, 0, 0)
			z += cos(ang) * L / segs; y += sin(ang) * L / segs
		var sc = MeshInstance3D.new(); var sb = BoxMesh.new(); sb.size = Vector3(W, 0.002, L * 0.9); sc.mesh = sb; sc.material_override = inm; f.add_child(sc); sc.position = Vector3(0, 0.0005, L * 0.45)

func _init():
	rng.seed = 777; nz.seed = 4242; nz.frequency = 1.0
	root3 = Node3D.new(); root3.name = "BurntVoxie"; root.add_child(root3)
	var furT = tex(Color(0.32, 0.22, 0.14), 10); var tanT = tex(Color(0.5, 0.4, 0.28), 20)
	var fur = mat_tex(furT); var tan = mat_tex(tanT)
	var paw = mat_tex(tex(Color(0.3, 0.18, 0.07), 30))
	var bow = mat(Color(0.25, 0.03, 0.18), 1.0)
	var endo = mat(Color(0.3, 0.28, 0.26), 0.45, 0.85); var endoD = mat(Color(0.1, 0.095, 0.09), 0.5, 0.8)
	var teeth = mat(Color(0.32, 0.27, 0.17), 0.8); var mouth = mat(Color(0.02, 0.01, 0.01), 1.0)
	var red = mat(Color(0.6, 0, 0), 0.4, 0.0, Color(1, 0.03, 0), 3.0)
	var outF = mat(Color(0.045, 0.04, 0.035), 1.0); var inF = mat(Color(0.28, 0.15, 0.06), 1.0)
	# ---------- NOHY ----------
	rbox("ThighL", Vector3(-0.2, 0.58, 0), Vector3(0.27, 0.46, 0.31), 0.09, fur, 0.02)
	holes = [[Vector3(0.24, 0.22, 0.15), 0.08]]
	rbox("ShinR", Vector3(0.2, 0.2, 0), Vector3(0.25, 0.33, 0.29), 0.08, fur, 0.02, Vector3.ZERO, 0.03)
	holes = []
	rbox("ShinL", Vector3(-0.2, 0.2, 0), Vector3(0.25, 0.33, 0.29), 0.08, fur, 0.02, Vector3.ZERO, 0.03)
	rbox("ThighR", Vector3(0.2, 0.58, 0), Vector3(0.27, 0.46, 0.31), 0.09, fur, 0.02)
	rbox("FootL", Vector3(-0.2, 0.055, 0.05), Vector3(0.31, 0.11, 0.41), 0.045, paw, 0.012)
	rbox("FootR", Vector3(0.2, 0.055, 0.05), Vector3(0.31, 0.11, 0.41), 0.045, paw, 0.012, Vector3(0, -0.15, 0))
	cyl("EndoShin", Vector3(0.2, 0.08, 0.0), Vector3(0.2, 0.4, 0.0), 0.025, endo); rim(Vector3(0.24, 0.22, 0.145), Vector3(0.3, 0, 1).normalized(), 0.075, outF)
	# ---------- TRUP ----------
	holes = [[Vector3(0.12, 1.25, 0.29), 0.17]]
	var torso = rbox("Torso", Vector3(0, 1.21, 0), Vector3(0.82, 0.74, 0.58), 0.16, fur, 0.035, Vector3.ZERO, 0.04)
	var belly = rbox("Belly", Vector3(-0.02, 1.15, 0.28), Vector3(0.52, 0.5, 0.06), 0.03, tan, 0.012)
	holes = []
	# endo hrudník za dírou: páteř, žebra, kabely
	cyl("Spine", Vector3(0.0, 0.9, 0.0), Vector3(0.0, 1.6, 0.0), 0.04, endoD)
	for k in 4:
		var y = 1.12 + k * 0.07
		cyl("Rib", Vector3(-0.05, y, 0.1), Vector3(0.28, y - 0.02, 0.12), 0.012, endo)
	var cc = [Color(0.6, 0.05, 0.03), Color(0.05, 0.05, 0.05), Color(0.7, 0.55, 0.08), Color(0.1, 0.2, 0.6)]
	for k in 7: cable(Vector3(0.12 + rng.randf_range(-0.08, 0.08), 1.3, 0.22), Vector3(rng.randf_range(-0.3, 0.3), 0, 0.6), rng.randf_range(0.18, 0.4), 0.008, mat(cc[k % 4], 0.6))
	rim(Vector3(0.12, 1.25, 0.3), Vector3(0, 0, 1), 0.16, outF)
	# roztavený motýlek – jen levá půlka + ohořelý pahýl
	rbox("BowL", Vector3(-0.11, 1.53, 0.31), Vector3(0.18, 0.13, 0.06), 0.03, bow, 0.015, Vector3(0, 0, 0.25), 0.03)
	rbox("BowKnot", Vector3(0.0, 1.53, 0.32), Vector3(0.06, 0.07, 0.05), 0.02, bow, 0.01)
	rbox("BowRStub", Vector3(0.07, 1.51, 0.31), Vector3(0.07, 0.06, 0.04), 0.02, outF, 0.012, Vector3(0, 0, -0.5))
	# ---------- PAŽE ----------
	rbox("UpperArmL", Vector3(-0.61, 1.31, 0.02), Vector3(0.38, 0.47, 0.28), 0.1, fur, 0.025, Vector3(0, 0, -0.35))
	rbox("ForeArmL", Vector3(-0.77, 0.97, 0.08), Vector3(0.29, 0.42, 0.28), 0.09, fur, 0.025, Vector3(0.15, 0, -0.1), 0.03)
	rbox("PawL", Vector3(-0.8, 0.77, 0.12), Vector3(0.25, 0.2, 0.26), 0.07, paw, 0.015)
	for k in 3: rbox("Claw", Vector3(-0.88 + k * 0.08, 0.66, 0.2), Vector3(0.03, 0.08, 0.03), 0.012, endoD, 0.0, Vector3(0.4, 0, 0))
	# pravá: rameno + utržené předloktí -> endo kost + pařát
	rbox("UpperArmR", Vector3(0.61, 1.31, 0.02), Vector3(0.38, 0.47, 0.28), 0.1, fur, 0.025, Vector3(0, 0, 0.35), 0.03)
	var elbow = Vector3(0.71, 1.07, 0.05)
	rim(elbow + Vector3(0, -0.01, 0), Vector3(0.25, -1, 0).normalized(), 0.1, outF)
	sph("EndoElbow", elbow, 0.05, endoD)
	var wrist = Vector3(0.8, 0.73, 0.14)
	cyl("EndoRadius", elbow, wrist, 0.022, endo); cyl("EndoUlna", elbow + Vector3(0.03, 0, -0.02), wrist + Vector3(0.03, 0, -0.03), 0.016, endo)
	cyl("Piston", elbow + Vector3(-0.03, -0.02, 0.03), elbow.lerp(wrist, 0.6) + Vector3(-0.03, 0, 0.03), 0.012, endoD)
	sph("EndoWrist", wrist, 0.035, endoD)
	box("EndoPalm", wrist + Vector3(0, -0.06, 0.01), Vector3(0.12, 0.08, 0.05), endo)
	for k in 4:
		var b0 = wrist + Vector3(-0.045 + k * 0.03, -0.1, 0.02)
		var b1 = b0 + Vector3(0, -0.07, 0.03); var b2 = b1 + Vector3(0, -0.05, 0.05)
		cyl("Finger", b0, b1, 0.009, endo); sph("Knuckle", b1, 0.012, endoD); cyl("Finger", b1, b2, 0.008, endo)
	for k in 5: cable(elbow + Vector3(rng.randf_range(-0.04, 0.04), -0.02, rng.randf_range(-0.04, 0.04)), Vector3(rng.randf_range(-0.2, 0.4), 0, rng.randf_range(-0.2, 0.3)), rng.randf_range(0.12, 0.3), 0.007, mat(cc[k % 4], 0.6))
	# ---------- HLAVA (lehce nakloněná) ----------
	var hc = Vector3(-0.05, 1.92, 0.0); var hr = Vector3(0.05, 0.12, -0.12)
	var hb = Basis.from_euler(hr)
	var H = func(p: Vector3) -> Vector3: return hc + hb * (p - Vector3(-0.07, 1.9, -0.02))
	var eyeL = H.call(Vector3(-0.26, 2.01, 0.34))
	holes = [[eyeL + hb * Vector3(0, 0, 0.06), 0.11], [H.call(Vector3(0.3, 2.25, 0.2)), 0.09]]
	var head = rbox("Head", hc, Vector3(0.98, 0.86, 0.8), 0.2, fur, 0.035, hr, 0.035)
	holes = []
	# čenich nahoře + spadlá čelist
	var mz = H.call(Vector3(-0.02, 1.82, 0.38))
	rbox("MuzzleUpper", mz, Vector3(0.44, 0.16, 0.25), 0.06, tan, 0.015, hr)
	box("Mouth", H.call(Vector3(-0.02, 1.72, 0.32)), Vector3(0.38, 0.14, 0.2), mouth, hr)
	var jaw = H.call(Vector3(-0.02, 1.64, 0.36))
	var jr = hr + Vector3(0.45, 0, 0.08)
	rbox("Jaw", jaw, Vector3(0.4, 0.1, 0.24), 0.04, tan, 0.012, jr, 0.02)
	rbox("Nose", H.call(Vector3(-0.03, 1.88, 0.5)), Vector3(0.15, 0.1, 0.07), 0.035, mat(Color(0.03, 0.02, 0.01), 0.3), 0.01, hr)
	for k in 6:
		var x = -0.18 + k * 0.07
		if k == 2: continue  # vyražený zub
		var t = box("ToothU", H.call(Vector3(x - 0.02, 1.74, 0.48)), Vector3(0.045, 0.06 + rng.randf() * 0.02, 0.03), teeth, hr + Vector3(0, 0, rng.randf_range(-0.2, 0.2)))
	var jb = Basis.from_euler(jr)
	for k in 5:
		var x = -0.15 + k * 0.07
		box("ToothL", jaw + jb * Vector3(x, 0.07, 0.1), Vector3(0.045, 0.055, 0.03), teeth, jr + Vector3(0, 0, rng.randf_range(-0.25, 0.25)))
	cyl("JawHinge", H.call(Vector3(-0.22, 1.73, 0.28)), jaw + jb * Vector3(-0.2, 0, -0.05), 0.012, endo)
	cyl("JawHinge", H.call(Vector3(0.18, 1.73, 0.28)), jaw + jb * Vector3(0.2, 0, -0.05), 0.012, endo)
	# levé oko vypálené: díra, endo bulva, rudá zornice
	rim(eyeL + hb * Vector3(0, 0, 0.07), hb * Vector3(0, 0, 1), 0.1, outF)
	sph("EndoEyeball", eyeL + hb * Vector3(0, 0, -0.01), 0.075, mat(Color(0.5, 0.47, 0.42), 0.3))
	sph("PupilL", eyeL + hb * Vector3(0, 0, 0.06), 0.028, red)
	# pravé oko: roztavené, stéká dolů, svítí
	var eyeR = H.call(Vector3(0.11, 2.09, 0.4))
	rbox("EyeWhiteR", eyeR, Vector3(0.2, 0.17, 0.05), 0.04, mat(Color(0.22, 0.2, 0.17), 0.7), 0.008, hr, 0.05)
	rbox("EyeDrip", eyeR + Vector3(0.02, -0.1, 0.01), Vector3(0.05, 0.1, 0.03), 0.02, mat(Color(0.2, 0.18, 0.15), 0.7), 0.006, hr)
	sph("PupilR", eyeR + hb * Vector3(0, -0.01, 0.035), 0.03, red)
	var gl = OmniLight3D.new(); gl.light_color = Color(1, 0.05, 0); gl.light_energy = 0.6; gl.omni_range = 0.6; root3.add_child(gl); gl.global_position = (eyeL + eyeR) / 2 + hb * Vector3(0, 0, 0.25); gl.name = "EyeGlow"
	# uši: levé natržené, pravé uhořelé -> pahýl s endo tyčí
	rbox("EarL", H.call(Vector3(-0.45, 2.25, -0.03)), Vector3(0.26, 0.24, 0.16), 0.08, fur, 0.02, hr + Vector3(0, 0, 0.25))
	rbox("EarLInner", H.call(Vector3(-0.45, 2.26, 0.055)), Vector3(0.13, 0.11, 0.03), 0.03, mat(Color(0.2, 0.08, 0.08), 1.0), 0.006, hr + Vector3(0, 0, 0.25))
	var eb = H.call(Vector3(0.14, 2.3, -0.06))
	rbox("EarRStub", eb, Vector3(0.2, 0.08, 0.13), 0.03, outF, 0.015, hr)
	cyl("EarRod", eb, eb + Vector3(0.05, 0.2, 0.0), 0.012, endo); sph("EarRodEnd", eb + Vector3(0.05, 0.2, 0), 0.02, endoD)
	rim(H.call(Vector3(0.3, 2.25, 0.21)), hb * Vector3(0.5, 0.3, 1).normalized(), 0.085, outF)
	sph("SkullEndo", H.call(Vector3(0.3, 2.22, 0.12)), 0.07, endo)
	# ---------- loupání + uhlíky ----------
	for t in [torso, head]: flakes(t, 26, outF, inF)
	for nm in ["ThighL", "ThighR", "UpperArmL", "UpperArmR", "ForeArmL"]: flakes(root3.get_node(nm), 6, outF, inF)
	var emb = mat(Color(1, 0.4, 0.05), 0.5, 0.0, Color(1, 0.35, 0.05), 3.0)
	for i in 8:
		var tg: MeshInstance3D = [torso, head, root3.get_node("ThighL"), root3.get_node("UpperArmR")][i % 4]
		var V = tg.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var p = V[rng.randi() % V.size()]
		sph("Ember", p, rng.randf_range(0.005, 0.01), emb)
	# ---------- export ----------
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(root3, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/burnt_voxie.glb")
	print("exported")
	root.size = Vector2i(1280, 720)
	var env = WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.03, 0.02, 0.02)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.85, 0.75, 0.7); env.environment.ambient_light_energy = 0.55; env.environment.glow_enabled = true; env.environment.glow_intensity = 0.6; root.add_child(env)
	var k = DirectionalLight3D.new(); k.rotation = Vector3(-0.45, 0.5, 0); k.light_energy = 1.4; k.shadow_enabled = true; root.add_child(k)
	var rl = OmniLight3D.new(); rl.light_color = Color(1, 0.4, 0.15); rl.light_energy = 2.5; rl.omni_range = 5; rl.position = Vector3(-1.2, 2.2, -1.2); root.add_child(rl)
	var cam = Camera3D.new(); root.add_child(cam)
	var i = 0
	for v in [[Vector3(0.6, 1.5, 3.6), Vector3(0, 1.25, 0), 42], [Vector3(2.4, 1.7, 2.3), Vector3(0, 1.25, 0), 42], [Vector3(0.35, 2.0, 1.5), Vector3(-0.05, 1.9, 0), 38], [Vector3(1.6, 1.2, 1.4), Vector3(0.45, 1.05, 0.1), 40]]:
		cam.fov = v[2]; cam.look_at_from_position(v[0], v[1])
		for q in 5: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/home/user/Project/burnt_voxie_%d.png" % i); i += 1
	quit()
