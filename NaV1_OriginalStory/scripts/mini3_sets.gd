extends Node3D
## Kulisy 3D miniher: kostky se slévají do několika velkých sítí (málo vykreslování i na telefonu).
var m
var lamps: Array = []
var bt := {}
var balls: MultiMeshInstance3D
var ball_col: Array = []
var ball_pos: Array = []
var ball_order: Array = []
var ball_n := 0
var flames: MultiMeshInstance3D
var fl_p: Array = []
var ox := 0.0                # posun celé kulisy (víc míst v jedné minihře)
const F := [[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)], [Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]

## kostka: střed, velikost, barva, druh (m mat, g lesk, e svítí, t sklo), natočení
func bx(c: Vector3, s: Vector3, col, k := "m", rot := Vector3.ZERO) -> void:
	c.x += ox
	var key := k + str(int(floor(c.x / 5.0)))
	if not bt.has(key):
		bt[key] = [k, PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	var B: Array = bt[key]
	var b := Basis.from_euler(rot)
	var C := Color(col) if col is String else col as Color
	for f in F:
		var nn: Vector3 = f[0]
		var u: Vector3 = f[1] * s / 2
		var v: Vector3 = f[2] * s / 2
		var o: Vector3 = nn * s / 2
		var q := [o - u - v, o + u - v, o + u + v, o - u + v]
		for i in [0, 2, 1, 0, 3, 2]:
			B[1].append(c + b * q[i])
			B[2].append(b * nn)
			B[3].append(C)

func flush(parent: Node3D = null) -> void:
	for key in bt:
		var B: Array = bt[key]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = B[1]
		arr[Mesh.ARRAY_NORMAL] = B[2]
		arr[Mesh.ARRAY_COLOR] = B[3]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		var mt := StandardMaterial3D.new()
		mt.vertex_color_use_as_albedo = true
		mt.vertex_color_is_srgb = true
		match B[0]:
			"g":
				mt.roughness = 0.28
			"e": mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			"t":
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.roughness = 0.1
			_: mt.roughness = 0.85
		if B[0] in ["e", "t"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = mt
		(parent if parent else self).add_child(mi)
	bt.clear()

func lamp(p: Vector3, col: String, e: float, r: float, meta := {}) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p + Vector3(ox, 0, 0)
	l.light_color = Color(col)
	l.omni_range = r
	l.set_meta("e", e)
	for k in meta:
		l.set_meta(k, meta[k])
	add_child(l)
	lamps.append(l)
	return l

func text(s: String, p: Vector3, size: float, col: String, lit := true, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = m.game.crt_font
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.modulate = Color(col)
	l.outline_size = 10
	l.outline_modulate = Color(col).darkened(0.7)
	l.shaded = not lit
	l.position = p + Vector3(ox, 0, 0)
	l.rotation = rot
	add_child(l)
	return l

## samostatný předmět (do ruky apod.)
func prop(kind: String) -> Node3D:
	var keep := bt
	bt = {}
	var ox0 := ox
	ox = 0.0
	var nd := Node3D.new()
	var V := func(a, b, c): return Vector3(a, b, c)
	match kind:
		"guitar":   # nafukovací kytara
			bx(V.call(0, 0, 0), V.call(.30, .30, .10), "#ff5cc8", "g"); bx(V.call(-.02, .22, 0), V.call(.22, .18, .10), "#ff7cd6", "g"); bx(V.call(0, .02, .056), V.call(.10, .10, .012), "#3a1030"); bx(V.call(0, .55, 0), V.call(.07, .52, .07), "#ffd84a", "g"); bx(V.call(0, .86, 0), V.call(.13, .14, .07), "#ff5cc8", "g")
			for i in 3: bx(V.call(-.02 + i * .02, .38, .045), V.call(.006, .78, .006), "#ffffff", "e")
		"phone": bx(V.call(0, 0, 0), V.call(.05, .20, .045), "#26262c", "g"); bx(V.call(.015, .14, 0), V.call(.012, .10, .012), "#15151a"); bx(V.call(0, .03, -.024), V.call(.035, .05, .006), "#8aff9a", "e")
		"receiver": bx(V.call(0, 0, 0), V.call(.05, .22, .05), "#1c1c22", "g"); bx(V.call(0, .10, -.03), V.call(.06, .06, .06), "#1c1c22", "g"); bx(V.call(0, -.10, -.03), V.call(.06, .06, .06), "#1c1c22", "g")
		"key": bx(V.call(0, 0, 0), V.call(.03, .03, .22), "#ffcf4a", "g"); bx(V.call(0, 0, .14), V.call(.03, .14, .05), "#ffcf4a", "g"); bx(V.call(0, -.04, -.09), V.call(.02, .05, .03), "#ffcf4a", "g")
		"torch": bx(V.call(0, 0, .02), V.call(.05, .05, .20), "#1c1c22", "g"); bx(V.call(0, 0, .14), V.call(.08, .08, .05), "#1c1c22", "g"); bx(V.call(0, 0, .168), V.call(.06, .06, .008), "#fff6c8", "e")
		"bow":
			for s in [-1, 1]: bx(V.call(s * .12, 0, 0), V.call(.18, .15, .08), "#ff4a9a", "g", V.call(0, 0, s * .3)); bx(V.call(s * .07, -.13, .02), V.call(.05, .17, .03), "#ff4a9a", "g", V.call(0, 0, s * -.35))
			bx(V.call(0, 0, .02), V.call(.08, .10, .10), "#d8307a", "g")
		"dough", "pizza1", "pizza2", "pizza3", "pizza":
			var done_: bool = kind == "pizza"
			for i in 8: bx(V.call(0, 0, 0), V.call(.50, .035, .21), "#d99a4a" if done_ else "#f2dcae", "m", V.call(0, i * PI / 8, 0))
			if kind != "dough":
				for i in 8: bx(V.call(0, .012, 0), V.call(.42, .03, .175), "#ffc23a", "g", V.call(0, i * PI / 8, 0))
			if kind in ["pizza2", "pizza3", "pizza"]:
				for i in 7: bx(V.call(cos(i * 0.9) * .13, .035, sin(i * 0.9) * .13), V.call(.09, .02, .09), "#e03a2a", "g", V.call(0, i, 0))
			if kind in ["pizza3", "pizza"]:
				for i in 14: bx(V.call(cos(i * 2.4) * .17 * sqrt(i / 14.0), .05, sin(i * 2.4) * .17 * sqrt(i / 14.0)), V.call(.05, .012, .02), "#ffe07a", "g", V.call(0, i * 1.3, 0))
		"chip":
			bx(V.call(0, 0, 0), V.call(.20, .20, .03), "#1d3a2c", "g"); bx(V.call(0, 0, .02), V.call(.11, .11, .02), "#30e0b0", "e")
			for i in 5:
				for s in [-1, 1]: bx(V.call(s * .115, -.08 + i * .04, 0), V.call(.04, .014, .014), "#d8dce4", "g")
		"ticket": bx(V.call(0, 0, 0), V.call(.26, .13, .012), "#ffd24a", "e"); bx(V.call(0, 0, .008), V.call(.16, .07, .006), "#c0302a", "e"); bx(V.call(-.10, 0, .008), V.call(.012, .13, .006), "#a87c10", "e")
		"cake":
			bx(V.call(0, 0, 0), V.call(.52, .03, .52), "#e8e8f0", "g")
			for j in 3:
				var w: float = .44 - j * .11
				bx(V.call(0, .08 + j * .13, 0), V.call(w, .13, w), ["#ff80b8", "#fff0dc", "#ff80b8"][j], "g"); bx(V.call(0, .145 + j * .13, 0), V.call(w + .02, .025, w + .02), "#ffffff", "g")
			for i in 5: bx(V.call(cos(i * TAU / 5) * .08, .46, sin(i * TAU / 5) * .08), V.call(.018, .10, .018), ["#48b8ff", "#ffd23a"][i % 2]); bx(V.call(cos(i * TAU / 5) * .08, .53, sin(i * TAU / 5) * .08), V.call(.024, .045, .024), "#ffe880", "e")
		"slice": bx(V.call(0, 0, 0), V.call(.24, .02, .24), "#ffffff", "g"); bx(V.call(0, .06, 0), V.call(.10, .10, .17), "#ff80b8", "g"); bx(V.call(0, .115, 0), V.call(.11, .02, .18), "#ffffff", "g")
		"bag":      # pytel (hlavou k ruce)
			for q in [[.0, .34, .40], [-.34, .40, .46], [-.70, .36, .42], [-1.02, .28, .34], [-1.28, .20, .24]]: bx(V.call(q[0], q[1] * .5, 0), V.call(.40, q[1], q[2]), "#3a3a46", "g", V.call(.12, .06, .05 * sign(q[0] + .5))); bx(V.call(q[0], q[1] * .55, 0), V.call(.34, q[1] * .8, q[2] + .05), "#454552", "g")
			for q in [-.18, -.88]: bx(V.call(q, .19, 0), V.call(.05, .40, .48), "#c8ccd4")
			bx(V.call(.25, .22, 0), V.call(.16, .12, .12), "#3a3a46", "g")
		"ball": 
			var mi := MeshInstance3D.new()
			mi.mesh = _ball_mesh()
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color("#ff3048")
			mt.roughness = 0.3
			mi.material_override = mt
			nd.add_child(mi)
	flush(nd)
	bt = keep
	ox = ox0
	return nd

func give(a: Dictionary, kind: String, p: Vector3, rot := Vector3.ZERO, side := "R", s := 1.0) -> Node3D:
	var nd := prop(kind)
	m.hand(a, side).add_child(nd)
	nd.position = p
	nd.rotation = rot
	nd.scale = Vector3.ONE * s
	a.props = a.get("props", []) + [nd]
	return nd

func put(kind: String, p: Vector3, rot := Vector3.ZERO, s := 1.0) -> Node3D:
	var nd := prop(kind)
	add_child(nd)
	nd.position = p
	nd.rotation = rot
	nd.scale = Vector3.ONE * s
	return nd

# ------------------------------------------------------------------ místnosti
func room(a: float, b: float, wall: String, low: String, trim: String, f1: String, f2: String, h := 3.1, zb := -2.9) -> void:
	var x := a
	while x < b:
		bx(Vector3(x + .5, h / 2 + .5, zb - .1), Vector3(1, h - 1, .2), Color(wall).lightened(0.02 * (int(x) % 2)))
		bx(Vector3(x + .5, .5, zb - .08), Vector3(1, 1, .24), low)
		bx(Vector3(x + .5, 1.02, zb + .05), Vector3(1, .07, .06), trim, "g")
		bx(Vector3(x + .5, .07, zb + .05), Vector3(1, .14, .05), Color(low).darkened(.45))
		bx(Vector3(x + .5, .5, zb + .045), Vector3(.03, .82, .02), Color(low).darkened(.25))
		for i in 7:
			bx(Vector3(x + .5, -.05, zb + .5 + i), Vector3(1, .1, 1), f1 if (int(floor(x)) + i) % 2 == 0 else f2, "g")
		x += 1.0

func neon(a: float, b: float, y: float, col: String, z := -2.82) -> void:
	bx(Vector3((a + b) / 2, y, z), Vector3(b - a, .045, .04), col, "e")

func poster(x: float, y: float, bg: String, fg: String, s: String, w := .85, h := 1.15) -> void:
	bx(Vector3(x, y, -2.86), Vector3(w + .08, h + .08, .04), "#1a1020"); bx(Vector3(x, y, -2.83), Vector3(w, h, .03), bg)
	# hlava medvěda/králíka na plakátu
	bx(Vector3(x, y + .08, -2.81), Vector3(w * .5, h * .34, .02), fg)
	for k in [-1, 1]:
		bx(Vector3(x + k * w * .17, y + .08 + h * .23, -2.81), Vector3(w * .13, h * (.13 if bg != "#3a1a50" else .26), .02), fg)
		bx(Vector3(x + k * w * .11, y + .11, -2.795), Vector3(.06, .08, .02), "#ffffff"); bx(Vector3(x + k * w * .11, y + .10, -2.785), Vector3(.03, .04, .02), "#101010")
	text(s, Vector3(x, y - h * .33, -2.79), .13, "#ffffff", false)

func cabinet(x: float, col: String, scr: String, z := -2.25, on := true) -> void:
	bx(Vector3(x, .5, z), Vector3(.78, 1.0, .75), col, "g"); bx(Vector3(x, 1.32, z - .1), Vector3(.78, .70, .5), col, "g"); bx(Vector3(x, 1.80, z), Vector3(.78, .26, .72), col, "g")
	for s in [-1, 1]: bx(Vector3(x + s * .40, .98, z), Vector3(.05, 1.95, .8), Color(col).darkened(.4), "g")
	bx(Vector3(x, 1.33, z + .16), Vector3(.62, .54, .03), "#0a0a10"); bx(Vector3(x, 1.33, z + .185), Vector3(.52, .44, .02), scr if on else "#14141c", "e" if on else "g")
	if on:
		for i in 5: bx(Vector3(x - .18 + (i * 7 % 5) * .09, 1.20 + (i * 3 % 4) * .09, z + .20), Vector3(.05, .05, .01), ["#ffffff", "#ffe46b", "#ff5080"][i % 3], "e")
		bx(Vector3(x, 1.80, z + .37), Vector3(.66, .17, .02), Color(scr).lightened(.45), "e")
	bx(Vector3(x, .98, z + .42), Vector3(.72, .07, .28), Color(col).darkened(.2), "g", Vector3(.25, 0, 0))
	bx(Vector3(x - .2, 1.07, z + .44), Vector3(.03, .13, .03), "#202020"); bx(Vector3(x - .2, 1.15, z + .44), Vector3(.07, .07, .07), "#ff3050", "g")
	for i in 3: bx(Vector3(x + .05 + i * .1, 1.03, z + .46), Vector3(.055, .03, .055), ["#ffe46b", "#50e0ff", "#70ff80"][i], "e" if on else "g")
	bx(Vector3(x, .45, z + .385), Vector3(.26, .30, .02), "#15151b"); bx(Vector3(x, .50, z + .40), Vector3(.05, .08, .02), "#ff8a30", "e" if on else "m")

func _ball_mesh() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = .105
	s.height = .21
	s.radial_segments = 10
	s.rings = 5
	return s

func ballpit(a: float, b: float) -> void:
	var z0 := -2.7
	var z1 := -.75
	var cols := ["#ff3850", "#3a8cff", "#ffd23a", "#48d868", "#ff7ad0"]
	for i in int((b - a) / .4):
		var x := a + .2 + i * .4
		bx(Vector3(x, .26, z1 + .06), Vector3(.39, .52, .14), cols[i % 4], "g"); bx(Vector3(x, .54, z1 + .06), Vector3(.40, .07, .18), "#f4ecff", "g")
	for x in [a, b]:
		bx(Vector3(x, .26, (z0 + z1) / 2), Vector3(.14, .52, z1 - z0), "#7a3fd0", "g"); bx(Vector3(x, .54, (z0 + z1) / 2), Vector3(.18, .07, z1 - z0), "#f4ecff", "g")
		for z in [z0 + .1, z1 + .06]: bx(Vector3(x, 1.25, z), Vector3(.10, 2.5, .10), "#ffcf3a", "g")
	bx(Vector3((a + b) / 2, 2.48, z1 + .06), Vector3(b - a, .10, .10), "#ffcf3a", "g"); bx(Vector3((a + b) / 2, 2.48, z0 + .1), Vector3(b - a, .10, .10), "#ffcf3a", "g")
	var i := 0
	while i < (b - a) / .3:       # síť v zadní části
		bx(Vector3(a + i * .3, 1.5, z0 + .1), Vector3(.012, 1.9, .012), "#d8d0f0")
		i += 1
	for j in 6: bx(Vector3((a + b) / 2, .75 + j * .3, z0 + .1), Vector3(b - a, .012, .012), "#d8d0f0")
	text("BALL PIT", Vector3((a + b) / 2, 2.75, z1 + .1), .42, "#ffe46b")
	balls = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _ball_mesh()
	var P := []
	var rn := RandomNumberGenerator.new()
	rn.seed = 1997
	for ly in 3:
		var z := z0 + .15
		while z < z1 - .1:
			var x := a + .17
			while x < b - .12:
				P.append(Vector3(x + rn.randf_range(-.05, .05) + (ly % 2) * .09, .16 + ly * .145 + rn.randf_range(-.03, .035), z + rn.randf_range(-.05, .05) + (ly % 2) * .08))
				x += .19
			z += .185
	mm.instance_count = P.size()
	for q in P.size():
		mm.set_instance_transform(q, Transform3D(Basis.IDENTITY, P[q]))
		var c := Color(cols[rn.randi() % 5])
		ball_col.append(c)
		mm.set_instance_color(q, c)
		ball_order.append(q)
	ball_pos = P
	var mid := Vector3((a + b) / 2, .5, z1 - .5)
	ball_order.sort_custom(func(u, v): return P[u].distance_to(mid) > P[v].distance_to(mid))
	balls.multimesh = mm
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.roughness = 0.3
	balls.material_override = mt
	add_child(balls)

## k = 0 barevné … 1 všechny černé (od okrajů ke středu)
func black_balls(k: float) -> void:
	var to := int(ball_order.size() * clampf(k, 0, 1))
	while ball_n < to:
		balls.multimesh.set_instance_color(ball_order[ball_n], Color("#08060c"))
		ball_n += 1

func table(x: float, z: float, cloth: String) -> void:
	bx(Vector3(x, .72, z), Vector3(1.5, .06, .8), cloth, "g"); bx(Vector3(x, .60, z + .39), Vector3(1.5, .2, .02), Color(cloth).darkened(.15)); bx(Vector3(x, .36, z), Vector3(.12, .7, .12), "#3a2a3a")
	for i in 3:
		var q := x - .5 + i * .5
		bx(Vector3(q, .765, z + .1), Vector3(.22, .02, .22), "#ffffff", "g"); bx(Vector3(q + .16, .82, z), Vector3(.07, .13, .07), ["#ff5080", "#50c8ff", "#ffe46b"][i], "g")
		for j in 4: bx(Vector3(q, .80 + j * .05, z - .2), Vector3(.17 - j * .042, .05, .17 - j * .042), ["#ff4aa0", "#ffe46b"][j % 2])
func balloons(x: float, y: float, z := -2.4) -> void:
	for i in 3:
		var c: String = ["#ff4a7a", "#48b8ff", "#ffd23a"][i]
		var p := Vector3(x + (i - 1) * .24, y + (.18 if i == 1 else 0), z + i * .05)
		bx(p, Vector3(.24, .30, .24), c, "g"); bx(p, Vector3(.29, .22, .20), c, "g"); bx(p, Vector3(.20, .22, .29), c, "g"); bx(p + Vector3(0, -.5, 0), Vector3(.008, .7, .008), "#ffffff")
func garland(a: float, b: float, y: float, z := -2.75) -> void:
	var c := int((b - a) / .32)
	for i in c:
		var u := fmod(i / 8.0, 1.0) * 2 - 1
		bx(Vector3(a + i * .32, y - .28 * (1 - u * u), z), Vector3(.17, .17, .02), ["#ff4a7a", "#48b8ff", "#ffd23a", "#58e080"][i % 4], "m", Vector3(0, 0, PI / 4))
func stage(a: float, b: float) -> void:
	var c := (a + b) / 2
	bx(Vector3(c, .2, -1.95), Vector3(b - a, .4, 1.9), "#5a3418", "g"); bx(Vector3(c, .40, -.98), Vector3(b - a, .05, .06), "#ffcf4a", "g")
	var i := 0
	while a + .25 + i * .5 < b:
		bx(Vector3(a + .25 + i * .5, .22, -.985), Vector3(.10, .10, .03), "#fff0a0", "e"); i += 1
	i = 0
	while a + .1 + i * .2 < b:
		bx(Vector3(a + .1 + i * .2, 1.7, -2.72 + .05 * (i % 2)), Vector3(.2, 2.6, .10), "#7a1a3a" if i % 2 else "#94244a"); i += 1
	for s in [a + .15, b - .15]:
		for j in 3: bx(Vector3(s + (j - 1) * .13, 1.7, -1.1 - .06 * (j % 2)), Vector3(.14, 2.6, .14), "#b02a56" if j % 2 else "#94244a")
	bx(Vector3(c, 2.95, -1.05), Vector3(b - a + .1, .35, .18), "#b02a56"); text("VOXIE'S", Vector3(c, 2.95, -.94), .36, "#ffe46b")
func speaker(x: float, z: float, y := .4) -> void:
	bx(Vector3(x, y + .45, z), Vector3(.5, .9, .42), "#17151d", "g"); bx(Vector3(x, y + .30, z + .215), Vector3(.32, .32, .02), "#3a3844"); bx(Vector3(x, y + .30, z + .225), Vector3(.13, .13, .03), "#5a5866", "g"); bx(Vector3(x, y + .68, z + .215), Vector3(.2, .2, .02), "#3a3844")
func shelf(x: float, z := -2.55, h := 2.1) -> void:
	for s in [-1, 1]: bx(Vector3(x + s * .75, h / 2, z), Vector3(.06, h, .45), "#4a5060", "g")
	for i in 4:
		var y := .2 + i * (h - .3) / 3
		bx(Vector3(x, y, z), Vector3(1.5, .04, .45), "#5c6478", "g")
		for j in 4:
			var k := (i * 5 + j * 3 + int(x * 7)) % 7
			var p := Vector3(x - .55 + j * .36, y + .02, z + .02)
			if k < 2: bx(p + Vector3(0, .13, 0), Vector3(.28, .26, .3), ["#8a6438", "#9a7444"][k])
			elif k == 2: bx(p + Vector3(0, .11, 0), Vector3(.2, .22, .2), "#d8b088", "g"); bx(p + Vector3(-.05, .13, .11), Vector3(.05, .05, .02), "#101010"); bx(p + Vector3(.05, .13, .11), Vector3(.05, .05, .02), "#101010")     # hlava
			elif k == 3: bx(p + Vector3(0, .06, 0), Vector3(.26, .10, .10), "#a8acb8", "g", Vector3(0, .5, 0)); bx(p + Vector3(.05, .14, 0), Vector3(.10, .08, .10), "#ff9a4a", "g")
			elif k == 4: bx(p + Vector3(0, .16, 0), Vector3(.10, .32, .10), "#b85c34", "g", Vector3(0, 0, .12))
			elif k == 5: bx(p + Vector3(0, .10, 0), Vector3(.24, .2, .24), "#30343e", "g"); bx(p + Vector3(.04, .14, .125), Vector3(.05, .03, .01), "#58ff80", "e")
func crate(x: float, z: float, s: float, col := "#8a6438", lab := "") -> void:
	bx(Vector3(x, s / 2, z), Vector3(s, s, s), col)
	for q in [-1, 1]: bx(Vector3(x, s / 2 + q * s * .42, z + s / 2), Vector3(s * 1.03, s * .12, .04), Color(col).lightened(.15)); bx(Vector3(x + q * s * .44, s / 2, z + s / 2 + .005), Vector3(s * .12, s, .04), Color(col).lightened(.1))
	if lab != "": bx(Vector3(x, s * .52, z + s / 2 + .03), Vector3(s * .62, s * .3, .02), "#f2ead8"); text(lab, Vector3(x, s * .52, z + s / 2 + .045), s * .26, "#2a1a14", false)
func hanglamp(x: float, col := "#fff0c0", z := -.8, e := 1.6, meta := {}) -> void:
	bx(Vector3(x, 3.05, z), Vector3(.02, .7, .02), "#202028"); bx(Vector3(x, 2.68, z), Vector3(.50, .10, .50), "#33333f", "g"); bx(Vector3(x, 2.62, z), Vector3(.32, .03, .32), col, "e"); lamp(Vector3(x, 2.45, z + .2), col, e, 5.2, meta)
func door(x: float, col: String, s := "", win := false) -> void:
	bx(Vector3(x, 1.1, -2.84), Vector3(1.16, 2.24, .12), "#2a2030"); bx(Vector3(x, 1.08, -2.79), Vector3(.98, 2.10, .10), col, "g"); bx(Vector3(x, .55, -2.735), Vector3(.7, .7, .02), Color(col).darkened(.2)); bx(Vector3(x + .38, 1.02, -2.70), Vector3(.07, .07, .10), "#ffcf4a", "g")
	if win: bx(Vector3(x, 1.62, -2.735), Vector3(.62, .55, .02), "#0c0a14", "g")
	else: bx(Vector3(x, 1.55, -2.735), Vector3(.7, .7, .02), Color(col).darkened(.2))
	if s != "": bx(Vector3(x, 2.42, -2.80), Vector3(1.2, .28, .05), "#1a1424", "g"); text(s, Vector3(x, 2.42, -2.76), .17, "#ffe46b")
func fore(xs: Array) -> void:     # tmavé siluety vpředu dávají hloubku
	for x in xs: bx(Vector3(x, .28, 2.5), Vector3(.8, .56, .5), "#0a0710"); bx(Vector3(x + .1, .62, 2.5), Vector3(.5, .14, .4), "#0a0710")

func arcade_set(L: float, p0: float, p1: float) -> void:
	room(0, L, "#3a2266", "#241545", "#ff4fd8", "#2c2050", "#1c1436")
	neon(0, p0 - .3, 2.72, "#50e0ff"); neon(0, p0 - .3, 2.60, "#ff4fd8")
	var cs := ["#c02a5a", "#2a62c8", "#d08a20", "#2a9a6a", "#7a3ad0"]
	var ss := ["#ff70c0", "#50d8ff", "#ffe060", "#70ffa0", "#c090ff"]
	var i := 0
	for x in [1.5, 2.5, 3.5, 5.5, 6.5, 10.6, 11.6]:
		cabinet(x, cs[i % 5], ss[i % 5], -2.25, i != 4); i += 1
	poster(4.5, 1.85, "#3a1a50", "#c8683c", "COCOA"); poster(9.6, 1.85, "#6a3a10", "#a86a30", "VOXIE")
	# telefon na zdi
	bx(Vector3(8.3, 1.45, -2.78), Vector3(.42, .62, .18), "#c02a4a", "g"); bx(Vector3(8.36, 1.40, -2.68), Vector3(.18, .22, .02), "#e8e8f0"); bx(Vector3(8.3, 1.98, -2.82), Vector3(.6, .24, .06), "#2040a0", "e"); text("PHONE", Vector3(8.3, 1.98, -2.78), .15, "#ffffff")
	ballpit(p0, p1)
	for q in [2.0, 6.0, 11.0]: lamp(Vector3(q, 1.6, -1.2), ss[int(q) % 5], 1.1, 3.6)
	hanglamp(4.2, "#b8a0ff", -.6, 1.3, {"fl": 1}); hanglamp(8.6, "#ffd8a0", -.6, 1.6)
	lamp(Vector3((p0 + p1) / 2, 2.2, -1.0), "#ffe0f0", 2.2, 4.6)
	fore([5.2, 12.2])
func party_set(L: float, s0: float) -> void:
	room(0, L, "#8a3a6a", "#4a2060", "#ffcf4a", "#d8a860", "#b87a48")
	garland(.2, s0 - .2, 2.85); garland(.6, s0 - .4, 2.62, -2.70)
	for x in [2.2, 5.0, 7.8]: table(x, -1.75, ["#50b8e8", "#ff80b8", "#ffd860"][int(x) % 3]); balloons(x + .95, 1.75, -2.1)
	poster(3.6, 1.75, "#6a3a10", "#a86a30", "VOXIE"); poster(6.4, 1.75, "#3a1a50", "#c8683c", "COCOA")
	bx(Vector3(1.1, 2.05, -2.8), Vector3(1.5, .5, .04), "#f8f0ff"); text("HAPPY\nBIRTHDAY!", Vector3(1.1, 2.05, -2.76), .20, "#d02a80", false)
	stage(s0, L); speaker(s0 + .6, -1.5); speaker(L - .6, -1.5)
	hanglamp(2.6, "#ffd8a0"); hanglamp(6.6, "#ffc8e0"); lamp(Vector3((s0 + L) / 2, 2.6, -.6), "#ff80e0", 2.4, 4.5); lamp(Vector3(s0 + .5, 2.4, -.4), "#60d0ff", 1.5, 3.6)
func kitchen_set(L: float) -> void:
	room(0, L, "#d8c8a0", "#5a8a90", "#e8e8f0", "#e8e0d0", "#58606a")
	var x := .6
	while x < L - .4:
		if absf(x - 7.6) > .95:
			bx(Vector3(x + .5, .45, -2.45), Vector3(.98, .88, .8), "#b8c0cc", "g"); bx(Vector3(x + .5, .92, -2.42), Vector3(1.0, .06, .88), "#e4e8f0", "g"); bx(Vector3(x + .5, .55, -2.04), Vector3(.8, .6, .02), "#98a2b0", "g"); bx(Vector3(x + .5, .78, -2.02), Vector3(.3, .03, .04), "#50586a", "g")
		x += 1.0
	for q in [1.6, 4.0, 10.6]:
		bx(Vector3(q, 1.95, -2.7), Vector3(1.7, .05, .4), "#7a5030", "g")
		for i in 5: bx(Vector3(q - .66 + i * .33, 2.12, -2.7), Vector3(.18, .28 - .06 * (i % 2), .18), ["#c03a2a", "#e8b030", "#48883a", "#f0ead8", "#3a62a8"][(i + int(q)) % 5], "g")
	door(7.6, "#8a5030", "HALL", true)
	# misky se surovinami
	bx(Vector3(4.0, 1.03, -2.2), Vector3(.5, .18, .4), "#f0ead8", "g"); bx(Vector3(4.0, 1.13, -2.2), Vector3(.4, .06, .3), "#ffc83a"); text("CHEESE", Vector3(4.0, .70, -1.98), .15, "#ffffff")
	bx(Vector3(10.4, 1.03, -2.2), Vector3(.5, .18, .4), "#f0ead8", "g")
	for i in 4: bx(Vector3(10.28 + (i % 2) * .22, 1.16, -2.28 + int(i / 2) * .17), Vector3(.15, .13, .15), "#e03a2a", "g")
	text("TOMATO", Vector3(10.4, .70, -1.98), .15, "#ffffff", false); text("DOUGH", Vector3(2.0, .70, -1.98), .15, "#ffffff", false); bx(Vector3(2.0, .97, -2.2), Vector3(.8, .04, .5), "#a87848")
	# pec
	bx(Vector3(13.2, 1.0, -2.3), Vector3(1.7, 2.0, 1.1), "#9a4a34"); bx(Vector3(13.2, 2.4, -2.45), Vector3(.8, .9, .7), "#7e3a28"); bx(Vector3(13.2, 1.05, -1.74), Vector3(1.1, .62, .04), "#1a0c08"); bx(Vector3(13.2, .84, -1.72), Vector3(.95, .16, .03), "#ff8a20", "e"); bx(Vector3(13.2, .95, -1.72), Vector3(.55, .16, .03), "#ffd040", "e")
	for i in 6: bx(Vector3(12.55 + i * .26, .2 + (i % 2) * .22, -1.74), Vector3(.22, .14, .02), "#b86048")
	lamp(Vector3(13.2, 1.1, -1.1), "#ff8a30", 2.4, 3.8, {"fire": 1}); hanglamp(2.6, "#fff0d0", -.6, 2.0); hanglamp(6.4, "#fff0d0", -.6, 1.8, {"fl": 1}); hanglamp(10.4, "#fff0d0", -.6, 2.0); fore([5.4, 9.0])
## dvorek za hernou: zadní dveře, kontejner, déšť
func alley_set(L: float) -> void:
	room(0, L, "#4a2e2c", "#3a2422", "#2a1c1c", "#2c2e36", "#262830", 4.2)
	for i in 26:                 # cihly
		bx(Vector3(fmod(i * 3.7, L), 1.3 + fmod(i * .83, 2.4), -2.79), Vector3(.34, .12, .02), "#5e3a34" if i % 2 else "#3e2624")
	door(2.4, "#5a6068", "STAFF"); bx(Vector3(2.4, 2.75, -2.5), Vector3(1.5, .06, .8), "#30343c", "g")
	lamp(Vector3(2.4, 2.45, -1.9), "#ffc070", 2.6, 4.6, {"fl": 1}); bx(Vector3(2.4, 2.66, -2.3), Vector3(.3, .08, .2), "#ffd890", "e")
	for x in [5.4, 7.0]: bx(Vector3(x, 2.5, -2.80), Vector3(1.0, .9, .03), "#0c0e18", "g"); bx(Vector3(x, 2.5, -2.77), Vector3(.05, .9, .03), "#2a2c34")
	poster(8.6, 1.7, "#6a3a10", "#a86a30", "CLOSED")
	for x in [4.2, 13.4]: bx(Vector3(x, 2.1, -2.72), Vector3(.12, 4.2, .12), "#50565e", "g")
	for q in [[4.6, .34, -2.2], [5.1, .28, -2.3], [13.2, .36, -2.1]]: bx(Vector3(q[0], q[1] / 2, q[2]), Vector3(.5, q[1], .46), "#17171d", "g", Vector3(0, q[0], 0)); bx(Vector3(q[0], q[1] + .04, q[2]), Vector3(.14, .12, .14), "#17171d", "g")
	crate(6.3, -2.2, .6, "#6a4a30")
	# kontejner (dutý)
	for q in [[Vector3(11, .62, -2.35), Vector3(2.5, 1.1, .07)], [Vector3(11, .55, -1.05), Vector3(2.5, .96, .07)], [Vector3(9.75, .58, -1.7), Vector3(.07, 1.02, 1.3)], [Vector3(12.25, .58, -1.7), Vector3(.07, 1.02, 1.3)], [Vector3(11, .12, -1.7), Vector3(2.5, .06, 1.3)]]: bx(q[0], q[1], "#2f6a4a", "g")
	bx(Vector3(11, 1.04, -1.02), Vector3(2.6, .08, .12), "#3f8a60", "g"); bx(Vector3(11, .58, -1.0), Vector3(1.1, .30, .02), "#e8e4d0"); text("NO PARTS", Vector3(11, .58, -.985), .20, "#2a2a2a", false)
	for i in 3: bx(Vector3(10.3 + i * .7, .50, -1.75), Vector3(.6, .6, .8), ["#17171d", "#2a2a30", "#17171d"][i], "g", Vector3(0, i, 0))
	for x in [10.0, 12.0]: bx(Vector3(x, .05, -1.1), Vector3(.12, .10, .12), "#101014")
	# mokrá zem: louže s odlesky
	for q in [[1.6, .7, 1.5], [6.4, .2, 2.2], [9.4, .9, 1.4], [13.0, .3, 1.8]]: bx(Vector3(q[0], .008, q[1]), Vector3(q[2], .012, .7), "#3a4660", "g"); bx(Vector3(q[0] + .1, .012, q[1] + .1), Vector3(q[2] * .5, .012, .16), "#7a88a8", "g")
	lamp(Vector3(7.2, 3.4, 1.2), "#8aa8ff", 1.5, 7.5); lamp(Vector3(11, 2.6, -.4), "#90b0ff", 1.5, 4.2); fore([4.0, 14.6])
	var r := CPUParticles3D.new()
	r.amount = 260
	r.lifetime = .75
	r.preprocess = 1.0
	r.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	r.emission_box_extents = Vector3(L / 2, .2, 2.4)
	r.position = Vector3(ox + L / 2, 4.6, .3)
	r.direction = Vector3(-.12, -1, 0)
	r.spread = 1.5
	r.gravity = Vector3(0, -6, 0)
	r.initial_velocity_min = 5.0
	r.initial_velocity_max = 6.5
	var bm := BoxMesh.new()
	bm.size = Vector3(.012, .26, .012)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(.65, .75, 1.0, .35)
	bm.material = mt
	r.mesh = bm
	add_child(r)

## rozstřik (krev, jiskry); vystřelí po restart()
func burst(cnt: int, col: String, glow := false) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = cnt
	c.lifetime = .8
	c.one_shot = true
	c.emitting = false
	c.explosiveness = .95
	c.direction = Vector3(0, .5, 1)
	c.spread = 70
	c.initial_velocity_min = 1.0
	c.initial_velocity_max = 3.4
	c.gravity = Vector3(0, -8, 0)
	c.scale_amount_min = .5
	c.scale_amount_max = 1.5
	var b := BoxMesh.new()
	b.size = Vector3.ONE * .035
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(col)
	mt.roughness = .3
	if glow: mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material = mt
	c.mesh = b
	add_child(c)
	return c

# ---- stará televize s přehrávačem (začátek a konec kazety)
var tv := {}
func tv_set() -> void:
	bx(Vector3(0, 1.6, -1.2), Vector3(9, 4.4, .1), "#231a30"); bx(Vector3(0, -.05, 0), Vector3(9, .1, 5), "#1a1218")
	bx(Vector3(0, .36, 0), Vector3(2.3, .72, .95), "#4a3020"); bx(Vector3(0, .74, 0), Vector3(2.44, .05, 1.05), "#6a462c")
	bx(Vector3(0, .87, .05), Vector3(1.30, .20, .80), "#17171c", "g"); bx(Vector3(-.12, .89, .455), Vector3(.62, .075, .012), "#050506")
	for i in 4: bx(Vector3(.30 + i * .075, .84, .46), Vector3(.05, .03, .02), "#5a5a66", "g")
	bx(Vector3(0, 1.52, -.05), Vector3(1.50, 1.10, .82), "#2a2630", "g"); bx(Vector3(0, 1.52, .37), Vector3(1.56, 1.16, .05), "#1a171f", "g")
	for i in 2: bx(Vector3(.66, 1.80 - i * .16, .41), Vector3(.09, .09, .05), "#6a6470", "g")
	for i in 6: bx(Vector3(.66, 1.42 - i * .045, .40), Vector3(.12, .016, .02), "#0a090c")
	bx(Vector3(-1.55, .45, .1), Vector3(.5, .9, .5), "#30242c")
	for i in 5: bx(Vector3(-1.55 + (i % 2) * .03, .95 + i * .07, .1), Vector3(.40, .062, .24), ["#c03060", "#2a2a30", "#e8d060", "#2a2a30", "#3a70c0"][i])
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.16, .88)
	q.mesh = qm
	q.position = Vector3(ox - .10, 1.52, .402)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color("#0b0c10")
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material_override = mt
	add_child(q)
	tv.mat = mt
	tv.clock = text("12:00", Vector3(-.50, .845, .47), .055, "#40ffa0")
	tv.txt = text("", Vector3(-.10, 1.52, .42), .12, "#ffffff")
	tv.glow = lamp(Vector3(-.1, 1.5, 1.2), "#8ab0ff", 0.0, 4.5, {"own": 1})
	var tp := Node3D.new()
	add_child(tp)
	var keep := bt
	var kox := ox
	bt = {}
	ox = 0.0
	bx(Vector3.ZERO, Vector3(.54, .065, .32), "#131316"); bx(Vector3(0, .036, .03), Vector3(.36, .006, .16), "#f0e6c8"); bx(Vector3(0, 0, .163), Vector3(.42, .042, .006), "#f0e6c8")
	flush(tp)
	bt = keep
	ox = kox
	tp.position = Vector3(ox - .12, .89, 1.15)
	tv.tape = tp
	tv.img = Image.create(58, 44, false, Image.FORMAT_RGB8)
	tv.tex = ImageTexture.create_from_image(tv.img)
	tv.mode = 0

func tv_tick(t: float) -> void:
	tv.clock.visible = fmod(t, 1.0) < .5
	match tv.mode:
		0:
			tv.mat.albedo_texture = null
			tv.mat.albedo_color = Color("#0b0c10")
			tv.glow.set_meta("e", 0.0)
		1:
			for y in 44:
				for x in 58:
					var v := randf() * (.95 if (y + int(t * 40)) % 17 > 2 else .35)
					tv.img.set_pixel(x, y, Color(v, v, v * 1.08))
			tv.tex.update(tv.img)
			tv.mat.albedo_texture = tv.tex
			tv.mat.albedo_color = Color.WHITE
			tv.glow.set_meta("e", 1.5 + randf() * .5)
		2:
			tv.mat.albedo_texture = null
			tv.mat.albedo_color = Color("#1420c8")
			tv.glow.set_meta("e", 1.3)
