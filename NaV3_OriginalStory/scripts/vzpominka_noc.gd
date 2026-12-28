extends "res://scripts/vzpominka_pozar.gd"
## Vzpomínka před 4. nocí: noc, kdy D. vyhodil hlídače a zůstal v herně sám.
## Cocoe utrhl hlavu, Voxieho rozbil trubkou a Squirmovi vrazil do hlavy kytaru a vyrval mu oči.
var cuts := [8.0, 13.5, 23.0, 33.0, 43.5]
const END4 := 51.0
const SAY := [[1.0, "G", "You're fired. You see too much, you ask too much."], [4.6, "G", "Leave the keys. Get out."],
	[8.05, "P", "That night he locked the door behind me. And he stayed inside. Alone with them."],
	[14.75, "G", "Look at me, Ema. Still smiling after all these years."], [17.95, "C", "Daddy! Daddy, help me!"], [21.2, "G", "Quiet now."],
	[23.6, "V", "Let go of my daughter!"], [26.4, "G", "You should have stayed dead, Vojtech."],
	[33.8, "G", "And you. You always played too loud."], [38.6, "G", "You won't be watching me anymore."],
	[44.2, "P", "In the morning he said they broke down by themselves. A few days later he burned what was left."]]
var cocoa: Node3D
var c_head: Node3D
var c_eye := []
var squirm: Node3D
var guitar: Node3D
var strap_hold := Transform3D()
var sockets := []
var eyes := []
var V := {}             # klouby Voxieho
var vox: Node3D
var pipe: Node3D
var spot := SpotLight3D.new()
var burst: CPUParticles3D
var bl := OmniLight3D.new()
var fired := {}
const Y := 0.84
func _model(n: String) -> Node3D:
	return load("res://models/%s.glb" % n).instantiate()
## v modelu těla zůstala zapečená ještě jedna hlava (povrch s ušima) → vynechat
func _no_head(n: Node3D) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var out = ArrayMesh.new()
		for i in mi.mesh.get_surface_count():
			var ab = AABB(mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX][0], Vector3.ZERO)
			for v in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				ab = ab.expand(v)
			if ab.position.z < -0.8:
				continue
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(i))
			out.surface_set_material(out.get_surface_count() - 1, mi.mesh.surface_get_material(i))
		mi.mesh = out
