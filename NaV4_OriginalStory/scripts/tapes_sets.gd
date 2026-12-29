extends Node3D
## Kulisy kazet: ruin (spálené pódium), kitchen (vyhořelá kuchyně), museum (Frights & Hides), disco (DJ Rewind), bedroom (Emin pokoj)
const LABEL := {"ruin": "RECOVERED FROM THE FIRE", "kitchen": "RECOVERED FROM THE FIRE", "museum": "FRIGHTS & HIDES ARCHIVE", "disco": "DO NOT WATCH AFTER MIDNIGHT", "bedroom": "DO NOT WATCH AFTER MIDNIGHT"}
var kind := ""
var key := SpotLight3D.new()
var env := Environment.new()
var glows: Array = []        # [materiál, barva, fáze]
var fl: Array = []           # ohně
var ball: Node3D
var amb := .30
var R := RandomNumberGenerator.new()
var nz := {}

func mat(col, rough := .85, metal := 0.0, tex := "noise") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.roughness = rough
	m.metallic = metal
	if tex != "":
		if not nz.has(tex):
			var n := FastNoiseLite.new()
			n.frequency = .02 if tex == "noise" else .05
			n.fractal_octaves = 4
			var im: Image = n.get_seamless_image(256, 256)
			im.convert(Image.FORMAT_RGB8)
			for y in 256:
				for x in 256:
					var v: float = im.get_pixel(x, y).r
					if tex == "wood": v = .55 * v + .45 * absf(sin((x + v * 30.0) * .12)) if x % 64 > 1 else .15
					v = .45 + .55 * v
					im.set_pixel(x, y, Color(v, v, v))
			im.generate_mipmaps()
			nz[tex] = ImageTexture.create_from_image(im)
		m.albedo_texture = nz[tex]
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * .55
	return m
