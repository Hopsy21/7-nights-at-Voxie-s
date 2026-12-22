extends Node3D
## Emin pokojíček: model, světla, bouřka za oknem, kazeťák, závěsy, plakáty, plyšová Cocoa
var game
var m := {}
var sky: ShaderMaterial
var wet := []            # materiály deště a skla
var moon: OmniLight3D
var night: OmniLight3D
var fairy := []          # [světlo, základní síla]
var flash_l: OmniLight3D
var fairy_mats := []
var night_mat: StandardMaterial3D
var plush: Node3D
var dim := 1.0           # 0..1: světýlka při příchodu Dark Nighttime zhasínají
var reel_v := 1.0        # rychlost pásku
var base := {}
func quad(w: float, h: float, mat: Material, pos: Vector3, rot: Vector3, par: Node3D = self) -> MeshInstance3D:
	var q = MeshInstance3D.new()
	var qm = QuadMesh.new()
	qm.size = Vector2(w, h)
	q.mesh = qm
	q.material_override = mat
	q.position = pos
	q.rotation = rot
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(q)
	return q
func omni(c: String, e: float, r: float, p: Vector3) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.light_color = Color(c)
	l.light_energy = e
	l.omni_range = r
	l.position = p
	add_child(l)
	return l
func _sh(p: String) -> ShaderMaterial:
	var s = ShaderMaterial.new()
	s.shader = load(p)
	return s
func _ready() -> void:
	var g = load("res://models/ema_room.glb").instantiate()
	add_child(g)
	for n in g.find_children("*", "Node3D", true, false):
		m[String(n.name)] = n
		base[String(n.name)] = n.transform
	for i in 3:
		var mi: MeshInstance3D = m["fairy_%d" % i]
		for s in mi.mesh.get_surface_count():
			var mt = mi.mesh.surface_get_material(s).duplicate()
			mi.set_surface_override_material(s, mt)
			fairy_mats.append([mt, i])
	var nl: MeshInstance3D = m["nightlight"]
	night_mat = nl.mesh.surface_get_material(0).duplicate()
	nl.set_surface_override_material(0, night_mat)
	# venku
	sky = _sh("res://scripts/storm_sky.gdshader")
	quad(9.0, 6.2, sky, Vector3(6.4, 2.0, 0), Vector3(0, -PI / 2, 0))
	var r1 = _sh("res://scripts/rain_sheet.gdshader")
	quad(3.4, 2.6, r1, Vector3(3.0, 1.6, 0), Vector3(0, -PI / 2, 0))
	var r2 = _sh("res://scripts/rain_sheet.gdshader")
	r2.set_shader_parameter("dens", 38.0)
	r2.set_shader_parameter("speed", 3.0)
	quad(5.4, 3.8, r2, Vector3(4.2, 1.7, 0), Vector3(0, -PI / 2, 0))
	wet = [r1, r2]
	for s in [["window_L", 1.0], ["window_R", -1.0]]:
		var gm = _sh("res://scripts/wet_glass.gdshader")
		gm.set_shader_parameter("off", s[1] * 3.3)
		quad(0.62, 1.16, gm, Vector3(-0.01, 1.60, 0.35 * s[1]), Vector3(0, -PI / 2, 0), m[s[0]])
		wet.append(gm)
	# světla
	moon = omni("#86a4ff", 1.25, 4.2, Vector3(1.55, 1.95, 0.0))
	night = omni("#ffb070", 1.15, 3.0, Vector3(1.75, 1.05, 2.05))
	fairy = [[omni("#ff9ab8", 0.75, 3.4, Vector3(-0.9, 2.1, 1.9)), 0.75], [omni("#ffb088", 0.65, 3.2, Vector3(0.0, 2.15, -1.5)), 0.65]]
	flash_l = omni("#c8d8ff", 0.0, 8.0, Vector3(1.9, 1.8, 0.0))
	# obrázky na stěnách
	for p in [["res://ui/poster_voxies.png", 0.62, 0.88, Vector3(-0.98, 1.62, 2.742), PI], ["res://ui/drawing_dj_rewind.png", 0.60, 0.45, Vector3(-1.72, 1.50, 2.742), PI], ["res://ui/drawing_1.png", 0.30, 0.38, Vector3(-0.42, 1.42, 2.742), PI], ["res://ui/drawing_2.png", 0.36, 0.28, Vector3(-2.288, 1.55, -1.45), PI / 2]]:
		if not ResourceLoader.exists(p[0]):
			continue
		var pm = StandardMaterial3D.new()
		pm.albedo_texture = load(p[0])
		pm.roughness = 0.8
		quad(p[1], p[2], pm, p[3], Vector3(0, p[4], randf_range(-0.05, 0.05)))
	# plyšová Cocoa na polštáři
	if ResourceLoader.exists("res://models/cocoa_plush.glb"):
		plush = load("res://models/cocoa_plush.glb").instantiate()
		plush.name = "CocoaPlushNew"
		add_child(plush)
		preload("res://scripts/build.gd").solid_mats(plush)
		plush.rotation = Vector3(-0.2, PI + 0.35, 0.1)
		var bb = game._gaabb(plush)
		plush.scale = Vector3.ONE * (0.44 / maxf(0.01, bb.size.y))
		bb = game._gaabb(plush)
		plush.position += Vector3(0.72, 0.64, 2.12) - Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
func set_flash(f: float) -> void:
	flash_l.light_energy = f * 3.6
	sky.set_shader_parameter("flash", f)
	for w in wet:
		w.set_shader_parameter("flash", f)
func new_bolt() -> void:
	sky.set_shader_parameter("seed", randf() * 50.0)
func tick(dt: float, t: float) -> void:
	for i in 2:
		var c: Node3D = m["curtain_L" if i == 0 else "curtain_R"]
		var gust = 0.0
		if game.G and game.G.vox.side == "window":
			gust = game.G.vox.open
		c.rotation.z = -(sin(t * 0.8 + i) * 0.012 + gust * (0.35 + 0.12 * sin(t * 5.0 + i)))
	m["reel_L"].rotation.x += dt * 2.4 * reel_v
	m["reel_R"].rotation.x += dt * 2.0 * reel_v
	var fl = dim
	if dim < 0.98 and dim > 0.02:
		fl = dim * (0.35 + 0.65 * float(randf() > 0.35))
	for q in fairy_mats:
		q[0].emission_energy_multiplier = fl * (0.8 + 0.45 * sin(t * 1.3 + q[1] * 2.1))
	for i in fairy.size():
		fairy[i][0].light_energy = fairy[i][1] * fl * (0.9 + 0.12 * sin(t * 1.3 + i * 2.1))
	night.light_energy = 1.15 * (0.12 + 0.88 * fl)
	night_mat.emission_energy_multiplier = 0.15 + 0.85 * fl