func build_scene() -> void:
	cuts = [8.0, 13.5, 23.0, 33.0, 43.5]
	# Cocoa: tělo a hlava zvlášť
	cocoa = Node3D.new()
	add_child(cocoa)
	cocoa.position = Vector3(3.2, Y, -24.6)
	cocoa.scale = Vector3.ONE * 1.12
	var body = _model("v1_cocoa_telo")
	_no_head(body)
	cocoa.add_child(body)
	c_head = _model("v1_cocoa_hlava")
	cocoa.add_child(c_head)
	c_head.position = Vector3(-0.02, 0.97, 0)
	var red = game._mat("#8a1a1a", 0.5)
	var steel = game._mat("#7a7d86", 0.3, 0.9)
	# pahýl krku s dráty (vidět až po utržení)
	game._box(cocoa, Vector3(0.12, 0.10, 0.12), Vector3(-0.02, 0.99, 0.0), steel)
	for i in 7:
		var a = i * TAU / 7
		var c = game._box(cocoa, Vector3(0.018, 0.16 + 0.05 * (i % 3), 0.018), Vector3(-0.02 + cos(a) * 0.06, 1.05, sin(a) * 0.06), red if i % 2 else game._mat("#3050c0", 0.5), Vector3(cos(a) * 0.6, 0, -sin(a) * 0.6))
		c.visible = true
	# Squirm bez kytary
	squirm = Node3D.new()
	add_child(squirm)
	squirm.position = Vector3(-3.4, Y, -24.6)
	squirm.scale = Vector3.ONE * 1.1
	squirm.add_child(_model("v1_squirm_telo"))
	var hole = game._mat("#050303", 0.95)
	for x in [-0.157, 0.112]:
		var n = Node3D.new()
		squirm.add_child(n)
		n.position = Vector3(x, 1.085, 0.40)
		n.rotation.y = x * 2.2
		_ball(n, Vector3(0.10, 0.10, 0.12), Vector3(0, 0, 0.055), hole)
		for i in 9:
			var a = i * TAU / 9
			game._box(n, Vector3(0.03, 0.022, 0.05), Vector3(cos(a) * 0.092, sin(a) * 0.092, 0.115), game._mat("#2c6a34", 0.7) if i % 2 else steel, Vector3(0, 0, a))
		for i in 3:
			game._box(n, Vector3(0.012, 0.14 + 0.05 * i, 0.012), Vector3(-0.03 + i * 0.03, -0.09 - 0.02 * i, 0.17), red if i != 1 else game._mat("#d0a020", 0.5), Vector3(0.25, 0, (i - 1) * 0.2))
		var g = _ball(n, Vector3(0.02, 0.02, 0.02), Vector3(0, 0, 0.17), game._mat("#ff2a1a", 0.4, 0.0, 2.5) if false else _glow("#ff2a1a"))
		n.visible = false
		sockets.append(n)
		var e = Node3D.new()
		add_child(e)
		_ball(e, Vector3(0.085, 0.085, 0.085), Vector3.ZERO, game._mat("#f4f2ea", 0.25))
		_ball(e, Vector3(0.055, 0.055, 0.03), Vector3(0, 0, 0.068), game._mat("#0c0c0e", 0.2))
		for i in 3:
			game._box(e, Vector3(0.012, 0.012, 0.2), Vector3(-0.02 + 0.02 * i, 0, -0.16), red if i != 1 else game._mat("#3050c0", 0.5), Vector3(0.2 * (i - 1), 0.2 * (i - 1), 0))
		e.visible = false
		eyes.append(e)
	guitar = Node3D.new()
	add_child(guitar)
	guitar.scale = Vector3.ONE * 1.1
	guitar.add_child(_model("v1_kytara"))
	# Voxie: díly na kloubech
	vox = Node3D.new()
	add_child(vox)
	vox.position = Vector3(0, Y, -25.0)
	var src = _model("v1_voxie_dily")
	add_child(src)
	for m in src.find_children("*", "MeshInstance3D", true, false):
		var gt = m.global_transform
		m.get_parent().remove_child(m)
		vox.add_child(m)
		m.transform = gt
		V[str(m.name)] = m
	src.queue_free()
	for q in [["armL2", "armL1"], ["armR2", "armR1"], ["jaw", "head"], ["ear", "head"], ["ear2", "head"], ["VoxEye", "head"], ["VoxEye2", "head"], ["head", "chest"], ["armL1", "chest"], ["armR1", "chest"]]:
		if V.has(q[0]) and V.has(q[1]):
			V[q[0]].reparent(V[q[1]], true)
	for k in V.keys():
		V[k + "_0"] = V[k].transform
	# trubka v ruce
	pipe = Node3D.new()
	p.forearm_R.add_child(pipe)
	pipe.position = Vector3(0, -0.29, 0.03)
	game._box(pipe, Vector3(0.05, 0.05, 0.95), Vector3(0, 0, 0.34), steel)
	game._box(pipe, Vector3(0.085, 0.085, 0.10), Vector3(0, 0, 0.80), game._mat("#8a3a20", 0.6, 0.5))
	spot.light_color = Color("#ffe2b8")
	spot.spot_range = 14
	spot.spot_angle = 26
	spot.light_energy = 11
	spot.shadow_enabled = true
	add_child(spot)
	bl.light_color = Color("#8ab8ff")
	bl.omni_range = 5
	add_child(bl)
	burst = _part(46, 0.7, Color("#ffd070"), 0.028)
	add_child(burst)
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.direction = Vector3(0, 0.5, 1)
	burst.spread = 70
	burst.initial_velocity_min = 1.0
	burst.initial_velocity_max = 3.6
	burst.gravity = Vector3(0, -7, 0)
	fl.light_color = Color("#b04040")
	fl.omni_range = 12
	var e: Environment = game.env
	e.fog_density = 0.010
	e.ambient_light_color = Color("#6a6a9a")
	e.ambient_light_energy = 0.85
	e.background_color = Color("#05050a")
func _glow(c: String) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.emission_enabled = true
	m.emission = Color(c)
	m.emission_energy_multiplier = 2.5
	return m
