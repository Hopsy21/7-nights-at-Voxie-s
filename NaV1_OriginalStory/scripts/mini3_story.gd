extends RefCounted
## Děj kazety THE LAST CAKE. Kroky viz mini3.gd (_begin/_run).
const TV := 90.0
const WIDE := {"x": 42.4, "y": 1.25, "z": -.8, "d": 6.4, "h": .7, "yaw": .12}
const PIT := {"x": 15.0, "y": .95, "z": -1.0, "d": 5.6, "h": .8, "yaw": .22}

static func build(m, _n: int) -> Array:
	return last_cake(m)

## pásek na chvilku přeskočí jinam a zase zpátky
static func flick(to: Dictionary, lt: float, sec: float, back: Dictionary, lb: float) -> Array:
	return [["glitch", .12], ["cut", to], ["light", lt, 0.0], ["wait", sec], ["glitch", .12], ["cut", back], ["light", lb, 0.0]]

static func last_cake(m) -> Array:
	var S = m.sets
	var au = m.game.audio
	m.len_ = 17.6
	S.arcade_set(18.0, 13.2, 17.4)
	S.ox = 30.0
	S.party_set(15.6, 9.6)
	S.bx(Vector3(.75, 1.45, -2.74), Vector3(.62, .85, .14), "#5a606c", "g"); S.bx(Vector3(.75, 1.45, -2.66), Vector3(.50, .72, .03), "#3a3e48", "g"); S.text("LIGHTS", Vector3(.75, 1.98, -2.68), .14, "#ffe46b")
	var red = S.lamp(Vector3(12.4, 2.7, -.5), "#ff2018", 0.0, 6.5, {"own": 1, "r": 9.0})
	S.ox = 60.0
	S.alley_set(15.0)
	S.ox = TV
	S.tv_set()
	S.ox = 0.0
	S.flush()
	m.tick_cbs.append(func(_dt): S.tv_tick(m.t))
	var lever = MeshInstance3D.new()
	var lb = BoxMesh.new()
	lb.size = Vector3(.07, .30, .07)
	lever.mesh = lb
	var lm = StandardMaterial3D.new()
	lm.albedo_color = Color("#e03028")
	lever.material_override = lm
	lever.position = Vector3(30.75, 1.55, -2.58)
	S.add_child(lever)
	m.env.set_meta("a", 0.42)
	# ---- Ema v míčkách (jen náznak: ponoří se, zůstane mašle)
	var ema = m.actor("ema", "ema", 15.3, -1.55, 1)
	ema.yaw = 0.0
	ema.y = -.22
	ema.pose = "wave"
	var hol = m.actor("hollow", "hollow", 13.0, .15, 1)
	hol.yaw = PI * .82
	var bow = S.put("bow", Vector3(15.3, .63, -1.45), Vector3(-.5, .2, .1), 1.1)
	bow.visible = false
	m.V.sink = 0.0
	m.tick_cbs.append(func(dt):
		if m.V.sink > 0.0 and m.A.has("ema"):
			ema.y -= m.V.sink * dt
			ema.x = 15.3 + sin(m.t * 5.0) * .04
			if ema.y < -1.35: ema.n.visible = false)
	# ---- oslava
	var cake = S.prop("cake")
	m.add_child(cake)
	cake.visible = false
	m.V.cake = false
	m.tick_cbs.append(func(_dt):
		var v = m.A.get("vox")
		cake.visible = m.V.cake and v != null
		if cake.visible:
			cake.position = Vector3(v.x + sin(v.cy) * .62, 1.08 + sin(v.ph * 2) * .012 * v.w, v.z + cos(v.cy) * .62)
			cake.rotation.y = v.cy)
	var kids := [["ela", "anicka", 34.2, "L"], ["tom", "kid", 37.0, "O"], ["ben", "fan", 39.4, "K"]]
	# ---- zámky
	var blood = S.burst(46, "#8a0808")
	var spk = S.burst(26, "#ffe080", true)
	var pool = MeshInstance3D.new()
	var pc = CylinderMesh.new()
	pc.top_radius = 1.0
	pc.bottom_radius = 1.0
	pc.height = .012
	pc.radial_segments = 18
	pool.mesh = pc
	var pm = StandardMaterial3D.new()
	pm.albedo_color = Color("#4a0406")
	pm.roughness = .12
	pool.material_override = pm
	pool.visible = false
	S.add_child(pool)
	var X := {"n": 0, "j": 0.0, "side": 1.0, "fall": 0.0, "stains": [], "on": false, "pool": 0.0}
	var snap := func(part: String, k: float):       # jeden zámek cvakne do těla
		var v = m.A.vox
		X.n += 1
		X.j = 1.0
		X.side = -X.side
		m.shake = .35 + .35 * k
		var h: float = {"arm": 1.25, "leg": .55, "chest": 1.20, "neck": 1.55, "hip": .85}[part]
		var p := Vector3(v.x + X.side * (.34 if part in ["arm", "leg"] else .10), v.y + h, v.z + .32)
		blood.position = p
		blood.amount = int(30 + 40 * k)
		blood.restart()
		spk.position = p
		spk.restart()
		au.sfx("clank", X.side * .3, 1.2)
		au.sfx("hit", 0.0, .5 + .7 * k)
		au.sfx("spark", X.side * .3, .5)
		# skvrna, která na obleku zůstane, a kapky na podlaze
		var B := BoxMesh.new()
		B.size = Vector3(.13 + .10 * k, .20 + .16 * k, .02)
		for q in 3:
			var st := MeshInstance3D.new()
			st.mesh = B
			st.material_override = pm
			st.scale = Vector3(1.0 - q * .28, 1.0 - q * .2, 1)
			var nd = v.rig.joints.get({"arm": "armR2" if X.side < 0 else "armL2", "leg": "legR1" if X.side < 0 else "legL1", "chest": "chest", "neck": "chest", "hip": "hips"}[part])
			S.add_child(st)
			X.stains.append([st, nd, v.rig, p + Vector3(randf_range(-.08, .08), -.12 * q, .015 * q)])
		for q in 6:
			var dr := MeshInstance3D.new()
			var db := BoxMesh.new()
			var s := randf_range(.04, .14)
			db.size = Vector3(s, .01, s * randf_range(.6, 1.6))
			dr.mesh = db
			dr.material_override = pm
			dr.position = Vector3(v.x + randf_range(-.8, .8), v.y + .03, v.z + randf_range(-.1, .75))
			S.add_child(dr)
	m.V.stop_stain = false
	m.tick_cbs.append(func(dt):
		X.j = maxf(0.0, X.j - dt * 2.6)
		X.pool = move_toward(X.pool, 1.0 if X.fall > .3 else 0.0, dt * .22)
		if m.A.has("vox"):
			var v = m.A.vox
			pool.visible = X.pool > 0.01
			pool.position = Vector3(v.x, v.y + .03, v.z + .30)
			pool.scale = Vector3(.25 + 1.0 * X.pool, 1, .15 + .55 * X.pool)
			# skvrny se drží těla
			for q in X.stains:
				q[0].position = Vector3(v.x, v.y, v.z) + (q[3] - Vector3(v.x, v.y, v.z)).rotated(Vector3.RIGHT, X.fall * .55) + Vector3(0, -.42 * X.fall, .10 * X.fall)
				q[0].rotation.x = X.fall * .55
				q[0].visible = not m.V.stop_stain)
	var hook := func(r):
		var j: float = X.j * X.j
		var tr: float = (.03 if X.on else 0.0) + .10 * j
		r.rotW("chest", -.35 * j * (1.0 if X.n % 2 else -.6) + sin(m.t * 41) * tr + .55 * X.fall, X.side * .30 * j, X.side * .22 * j)
		r.rotW("head", -.55 * j + .45 * X.fall + sin(m.t * 37) * tr, X.side * .5 * j, -X.side * .35 * j + .25 * X.fall)
		r.rotW("jaw", .5 * j + (.12 + .12 * absf(sin(m.t * 9)) if X.on else 0.0), 0, 0)
		r.rotW("legL1", -.95 * X.fall, 0, .06 * X.fall)
		r.rotW("legR1", -.95 * X.fall, 0, -.06 * X.fall)
		r.rotW("legL2", 1.75 * X.fall, 0, 0)
		r.rotW("legR2", 1.75 * X.fall, 0, 0)
		m.A.vox.n.position.y -= .42 * X.fall
	# ---- zpěv a tanec na doby písničky
	var sing := func(r):
		var b: float = m.sg_t / m.BEAT
		var f := fmod(b, 1.0)
		var q: Array = m.sung()
		var on: bool = q[0] >= 0 and q[1] < 7.4
		var open: float = (sin(minf(1.0, f * 1.15) * PI) if q[1] < 6.0 else 1.0 - clampf((q[1] - 7.0) * 3.0, 0, 1)) if on else 0.0
		var sd := 1.0 if int(b) % 2 else -1.0
		var e := smoothstep(0.0, .45, f) * 2.0 - 1.0
		r.rotW("jaw", .42 * open, 0, 0)
		r.rotW("head", -.10 * open, sin(b * PI / 4) * .30, sd * e * .10)
		r.rotW("chest", 0, sd * e * .10, sd * e * .05)
		m.A.vox.n.position.y -= .035 * absf(sin(f * PI))
	# ---- pytel
	var bag = S.prop("bag")
	m.add_child(bag)
	bag.visible = false
	m.V.bag = 0
	m.tick_cbs.append(func(_dt):
		var d = m.A.get("d")
		if m.V.bag == 1 and d != null:
			bag.visible = true
			bag.position = Vector3(d.x - .55 * d.dir, .03 + absf(sin(d.ph)) * .025, d.z)
			bag.rotation = Vector3(sin(d.ph) * .05, 0.0 if d.dir > 0 else PI, .20)
			d.lean = .22
			# stopa za pytlem
			if d.x > m.V.get("tr", 62.8) + .32:
				m.V.tr = d.x
				var dr := MeshInstance3D.new()
				var db := BoxMesh.new()
				db.size = Vector3(randf_range(.12, .30), .01, randf_range(.05, .12))
				dr.mesh = db
				dr.material_override = pm
				dr.position = Vector3(d.x - 1.6, .02, d.z + randf_range(-.10, .10))
				S.add_child(dr))
	var lid = Node3D.new()
	S.add_child(lid)
	lid.position = Vector3(71.0, 1.17, -2.35)
	var lk = {"a": -1.75}
	var keep = S.bt
	S.bt = {}
	S.bx(Vector3(0, 0, .66), Vector3(2.6, .06, 1.36), "#3f8a60", "g"); S.bx(Vector3(0, .04, .66), Vector3(2.2, .04, .10), "#2f6a4a", "g")
	S.flush(lid)
	S.bt = keep
	m.tick_cbs.append(func(_dt): lid.rotation.x = lk.a)
	var P := [
		# ---------------- kazeta jde do přehrávače
		["light", 1.2, 0.0], ["cut", {"x": TV, "y": 1.15, "z": .2, "d": 3.7, "h": .45, "yaw": .30}], ["fade", 0.0, 1.2], ["wait", 1.0], ["cam", {"x": TV - .1, "y": 1.02, "z": .3, "d": 2.3, "h": .35, "yaw": .12, "k": 1.6}],
		["until", func(_d):
			var k := smoothstep(0.0, 1.0, clampf(m.st / 1.5, 0, 1))
			S.tv.tape.position.z = lerpf(1.15, .16, k)
			return k >= 1.0], ["sfx", "clank", .8], ["wait", .5], ["sfx", "click", 1.0], ["do", func(): S.tv.mode = 1], ["sfx", "sl_glitch", .4], ["wait", .7], ["do", func():
			S.tv.mode = 2
			S.tv.txt.text = "PLAY"], ["cam", {"x": TV - .1, "y": 1.52, "z": .4, "d": 1.25, "h": .0, "yaw": .0, "k": 1.7}], ["wait", 1.5], ["do", func():
			S.tv.mode = 1
			S.tv.txt.text = ""], ["wait", .4], ["glitch", .5], ["wait", .35],
		# ---------------- první sloka: Ema tam ještě je
		["do", func():
			m.x0 = 31.2
			m.len_ = 45.0
			m.tc = 754.0
			var v = m.actor("vox", "voxie", 42.4, -1.7, 1)
			v.y = .4
			v.yaw = 0.0
			v.hook = sing
			v.pose = "dance"
			var kx := 40.6
			for k in kids + [["ema2", "ema"]]:
				var a = m.actor(k[0], k[1], kx, .55, 1)
				a.yaw = PI * .92
				a.pose = "clap"
				kx += 1.2], ["osd", "PLAY"], ["cut", WIDE], ["light", 1.0, 0.0], ["song", "last_cake_1", .9], ["wait", 5.4],
		["cut", {"x": 42.4, "y": 1.85, "z": -1.6, "d": 2.5, "h": .05, "yaw": -.18}], ["wait", 3.6], ["cut", {"x": 42.3, "y": 1.0, "z": -.2, "d": 4.4, "h": 1.3, "yaw": -.55}], ["wait", 2.2]]
	P += flick(PIT, .42, .35, {"x": 41.5, "y": .95, "z": .5, "d": 2.6, "h": .25, "yaw": 1.95}, 1.0)
	P += [["wait", 1.9], ["cut", WIDE], ["wait", 1.6], ["glitch", .5], ["wait", .2],
		# ---------------- pod písničkou je nahrané něco jiného
		["do", func(): m.remove("ema2")], ["song", "last_cake_bed", .55], ["cut", PIT], ["light", .42, 0.0], ["osd", "PLAY"], ["wait", 1.0], ["say", "N", "Nine minutes to eight. The ball pit is closed."],
		["pose", "ema", "reach"], ["say", "E", "It's too deep, Hollow Bunny. I can't feel the floor.", "ema"], ["say", "B", "That means you are winning.", "hollow"]]
	P += flick({"x": 42.4, "y": 1.85, "z": -1.6, "d": 1.9, "h": .05, "yaw": .1}, 1.0, .3, PIT, .42)
	P += [["do", func(): m.V.sink = .055], ["pose", "ema", "up"], ["sfx", "softknock", .5], ["cam", {"x": 15.1, "y": .80, "z": -1.3, "d": 3.4, "h": .8, "yaw": .12, "k": 1.2}], ["say", "E", "Dad? DAD!", "ema"],
		["do", func():
			m.V.sink = .22
			m.V.blk = 0.0
			m.tick_cbs.append(func(dt):
				if m.V.blk < 1.0:
					m.V.blk = minf(1.0, m.V.blk + dt / 4.5)
					S.black_balls(m.V.blk))],
		["light", .14, 4.0], ["cam", {"x": 13.6, "y": 1.35, "z": 0.0, "d": 3.0, "h": .2, "yaw": .5, "k": .9}], ["wait", 1.6], ["say", "B", "Shhh. The music is louder than you.", "hollow"],
		["do", func():
			ema.n.visible = false
			hol.n.visible = false
			bow.visible = true], ["glitch", .2], ["cut", {"x": 15.3, "y": .60, "z": -1.4, "d": 2.0, "h": .7, "yaw": .1}], ["light", .35, 0.0], ["wait", 1.7], ["glitch", .5], ["wait", .2],
		# ---------------- druhá sloka: jedno místo je prázdné
		["do", func():
			m.remove("ema")
			m.remove("hollow")], ["cut", WIDE], ["light", 1.0, 0.0], ["song", "last_cake_2", .9], ["wait", 4.6], ["cut", {"x": 41.5, "y": .95, "z": .5, "d": 2.6, "h": .25, "yaw": 1.95}], ["wait", 3.0],
		["cut", {"x": 42.4, "y": 1.85, "z": -1.6, "d": 2.2, "h": -.1, "yaw": .25}], ["wait", 5.4], ["glitch", .4], ["wait", .15],
		# ---------------- Voxie rozdává dort
		["do", func():
			for k in kids:
				var a = m.A[k[0]]
				a.x = k[2]
				a.z = -.75
				a.yaw = -.35
			var v = m.A.vox
			v.erase("hook")
			v.x = 32.0
			v.y = 0.0
			v.z = 0.0
			v.yaw = null
			v.dir = 1
			v.pose = "cake"
			v.pk = 1.0
			v.lp = "cake"
			m.V.cake = true
			m.V.fol = "vox"
			m.env.set_meta("a", .5)], ["song", "last_cake_bed", .5], ["cut", {}], ["say", "V", "WHO WANTS CAKE?", "vox"]]
	var give := func(i: int, a: Array, b: Array) -> Array:
		var k: Array = kids[i]
		return [["move", "vox", k[2] - .75, 1.05], a, ["yaw", "vox", PI * .72], ["sfx", "found", .5], ["do", func():
				S.give(m.A[k[0]], "slice", Vector3(0, -.30, .10), Vector3(.9, 0, 0))
				m.A[k[0]].pose = "hold1"
				m.A[k[0]].yaw = -.9], b, ["yaw", "vox", null]]
	P += give.call(0, ["say", "L", "Me! Me! The biggest piece!", "ela"], ["say", "V", "The biggest one. For Ela.", "vox"])
	P += give.call(1, ["say", "O", "My dad works here. He says you are just a man in a suit.", "tom"], ["say", "V", "Ho ho! Tomas, don't tell the others.", "vox"])
	P += give.call(2, ["say", "K", "Where is Ema? She wanted to blow out the candles.", "ben"], ["say", "V", "She will be right back.", "vox"])
	P += [["wait", .4], ["glitch", .4], ["wait", .15],
		# ---------------- refrén, a D. zhasne
		["do", func():
			m.V.cake = false
			m.V.fol = ""
			var v = m.A.vox
			v.x = 42.4
			v.z = -1.7
			v.y = .4
			v.yaw = 0.0
			v.hook = sing
			v.pose = "dance"
			var kx := 41.0
			for k in kids:
				var a = m.A[k[0]]
				a.x = kx
				a.z = .55
				a.yaw = PI * .92
				a.pose = "clap"
				kx += 1.35
			var d = m.actor("d", "d", 30.95, -2.0, -1)
			d.yaw = PI
			d.pose = "reach"], ["cut", WIDE], ["song", "last_cake_3", .95], ["wait", 5.2], ["cut", {"x": 42.4, "y": 1.85, "z": -1.6, "d": 2.4, "h": .05, "yaw": -.2}], ["wait", 4.6],
		["cut", {"x": 31.0, "y": 1.45, "z": -2.0, "d": 2.8, "h": .15, "yaw": .75}], ["say", "D", "Show's over, partner.", "d"], ["until", func(_d): return m.sg_t >= 13.6], ["do", func(): lever.position.y = 1.33], ["sfx", "clank", 1.0], ["sfx", "powerdown", 1.0], ["light", .03, .15], ["wait", 1.2],
		["do", func():
			var v = m.A.vox
			v.erase("hook")
			v.pose = ""
			red.set_meta("e", 2.0)], ["cut", WIDE], ["wait", .5], ["say", "L", "Who turned off the lights?", "ela"],
		["do", func():
			for k in kids:
				var a = m.A[k[0]]
				a.pose = ""
				a.yaw = null
				a.to = 30.5
				a.v = 2.3], ["say", "V", "Slowly, children! Walk, don't run!", "vox"], ["do", func():
			for k in kids: m.remove(k[0])], ["sfx", "click", 1.0], ["say", "M", "(...the lock on my back. I checked it this morning.)"], ["say", "D", "I loosened two of them, Vojtech. The rest will follow."],
		["do", func():
			m.A.vox.hook = hook
			X.on = true], ["pose", "vox", "pain"], ["cam", {"x": 42.4, "y": 1.75, "z": -1.4, "d": 3.4, "h": .15, "yaw": .0}],
		["until", func(dt):
			if fmod(m.st, maxf(.12, .5 - m.st * .13)) < dt: au.sfx("click", randf_range(-.4, .4), .5)
			m.shake = maxf(m.shake, .04 * m.st)
			return m.st > 3.0]]
	# sedm zámků
	for q in [["arm", .35, 1.0, {"x": 42.2, "y": 1.77, "z": -1.4, "d": 2.5, "h": .1, "yaw": -.35}], ["arm", .45, .55, {}], ["leg", .5, .75, {"x": 42.4, "y": 1.47, "z": -1.4, "d": 3.0, "h": -.35, "yaw": .30}], ["hip", .55, .45, {}], ["chest", .8, .95, {"x": 42.4, "y": 1.87, "z": -1.4, "d": 2.1, "h": .10, "yaw": .05}], ["chest", .85, .35, {}], ["neck", 1.0, 1.4, {"x": 42.4, "y": 2.12, "z": -1.4, "d": 1.9, "h": -.05, "yaw": -.15}]]:
		P += ([["cut", q[3]]] if not q[3].is_empty() else []) + [["do", snap.bind(q[0], q[1])], ["wait", q[2]]]
	P += [["say", "M", "Ema... I only wanted... to see you... blow out the candles..."],
		["cut", {"x": 42.4, "y": 1.0, "z": -1.2, "d": 4.6, "h": .8, "yaw": .22}], ["pose", "vox", ""], ["sfx", "hit", 1.0], ["until", func(dt):
			X.fall = minf(1.0, X.fall + dt * 1.4)
			return X.fall >= 1.0], ["do", func():
			X.on = false
			m.shake = .4], ["sfx", "mini_shake", .8], ["wait", 1.8],
		["do", func():
			var d = m.A.d
			d.pose = ""
			d.yaw = null
			d.x = 38.4
			d.z = .35], ["cam", {"x": 41.6, "y": 1.15, "z": -.8, "d": 5.4, "h": .7, "yaw": .15, "k": 1.2}], ["move", "d", 41.0, 1.0], ["yaw", "d", PI * .72], ["wait", .5], ["say", "D", "You should have checked them twice.", "d"], ["say", "D", "The suit stays. The show must go on.", "d"], ["wait", .3], ["glitch", .35],
		# ---------------- dvorek
		["do", func():
			m.remove("d")
			m.A.vox.n.visible = false
			m.V.stop_stain = true
			red.set_meta("e", 0.0)
			m.x0 = 63.4
			m.len_ = 74.0
			var d = m.actor("d", "d", 63.6, -.25, 1)
			d.pose = "drag"
			d.pk = 1.0
			d.lp = "drag"
			m.V.bag = 1
			m.V.fol = "d"
			m.env.set_meta("a", .40)], ["cut", {}], ["light", .75, 0.0], ["say", "N", "2:40 AM. Behind the building."], ["move", "d", 66.4, .72], ["say", "D", "Heavier than you look, partner.", "d"]]
	P += flick({"x": 42.4, "y": 1.1, "z": -1.4, "d": 3.8, "h": .3, "yaw": -.08}, .06, .3, {}, .75)
	P += [["move", "d", 69.0, .72], ["say", "D", "First the girl. Now her father. One quiet summer.", "d"], ["move", "d", 70.7, .72],
		["do", func():
			m.V.bag = 2
			m.V.b0 = bag.position
			m.A.d.pose = "carry"
			m.A.d.lean = 0.0
			m.A.d.yaw = PI], ["cam", {"x": 70.9, "y": 1.2, "z": -.9, "d": 4.6, "h": .9, "yaw": .18}], ["until", func(_d):       # hod obloukem
			var k := clampf(m.st / 1.3, 0, 1)
			var e := smoothstep(0.0, 1.0, k)
			bag.position = Vector3(m.V.b0).lerp(Vector3(71.45, .70, -1.75), e) + Vector3(0, sin(k * PI) * .95, 0)
			bag.rotation = Vector3(0, .15 * e, .20 + .35 * sin(k * PI))
			return k >= 1.0], ["pose", "d", ""], ["shake", .3], ["sfx", "hit", 1.0], ["wait", .8], ["pose", "d", "reach"], ["until", func(dt):
			lk.a = minf(0.0, lk.a + dt * 3.4)
			return lk.a >= 0.0], ["shake", .5], ["sfx", "door", 1.0], ["sfx", "clank", .8], ["pose", "d", ""], ["wait", .7], ["yaw", "d", .3], ["say", "D", "Nobody ever checks the trash.", "d"],
		["do", func():
			m.V.fol = ""], ["send", "d", 77.0, 1.2], ["cam", {"x": 70.9, "y": .95, "z": -1.2, "d": 4.0, "h": .5, "yaw": .1, "k": .8}], ["wait", 1.8], ["glitch", .4],
		# ---------------- pódium: oblek se zvedne
		["do", func():
			m.V.stop_stain = false
			m.A.vox.n.visible = true
			red.set_meta("e", 1.1)], ["cut", {"x": 42.4, "y": 1.1, "z": -1.4, "d": 3.8, "h": .3, "yaw": -.08}], ["light", .06, 0.0], ["song", "last_cake_4", 1.0], ["wait", 1.0], ["until", func(dt):
			X.fall = maxf(.30, X.fall - dt * .16)
			return X.fall <= .30], ["say", "V", "Who... wants... cake?", "vox"], ["cam", {"x": 42.4, "y": 2.0, "z": -1.4, "d": 1.9, "h": -.05, "yaw": .0, "k": .7}], ["wait", 2.4], ["sfx", "sting", .6], ["glitch", .5], ["wait", .3],
		# ---------------- kazeta vyjede ven
		["song", "", 0.0], ["osd", ""], ["do", func():
			red.set_meta("e", 0.0)
			S.tv.mode = 2
			S.tv.txt.text = "STOP"], ["light", 1.2, 0.0], ["cut", {"x": TV - .1, "y": 1.2, "z": .3, "d": 2.6, "h": .35, "yaw": .16}], ["wait", 1.0], ["sfx", "clank", .7], ["until", func(_d):
			S.tv.tape.position.z = lerpf(.16, .52, smoothstep(0.0, 1.0, clampf(m.st / .7, 0, 1)))
			return m.st > 1.4], ["do", func():
			S.tv.mode = 0
			S.tv.txt.text = ""], ["sfx", "click", 1.0], ["fade", 1.0, 1.0], ["wait", 1.3]]
	return P
