extends RefCounted
## VHS kazety postav: veselé představení s vlastní písničkou, které se zvrtne.
## Doby písničky: 0–16 předehra, 16–48 sloka, 48–64 karta postavy, 64–96 refrén, 96–104 dohra.
const STAGE := Vector3(12.4, .4, -1.6)
const T := {
	10: {"id": "voxie", "kind": "voxie", "no": 1, "name": "VOXIE", "role": "THE STAR OF THE SHOW", "col": "#ff2bd6", "col2": "#ffb03a", "pos": STAGE, "head": 1.98, "r": .34, "eye": Vector3(.61, -.14, .50), "tilt": .30, "neck": 1.0, "set": "stage",
		"facts": ["BUILT   1996", "HEIGHT  6 FT 7", "LIKES   CAKE, CHILDREN, BIRTHDAYS", "INSIDE  17 SPRINGLOCKS"], "bars": [["FUN", 5], ["DANCING", 4], ["SAFETY", 1]],
		"unc": ["The Voxie suit is empty.", "The suit is empty at night.", "Then who asked us|to turn on the light?"], "warn": "IF VOXIE SMILES AT YOU,\nDO NOT SMILE BACK.", "last": "Someone's looking back at you.", "osd": "JUN 15 1997"},
	11: {"id": "cocoa", "kind": "cocoa", "no": 2, "name": "COCOA", "role": "YOUR BEST FRIEND IN THE KITCHEN", "col": "#ff7a4a", "col2": "#7ff4ff", "pos": Vector3(11.4, 0, -.7), "head": 1.42, "r": .36, "eye": Vector3(.78, -.11, .66), "tilt": .30, "neck": 1.45, "set": "kitchen",
		"facts": ["BUILT   JUNE 1997", "MODEL   VX84, NO SPRINGLOCKS", "LIKES   PIZZA, SINGING, HIDE AND SEEK", "VOICES  1"], "bars": [["FUN", 5], ["COOKING", 5], ["SLEEP", 0]],
		"unc": ["Cocoa has 1 voice.", "Cocoa has 2 voices.", "Cocoa is nine years old."], "warn": "COCOA ALREADY KNOWS\nWHERE YOU ARE HIDING.", "last": "Dad? Is the party over?", "osd": "JUL 02 1997"},
	12: {"id": "squirm", "kind": "squirm", "no": 3, "name": "SQUIRM", "role": "LEAD GUITAR", "col": "#3bff70", "col2": "#40a0ff", "pos": STAGE, "head": .86, "r": .36, "eye": Vector3(.56, -.02, .50), "tilt": .0, "neck": 1.0, "set": "stage",
		"facts": ["BUILT   1997", "INSIDE  CHIP AND WIRES. NOBODY.", "LIKES   ROCK AND YOU", "FANS    1"], "bars": [["FUN", 5], ["LOUD", 5], ["PATIENCE", 5]],
		"unc": ["Squirm has no soul.", "Squirm was turned off in 1997.", "Nobody told Squirm."], "warn": "HE IS STILL PLAYING.\nPLEASE COME BACK.", "last": "Number one fan? Is that you?", "osd": "OCT 09 2022"},
	13: {"id": "hollow", "kind": "hollow", "no": 4, "name": "HOLLOW BUNNY", "role": "EVERYBODY'S FRIEND", "col": "#ffe46b", "col2": "#c03030", "pos": Vector3(11.0, 0, -.3), "head": 1.92, "r": .32, "eye": Vector3(.63, -.42, .48), "tilt": .34, "neck": .72, "set": "arcade",
		"facts": ["BUILT   1980", "WORKS   ONLY WHEN NOBODY WATCHES", "LIKES   SECRETS", "INSIDE  [ RECORD MISSING ]"], "bars": [["FUN", 3], ["GAMES", 5], ["TRUST", 0]],
		"unc": ["Hollow Bunny is not|on the show schedule.", "Hollow Bunny has no operator.", "If he knows your name,|you did not tell him."], "warn": "HE IS NOT\nPART OF THE SHOW.", "last": "Do you want to see a secret?", "osd": "MAY 30 1997"}}

static func build(m, n: int) -> Array:
	return staff(m) if n == 14 else tape(m, T[n])

