extends RefCounted
## Hlavní OC (hlídač z Remastered): nohy a tělo při pohledu dolů, rovná pravá ruka s detailní baterkou.

const SHIRT := Color("#2a3f7a")
const PANTS := Color("#26262c")
const SKIN := Color("#e0b090")
const SHOE := Color("#1a1410")

static func _mat(c: Color, met := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = met
	m.roughness = rough
	return m

static func _box(par: Node3D, sz: Vector3, c: Color, pos: Vector3) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = _mat(c)
	m.position = pos
	par.add_child(m)
	return m

static func _cyl(par: Node3D, r1: float, r2: float, h: float, z: float, c: Color, met := 0.6, rough := 0.35) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = r1
	cm.bottom_radius = r2
	cm.height = h
	cm.radial_segments = 20
	m.mesh = cm
	m.material_override = _mat(c, met, rough)
	m.rotation.x = -PI / 2
	m.position = Vector3(0, 0, z)
	par.add_child(m)
	return m

## detailní baterka (míří do -Z); vrací [uzel, materiál skla]
static func flashlight(par: Node3D, body_col := Color("#3a3a42")) -> Array:
	var fl = Node3D.new()
	par.add_child(fl)
	_cyl(fl, 0.026, 0.026, 0.2, 0.02, body_col, 0.5, 0.3)
	for i in 6:
		_cyl(fl, 0.0285, 0.0285, 0.008, 0.07 - i * 0.022, body_col.darkened(0.45), 0.2, 0.7)
	_cyl(fl, 0.024, 0.026, 0.03, 0.135, Color("#202024"), 0.3, 0.6)
	_cyl(fl, 0.012, 0.012, 0.006, 0.152, Color("#c0c0c8"), 0.9, 0.2)
	var tor = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = 0.008
	tm.outer_radius = 0.013
	tor.mesh = tm
	tor.rotation.z = PI / 2
	tor.position = Vector3(0, 0, 0.165)
	fl.add_child(tor)
	_cyl(fl, 0.03, 0.026, 0.03, -0.095, Color("#c8ccd4"), 0.9, 0.2)
	_cyl(fl, 0.042, 0.03, 0.06, -0.14, body_col, 0.5, 0.3)
	_cyl(fl, 0.045, 0.045, 0.012, -0.175, Color("#d8dce4"), 0.95, 0.15)
	var refl = _cyl(fl, 0.04, 0.02, 0.02, -0.168, Color("#f0f0f0"), 1.0, 0.05)
	refl.rotation.x = PI / 2
	_box(fl, Vector3(0.018, 0.012, 0.03), Color("#e03030"), Vector3(0, 0.03, -0.06))
	var lens = _cyl(fl, 0.038, 0.038, 0.004, -0.183, Color("#fff4d8"))
	var lm: StandardMaterial3D = lens.material_override
	lm.emission_enabled = true
	lm.emission = Color("#fff4d8")
	return [fl, lm]

static func build(cam: Camera3D, world: Node) -> Dictionary:
	var vm = Node3D.new()
	cam.add_child(vm)
	var s = Node3D.new()
	s.position = Vector3(0.2, -0.2, 0)
	s.scale = Vector3.ONE * 0.8
	vm.add_child(s)
	_box(s, Vector3(0.08, 0.08, 0.36), SHIRT, Vector3(0, -0.01, -0.16))
	_box(s, Vector3(0.085, 0.085, 0.04), SHIRT.darkened(0.3), Vector3(0, -0.01, -0.33))
	_box(s, Vector3(0.075, 0.08, 0.09), SKIN, Vector3(0, 0, -0.39))
	_box(s, Vector3(0.025, 0.03, 0.06), SKIN, Vector3(-0.045, 0.012, -0.4))
	var f = flashlight(s)
	f[0].position = Vector3(0, 0.03, -0.4)
	var body = Node3D.new()
	world.add_child(body)
	var legs = []
	# torzo je těsně za kamerou – při pohledu dolů je vidět hruď, opasek, nohy a boty
	_box(body, Vector3(0.44, 0.42, 0.18), SHIRT, Vector3(0, 1.18, 0.2))
	_box(body, Vector3(0.06, 0.08, 0.02), Color("#e8c040"), Vector3(-0.12, 1.3, 0.105))
	_box(body, Vector3(0.45, 0.06, 0.2), Color("#18181c"), Vector3(0, 0.96, 0.17))
	_box(body, Vector3(0.06, 0.05, 0.02), Color("#c0c0c8"), Vector3(0, 0.96, 0.065))
	for sd in [-1, 1]:
		var leg = Node3D.new()
		leg.position = Vector3(0.11 * sd, 0.93, 0.06)
		body.add_child(leg)
		_box(leg, Vector3(0.17, 0.86, 0.19), PANTS, Vector3(0, -0.43, 0))
		_box(leg, Vector3(0.17, 0.09, 0.3), SHOE, Vector3(0, -0.88, -0.07))
		legs.append(leg)
	return {"vm": vm, "body": body, "legs": legs, "lens": f[1], "eye": 1.6}

## pos = poloha kamery; eye = výška očí nad podlahou
static func tick(O: Dictionary, pos: Vector3, yaw: float, eye: float, bob: float, moving: bool, light: bool, show: bool) -> void:
	O.vm.visible = show
	O.body.visible = show
	if not show:
		return
	var k = eye / 1.6
	O.body.scale = Vector3.ONE * k
	O.body.position = Vector3(pos.x, pos.y - eye, pos.z)
	O.body.rotation = Vector3(0, yaw, 0)
	var sw = sin(bob) * 0.5 if moving else 0.0
	O.legs[0].rotation.x = sw
	O.legs[1].rotation.x = -sw
	O.lens.emission_energy_multiplier = 3.0 if light else 0.0
	O.lens.albedo_color = Color("#fff4d8") if light else Color("#55524a")
	O.vm.position = Vector3(0, sin(bob * 2.0) * 0.008 if moving else 0.0, 0)