func _ball(par: Node3D, r: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 14
	s.rings = 8
	o.mesh = s
	o.scale = r
	o.position = pos
	o.material_override = m
	par.add_child(o)
	return o
## jednorázová událost: rána, jiskry, zvuk
func hit(k: String, when: float, t: float, pos: Vector3, snd := "clunk", w := 1.0) -> bool:
	if t < when or fired.has(k):
		return false
	fired[k] = true
	burst.position = pos
	burst.restart()
	burst.emitting = true
	shake = maxf(shake, 0.55 * w)
	bl.position = pos + Vector3(0, 0.2, 0.5)
	bl.light_energy = 6.0
	game.audio.sfx(snd, w)
	game.audio.sfx("spark", 0.8 * w)
	return true
static func fall(t: float, h: float) -> float:       # 0..1 podle času pádu z výšky h
	return minf(1.0, 4.9 * t * t / maxf(0.01, h))
func eye_hold(j: int, a: Vector3) -> void:
	eyes[j].position = a
## skutečný čas → čas scény: záběry počkají na hlasy, aby věta nepřetekla do dalšího střihu
const MAP := [[0.0, 0.0], [5.4, 4.6], [9.0, 8.0], [16.0, 13.5], [17.0, 14.75], [22.8, 17.95], [26.0, 20.1], [27.0, 21.2], [29.4, 23.0], [30.0, 23.6], [33.1, 26.4], [39.6, 33.0], [40.4, 33.8], [45.2, 38.6], [50.2, 43.5], [51.0, 44.2], [58.4, 51.0]]
var hud_cuts := [9.0, 16.0, 29.4, 39.6, 50.2]
static func warp(r: float) -> float:
	for i in range(1, MAP.size()):
		if r < MAP[i][0]:
			return remap(r, MAP[i - 1][0], MAP[i][0], MAP[i - 1][1], MAP[i][1])
	return MAP[-1][1] + r - MAP[-1][0]
func tick(rt: float, rdt: float) -> void:
	var t = warp(rt)
	var dt = maxf(0.0001, t - warp(maxf(0, rt - rdt)))
	done = t >= END4 and game.line == null and game.Q.is_empty()
	shake = maxf(0, shake - dt * 1.6)
	bl.light_energy = maxf(0, bl.light_energy - dt * 14.0)
	for q in SAY:
		if t >= q[0] and t - dt < q[0]:
			game.say(q[1], q[2])
	var i = 0
	while i < cuts.size() and t >= cuts[i]:
		i += 1
	var u = t - (cuts[i - 1] if i > 0 else 0.0)
	if i != shot:
		shot = i
		if i == 1:
			game.audio.sfx("powerdown", 0.7)
	fl.position = Vector3(0, 4.4, -21.0)
	fl.light_energy = 0.9
	pipe.visible = i >= 1 and i != 4
	d.scale = Vector3.ONE * 1.06
	var talk = game.talking("G")
	# klidové polohy
	var ch0 = Vector3(-0.02, 0.97, 0)
	var g_rest = squirm.position + Vector3(0.1, 0.5, 0.62) * 1.1
	guitar.position = g_rest
	guitar.rotation = Vector3.ZERO
	for k in ["chest", "head", "jaw", "armL1", "armL2", "armR1", "armR2", "ear"]:
		if V.has(k):
			V[k].transform = V[k + "_0"]
	vox.rotation = Vector3.ZERO
	vox.position = Vector3(0, Y, -25.0)
	cocoa.rotation = Vector3.ZERO
	c_head.top_level = false
	c_head.position = ch0
	c_head.rotation = Vector3.ZERO
	c_head.scale = Vector3.ONE
	match i:
		0:   # pohled hlídače: D. ho vyhazuje
			d.position = Vector3(0.1, 0, -18.7)
			d.rotation.y = 0.05
			var k = ss(0.4, 1.0, u) * (1.0 - ss(3.6, 4.4, u)) + ss(5.0, 5.4, u) * 0.9
			pose({"arm_R": Vector3(-1.45 * k, -0.1 * k, 0.05), "forearm_R": Vector3(-0.12, 0, 0), "arm_L": Vector3(-0.15, 0, -0.22), "forearm_L": Vector3(-0.7, 0, 0.3), "head": Vector3((sin(t * 9) * 0.05 if talk else 0.0), 0, 0), "chest": Vector3(0.05 * k, 0, 0)})
			spot.position = Vector3(1.8, 4.2, -15.6)
			spot.look_at(d.position + Vector3(0, 1.4, 0))
			var back = ss(5.4, 8.0, u)
			look(Vector3(0.25 + sin(t * 1.6) * 0.02, 1.62 + sin(t * 2.1) * 0.015, -16.6 + back * 1.6), d.position + Vector3(0, 1.62 - back * 0.1, 0), 58)
		1:   # sám s nimi: jde k pódiu, za sebou táhne trubku
			d.position = Vector3(1.4 + u * 0.22, 0, lerpf(-15.5, -20.4, u / 5.5))
			d.rotation.y = PI - 0.2
			walk(t, {"arm_R": Vector3(0.12, 0, 0.14), "forearm_R": Vector3(0.35, 0, 0)})
			spot.position = Vector3(0, 5.2, -19.0)
			spot.look_at(Vector3(0, 1.8, -25))
			spot.spot_angle = 40
			look(Vector3(0.2, 1.25 + u * 0.05, -12.2 - u * 0.3), Vector3(0.6, 1.7, -24), 56)
		2:   # Cocoa: chytí hlavu, kroutí, utrhne
			pipe.visible = false
			d.position = cocoa.position + Vector3(-0.12, 0, 0.98)
			d.rotation.y = PI
			var gr = ss(0.3, 1.3, u)
			var pull = ss(4.4, 6.6, u)
			var off = clampf((u - 6.6) / 0.35, 0, 1)
			var tw = sin(u * 9.0) * 0.16 * pull * (1.0 - off)
			var low = ss(8.0, 8.9, u)
			pose({"arm_L": Vector3(-1.25 * gr - 0.35 * off + 0.5 * low, 0.05, 0.10), "arm_R": Vector3(-1.25 * gr - 0.35 * off + 0.5 * low, -0.05, -0.10), "forearm_L": Vector3(-0.25, 0.1, 0), "forearm_R": Vector3(-0.25, -0.1, 0), "chest": Vector3(0.10 * gr - 0.28 * pull + 0.1 * low, tw, 0), "head": Vector3(0.05 + (sin(t * 9) * 0.05 if talk else 0.0), 0, 0), "leg_L": Vector3(-0.25 * pull, 0, 0), "leg_R": Vector3(0.2 * pull, 0, 0)})
			cocoa.rotation.z = tw * 0.35 + sin(u * 23) * 0.012 * pull
			cocoa.rotation.x = 0.07 * pull * (1.0 - off) - 0.10 * off
			c_head.rotation = Vector3(0.10 * pull, tw * 2.2, tw)
			c_head.position = ch0 + Vector3(0, 0.05 * pull + 0.28 * off - 0.3 * low, 0.05 * pull + 0.22 * off + 0.05 * low)
			if hit("c1", 13.5 + 5.2, t, cocoa.position + Vector3(0, 1.1, 0.1), "servo", 0.7): pass
			if hit("c2", 13.5 + 6.6, t, cocoa.position + Vector3(0, 1.15, 0.1), "hurt", 1.0):
				game.audio.sfx("clunk", 1.0)
			spot.spot_angle = 24
			spot.position = Vector3(4.6, 4.6, -20.6)
			spot.look_at(cocoa.position + Vector3(0, 1.1, 0.3))
			look(cocoa.position + Vector3(1.9 - u * 0.05, 1.55, 1.9), cocoa.position + Vector3(-0.1, 1.15, 0.45), 54)
		3:   # Voxie se brání, D. ho rozbije trubkou
			d.position = vox.position + Vector3(0.35, 0, 1.55 - 0.25 * ss(3.0, 3.6, u))
			d.rotation.y = PI + 0.12
			var H = [3.7, 5.2, 6.7]
			var a = 0.0
			for h in H:
				a = maxf(a, ss(h - 0.75, h - 0.22, u) * (1.0 - ss(h - 0.13, h, u)))
			var after = 0.0
			for h in H:
				after = maxf(after, ss(h - 0.13, h, u) * (1.0 - ss(h + 0.25, h + 0.6, u)))
			var ar = -0.25 - 2.2 * a - 1.15 * after
			pose({"arm_R": Vector3(ar, 0, 0.12), "forearm_R": Vector3(-0.35 - 0.6 * a, 0, 0), "arm_L": Vector3(-0.5 * a - 0.3, 0, -0.2), "forearm_L": Vector3(-0.6, 0, 0), "chest": Vector3(-0.14 * a + 0.28 * after, 0.3 * a - 0.3 * after, 0), "leg_L": Vector3(-0.3, 0, 0), "leg_R": Vector3(0.25, 0, 0), "head": Vector3(0.05, 0, 0)})
			var up = ss(0.5, 1.6, u)
			var h1 = clampf((u - H[0]) / 0.9, 0, 1)
			var h2 = clampf((u - H[1]) / 0.7, 0, 1)
			var h3 = clampf((u - H[2]) / 0.8, 0, 1)
			vox.position.z += 0.35 * up - 0.25 * h2
			V.armL1.rotation.x -= 0.7 * up * (1.0 - h3)
			V.armR1.rotation.x -= 0.9 * up
			V.jaw.rotation.x += 0.3 * absf(sin(t * 10)) * float(game.talking("V")) + 0.45 * h2
			V.chest.rotation = Vector3(-0.10 * h1 + 0.42 * h3, 0.22 * h1, 0.12 * h2)
			V.head.rotation = V.head.rotation + Vector3(0.55 * h3, -0.35 * h2, 0.32 * h1 + 0.2 * h3)
			if h1 > 0:      # první rána urazí ruku
				var w = V["armR1_0"].origin
				V.armR1.transform.origin = w + Vector3(-0.35 * h1, -(w.y + 0.70) * fall(h1 * 0.9, 1.4), 0.3 * h1)
				V.armR1.rotation = Vector3(1.5 * h1, 0.4, 0.9 * h1)
			if h2 > 0:      # druhá ucho
				var w = V["ear2_0"].origin
				V.ear2.transform = V["ear2_0"]
				V.ear2.transform.origin = w + Vector3(0.7 * h2, 0.25 * h2 - 2.4 * h2 * h2, 0.5 * h2)
				V.ear2.rotation = Vector3(h2 * 5, h2 * 3, 1)
			vox.rotation.x = -0.05 * h1
			vox.position.y = Y - 0.28 * h3
			hit("v1", cuts[2] + H[0], t, vox.position + Vector3(-0.35, 1.5, 0.4))
			hit("v2", cuts[2] + H[1], t, vox.position + Vector3(0.2, 2.0, 0.4))
			if hit("v3", cuts[2] + H[2], t, vox.position + Vector3(0, 1.8, 0.4)):
				game.audio.sfx("powerdown", 0.9)
			for k in ["VoxEye", "VoxEye2"]:
				V[k].visible = u < H[2] + 0.2 or (u < H[2] + 1.6 and randf() < 0.4)
			spot.position = Vector3(-2.6, 4.8, -20.4)
			spot.look_at(vox.position + Vector3(0, 1.4, 0.2))
			spot.spot_angle = 28
			look(vox.position + Vector3(-2.5 + u * 0.08, 1.45, 2.3), vox.position + Vector3(0.1, 1.35, 0.5), 58)
		4:   # Squirm: kytara do hlavy a oči
			d.position = squirm.position + Vector3(0.12, 0, 1.15 - 0.15 * ss(4.6, 5.4, u))
			d.rotation.y = PI
			var take = ss(0.2, 1.0, u)
			var rise = ss(1.2, 2.3, u)
			var smash = ss(2.75, 2.95, u)
			var let = ss(3.5, 4.3, u)
			var reach = ss(4.7, 5.4, u) * (1.0 - ss(7.2, 7.8, u))
			var tug = ss(6.0, 6.2, u)
			var ax = -1.0 * take - 1.75 * rise + 1.35 * smash + 1.2 * let - 1.15 * reach
			pose({"arm_L": Vector3(ax, 0, 0.12), "arm_R": Vector3(ax, 0, -0.12), "forearm_L": Vector3(-0.35 - 0.2 * reach, 0.1, 0), "forearm_R": Vector3(-0.35 - 0.2 * reach, -0.1, 0), "chest": Vector3(0.05 - 0.25 * rise + 0.5 * smash - 0.25 * let + 0.12 * reach - 0.3 * tug * reach, 0, 0), "head": Vector3(0.12 + (sin(t * 9) * 0.05 if talk else 0.0), 0, 0)})
			var top = squirm.position + Vector3(0.05, 2.35, 0.75)
			var stuck = squirm.position + Vector3(0.20, 1.72, 0.12)
			var RZ = Quaternion(Vector3(0, 0, 1), deg_to_rad(-138))
			guitar.quaternion = Quaternion.IDENTITY.slerp(RZ, rise)
			guitar.position = g_rest.lerp(g_rest + Vector3(0, 0.25, 0.1), take).lerp(top, rise).lerp(stuck, smash)
			squirm.rotation.x = 0.10 * smash + sin(u * 30) * 0.02 * float(u > 2.9 and u < 3.6) + 0.10 * reach * sin(u * 13) * float(u < 6.1)
			squirm.position.y = Y
			hit("s1", cuts[3] + 2.93, t, squirm.position + Vector3(0.1, 1.45, 0.3), "clunk", 1.2)
			if hit("s2", cuts[3] + 6.05, t, squirm.position + Vector3(0, 1.2, 0.55), "hurt", 0.9):
				for s in sockets:
					s.visible = true
				for e in eyes:
					e.visible = true
			for j in 2:
				var sx = [-0.17, 0.13][j]
				var h = p[["forearm_R", "forearm_L"][j]].global_transform * Vector3(0, -0.36, 0.02)
				eyes[j].position = h
				eyes[j].rotation = Vector3(0.3, sx * 2 + sin(u * 3) * 0.2, 0)
			spot.position = Vector3(-5.2, 4.7, -20.6)
			spot.look_at(squirm.position + Vector3(0, 1.1, 0.2))
			spot.spot_angle = 26
			if u < 3.6:
				look(squirm.position + Vector3(-2.0, 1.5, 2.2), squirm.position + Vector3(0.05, 1.35, 0.4), 58)
			else:
				look(squirm.position + Vector3(-1.25 + 0.03 * u, 1.35, 1.75), squirm.position + Vector3(0.05, 1.15, 0.45), 50)
		5:   # co zbylo na pódiu
			d.position = Vector3(lerpf(-1.4, 0.4, u / 7.5), 0, lerpf(-21.6, -15.0, u / 7.5))
			d.rotation.y = 0.25
			walk(t, {"arm_R": Vector3(0.12, 0, 0.14), "forearm_R": Vector3(0.35, 0, 0), "arm_L": Vector3(-0.2, 0, 0)})
			spot.position = Vector3(0, 5.6, -17.5)
			spot.look_at(Vector3(0, 1.4, -25))
			spot.spot_angle = 44
			look(Vector3(1.9, 1.05, -13.2 + u * 0.12), Vector3(0.0, 1.35, -22), 58)
	if i > 2:       # Cocoa bez hlavy, hlava leží na kraji pódia
		cocoa.rotation = Vector3(-0.08, 0, 0.05)
		c_head.top_level = true
		c_head.global_position = Vector3(2.2, Y + 0.32, -23.4)
		c_head.rotation = Vector3(-0.5, -0.4, 1.25)
		c_head.scale = Vector3.ONE * 1.12
	if i > 3:
		vox.position = Vector3(0, Y - 0.28, -24.9)
		V.chest.rotation = Vector3(0.42, 0.22, 0.12)
		V.head.rotation += Vector3(0.55, -0.35, 0.52)
		V.jaw.rotation.x += 0.45
		V.armR1.transform.origin = V["armR1_0"].origin + Vector3(-0.35, -(V["armR1_0"].origin.y + 0.70), 0.3)
		V.armR1.rotation = Vector3(1.5, 0.4, 0.9)
		V.ear2.visible = false
		for k in ["VoxEye", "VoxEye2"]:
			V[k].visible = false
	if i > 4:
		squirm.rotation.x = 0.1
		guitar.quaternion = Quaternion(Vector3(0, 0, 1), deg_to_rad(-138))
		guitar.position = squirm.position + Vector3(0.20, 1.72, 0.12)
		for j in 2:
			eyes[j].position = Vector3(-2.7 + j * 0.35, Y + 0.085, -23.3 + j * 0.2)
			eyes[j].rotation = Vector3(-0.4, 0.6 - j, 0)
	b.tick(0.0)