## začátek kazety: zrnění, barevné pruhy a štítek
static func leader(m, no: int, nm: String, col: String) -> Array:
	return [["light", 0.0, 0.0], ["fade", 0.0, .01], ["card", {"k": "static"}], ["sfx", "clank", .8], ["wait", .5], ["sfx", "sl_glitch", .4], ["wait", .6], ["card", {"k": "bars"}], ["wait", 1.1],
		["card", {"k": "title", "no": no, "name": nm, "col": col}], ["sfx", "ding2", .7], ["wait", 2.6], ["glitch", .3]]

static func tape(m, c: Dictionary) -> Array:
	var S = m.sets
	var P: Vector3 = c.pos
	var X: float = P.x
	m.len_ = 17.0
	match c.set:
		"stage": S.party_set(15.6, 9.6)
		"kitchen": S.kitchen_set(16.0)
		"arcade": S.arcade_set(18.0, 13.2, 17.4)
	S.flush()
	m.env.set_meta("a", .45)
	var a = m.actor("x", c.kind, X, P.z, 1)
	a.y = P.y
	a.yaw = 0.0
	var kids := []
	if c.set == "stage":
		var i := 0
		for k in ["anicka", "kid", "fan"]:
			var q = m.actor("k%d" % i, k, X - 1.5 + i * 1.5, .75, 1)
			q.yaw = PI
			q.pose = "clap" if c.id != "squirm" else "dance"
			kids.append(q)
			i += 1
	# kdo se schovává za maskou (jen probliknutí)
	var sec = null
	var sk: String = {"voxie": "father", "cocoa": "ema", "hollow": "d"}.get(c.id, "")
	if sk != "":
		sec = m.actor("s", sk, X, P.z, 1)
		sec.y = P.y
		sec.yaw = 0.0
		sec.n.visible = false
	var piz = null
	if c.id == "cocoa":
		piz = S.prop("pizza")
		m.add_child(piz)
	# barevná světla v rytmu a kužel na postavu
	var l1 = S.lamp(Vector3(X - 1.6, 2.3, P.z + .9), c.col, 0.0, 5.0, {"own": 1})
	var l2 = S.lamp(Vector3(X + 1.6, 2.3, P.z + .9), c.col2, 0.0, 5.0, {"own": 1})
	var back = S.lamp(Vector3(X, 1.9, P.z - .75), c.col, 0.0, 3.4, {"own": 1})
	var front = S.lamp(Vector3(X + .3, 1.5, P.z + 1.5), "#e8f0ff", 0.0, 3.2, {"own": 1})
	m.V.show = 0.0
	m.V.unc = 0.0
	m.tick_cbs.append(func(_dt):
		var b: float = m.beats()
		var f := pow(1.0 - fmod(b, 1.0), 2.0)
		var on: float = m.V.show
		l1.set_meta("e", on * (.8 + 1.5 * f * float(int(b) % 2 == 0)))
		l2.set_meta("e", on * (.8 + 1.5 * f * float(int(b) % 2 == 1)))
		l1.position.x = X - 1.6 + sin(b * .4) * .7
		l2.position.x = X + 1.6 - sin(b * .4) * .7
		back.set_meta("e", 2.4 if m.V.show > 0.0 or b > 0.5 and m.sg.begins_with("tape") else 0.0)
		front.set_meta("e", m.V.get("front", 0.0))
		if piz:
			piz.visible = a.n.visible
			piz.position = Vector3(X + sin(a.cy) * .50, P.y + .98 + absf(sin(b * PI)) * .05 * float(m.V.show > 0.0), P.z + cos(a.cy) * .50)
			piz.rotation = Vector3(.25, b * PI / 8 if m.V.show > 0.0 else 0.0, 0))
	var g = m.game
	a.hook = func(r):
		if not m.sg.begins_with("tape"):
			# uncanny: nehybné tělo, jen hlava se pomalu naklání a pusa je otevřená
			var k: float = m.V.unc
			match a.type:
				"rig":
					r.rotW("head", -.06 * k, 0, .30 * k)
					r.rotW("jaw", .50 * k, 0, 0)
				"sq":
					g._squirm_pose(PI * .5)
					_sq(g, "head", Vector3(-.05, 0, .45 * k))
				"p":
					m._rotp(a, "head", Vector3(-.05, 0, .34 * k))
					m._rotp(a, "jaw", Vector3(.38 * k, 0, 0))
			return
		var b: float = m.beats()
		var f := fmod(b, 1.0)
		var q: Array = m.sung()
		var open: float = sin(minf(1.0, f * 1.15) * PI) if q[0] >= 0 and q[1] < 7.6 else 0.0
		var sd := 1.0 if int(b) % 2 else -1.0
		var e := smoothstep(0.0, .45, f) * 2.0 - 1.0
		var hop := absf(sin(f * PI))
		match a.type:
			"rig":
				r.rotW("jaw", .42 * open, 0, 0)
				r.rotW("head", -.10 * open, sin(b * PI / 4) * .25, sd * e * .14)
				r.rotW("chest", 0, sd * e * .12, sd * e * .06)
				r.rotW("earR1", .16 * hop, 0, .10 * sd * e)
				r.rotW("earL1", .16 * hop, 0, .10 * sd * e)
				a.n.position.y -= .045 * hop
			"sq":
				a.n.position.y += .05 * hop
				_sq(g, "head", Vector3(.34 * (1.0 - hop) + .15 * open, sin(b * PI / 8) * .3, sd * e * .12))
				_sq(g, "R_arm", Vector3(.35 + .28 * sin(b * TAU), 0, -g.SQ_ARM + .25))
				_sq(g, "torso", Vector3(0, sd * e * .16, sd * e * .07))
				_sq(g, "tail", Vector3(0, sd * e * .4, 0))
				g.SQ["talk"] = g.t_now + (.3 if open > .3 else -1.0)
			"p":
				m._rotp(a, "jaw", Vector3(.34 * open, 0, 0))
				m._rotp(a, "head", Vector3(-.08 * open, sin(b * PI / 4) * .3, sd * e * .16))
				m._rotp(a, "chest", Vector3(.05, sd * e * .18, sd * e * .08))
	var hy: float = P.y + c.head
	var wide := {"x": X, "y": P.y + .95, "z": P.z + .5, "d": 5.6, "h": .55, "yaw": .10, "dolly": .10}
	var close := {"x": X, "y": hy - .12, "z": P.z, "d": 2.5, "h": .05, "yaw": -.22, "spin": .05}
	var low := {"x": X, "y": P.y + 1.05, "z": P.z, "d": 3.6, "h": -.55, "yaw": .45, "spin": -.07}
	var side := {"x": X, "y": hy - .25, "z": P.z, "d": 2.9, "h": .15, "yaw": -.75, "spin": .10}
	var cardc := {"x": X - .95, "y": P.y + 1.10, "z": P.z, "d": 3.7, "h": .10, "yaw": .0}
	var face := {"x": X, "y": hy, "z": P.z, "d": 1.9, "h": .0, "yaw": .0, "dolly": .045}
	var pose: String = {"voxie": "dance", "cocoa": "carry", "hollow": "dance"}.get(c.id, "dance")
	var L := leader(m, c.no, c.name, c.col)
	L += [["card", {}], ["osd", "PLAY"], ["cut", low], ["song", "tape_" + c.id, .95], ["beat", 8.0],
		["do", func():
			m.V.show = 1.0
			a.pose = pose], ["light", .85, 0.0], ["cut", wide], ["beat", 16.0], ["cut", close], ["beat", 24.0], ["cut", side], ["beat", 32.0], ["cut", wide], ["beat", 40.0], ["cut", low]]
	# první, skoro neviditelné zaškobrtnutí
	L += [["beat", 45.6], ["cut", face], ["do", func():
			m.unc_set(1.0, .55)
			m.V.front = 1.2], ["wait", .22], ["do", func():
			m.unc_set(0.0, 0.0)
			m.V.front = 0.0], ["cut", close], ["beat", 48.0],
		# karta postavy
		["card", {"k": "name", "c": c}], ["cut", cardc], ["light", .40, .2], ["do", func():
			m.V.front = 2.2
			for q in kids: q.n.visible = false
			a.pose = {"voxie": "wave", "cocoa": "carry", "hollow": "point"}.get(c.id, "")], ["sfx", "sting", .35], ["beat", 63.6], ["glitch", .15], ["card", {}], ["do", func():
			m.V.front = 0.0
			a.pose = pose
			for q in kids: q.n.visible = true], ["light", .85, 0.0], ["cut", wide], ["beat", 72.0], ["cut", side], ["beat", 80.0]]
	if c.id == "squirm":        # „If you leave, I'll play alone“
		L += [["glitch", .2], ["do", func():
			m.V.show = 0.0
			m.V.front = .5
			for q in kids: q.n.visible = false], ["light", .10, 0.0], ["cut", {"x": X, "y": P.y + .8, "z": P.z + .6, "d": 6.6, "h": .9, "yaw": -.18}], ["osd", "PLAY"], ["beat", 88.0], ["glitch", .2], ["do", func():
			m.V.show = 1.0
			m.V.front = 0.0
			kids[2].n.visible = true
			kids[2].x = X
			kids[2].pose = "clap"], ["light", .85, 0.0], ["cut", wide]]
	else:
		var sw := func(on: bool):
			a.n.visible = not on
			sec.n.visible = on
			m.V.front = 1.4 if on else 0.0
			m.V.show = 0.0 if on else 1.0
		for b in ([64.0, 66.0, 70.0] if c.id == "hollow" else [82.5, 86.5, 90.5]):
			L += [["beat", b], ["glitch", .08], ["do", sw.bind(true)], ["light", .12, 0.0], ["cut", close], ["wait", .30], ["glitch", .08], ["do", sw.bind(false)], ["light", .85, 0.0], ["cut", close if b > 84.0 else wide]]
	L += [["beat", 94.0], ["cut", wide], ["beat", 101.0]]
	# ---------------- uncanny
	L += [["song", "", 0.0], ["glitch", .5], ["wait", .3], ["do", func():
			m.V.show = 0.0
			a.pose = ""
			a.pk = 0.0
			for q in kids: q.n.visible = false
			m.osd_date = c.osd], ["light", .0, 0.0], ["card", {"k": "bars"}], ["sfx", "sl_drone", .4], ["wait", 1.5], ["card", {}], ["song", "unc_" + c.id, 1.0], ["osd", ""], ["cut", face], ["do", func():
			m.V.front = 1.5
			m.unc_to(1.0, .10, .6)], ["wait", 3.4]]
	for i in 3:
		L += [["card", {"k": "say", "s": c.unc[i]}], ["wait", 2.6 + .5 * i], ["card", {}], ["do", func():
			m.V.unc = [.35, .7, 1.0][i]
			m.unc_set(1.0, [.35, .70, 1.0][i])], ["cut", face.merged({"d": [1.8, 1.55, 1.30][i], "yaw": [.10, -.12, .0][i]}, true)], ["wait", [2.4, 2.2, 3.4][i]]]
	L += [["do", func(): m.unc_set(1.0, 1.0, 1.0)], ["wait", .10], ["card", {"k": "warn", "s": c.warn}], ["sfx", "sting", .8], ["wait", 2.8], ["card", {"k": "static"}], ["wait", .35], ["card", {}], ["do", func(): m.unc_to(1.0, 1.35, 2.2)], ["cut", face.merged({"d": 1.05, "dolly": .12}, true)], ["say", {"voxie": "M", "cocoa": "E", "squirm": "S", "hollow": "B"}[c.id], c.last],
		["do", func(): m.unc_set(1.0, 1.35, 1.0)], ["sfx", "sl_glitch", 1.0], ["wait", .16], ["song", "", 0.0], ["card", {"k": "static"}], ["wait", .6], ["card", {"k": "blue"}], ["sfx", "click", 1.0], ["wait", 1.4], ["fade", 1.0, .3], ["card", {}], ["wait", .5]]
	return L

