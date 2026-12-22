extends Node3D
const OUT = "/tmp/claude-0/s/828822512574/sq2/mikrofon/"
var root: Node3D
func mat(c: Color, rough := 0.35, met := 0.12, cc := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = met; m.metallic_specular = 0.5
	if cc: m.clearcoat_enabled = true; m.clearcoat = 1.0; m.clearcoat_roughness = 0.08
	return m
func add(mesh: Mesh, n: String, xf := Transform3D.IDENTITY, p: Node3D = null) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); mi.name = n; mi.mesh = mesh; mi.transform = xf; (p if p else root).add_child(mi); mi.owner = root; return mi
func cyl(r1, r2, h, m, seg := 32) -> CylinderMesh:
	var c = CylinderMesh.new(); c.top_radius = r1; c.bottom_radius = r2; c.height = h; c.radial_segments = seg; c.material = m; return c
func lathe(prof: Array, m: Material, seg := 48) -> ArrayMesh:
	# prof: [[r, y], ...] revolve around Y
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(m)
	for i in prof.size():
		for j in seg + 1:
			var a = float(j) / seg * TAU
			st.set_uv(Vector2(float(j) / seg, float(i) / (prof.size() - 1)))
			st.add_vertex(Vector3(cos(a) * prof[i][0], prof[i][1], sin(a) * prof[i][0]))
	for i in prof.size() - 1:
		for j in seg:
			var a0 = i * (seg + 1) + j; var b0 = a0 + seg + 1
			for q in [a0, b0, a0 + 1, a0 + 1, b0, b0 + 1]: st.add_index(q)
	st.generate_normals(); st.generate_tangents(); return st.commit()