func box(p: Vector3, s: Vector3, m, r := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = m if m is Material else mat(m)
	mi.position = p
	mi.rotation = r
	add_child(mi)
	return mi
func cyl(p: Vector3, r0: float, r1: float, h: float, m: Material, r := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := CylinderMesh.new()
	b.top_radius = r0
	b.bottom_radius = r1
	b.height = h
	b.radial_segments = 20
	mi.mesh = b
	mi.material_override = m
	mi.position = p
	mi.rotation = r
	add_child(mi)
	return mi
func glow(col: Color, ph := -1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	glows.append([m, col, ph])
	return m
func label(s: String, p: Vector3, px: float, col: Color, r := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 96
	l.pixel_size = px / 96.0
	l.modulate = col
	l.outline_size = 0
	l.position = p
	l.rotation = r
	add_child(l)
	return l
func parts(p: Vector3, ext: Vector3, n: int, life: float, sz: float, col: Color, up: float) -> void:
	var cp := CPUParticles3D.new()
	cp.amount = n
	cp.lifetime = life
	cp.preprocess = life
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = ext
	cp.position = p
	cp.direction = Vector3.UP
	cp.spread = 40.0
	cp.gravity = Vector3(.05, up * .2, 0)
	cp.initial_velocity_min = absf(up) * .4
	cp.initial_velocity_max = absf(up)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * sz
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	cp.mesh = q
	add_child(cp)

func build(k: String, col: Color, col2: Color, id: String) -> void:
	kind = k
	R.seed = 7
	var we := WorldEnvironment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#050408")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = col.lerp(Color.WHITE, .6)
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	key.position = Vector3(.9, 3.9, 3.4)
	key.look_at_from_position(key.position, Vector3(0, 1.1, 0))
	key.spot_range = 9.0
	key.spot_angle = 34.0
	key.light_color = Color("#fff0dc")
	key.shadow_enabled = true
	add_child(key)
	match k:
		"ruin": _ruin(col, id)
		"kitchen": _kitchen(col)
		"museum": _museum(col, col2, id)
		"disco": _disco(col, col2)
		"bedroom": _bedroom(id == "nbunny")

func _burnt_shell(wall) -> void:
	var w := mat(wall)
	var ch := mat("#0c0a0a", .95)
	box(Vector3(0, 2.0, -2.6), Vector3(9, 4, .2), w)
	box(Vector3(-4.2, 2.0, 0), Vector3(.2, 4, 7), w)
	box(Vector3(4.2, 2.0, 0), Vector3(.2, 4, 7), w)
	for i in 26:        # opadaná omítka a saze
		var p := Vector3(R.randf_range(-4, 4), R.randf_range(.2, 3.8), -2.49)
		box(p, Vector3(R.randf_range(.2, .9), R.randf_range(.15, .8), .02), ch if i % 3 else mat("#4a3428"), Vector3(0, 0, R.randf_range(-.3, .3)))
	for i in 5:         # spadlé trámy
		box(Vector3(R.randf_range(-3.6, 3.6), R.randf_range(1.2, 2.6), R.randf_range(-2.2, -1.5)), Vector3(.18, 3.6, .2), ch, Vector3(R.randf_range(-.2, .2), 0, R.randf_range(.5, 1.2) * (1 if i % 2 else -1)))
	for i in 46:        # suť
		var s := R.randf_range(.05, .22)
		var x := R.randf_range(-3.6, 3.6)
		box(Vector3(x, s * .3, R.randf_range(-2.3, 1.5 if absf(x) > 1.0 else -1.2)), Vector3(s * 1.6, s, s), ch if i % 2 else mat("#2a201c"), Vector3(R.randf(), R.randf() * 3, R.randf()))
	for i in 7:         # visící kabely
		var x := R.randf_range(-3.4, 3.4)
		cyl(Vector3(x, 3.1, -1.9), .012, .012, R.randf_range(1.0, 2.0), mat(["#a02020", "#2040a0", "#a08020"][i % 3], .5, 0, ""), Vector3(0, 0, R.randf_range(-.35, .35)))
	parts(Vector3(0, .6, -.8), Vector3(3.4, .6, 1.4), 34, 3.6, .022, Color(1.0, .45, .10, .9), .5)
	parts(Vector3(0, .8, -1.6), Vector3(3.6, .3, .6), 12, 5.0, 1.0, Color(.10, .09, .09, .10), .3)
func _flame(p: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color("#ff7a20")
	l.omni_range = 3.6
	l.position = p + Vector3(0, .4, 0)
	add_child(l)
	var ms := []
	for i in 5:
		ms.append(cyl(p + Vector3(R.randf_range(-.14, .14), .16, R.randf_range(-.1, .1)), .0, .07, .36, glow(Color(1.0, .35 + .12 * i, .06))))
	fl.append([l, ms])

func _ruin(col: Color, id: String) -> void:
	_burnt_shell("#3a2620")
	var plank := mat("#33241c", .9, 0, "wood")
	box(Vector3(0, -.1, 0), Vector3(9, .2, 8), plank)
	for x in [-3.0, -2.55, 2.5, 2.95]:      # ohořelá opona
		for i in 4:
			var h := R.randf_range(1.0, 2.7)
			box(Vector3(x + i * .11 - .16, 3.7 - h / 2, -1.55 + (i % 2) * .06), Vector3(.12, h, .05), mat("#5a1018" if i % 2 else "#3a0a10"))
	box(Vector3(0, 3.62, -1.6), Vector3(7.2, .5, .1), mat("#4a0c14"))
	label("V  XIE'S", Vector3(-.1, 2.95, -2.44), .62, col.darkened(.25), Vector3(0, 0, .05))
	label("O", Vector3(-.82, 2.45, -2.42), .62, col.darkened(.4), Vector3(0, 0, -.9))
	for i in 9:       # žárovky, některé ještě blikají
		cyl(Vector3(-2.4 + i * .6, .06, 1.55), .05, .05, .1, glow(Color("#ffd070"), float(i)) if i % 3 != 1 else mat("#1a1414"))
	if id == "broken":
		for x in [-1.9, 1.9]:
			box(Vector3(x, .55, -1.1), Vector3(.9, 1.1, .5), mat("#141414"))
			for y in [.32, .80]: cyl(Vector3(x, y, -.84), .19, .19, .03, mat("#2a2a2a", .6), Vector3(PI / 2, 0, 0))
		cyl(Vector3(-.75, .55, .35), .015, .015, 1.1, mat("#888888", .4, .8, ""), Vector3(0, 0, .12))
	else:
		cyl(Vector3(1.75, .42, -.6), .5, .5, .05, mat("#5a4a40"))
		cyl(Vector3(1.75, .2, -.6), .05, .08, .4, mat("#2a2420"))
		cyl(Vector3(1.75, .53, -.6), .24, .26, .18, mat("#4a2a34"))
		for i in 5: cyl(Vector3(1.75 + cos(i * 1.26) * .15, .67, -.6 + sin(i * 1.26) * .15), .012, .012, .1, mat("#c0b090", .6, 0, ""))
		_flame(Vector3(-2.4, 0, -1.2))
		_flame(Vector3(2.9, 0, -1.7))
	amb = .24

func _kitchen(col: Color) -> void:
	_burnt_shell("#3a4244")
	for x in 12:
		for z in 9: box(Vector3(-3.6 + x * .66, -.05, -2.4 + z * .66), Vector3(.64, .1, .64), mat("#3c3a3c" if (x + z) % 2 else "#151416", .45))
	var st := mat("#6a6e72", .35, .5)
	box(Vector3(-1.9, .45, -1.9), Vector3(1.7, .9, .8), st)
	box(Vector3(1.9, .75, -2.0), Vector3(1.3, 1.5, .9), st)      # pec
	box(Vector3(1.9, .85, -1.54), Vector3(.8, .4, .04), glow(Color("#ff5a18"), -1.0))
	box(Vector3(0, 2.7, -2.2), Vector3(3.2, .5, .7), mat("#4a4c50", .4, .4))
	for i in 5: cyl(Vector3(-1.3 + i * .6, 2.1 - (i % 2) * .08, -2.1), .02, .14, .3, mat("#2c2c30", .3, .7))
	cyl(Vector3(-1.9, .93, -1.7), .28, .28, .04, mat("#8a6038"))
	cyl(Vector3(-1.9, .96, -1.7), .25, .25, .02, mat("#3a1810"))
	label("COCOA'S\nKITCHEN", Vector3(-2.3, 1.85, -2.40), .30, col.lightened(.2), Vector3(0, 0, -.06))
	parts(Vector3(0, .3, -.3), Vector3(1.6, .1, .8), 16, 4.5, .9, Color(.35, .25, .60, .08), .35)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff6a20")
	l.position = Vector3(1.9, .9, -1.2)
	l.omni_range = 2.6
	add_child(l)
	fl.append([l, []])
	amb = .42

func _museum(col: Color, col2: Color, id: String) -> void:
	box(Vector3(0, -.1, 0), Vector3(10, .2, 9), mat("#3a2230", .5, 0, "wood"))
	box(Vector3(0, 2.0, -2.8), Vector3(10, 4, .2), mat("#28352c"))
	box(Vector3(0, .5, -2.66), Vector3(10, 1.0, .1), mat("#241812", .6, 0, "wood"))
	for s in [-1, 1]: box(Vector3(4.6 * s, 2.0, 0), Vector3(.2, 4, 8), mat("#28352c"))
	label("FRIGHTS & HIDES", Vector3(0, 3.05, -2.64), .52, col)
	box(Vector3(0, 2.72, -2.66), Vector3(5.2, .04, .03), glow(col, -1.0))
	box(Vector3(0, 3.46, -2.66), Vector3(5.2, .04, .03), glow(col2, -1.0))
	var brass := mat("#b08838", .3, .8, "")
	for i in 6:          # zábrana
		var x := -2.5 + i * 1.0
		if absf(x) < 1.0 and id != "advert": continue
		cyl(Vector3(x, .45, 1.15), .02, .03, .9, brass)
		cyl(Vector3(x, .92, 1.15), .05, .05, .05, brass)
		if i < 5 and (i + .5) * 1.0 - 2.5 != 0.0 and i != 2: box(Vector3(x + .5, .78, 1.15), Vector3(1.0, .05, .05), mat("#8a1020"))
	# vitríny
	for x in [-2.9, 1.9 if id == "advert" else 2.9]:
		box(Vector3(x, .06, -2.0), Vector3(1.3, .12, 1.1), mat("#1c1410", .5))
		for q in [Vector2(-.6, -.5), Vector2(.6, -.5), Vector2(-.6, .5), Vector2(.6, .5)]:
			box(Vector3(x + q.x, 1.4, -2.0 + q.y), Vector3(.05, 2.6, .05), mat("#1c1410", .5))
		box(Vector3(x, 2.72, -2.0), Vector3(1.3, .08, 1.1), mat("#1c1410", .5))
	if id != "advert":
		cyl(Vector3(-2.9, .5, -2.0), .25, .3, .8, mat("#4a4038"))
		cyl(Vector3(2.9, .5, -2.0), .25, .3, .8, mat("#4a4038"))
		box(Vector3(-2.9, 1.1, -2.0), Vector3(.45, .4, .4), mat("#4a3020"))        # pozůstatky
		for e in [-.1, .1]: box(Vector3(-2.9 + e, 1.14, -1.79), Vector3(.08, .08, .02), mat("#101010"))
		cyl(Vector3(2.9, 1.0, -2.0), .17, .17, .28, mat("#602040"))
	for i in 4:           # plakáty
		var x: float = [-1.55, -.75, .85, 1.6][i]
		if id == "advert" and i > 1: continue
		box(Vector3(x, 1.75, -2.64), Vector3(.6, .85, .04), mat("#201610", .5))
		box(Vector3(x, 1.75, -2.61), Vector3(.52, .77, .02), mat(["#8a6a3a", "#5a2a5a", "#3a5a4a", "#7a2a20"][i]))
		label(["SINCE\n1980", "LAST\nSHOW", "NO\nEXIT", "ASK\nHIM"][i], Vector3(x, 1.75, -2.59), .15, Color("#efe4c8"))
	parts(Vector3(0, 1.4, .4), Vector3(2.6, 1.2, 1.6), 30, 6.0, .014, Color(1, 1, .9, .35), .05)
	amb = .30 if id != "advert" else .55

func _disco(col: Color, col2: Color) -> void:
	var cs := [col, col2, Color("#3a5aff"), Color("#ff3a9a")]
	for x in 10:
		for z in 8: box(Vector3(-3.6 + x * .8, -.05, -2.6 + z * .8), Vector3(.76, .1, .76), glow(cs[(x * 3 + z * 5) % 4].darkened(.45), float((x * 7 + z * 3) % 8)))
	box(Vector3(0, 2.0, -3.0), Vector3(10, 4, .2), mat("#1a1030"))
	for s in [-1, 1]:
		box(Vector3(4.4 * s, 2.0, 0), Vector3(.2, 4, 8), mat("#1a1030"))
		box(Vector3(2.4 * s, .95, -1.9), Vector3(1.0, 1.9, .7), mat("#121018", .5))
		for y in [.45, 1.05, 1.55]: cyl(Vector3(2.4 * s, y, -1.54), .26 if y < 1.4 else .12, .26 if y < 1.4 else .12, .04, mat("#2c2838", .5), Vector3(PI / 2, 0, 0))
	for i in 7:       # hvězdy a měsíc z Emina obrázku
		label("★", Vector3(-3.3 + i * 1.1, 2.6 + (i % 3) * .4, -2.86), .3, col2 if i % 2 else col, Vector3(0, 0, i * .7))
	# gramofony po stranách
	for s in [-1, 1]:
		box(Vector3(1.05 * s, .42, .15), Vector3(.7, .84, .6), mat("#2a1c4a", .5))
		var d := cyl(Vector3(1.05 * s, .86, .15), .24, .24, .03, mat("#101014", .25))
		d.set_meta("spin", 1)
		cyl(Vector3(1.05 * s, .88, .15), .08, .08, .02, glow(col2))
	ball = Node3D.new()
	ball.position = Vector3(0, 3.35, -.9)
	add_child(ball)
	var sm := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = .32
	sp.height = .64
	sp.radial_segments = 12
	sp.rings = 7
	sm.mesh = sp
	sm.material_override = mat("#e0e0ff", .1, .9, "")
	ball.add_child(sm)
	amb = .34

func _bedroom(dark := false) -> void:
	var r: Node3D = load("res://models/ema_room.glb").instantiate()
	r.position = -Vector3(.1, 0, -.9)
	add_child(r)
	if dark:        # světlé stěny by žluté světlo vybílilo a noční můra by se ztratila
		var done := {}
		for m in r.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var o = m.get_active_material(i)
				if not o is BaseMaterial3D:
					continue
				if not done.has(o):
					done[o] = o.duplicate()
					done[o].albedo_color = Color(o.albedo_color.r * .22, o.albedo_color.g * .20, o.albedo_color.b * .30, o.albedo_color.a)
				m.set_surface_override_material(i, done[o])
	parts(Vector3(0, 1.2, .4), Vector3(1.8, 1.0, 1.2), 18, 6.0, .012, Color(.8, .8, 1, .3), .04)
	amb = .10

func tick(_dt: float, t: float, k: float, show: float, b: float) -> void:
	key.light_energy = (4.6 if kind != "bedroom" else 1.5) * k
	env.ambient_light_energy = amb * 1.7 * (k if k > 0.0 else .05)
	for q in fl:
		var n := .75 + .25 * sin(t * 11.0) + .15 * sin(t * 23.7)
		q[0].light_energy = 1.7 * n * (1.0 if k > 0.0 else .25)
		for i in q[1].size(): q[1][i].scale = Vector3(1, .8 + .4 * absf(sin(t * (7.0 + i) + i)), 1)
	for q in glows:
		var on := 1.0
		if q[2] >= 0.0:
			on = 1.0 if int(b * 2.0 + q[2]) % 4 == 0 else .30
			if kind == "ruin": on = 1.0 if sin(t * 5.0 + q[2] * 9.0) > .1 else .12
		if k <= 0.0 and show <= 0.0: on *= .12
		q[0].albedo_color = Color(q[1].r * on, q[1].g * on, q[1].b * on)
	if ball: ball.rotation.y = t * .8