static func _sq(g, k: String, e: Vector3) -> void:
	if g.SQ.b.has(k):
		g.SQ.sk.set_bone_pose_rotation(g.SQ.b[k], g.SQ.rest[k] * Quaternion.from_euler(e))

# ------------------------------------------------------------------ školicí kazeta: springlocky
static func staff(m) -> Array:
	var S = m.sets
	m.len_ = 17.0
	S.party_set(15.6, 9.6)
	S.flush()
	m.env.set_meta("a", .5)
	var d = m.actor("d", "d", 11.2, -1.2, 1)
	d.y = .4
	d.yaw = .12
	var v = m.actor("vox", "voxie", 13.2, -1.7, 1)
	v.y = .4
	v.yaw = -.12
	var front = S.lamp(Vector3(11.3, 1.9, .3), "#e8f0ff", 0.0, 3.4, {"own": 1})
	m.V.unc = 0.0
	m.V.jerk = 0.0
	m.tick_cbs.append(func(dt):
		front.set_meta("e", m.V.get("front", 0.0))
		m.V.jerk = maxf(0.0, m.V.jerk - dt * 2.4))
	v.hook = func(r):
		var j: float = m.V.jerk
		r.rotW("chest", -.30 * j, .2 * j, 0)
		r.rotW("head", -.45 * j + .10, 0, .10 + .3 * m.V.unc)
		r.rotW("jaw", .45 * m.V.unc + .3 * j, 0, 0)
	d.hook = func(_r):
		if m.V.unc > 0.0:
			m._rotp(d, "head", Vector3(-.05, 0, .32 * m.V.unc))
	var w := {"x": 12.2, "y": 1.35, "z": -1.2, "d": 4.9, "h": .25, "yaw": .0, "dolly": .05}
	var dc := {"x": 11.2, "y": 1.85, "z": -1.2, "d": 2.5, "h": .05, "yaw": .22}
	var vc := {"x": 13.2, "y": 1.75, "z": -1.7, "d": 2.8, "h": .05, "yaw": -.25, "spin": .06}
	var L := leader(m, 5, "STAFF TRAINING", "#9fd0ff")
	L += [["card", {}], ["osd", "PLAY"], ["cut", w], ["light", 1.0, 0.0], ["song", "tape_staff", .8], ["do", func(): m.osd_date = "MAR 03 1997"], ["wait", 1.2], ["pose", "d", "wave"], ["say", "D", "Hello, new employee! I am D. Welcome to the Voxie's family.", "d"], ["pose", "d", ""],
		["say", "D", "Today you will learn how to wear a springlock suit.", "d"], ["cut", vc], ["say", "D", "This is Voxie. Isn't he big? There is room for one adult inside.", "d"]]
	for q in [["RULE 1", "WIND ALL 17 LOCKS\nBEFORE YOU GET IN.", "click"], ["RULE 2", "DO NOT BREATHE ON THE LOCKS.\nDO NOT SWEAT. DO NOT CRY.", "click"], ["RULE 3", "IF YOU HEAR A CLICK,\nDO NOT MOVE.", "clank"]]:
		L += [["card", {"k": "rule", "t": q[0], "s": q[1]}], ["sfx", "ding2", .6], ["wait", 3.4], ["sfx", q[2], .9]]
	L += [["card", {}], ["cut", dc], ["pose", "d", "point"], ["say", "D", "Follow the rules, and nothing can happen to you.", "d"], ["pose", "d", ""], ["cut", vc], ["do", func(): m.V.jerk = 1.0], ["sfx", "clank", 1.0], ["shake", .3], ["wait", .9], ["cut", dc], ["say", "D", "...That was only a demonstration.", "d"],
		["card", {"k": "rule", "t": "RULE 4", "s": "IF YOU HEAR A SECOND CLICK,\nTHANK YOU FOR YOUR WORK."}], ["sfx", "ding2", .6], ["wait", 3.4], ["card", {}],
		["song", "", 0.0], ["glitch", .5], ["wait", .3], ["light", .0, 0.0], ["card", {"k": "bars"}], ["wait", 1.2], ["card", {}], ["osd", ""], ["song", "unc_staff", 1.0], ["do", func():
			m.osd_date = "JUN 14 1997"
			m.V.front = 1.3
			m.V.unc = .3
			m.unc_set(1.0, .1)], ["cut", {"x": 11.2, "y": 2.09, "z": -1.2, "d": 1.9, "h": 0.0, "yaw": .0, "dolly": .05}], ["wait", 3.2],
		["card", {"k": "say", "s": "The man on this tape|has never worked here."}], ["wait", 3.2], ["card", {}], ["do", func():
			m.V.unc = .7
			m.unc_set(1.0, .6)], ["wait", 2.4], ["card", {"k": "say", "s": "He has the key|to every suit."}], ["wait", 3.0], ["card", {}], ["do", func():
			m.V.unc = 1.0
			m.unc_set(1.0, 1.0)], ["cut", {"x": 11.2, "y": 2.09, "z": -1.2, "d": 1.4, "h": 0.0, "yaw": .0, "dolly": .05}], ["say", "D", "I loosened two of them. Which ones? Guess."],
		["card", {"k": "warn", "s": "DO NOT WATCH\nTHIS TAPE ALONE."}], ["sfx", "sting", .8], ["wait", 2.8], ["card", {"k": "static"}], ["wait", .35], ["card", {}], ["do", func(): m.unc_to(1.0, 1.35, 1.6)], ["cut", {"x": 11.2, "y": 2.09, "z": -1.2, "d": 1.05, "h": 0.0, "yaw": .0, "dolly": .12}], ["wait", 1.9],
		["do", func(): m.unc_set(1.0, 1.35, 1.0)], ["sfx", "sl_glitch", 1.0], ["wait", .16], ["song", "", 0.0], ["card", {"k": "static"}], ["wait", .6], ["card", {"k": "blue"}], ["sfx", "click", 1.0], ["wait", 1.4], ["fade", 1.0, .3], ["card", {}], ["wait", .5]]
	return L