func grille_tex() -> ImageTexture:
	var W = 512; var im = Image.create(W, W, true, Image.FORMAT_RGBA8)
	for y in W:
		for x in W:
			var gx = abs(fmod(x + y, 16.0) - 8.0); var gy = abs(fmod(x - y + 1024.0, 16.0) - 8.0)
			var wire = min(gx, gy) < 2.6
			im.set_pixel(x, y, Color(0.95, 0.96, 0.98) if wire else Color(0.3, 0.3, 0.33))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func build() -> Node3D:
	root = Node3D.new(); root.name = "Microphone"
	var chrome = mat(Color(0.86, 0.87, 0.9), 0.12, 0.95)
	var black = mat(Color(0.35, 0.22, 0.09), 0.35, 0.12, true)     # Voxie brown
	var pink = mat(Color(1.0, 0.17, 0.84), 0.2, 0.12, true)       # Voxie magenta
	var gold = mat(Color(0.84, 0.63, 0.39), 0.25, 0.5)             # Voxie tan
	var cable_m = mat(Color(0.12, 0.08, 0.05), 0.5, 0.05)
	# --- stand base: weighted round base with rubber ring
	add(lathe([[0.0, 0.0], [0.2, 0.0], [0.215, 0.01], [0.215, 0.025], [0.19, 0.04], [0.06, 0.05], [0.035, 0.07], [0.0, 0.07]], black), "base")
	add(lathe([[0.2, 0.002], [0.217, 0.008], [0.217, 0.027], [0.2, 0.033]], pink, 64), "base_ring")
	# lower tube + clutch + upper tube
	var H1 = 0.75; var H2 = 0.55
	add(cyl(0.017, 0.017, H1, black), "tube_lower", Transform3D(Basis(), Vector3(0, 0.07 + H1 / 2, 0)))
	add(lathe([[0.017, 0.0], [0.03, 0.005], [0.032, 0.02], [0.03, 0.055], [0.022, 0.065], [0.012, 0.065]], chrome), "clutch", Transform3D(Basis(), Vector3(0, 0.07 + H1 - 0.03, 0)))
	add(cyl(0.008, 0.008, 0.05, chrome, 12), "clutch_knob_shaft", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.045, 0.07 + H1 - 0.005, 0)))
	add(cyl(0.016, 0.016, 0.02, pink, 16), "clutch_knob", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.07, 0.07 + H1 - 0.005, 0)))
	add(cyl(0.011, 0.011, H2, chrome), "tube_upper", Transform3D(Basis(), Vector3(0, 0.07 + H1 + H2 / 2 - 0.02, 0)))
	var top = 0.07 + H1 + H2 - 0.02
	# mic clip (angled)
	var clip = Node3D.new(); clip.name = "MicClip"; root.add_child(clip); clip.owner = root
	clip.transform = Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, top, 0))
	add(cyl(0.013, 0.013, 0.03, black), "clip_thread", Transform3D.IDENTITY, clip)
	var ring = TorusMesh.new(); ring.inner_radius = 0.022; ring.outer_radius = 0.032; ring.rings = 24; ring.ring_segments = 12; ring.material = black
	ring.inner_radius = 0.019; ring.outer_radius = 0.026
	add(ring, "clip_ring", Transform3D(Basis(), Vector3(0, 0.055, 0)), clip)
	add(cyl(0.007, 0.007, 0.03, black, 12), "clip_neck", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.03, 0.018)), clip)
	# --- microphone (handheld dynamic) sits in clip
	var mic = Node3D.new(); mic.name = "Mic"; clip.add_child(mic); mic.owner = root
	mic.transform = Transform3D(Basis(), Vector3(0, 0.0, 0))
	var body = lathe([[0.0, 0.0], [0.012, 0.0], [0.016, 0.006], [0.017, 0.03], [0.019, 0.08], [0.022, 0.13], [0.025, 0.17], [0.027, 0.19], [0.0, 0.19]], black, 48)
	add(body, "handle", Transform3D.IDENTITY, mic)
	# grip rings
	for k in 5:
		var yy = 0.095 + k * 0.012; var rr = 0.019 + (yy - 0.08) / 0.05 * 0.003 + 0.0008
		add(cyl(rr, rr, 0.005, pink, 40), "grip", Transform3D(Basis(), Vector3(0, yy, 0)), mic)
	# XLR end
	add(cyl(0.012, 0.012, 0.008, chrome, 24), "xlr", Transform3D(Basis(), Vector3(0, -0.003, 0)), mic)
	# gold collar + glitter band
	add(lathe([[0.027, 0.185], [0.032, 0.19], [0.033, 0.205], [0.03, 0.212]], gold, 48), "collar", Transform3D.IDENTITY, mic)
	# grille ball
	var gm = StandardMaterial3D.new(); gm.albedo_texture = grille_tex(); gm.metallic = 0.7; gm.roughness = 0.3; gm.uv1_scale = Vector3(4, 2, 1)
	var gp = []
	for i in 25:
		var t = float(i) / 24; var a = t * PI
		gp.append([0.047 * sin(a) + (0.031 if i == 0 else 0.0) * 0.0, 0.21 + 0.03 - 0.047 * cos(a) + 0.008 * sin(a)])
	gp[0][0] = 0.031
	add(lathe(gp, gm, 48), "grille", Transform3D(Basis(), Vector3(0, 0.0, 0)), mic)
	add(cyl(0.048, 0.048, 0.006, chrome, 48), "grille_band", Transform3D(Basis(), Vector3(0, 0.243, 0)), mic)
	# on/off switch + LED
	add(BoxMesh.new(), "switch", Transform3D(Basis.from_scale(Vector3(0.008, 0.02, 0.004)), Vector3(0, 0.125, 0.0225)), mic).mesh.material = gold
	var led = mat(Color(0.3, 1, 0.5), 0.2, 0.0); led.emission_enabled = true; led.emission = Color(0.3, 1, 0.5); led.emission_energy_multiplier = 2.0
	add(cyl(0.003, 0.003, 0.004, led, 10), "led", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.137, 0.0235)), mic)
	# party star sticker
	var star = PackedVector2Array()
	for i in 10:
		var a = float(i) / 10 * TAU + PI / 2; var r = 0.012 if i % 2 == 0 else 0.005
		star.append(Vector2(cos(a) * r, sin(a) * r))
	var smesh = ArrayMesh.new(); var arr = []; arr.resize(Mesh.ARRAY_MAX)
	var verts = PackedVector3Array(); var tri = Geometry2D.triangulate_polygon(star)
	for t in tri: verts.append(Vector3(star[t].x, star[t].y, 0))
	arr[Mesh.ARRAY_VERTEX] = verts; smesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var sm2 = mat(Color(0.3, 1.0, 0.45), 0.2, 0.1); sm2.emission_enabled = true; sm2.emission = Color(0.3, 1, 0.45); sm2.emission_energy_multiplier = 0.6; sm2.cull_mode = BaseMaterial3D.CULL_DISABLED; smesh.surface_set_material(0, sm2)
	add(smesh, "star", Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0.152, 0.0246)), mic)
	# cable: from mic bottom curving down along stand
	var pts = []
	var p0 = clip.transform * (mic.transform * Vector3(0, -0.01, 0))
	var ctrl = [p0, p0 + Vector3(0, -0.12, 0.08), Vector3(0.03, top - 0.3, 0.05), Vector3(0.025, 0.4, 0.03), Vector3(0.12, 0.06, 0.15), Vector3(0.35, 0.005, 0.3)]
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(cable_m)
	var path = []
	for i in ctrl.size() - 1:
		for k in 12:
			var t = k / 12.0
			var a = ctrl[max(i - 1, 0)]; var b = ctrl[i]; var c = ctrl[i + 1]; var d = ctrl[min(i + 2, ctrl.size() - 1)]
			path.append(0.5 * ((2.0 * b) + (-a + c) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (-a + 3.0 * b - 3.0 * c + d) * t * t * t))
	path.append(ctrl[-1])
	var R = 0.005; var S = 8
	for i in path.size():
		var tg = (path[min(i + 1, path.size() - 1)] - path[max(i - 1, 0)]).normalized()
		var nx = tg.cross(Vector3(0.3, 0.2, 1)).normalized(); var ny = tg.cross(nx)
		for j in S + 1:
			var a = float(j) / S * TAU
			st.add_vertex(path[i] + (nx * cos(a) + ny * sin(a)) * R)
	for i in path.size() - 1:
		for j in S:
			var a0 = i * (S + 1) + j; var b0 = a0 + S + 1
			for q in [a0, b0, a0 + 1, a0 + 1, b0, b0 + 1]: st.add_index(q)
	st.generate_normals(); add(st.commit(), "cable")
	return root
func _ready():
	var g = build()
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_scene(g, s); d.write_to_filesystem(s, OUT + "mikrofon.glb")
	add_child(g)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(0.1, 0.08, 0.14); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(0.55, 0.55, 0.65); add_child(e)
	var l = DirectionalLight3D.new(); add_child(l); l.rotation = Vector3(-0.5, 0.6, 0)
	var l2 = OmniLight3D.new(); add_child(l2); l2.position = Vector3(-0.5, 1.6, 0.8); l2.light_energy = 1.0; l2.omni_range = 4
	g.rotation.y = 0.5
	var mic = g.get_node("MicClip")
	var cam = Camera3D.new(); add_child(cam); cam.position = Vector3(0.0, 1.0, 2.6); cam.look_at(Vector3(0, 0.75, 0)); cam.fov = 40
	for i in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT + "mikrofon_cely.png")
	cam.position = Vector3(0.05, 1.55, 0.45); cam.look_at(Vector3(0, 1.43, 0)); cam.fov = 35
	for i in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT + "mikrofon_detail.png"); get_tree().quit()
