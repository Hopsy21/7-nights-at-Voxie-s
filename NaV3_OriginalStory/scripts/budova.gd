extends Node3D
## Frights & Hides – nová budova, která se při požáru opravdu rozpadá.
## Všechno, co spadne, byl předtím kus zdi, stropu, trámu nebo exponátu. Pohyb počítá shader, takže telefon nic nesimuluje:
## stačí volat start_fire() a tick(dt). reset() vrátí budovu do původního stavu.
signal impact(pos: Vector3, weight: float)

const DOOR_H := 2.3
const TH := 0.03
const STYLE := {   # [tapeta, obklad, podlaha]
	"LOBBY": ["#4c2a63", "#2a1838", "#8a5fae"], "ARC": ["#1e3a78", "#121c40", "#4a6ec0"], "HALL": ["#5e2436", "#2e1418", "#b89a86"],
	"PIZ": ["#8c3a22", "#3a1a12", "#e0cdb4"], "COC": ["#6a2a72", "#30143a", "#b070b8"], "ARCH": ["#3e4438", "#22261e", "#7c8070"],
	"BACK": ["#34302e", "#1e1a18", "#686260"], "WC": ["#2e5048", "#182a26", "#86a89c"], "OFF": ["#3c4658", "#1e2430", "#8a94a8"],
	"STG": ["#6a1c2c", "#2e0e16", "#7a5a48"], "PIT": ["#2a5a8a", "#8a3a6a", "#90b0c8"], "WORK": ["#5a4e3c", "#2c2620", "#8c8272"],
}
var map := {}
var origin := Vector3(0, 0, -19)
var spread := 1.15      # sekund na metr
var pace := 1.0         # jak rychle po vznícení kusy padají (menší = dřív)
var mat: ShaderMaterial
var fire := -1.0
var lights := []        # [světlo, základní energie, blikání]
var flames := []        # [čas vznícení, čas dohoření, uzel, světlo]
var props := false       # právě stavím exponáty (všechny musí v požáru spadnout)
var prop_d := 0.0        # pevné zpoždění pádu (vitríny a podstavec Voxieho drží déle než exponát)
var solids := []        # [x0, z0, x1, z1] pevné exponáty pro chůzi
var events := []        # [čas dopadu, místo, váha]
var ev_i := 0
var rng := RandomNumberGenerator.new()
var _b := {}            # rozpracované pole vrcholů
var _done := {}
var _t := 0.0

func make(m: Dictionary, from := Vector3(0, 0, -19), seconds_per_m := 1.15) -> Node3D:
	map = m
	origin = from
	spread = seconds_per_m
	rng.seed = 1997
	name = "Budova"
	mat = ShaderMaterial.new()
	mat.shader = load("res://scripts/budova.gdshader")
	mat.set_shader_parameter("noise_tex", _noise())
	for id in map.rooms:
		_room(id, map.rooms[id])
	events.sort_custom(func(a, b): return a[0] < b[0])
	return self

func _noise() -> ImageTexture:
	var f = FastNoiseLite.new()
	f.frequency = 0.022
	f.fractal_octaves = 4
	var im = f.get_seamless_image(256, 256)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# ---------------------------------------------------------------- stavební kousky
func _new() -> void:
	_b = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "a": PackedFloat32Array(), "b": PackedFloat32Array(), "d": PackedFloat32Array(), "i": PackedInt32Array()}
## slabé místo ve zdi: v čase 'open' po vznícení se tu zeď úplně prolomí a vznikne nový průchod
func _weak(p: Vector3) -> float:
	for w in map.get("weak", []):
		var a = p.x if w.axis == "x" else p.z
		var b = p.z if w.axis == "x" else p.x
		if absf(a - w.at) < 0.4 and b > w.from - 0.35 and b < w.to + 0.35:
			return w.open
	return 0.0
## [místnost, místnost, střed průchodu], které už požár otevřel
func open_passages() -> Array:
	var o = []
	for w in map.get("weak", []):
		var c = Vector3(w.at, 0, (w.from + w.to) / 2) if w.axis == "x" else Vector3((w.from + w.to) / 2, 0, w.at)
		if fire >= 0.0 and fire > ignite_at(c) + w.open * pace + 3.0:
			o.append([w.rooms[0], w.rooms[1], c])
	return o
func _flush(p: Node3D, nm: String) -> void:
	if _b.v.is_empty():
		return
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _b.v
	a[Mesh.ARRAY_NORMAL] = _b.n
	a[Mesh.ARRAY_COLOR] = _b.c
	a[Mesh.ARRAY_TEX_UV] = _b.u
	a[Mesh.ARRAY_TEX_UV2] = _b.u2
	a[Mesh.ARRAY_CUSTOM0] = _b.a
	a[Mesh.ARRAY_CUSTOM1] = _b.b
	a[Mesh.ARRAY_CUSTOM2] = _b.d
	a[Mesh.ARRAY_INDEX] = _b.i
	var me = ArrayMesh.new()
	var fl = Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (fl << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (fl << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (fl << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	var mi = MeshInstance3D.new()
	mi.name = nm
	mi.mesh = me
	mi.material_override = mat
	mi.extra_cull_margin = 2.0
	p.add_child(mi)
	_new()

func ignite_at(p: Vector3) -> float:
	return Vector2(p.x - origin.x, p.z - origin.z).length() * spread + (3.2 - p.y) * 0.5
func rr(a: float, b: float) -> float:
	return rng.randf_range(a, b)

## obecný mnohoúhelníkový kousek o tloušťce: pts = body líce, nrm = směr líce; fall = {} stojí, jinak {d: zpoždění, ang, yaw, land, dx, dz, hinge}
func slab(pts: Array, nrm: Vector3, th: float, col: Color, kind: int, uvs: Array, fall := {}, glow := 0.0) -> void:
	var c = Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var pv: Vector3 = fall.get("hinge", c)
	var t0 = ignite_at(c) + rr(-1, 1)
	var ty = 0.0 if fall.is_empty() else (2.0 if fall.has("hinge") else 1.0)
	var rnd = rng.randf()
	var tf = t0 + fall.get("d", 0.0) * pace
	var A = [pv.x, pv.y, pv.z, t0]
	var B = [ty, rnd, fall.get("yaw", 0.0), fall.get("land", 0.03)]
	var D = [fall.get("dx", 0.0), fall.get("dz", 0.0), tf, fall.get("ang", 0.0)]
	if ty > 0.5 and (fall.get("w", 0.0) > 0.0):
		events.append([tf + (0.75 if ty > 1.5 else sqrt(2.0 * maxf(0.02, pv.y) / 9.0)), Vector3(c.x + D[0], 0.1, c.z + D[1]), fall.w])
	var n = pts.size()
	var back = []
	for p in pts:
		back.append(p - nrm * th)
	_poly(pts, nrm, col, kind, uvs, A, B, D, glow)
	var rb = back.duplicate()
	rb.reverse()
	var ru = uvs.duplicate()
	ru.reverse()
	_poly(rb, -nrm, col.darkened(0.35), 0 if kind == 1 else kind, ru, A, B, D, 0.0)
	for i in n:
		var j = (i + 1) % n
		var e = (pts[j] - pts[i]).cross(nrm).normalized()
		var l = (pts[j] - pts[i]).length()
		_poly([pts[j], pts[i], back[i], back[j]], e, col.darkened(0.3), 0 if kind in [1, 4] else kind, [Vector2(l, 0), Vector2.ZERO, Vector2(0, th), Vector2(l, th)], A, B, D, 0.0)
func _poly(p: Array, n: Vector3, col: Color, kind: int, uv: Array, A: Array, B: Array, D: Array, glow: float) -> void:
	var s = _b.v.size()
	for i in p.size():
		_b.v.append(p[i])
		_b.n.append(n)
		_b.c.append(col)
		_b.u.append(uv[i])
		_b.u2.append(Vector2(kind, glow))
		_b.a.append_array(A)
		_b.b.append_array(B)
		_b.d.append_array(D)
	for i in range(1, p.size() - 1):
		_b.i.append_array([s, s + i, s + i + 1])
## kvádr (nábytek, trámy, lišty)
func box(c: Vector3, sz: Vector3, col, kind := 0, fall := {}, yaw := 0.0, glow := 0.0) -> void:
	if props and fall.is_empty() and c.y > 0.05:
		# nic nevydrží: velký kus praskne napůl nebo na tři a zřítí se
		var parts = clampi(int(ceil(maxf(sz.x, sz.z) / 0.8)), 1, 3)
		var ax = Vector3(cos(yaw), 0, -sin(yaw)) if sz.x >= sz.z else Vector3(sin(yaw), 0, cos(yaw))
		var ln = maxf(sz.x, sz.z) / parts
		var ps = Vector3(ln, sz.y, sz.z) if sz.x >= sz.z else Vector3(sz.x, sz.y, ln)
		var d0 = prop_d if prop_d > 0.0 else rr(22, 40)
		for i in parts:
			var F = {"d": d0 + rr(0, 5) + (3.0 - minf(c.y, 3.0)) * 1.5, "ang": rr(0.35, 1.2) * (1 if rng.randf() < 0.5 else -1), "yaw": rr(0, TAU), "land": minf(rr(0.03, 0.14), c.y * 0.6), "dx": rr(-0.3, 0.3), "dz": rr(-0.3, 0.3), "w": 0.35 if ps.length() > 1.0 else 0.0}
			_box(c + ax * (i - (parts - 1) / 2.0) * ln, ps, col, kind, F, yaw, glow)
		return
	_box(c, sz, col, kind, fall, yaw, glow)
func _box(c: Vector3, sz: Vector3, col, kind := 0, fall := {}, yaw := 0.0, glow := 0.0) -> void:
	var cc = Color(col) if col is String else col
	var X = Vector3(cos(yaw), 0, -sin(yaw)) * sz.x / 2
	var Z = Vector3(sin(yaw), 0, cos(yaw)) * sz.z / 2
	var y = Vector3(0, sz.y / 2, 0)
	var f = [c + y - X + Z, c + y + X + Z, c + y + X - Z, c + y - X - Z]
	var u = [Vector2(0, sz.z), Vector2(sz.x, sz.z), Vector2(sz.x, 0), Vector2.ZERO]
	if sz.z > sz.x:
		u = u.map(func(w): return Vector2(w.y, w.x))
	slab(f, Vector3.UP, sz.y, cc, kind, u, fall, glow)
func cyl(c: Vector3, r: float, h: float, col, kind := 0, fall := {}, seg := 10, glow := 0.0) -> void:
	if props and fall.is_empty() and c.y > 0.05:
		fall = drop(20, 42, 1.4)
	var f = []
	var u = []
	for i in seg:
		var a = -TAU * i / seg
		f.append(c + Vector3(cos(a) * r, h / 2, -sin(a) * r * -1.0))
		u.append(Vector2(cos(a), sin(a)) * r)
	f.reverse()
	u.reverse()
	slab(f, Vector3.UP, h, Color(col) if col is String else col, kind, u, fall, glow)
func solid(x0: float, z0: float, x1: float, z1: float) -> void:
	solids.append([x0 - 0.12, z0 - 0.12, x1 + 0.12, z1 + 0.12])
## převrácení/rozpad exponátu
func drop(lo := 12.0, hi := 34.0, ang := 1.3, w := 0.0) -> Dictionary:
	return {"d": rr(lo, hi), "ang": rr(-ang, ang), "yaw": rr(0, TAU), "land": rr(0.04, 0.2), "dx": rr(-0.3, 0.3), "dz": rr(-0.3, 0.3), "w": w}

# ---------------------------------------------------------------- místnost
func _room(id: String, r: Dictionary) -> void:
	var node = Node3D.new()
	node.name = "Room_" + id
	add_child(node)
	_new()
	var st = map.get("style", {}).get(id, STYLE.get(id))
	var x0 = float(r.x0)
	var x1 = float(r.x1)
	var z0 = float(r.z0)
	var z1 = float(r.z1)
	var H = float(r.h)
	# podlaha: nosná deska + dlažba
	slab([Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x0, 0, z0)], Vector3.UP, 0.1, Color(st[2]), 4, [Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0), Vector2(x0, z0)])
	# stěny
	var D = r.doors
	_wall(id, Vector3(x0, 0, z0), Vector3(1, 0, 0), x1 - x0, Vector3(0, 0, 1), D.get("n", []), x0, H, st)
	_wall(id, Vector3(x1, 0, z1), Vector3(-1, 0, 0), x1 - x0, Vector3(0, 0, -1), D.get("s", []), x1, H, st)
	_wall(id, Vector3(x0, 0, z1), Vector3(0, 0, -1), z1 - z0, Vector3(1, 0, 0), D.get("w", []), z1, H, st)
	_wall(id, Vector3(x1, 0, z0), Vector3(0, 0, 1), z1 - z0, Vector3(-1, 0, 0), D.get("e", []), z0, H, st)
	_flush(node, "Zdi")
	# strop: rošt a kazety
	var nx = int(round((x1 - x0) / 0.62))
	var nz = int(round((z1 - z0) / 0.62))
	var sx = (x1 - x0) / nx
	var sz = (z1 - z0) / nz
	var lamps = {}
	var lx = maxi(1, int((x1 - x0) / 4.2))
	var lz = maxi(1, int((z1 - z0) / 4.2))
	for a in lx:
		for b in lz:
			lamps[Vector2i(int((a + 0.5) * nx / lx), int((b + 0.5) * nz / lz))] = true
	for i in nx:
		for j in nz:
			var c = Vector3(x0 + (i + 0.5) * sx, H, z0 + (j + 0.5) * sz)
			var hx = sx / 2 - 0.012
			var hz = sz / 2 - 0.012
			var q = [c + Vector3(-hx, 0, -hz), c + Vector3(hx, 0, -hz), c + Vector3(hx, 0, hz), c + Vector3(-hx, 0, hz)]
			var u = q.map(func(w): return Vector2(w.x, w.z))
			var lamp = lamps.has(Vector2i(i, j))
			var col = Color("#fff0d0") if lamp else Color("#a8a296")
			var k = 7 if lamp else 3
			var F = func(): return {"d": rr(3, 20), "ang": rr(-0.5, 0.5) + (PI if rng.randf() < 0.4 else 0.0), "yaw": rr(0, TAU), "land": rr(0.02, 0.12), "dx": rr(-0.25, 0.25), "dz": rr(-0.25, 0.25), "w": 0.25 if rng.randf() < 0.10 else 0.0}
			if lamp or rng.randf() < 0.35:
				slab(q, Vector3.DOWN, 0.02, col, k, u, F.call(), 1.1 if lamp else 0.0)
			else:       # praskne napříč na dva nestejné kusy
				var m1 = q[0].lerp(q[1], rr(0.25, 0.75))
				var m2 = q[3].lerp(q[2], rr(0.25, 0.75))
				var uv = func(w): return Vector2(w.x, w.z)
				var p1 = [q[0], m1, m2, q[3]]
				var p2 = [m1, q[1], q[2], m2]
				slab(p1, Vector3.DOWN, 0.02, col, 3, p1.map(uv), F.call())
				slab(p2, Vector3.DOWN, 0.02, col, 3, p2.map(uv), F.call())
	for i in range(1, nx):       # kovový rošt se zkroutí a zůstane viset za konec
		var L = (z1 - z0) / 2
		for s in 2:
			var hz2 = z0 if s == 0 else z1
			var F2 = {} if rng.randf() < 0.45 else {"d": rr(16, 36), "hinge": Vector3(x0 + i * sx, H, hz2), "yaw": 0.0, "ang": (1.0 if s == 0 else -1.0) * rr(0.25, asin(minf(0.95, H / L)))}
			box(Vector3(x0 + i * sx, H - 0.004, hz2 + (L / 2 if s == 0 else -L / 2)), Vector3(0.028, 0.03, L), "#8c8a84", 6, F2)
	for j in range(1, nz):
		box(Vector3((x0 + x1) / 2, H + 0.004, z0 + j * sz), Vector3(x1 - x0, 0.024, 0.024), "#8c8a84", 6, {} if j % 3 == 0 else {"d": rr(14, 30), "ang": rr(-0.1, 0.1), "yaw": rr(0, TAU), "land": rr(0.05, 0.3)})
	_flush(node, "Strop")
	_roof(x0, x1, z0, z1, H)
	_flush(node, "Strecha")
	props = id != "OFF"
	call("_x_" + id, x0, x1, z0, z1, H)
	props = false
	_flush(node, "Exponaty")
	for k in lamps:
		var lp = OmniLight3D.new()
		lp.position = Vector3(x0 + (k.x + 0.5) * sx, H - 0.35, z0 + (k.y + 0.5) * sz)
		lp.light_color = Color(st[0]).lightened(0.86)
		lp.omni_range = 6.5
		lp.omni_attenuation = 1.2
		lp.light_energy = 1.5
		node.add_child(lp)
		lights.append([lp, 1.5, rng.randf() < 0.3, ignite_at(lp.position) + rr(2, 5)])
	_flames(node, x0, x1, z0, z1)

## stěna místnosti: obklad dole, lišta, tapeta nahoře (nepravidelné střepy), za tím latě a trámky, u venkovní zdi cihly
func _wall(id: String, o: Vector3, d: Vector3, L: float, n: Vector3, doors: Array, w0: float, H: float, st: Array) -> void:
	var holes = []
	for dr in doors:
		var a = absf(float(dr[0]) - w0)
		var b = absf(float(dr[1]) - w0)
		holes.append([minf(a, b), maxf(a, b)])
	var inn = n * 0.07
	var yaw = atan2(d.z, d.x)
	var P = func(s, y): return o + d * s + Vector3(0, y, 0) + inn
	# svislé hranice sloupců včetně hran dveří
	var cols = [0.0]
	var cuts = []
	for h in holes:
		cuts.append_array(h)
	cuts.append(L)
	cuts.sort()
	for c in cuts:
		var from = cols[-1]
		var m = maxi(1, int(round((c - from) / 0.72)))
		for i in m:
			cols.append(from + (c - from) * (i + 1) / m)
	var fixed = [0.0, L]
	for h in holes:
		fixed.append_array(h)
	var ys = [0.0, 0.95, 1.55, DOOR_H, 2.78, H]
	var grid = []
	for i in cols.size():
		var row = []
		for j in ys.size():
			var jx = 0.0 if fixed.has(cols[i]) or j in [0, 1] else rr(-0.2, 0.2)
			var jy = 0.0 if j in [0, 1, 3, 5] else rr(-0.16, 0.16)
			row.append(Vector2(cols[i] + jx, ys[j] + jy))
		grid.append(row)
	for i in cols.size() - 1:
		var mid = (cols[i] + cols[i + 1]) / 2
		var door = false
		for h in holes:
			if mid > h[0] and mid < h[1]:
				door = true
		for j in ys.size() - 1:
			if door and j < 3:
				continue
			var q = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
			var pts = q.map(func(w): return P.call(w.x, w.y))
			var uv = q.map(func(w): return Vector2(w.x, w.y))
			var fall = {}
			if rng.randf() < [0.35, 0.72, 0.8, 0.85, 0.85][j]:
				var out = rr(0.15, 0.9)
				fall = {"d": rr(7, 34), "ang": -(PI / 2 + rr(-0.22, 0.22)), "yaw": yaw, "land": rr(0.02, 0.22), "dx": n.x * out + rr(-0.1, 0.1), "dz": n.z * out + rr(-0.1, 0.1), "w": 0.4 if rng.randf() < 0.12 else 0.0}
			var wk = _weak(pts[0].lerp(pts[2], 0.5))
			if wk > 0.0 and j < 4:
				var out2 = rr(0.3, 1.3)
				fall = {"d": wk + rr(-2, 2), "ang": -(PI / 2 + rr(-0.2, 0.2)), "yaw": yaw, "land": rr(0.02, 0.1), "dx": n.x * out2, "dz": n.z * out2, "w": 0.5}
			slab(pts, n, TH, Color(st[1] if j == 0 else st[0]), 2 if j == 0 else 1, uv, fall)
	# lišty, sokl a zárubně
	var free = []
	var s0 = 0.0
	var hs = holes.duplicate()
	hs.sort_custom(func(a, b): return a[0] < b[0])
	for h in hs:
		free.append([s0, h[0]])
		s0 = h[1]
	free.append([s0, L])
	var trim = Color("#7a5a38")
	for f in free:
		if f[1] - f[0] < 0.05:
			continue
		var c = (f[0] + f[1]) / 2
		var ln = f[1] - f[0]
		for e in [[0.95, 0.07, 0.05], [0.07, 0.14, 0.03]]:
			box(P.call(c, e[0]) + n * e[2] / 2, _sz(d, ln, e[1], e[2]), trim, 2, {"d": rr(14, 34), "ang": rr(-0.3, 0.3), "yaw": yaw, "land": rr(0.03, 0.1), "dx": n.x * 0.3, "dz": n.z * 0.3})
	for h in holes:
		for s in [h[0], h[1]]:
			box(P.call(s, DOOR_H / 2) - n * 0.03, _sz(d, 0.12, DOOR_H, 0.16), trim.darkened(0.2), 2)
		box(P.call((h[0] + h[1]) / 2, DOOR_H + 0.05) - n * 0.03, _sz(d, h[1] - h[0] + 0.24, 0.12, 0.16), trim.darkened(0.2), 2, {} if rng.randf() < 0.5 else {"d": rr(22, 40), "hinge": P.call(h[0], DOOR_H), "yaw": atan2(n.z, n.x), "ang": rr(0.4, 0.9) * (1 if d.x + d.z > 0 else -1), "w": 0.5})
	# nosná kostra zdi – jednou pro obě strany
	var a0 = o
	var a1 = o + d * L
	var i2 = 0
	var s = 0.0
	while s <= L + 0.01:
		var p = o + d * s
		var key = Vector2i(roundi(p.x * 4), roundi(p.z * 4))
		var blocked = false
		for h in holes:
			if s > h[0] + 0.02 and s < h[1] - 0.02:
				blocked = true
		if not _done.has(key):
			_done[key] = true
			var hh = H - (DOOR_H if blocked else 0.0)
			var y = H - hh / 2
			var F = {}
			if i2 % 4 == 2 and not blocked and rng.randf() < 0.5:
				F = {"d": rr(26, 46), "hinge": Vector3(p.x, 0.02, p.z), "yaw": yaw, "ang": -rr(0.25, 1.35) * (1 if rng.randf() < 0.5 else -1), "w": 0.8}
			var wk = _weak(p)
			if wk > 0.0:
				F = {"d": wk + rr(-1, 1), "ang": PI / 2, "yaw": yaw, "land": 0.06, "dx": rr(-0.5, 0.5), "dz": rr(-0.5, 0.5), "w": 0.7}
			box(Vector3(p.x, y, p.z), Vector3(0.09, hh, 0.09), "#6b4a2c", 2, F)
			if not blocked:
				for yy in [0.7, 1.5, 2.6]:
					box(Vector3(p.x, yy, p.z) + d * 0.25, _sz(d, 0.42, 0.06, 0.07), "#5e4026", 2, drop(wk - 1, wk + 1, 0.6) if wk > 0.0 else ({} if rng.randf() < 0.5 else drop(18, 38, 0.6)))
		s += 0.5
		i2 += 1
	# venkovní zeď z cihel
	if _outside(o + d * L / 2 - n * 0.6):
		var c2 = 0
		for f in free:
			var m = maxi(1, int(round((f[1] - f[0]) / 1.0)))
			for i in m:
				for jj in 4:
					var wd = (f[1] - f[0]) / m
					var ctr = o + d * (f[0] + (i + 0.5) * wd) - n * 0.17 + Vector3(0, (jj + 0.5) * 0.9, 0)
					var u0 = Vector2(f[0] + i * wd, jj * 0.9)
					var hw = d * wd / 2
					var pts = [ctr - hw + Vector3(0, -0.45, 0), ctr + hw + Vector3(0, -0.45, 0), ctr + hw + Vector3(0, 0.45, 0), ctr - hw + Vector3(0, 0.45, 0)]
					var F = {}
					if jj == 3 and rng.randf() < 0.35 or jj == 2 and rng.randf() < 0.12:
						F = {"d": rr(30, 50), "ang": rr(1.2, 1.8), "yaw": yaw, "land": 0.15, "dx": n.x * -0.8, "dz": n.z * -0.8, "w": 0.8}
					slab(pts, n, 0.2, Color("#7a3a2a"), 5, [u0, u0 + Vector2(wd, 0), u0 + Vector2(wd, 0.9), u0 + Vector2(0, 0.9)], F)
func _sz(d: Vector3, along: float, h: float, t: float) -> Vector3:
	return Vector3(along, h, t) if absf(d.x) > 0.5 else Vector3(t, h, along)
func _outside(p: Vector3) -> bool:
	for id in map.rooms:
		var r = map.rooms[id]
		if p.x > r.x0 and p.x < r.x1 and p.z > r.z0 and p.z < r.z1:
			return false
	return true

## krov: trámy, které se zlomí uprostřed a zůstanou viset, a prkna střechy, která se propadnou dovnitř
func _roof(x0: float, x1: float, z0: float, z1: float, H: float) -> void:
	var alongx = (x1 - x0) <= (z1 - z0)
	var L = (x1 - x0) if alongx else (z1 - z0)
	var W = (z1 - z0) if alongx else (x1 - x0)
	var n = maxi(2, int(round(W / 1.0)))
	for i in n:
		var w = (i + 0.5) * W / n
		var br = rr(0.36, 0.64) * L
		var broken = rng.randf() < 0.6
		var tb = rr(20, 44)
		for s in 2:
			var ln = br if s == 0 else L - br
			var c0 = (ln / 2) if s == 0 else (L - ln / 2)
			var hg = 0.0 if s == 0 else L
			var y = H + 0.26
			var c = Vector3(x0 + c0, y, z0 + w) if alongx else Vector3(x0 + w, y, z0 + c0)
			var hv = Vector3(x0 + hg, y, z0 + w) if alongx else Vector3(x0 + w, y, z0 + hg)
			var F = {}
			if broken and not (s == 1 and rng.randf() < 0.4):
				var a = asin(clampf((H + 0.05) / ln, 0.0, 0.96)) * rr(0.55, 0.98)
				F = {"d": tb, "hinge": hv, "yaw": PI / 2 if alongx else 0.0, "ang": a * (1.0 if (s == 0) != alongx else -1.0), "w": 1.0}
				if alongx:
					F.ang = -a if s == 0 else a
			box(c, Vector3(ln, 0.2, 0.11) if alongx else Vector3(0.11, 0.2, ln), "#5a3c22", 2, F)
	var m = maxi(2, int(round(W / 0.42)))
	for i in m:
		var s = 0.0
		while s < L - 0.05:
			var ln = minf(rr(0.9, 1.8), L - s)
			if L - s - ln < 0.4:
				ln = L - s
			var w = (i + 0.5) * W / m
			var c = Vector3(x0 + s + ln / 2, H + 0.4, z0 + w) if alongx else Vector3(x0 + w, H + 0.4, z0 + s + ln / 2)
			var F = {}
			if rng.randf() < 0.72:
				F = {"d": rr(15, 42), "ang": rr(-0.45, 0.45), "yaw": rr(0, TAU), "land": rr(0.05, 0.3), "dx": rr(-0.4, 0.4), "dz": rr(-0.4, 0.4), "w": 0.5 if rng.randf() < 0.1 else 0.0}
			box(c, Vector3(ln - 0.01, 0.03, W / m - 0.015) if alongx else Vector3(W / m - 0.015, 0.03, ln - 0.01), Color("#4a3422").lightened(rr(0, 0.12)), 2, F)
			s += ln

# ---------------------------------------------------------------- exponáty
func sign3(p: Node3D, txt: String, pos: Vector3, yaw: float, col: String, px := 0.004, em := 1.0) -> void:
	var l = Label3D.new()
	l.text = txt
	l.font = load("res://fonts/" + _font()) if _font() != "" else null
	l.font_size = 96
	l.pixel_size = px
	l.modulate = Color(col) * em
	l.outline_size = 0
	l.position = pos
	l.rotation.y = yaw
	l.shaded = false
	p.add_child(l)
	signs.append([l, ignite_at(pos) + 3.0, Color(col) * em])
var signs := []
var _fn := "?"
func _font() -> String:
	if _fn == "?":
		_fn = ""
		for f in DirAccess.get_files_at("res://fonts"):
			f = f.trim_suffix(".import").trim_suffix(".remap")
			if f.get_extension() in ["ttf", "otf"] and (_fn == "" or f.to_lower().contains("anton")):
				_fn = f
	return _fn
func frame(c: Vector3, n: Vector3, w: float, h: float, col: String) -> void:      # zarámovaný obrázek na zdi
	var F = drop(8, 26, 0.5)
	F.dx = n.x * 0.35
	F.dz = n.z * 0.35
	var d = Vector3(absf(n.z), 0, absf(n.x))
	box(c, _sz(d, w + 0.1, h + 0.1, 0.05), "#8a6a30", 2, F)
	box(c + n * 0.02, _sz(d, w, h, 0.04), col, 0, F)
	for k in 3:
		box(c + n * 0.03 + d * rr(-0.3, 0.3) * w + Vector3(0, rr(-0.3, 0.3) * h, 0), _sz(d, rr(0.15, 0.4) * w, rr(0.15, 0.45) * h, 0.03), Color(col).lightened(rr(0.1, 0.6)) if k else Color(col).darkened(0.5), 0, F)
func rope(a: Vector3, b: Vector3) -> void:
	for p in [a, b]:
		cyl(p + Vector3(0, 0.02, 0), 0.15, 0.04, "#b08830", 6)
		cyl(p + Vector3(0, 0.48, 0), 0.025, 0.9, "#c89a38", 6, {"d": rr(20, 32), "hinge": p, "yaw": rr(0, TAU), "ang": 1.45})
		cyl(p + Vector3(0, 0.96, 0), 0.05, 0.07, "#d8aa40", 6, {"d": rr(20, 32), "ang": 1, "land": 0.05, "yaw": 1.0, "dx": 0.5})
	var pr = a + Vector3(0, 0.88, 0)
	for i in range(1, 9):
		var t = i / 8.0
		var p = a.lerp(b, t) + Vector3(0, 0.88 - sin(t * PI) * 0.2, 0)
		var m = (p + pr) / 2
		box(m, Vector3(0.05, 0.05, p.distance_to(pr) + 0.02), "#8a1420", 0, drop(6, 14, 0.4), atan2(p.x - pr.x, p.z - pr.z))
		pr = p
func arcade(c: Vector3, yaw: float, col: String, scr: String) -> void:            # automat jako v herně z jedničky
	var X = Vector3(cos(yaw), 0, -sin(yaw))
	var Z = Vector3(sin(yaw), 0, cos(yaw))
	solid(c.x - 0.38, c.z - 0.38, c.x + 0.38, c.z + 0.38)
	var tip = {} if rng.randf() < 0.4 else {"d": rr(20, 40), "hinge": c + Z * 0.38, "yaw": atan2(X.z, X.x), "ang": rr(1.25, 1.45), "w": 1.0}
	var B = func(x, y, z, sx, sy, sz, cl, k = 0, g = 0.0): box(c + X * x + Z * z + Vector3(0, y, 0), Vector3(sx, sy, sz), cl, k, tip, yaw, g)
	for s in [-1, 1]:
		B.call(s * 0.36, 0.86, -0.05, 0.05, 1.72, 0.66, col)
		B.call(s * 0.36, 1.78, 0.02, 0.05, 0.16, 0.62, col)
		B.call(s * 0.388, 0.9, -0.05, 0.01, 1.5, 0.08, scr, 0, 0.25)
	B.call(0, 0.42, 0.2, 0.68, 0.8, 0.05, "#16141c")
	B.call(0, 0.86, -0.34, 0.68, 1.7, 0.04, "#101014")
	B.call(0, 0.88, 0.3, 0.72, 0.08, 0.3, "#24202c")
	B.call(0, 1.26, 0.02, 0.66, 0.6, 0.05, "#0a0a0e", 7)
	B.call(0, 1.26, 0.05, 0.54, 0.44, 0.02, scr, 7, 0.8)
	for q in 4:
		B.call(rr(-0.2, 0.2), rr(1.1, 1.42), 0.063, rr(0.05, 0.16), 0.04, 0.01, "#ffffff", 7, 0.6)
	B.call(0, 1.76, 0.24, 0.68, 0.22, 0.1, scr, 7, 1.0)
	B.call(-0.18, 0.96, 0.3, 0.03, 0.12, 0.03, "#808080", 6)
	B.call(-0.18, 1.03, 0.3, 0.06, 0.06, 0.06, "#d02020")
	for q in 4:
		B.call(0.02 + q * 0.09, 0.935, 0.31, 0.05, 0.03, 0.05, ["#e02020", "#20c040", "#3060ff", "#ffd020"][q], 0, 0.4)
	B.call(0, 0.5, 0.235, 0.22, 0.26, 0.02, "#6a6a70", 6)
	B.call(-0.04, 0.55, 0.25, 0.02, 0.06, 0.01, "#ff3020", 0, 0.8)
func crate(c: Vector3, s: float, yaw := 0.0) -> void:
	solid(c.x - s / 2, c.z - s / 2, c.x + s / 2, c.z + s / 2)
	box(c + Vector3(0, s / 2, 0), Vector3(s, s, s) * 0.94, "#7a5a38", 2, {}, yaw)
	for y in [0.06, 0.94]:
		for q in 4:
			var a = yaw + q * PI / 2
			box(c + Vector3(sin(a), 0, cos(a)) * s * 0.48 + Vector3(0, y * s, 0), Vector3(s, 0.09, 0.03), "#8c6a44", 2, drop(12, 30, 0.8), a)
func chair(c: Vector3, yaw: float, col := "#8a2020") -> void:
	var tip = {"d": rr(10, 30), "hinge": c, "yaw": yaw, "ang": rr(-1.4, 1.4)}
	var X = Vector3(cos(yaw), 0, -sin(yaw))
	var Z = Vector3(sin(yaw), 0, cos(yaw))
	box(c + Vector3(0, 0.45, 0), Vector3(0.4, 0.05, 0.4), col, 0, tip, yaw)
	box(c + Vector3(0, 0.75, 0) - Z * 0.18, Vector3(0.4, 0.4, 0.04), col, 0, tip, yaw)
	for a in [-1, 1]:
		for b in [-1, 1]:
			box(c + X * 0.17 * a + Z * 0.17 * b + Vector3(0, 0.22, 0), Vector3(0.035, 0.44, 0.035), "#9a9a9e", 6, tip, yaw)

func _x_LOBBY(x0, x1, z0, z1, H) -> void:
	solid(-12.7, 3.9, -11.6, 6.5)
	solid(-7.9, 9.35, -6.1, 9.85)
	var n = get_node("Room_LOBBY")
	# pokladna s pruhovanou markýzou
	var c = Vector3(-12.2, 0, 5.2)
	box(c + Vector3(0, 0.55, 0), Vector3(1.0, 1.1, 2.6), "#5a1a28", 2)
	box(c + Vector3(0.05, 1.13, 0), Vector3(1.25, 0.07, 2.8), "#c8a050", 2, {"d": 30, "ang": 0.5, "yaw": 0.0, "land": 0.6, "w": 0.6})
	for z in [-1.3, 1.3]:
		box(c + Vector3(0.45, 1.7, z), Vector3(0.09, 1.1, 0.09), "#c8a050", 2, {"d": 26, "hinge": c + Vector3(0.45, 1.15, z), "yaw": 0.0, "ang": 1.2 * signf(z)})
	for i in 9:
		box(c + Vector3(0.35, 2.34 + 0.02 * (i % 2), -1.32 + i * 0.33), Vector3(0.95, 0.05, 0.33), "#d8d0c0" if i % 2 else "#a01c2c", 0, drop(12, 24, 0.8))
		box(c + Vector3(0.82, 2.24, -1.32 + i * 0.33), Vector3(0.03, 0.2, 0.32), "#d8d0c0" if i % 2 else "#a01c2c", 0, drop(8, 20, 1.5))
	box(c + Vector3(0.1, 1.36, 0.5), Vector3(0.36, 0.4, 0.42), "#8a8a90", 6, drop(24, 36, 0.8))
	box(c + Vector3(0.29, 1.45, 0.5), Vector3(0.02, 0.14, 0.32), "#50ff80", 7, drop(24, 36, 0.8), 0.0, 0.7)
	sign3(n, "TICKETS", Vector3(-11.36, 2.24, 5.2), PI / 2, "#fff0a0", 0.0022)
	sign3(n, "FRIGHTS & HIDES", Vector3(-10, 2.75, 2.14), 0, "#7dff5a", 0.0052)
	sign3(n, "THE VOXIE'S HORROR ATTRACTION", Vector3(-10, 2.36, 2.14), 0, "#e8c0ff", 0.0016)
	rope(Vector3(-10.4, 0, 4.2), Vector3(-10.4, 0, 6.2))
	rope(Vector3(-10.4, 0, 6.2), Vector3(-10.4, 0, 8.2))
	# suvenýry
	for y in [0.3, 0.85, 1.4]:
		box(Vector3(-7.0, y, 9.6), Vector3(1.8, 0.05, 0.5), "#6a4a2c", 2, drop(18, 32, 0.5))
		for i in 5:
			box(Vector3(-7.7 + i * 0.35, y + 0.16, 9.6), Vector3(0.22, 0.26, 0.2), ["#a86a3a", "#2fae7a", "#e8c64a", "#5a7a2a", "#b060d0"][i], 0, drop(8, 26, 1.4))
			box(Vector3(-7.7 + i * 0.35, y + 0.33, 9.6), Vector3(0.18, 0.1, 0.18), ["#c88a5a", "#3fce9a", "#f8d65a", "#7a9a3a", "#d080f0"][i], 0, drop(8, 26, 1.4))
	for s in [-1, 1]:
		box(Vector3(-7.0 + s * 0.9, 0.9, 9.6), Vector3(0.05, 1.8, 0.5), "#4a3420", 2)
	for i in 3:
		frame(Vector3(-13.88, 1.75, 7.7 + i * 0.75), Vector3(1, 0, 0), 0.45, 0.62, ["#8a5a2a", "#2a8a6a", "#6a7a2a"][i])
func _x_ARC(x0, x1, z0, z1, H) -> void:
	solid(-7.4, -6.9, -6.6, -4.3)
	var cl = [["#5a1a8a", "#ff50d0"], ["#1a4aa0", "#40e0ff"], ["#a02040", "#ffb030"], ["#1a7a50", "#60ff80"], ["#8a5a1a", "#ffe050"], ["#3a2a9a", "#a080ff"]]
	for i in 5:
		arcade(Vector3(-13.45, 0, -7.0 + i * 1.15), PI / 2, cl[i][0], cl[i][1])
	for i in 3:
		arcade(Vector3(-11.2 + i * 1.15, 0, -7.45), 0, cl[5 - i][0], cl[5 - i][1])
	# pult s cenami
	box(Vector3(-7.0, 0.5, -5.6), Vector3(0.8, 1.0, 2.6), "#30205a", 2)
	box(Vector3(-7.0, 1.03, -5.6), Vector3(0.95, 0.06, 2.75), "#c8a050", 2, {"d": 28, "ang": 0.4, "yaw": 1.5, "land": 0.5, "w": 0.6})
	for i in 7:
		box(Vector3(-6.95, 1.18, -6.7 + i * 0.36), Vector3(0.2, 0.24, 0.2), ["#e05050", "#50a0e0", "#e0c050", "#60c060"][i % 4], 0, drop(6, 20, 1.5))
	sign3(get_node("Room_ARC"), "THE ARCADE · 1993", Vector3(-6.12, 2.5, -5.6), -PI / 2, "#50e0ff", 0.003)
	# kobereček s hvězdami a rozbitý automat uprostřed
	box(Vector3(-10, 0.006, -3), Vector3(4.2, 0.012, 4.2), "#2a1650", 0)
	for i in 16:
		box(Vector3(rr(-11.8, -8.2), 0.014, rr(-4.8, -1.2)), Vector3(0.16, 0.006, 0.16), ["#ff50d0", "#40e0ff", "#ffe050"][i % 3], 0, {}, rr(0, 1.5))
	rope(Vector3(-8.4, 0, -1.4), Vector3(-10.6, 0, -1.0))
func _x_HALL(x0, x1, z0, z1, H) -> void:
	solid(-2.8, -0.8, -0.8, 1.6)
	solid(2.3, -6.25, 2.8, -5.75)
	var n = get_node("Room_HALL")
	# pódium s Burnt Voxiem
	prop_d = 46.0
	box(Vector3(-1.8, 0.09, 0.4), Vector3(2.0, 0.18, 2.4), "#4a2c1a", 2)
	box(Vector3(-1.8, 0.22, 0.4), Vector3(1.7, 0.1, 2.1), "#6a4226", 2, {"d": 34, "hinge": Vector3(-2.65, 0.2, 0.4), "yaw": PI / 2, "ang": 0.1})
	prop_d = 0.0
	rope(Vector3(-0.6, 0, -0.9), Vector3(-0.6, 0, 1.7))
	box(Vector3(-0.62, 0.62, 1.95), Vector3(0.5, 0.34, 0.03), "#d8d0b8", 0, drop(5, 12, 1.0), 0.5)
	for i in 4:
		frame(Vector3(2.88, 1.75, -7.2 + i * 0.7 if i < 2 else -1.9 + (i - 2) * 1.1), Vector3(-1, 0, 0), 0.5, 0.66, ["#6a3a1a", "#2a4a7a", "#7a7a30", "#5a2a6a"][i])
	for i in 3:
		frame(Vector3(-2.88, 1.75, -7.2 + i * 1.1 if i < 2 else 5.2), Vector3(1, 0, 0), 0.6, 0.45, ["#8a2a2a", "#2a6a5a", "#b08a3a"][i])
	sign3(n, "THEY ALL REMEMBER", Vector3(0, 2.62, -7.86), 0, "#ff5a4a", 0.003)
	sign3(n, "PIZZERIA", Vector3(2.86, 2.62, -4), -PI / 2, "#ffb050", 0.0026)
	sign3(n, "COCOA", Vector3(2.86, 2.62, 3), -PI / 2, "#ff90e0", 0.0026)
	# vlaječky přes chodbu
	for k in 4:
		var z = -6.4 + k * 3.4
		for i in 11:
			var t = (i + 0.5) / 11.0
			var p = Vector3(lerpf(-2.8, 2.8, t), 3.05 - sin(t * PI) * 0.35, z)
			var F = drop(3, 9, 1.2)
			slab([p + Vector3(-0.17, 0, 0), p + Vector3(0, -0.32, 0), p + Vector3(0.17, 0, 0)], Vector3(0, 0, 1), 0.008, Color(["#c02a4a", "#3aa08a", "#d8b040", "#7a4ab0"][(i + k) % 4]), 0, [Vector2(0, 0), Vector2(0.2, 0.3), Vector2(0.4, 0)], F)
	box(Vector3(2.55, 0.4, -6.0), Vector3(0.5, 0.8, 0.5), "#2a2a30", 6)       # odpadkový koš
	box(Vector3(2.55, 0.84, -6.0), Vector3(0.54, 0.08, 0.54), "#4a4a52", 6, drop(14, 22, 1.0))
func _x_PIZ(x0, x1, z0, z1, H) -> void:
	solid(10.0, -2.6, 10.8, -0.2)
	for t in 4:
		solid(5.2 + (t % 2) * 3.4 - 0.7, -6.2 + (t / 2) * 3.6 - 0.7, 5.2 + (t % 2) * 3.4 + 0.7, -6.2 + (t / 2) * 3.6 + 0.7)
	for t in 4:
		var c = Vector3(5.2 + (t % 2) * 3.4, 0, -6.2 + (t / 2) * 3.6)
		cyl(c + Vector3(0, 0.02, 0), 0.32, 0.04, "#3a3a40", 6)
		cyl(c + Vector3(0, 0.38, 0), 0.05, 0.72, "#6a6a70", 6, {"d": 30, "hinge": c, "yaw": rr(0, 6), "ang": 0.5})
		var F = {"d": rr(16, 30), "ang": rr(0.3, 0.6), "yaw": rr(0, TAU), "land": 0.35, "w": 0.7}
		cyl(c + Vector3(0, 0.77, 0), 0.72, 0.05, "#c02a30", 4, F, 18)
		cyl(c + Vector3(0, 0.81, 0), 0.24, 0.02, "#b8b8b0", 6, drop(10, 20, 1), 14)
		cyl(c + Vector3(0, 0.83, 0), 0.21, 0.02, "#d89a40", 0, drop(10, 20, 1), 12)
		for i in 5:
			cyl(c + Vector3(cos(i * 1.26) * 0.12, 0.845, sin(i * 1.26) * 0.12), 0.035, 0.01, "#a02018", 0, drop(10, 20, 1), 6)
		for i in 3:
			var a = i * TAU / 3 + t
			var p = c + Vector3(cos(a) * 0.48, 0.80, sin(a) * 0.48)
			for q in 4:
				cyl(p + Vector3(0, 0.03 + q * 0.06, 0), 0.075 - q * 0.018, 0.06, ["#e04aa0", "#40b0e0", "#e8c840"][(i + q) % 3], 0, drop(7, 18, 1.5), 8)
			chair(c + Vector3(cos(a), 0, sin(a)) * 1.1, atan2(-cos(a), -sin(a)))
	# výdejní pult a pec
	box(Vector3(10.4, 0.55, -1.4), Vector3(0.8, 1.1, 2.4), "#7a2a1a", 2)
	box(Vector3(10.35, 1.13, -1.4), Vector3(0.95, 0.06, 2.5), "#b8a890", 0, {"d": 36, "ang": 0.3, "yaw": 1.5, "land": 0.6, "w": 0.8})
	box(Vector3(10.55, 1.55, -1.0), Vector3(0.75, 0.75, 1.0), "#8a8a90", 6, drop(34, 40, 0.5, 1.0))
	box(Vector3(10.16, 1.5, -1.0), Vector3(0.03, 0.3, 0.7), "#ff7a20", 7, drop(34, 40, 0.5), 0.0, 0.6)
	sign3(get_node("Room_PIZ"), "VOXIE'S PIZZA", Vector3(10.86, 2.55, -4), -PI / 2, "#ffcf50", 0.0045)
	for i in 5:
		frame(Vector3(4.0 + i * 1.3, 1.8, -7.88), Vector3(0, 0, 1), 0.5, 0.5, ["#d06a2a", "#2a7a5a", "#8a2a5a", "#c0a030", "#3a5a9a"][i])
func _x_COC(x0, x1, z0, z1, H) -> void:
	solid(7.0, 2.1, 8.0, 3.1)
	solid(8.7, 2.1, 9.7, 3.1)
	# vitríny s ohořelými hlavami Cocoy a Squirma (modely přidá scéna)
	for c in [Vector3(7.5, 0, 2.6), Vector3(9.2, 0, 2.6)]:
		prop_d = 46.0
		box(c + Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 1.0), "#1c1420", 2)
		for y in [0.06, 0.88]:
			box(c + Vector3(0, y, 0), Vector3(1.1, 0.08, 1.1), "#c8a050", 6)
		prop_d = 0.0
		for a in [-1, 1]:
			for b in [-1, 1]:
				box(c + Vector3(a * 0.5, 1.4, b * 0.5), Vector3(0.04, 1.0, 0.04), "#c8a050", 6, {"d": rr(22, 34), "hinge": c + Vector3(a * 0.5, 0.92, b * 0.5), "yaw": rr(0, 6), "ang": rr(0.2, 0.8)})
		box(c + Vector3(0, 1.92, 0), Vector3(1.1, 0.06, 1.1), "#c8a050", 6, {"d": 21, "ang": 0.6, "yaw": 0.7, "land": 0.2, "dx": 0.0, "dz": -0.9, "w": 0.6})
	var c = Vector3(7.5, 0, 2.6)
	sign3(get_node("Room_COC"), "THEIR HEADS SURVIVED THE FIRE", Vector3(7.5, 2.5, 5.86), PI, "#ff9ae8", 0.0028)
	rope(c + Vector3(-1.1, 0, -1.1), c + Vector3(-1.1, 0, 1.1))
	rope(c + Vector3(-1.1, 0, -1.1), c + Vector3(2.8, 0, -1.1))
	# malé jeviště s oponou
	box(Vector3(10.2, 0.15, 5.1), Vector3(1.4, 0.3, 1.5), "#5a2a4a", 2)
	for i in 16:
		var w = 1.0 if i < 3 or i > 12 else 0.22
		box(Vector3(10.7 + 0.05 * (i % 2), 3.1 - w * 1.35, 0.95 + i * 0.275), Vector3(0.07, 2.7 * w, 0.28), "#b0307a" if i % 2 else "#8a2060", 0, drop(5, 16, 0.5))
	for i in 4:
		frame(Vector3(4.0 + i * 1.4, 1.75, 0.12), Vector3(0, 0, 1), 0.55, 0.7, ["#a8648a", "#7a4a3a", "#c090b0", "#5a3a7a"][i])
func _x_ARCH(x0, x1, z0, z1, H) -> void:
	for k in 2:
		for q in [-1, 1]:
			solid(q * 2.68 - 0.22, -13.6 + k * 2.6, q * 2.68 + 0.22, -11.6 + k * 2.6)
	solid(-0.3, -11.6, 0.9, -10.8)
	for s in [-1, 1]:
		for k in 2:
			var c = Vector3(s * 2.68, 0, -12.6 + k * 2.6)
			for z in [-1, 1]:
				box(c + Vector3(0, 1.1, z * 1.0), Vector3(0.45, 2.2, 0.05), "#5a6058", 6)
			for y in 4:
				var F = {} if y == 0 else {"d": rr(16, 34), "ang": rr(-0.5, 0.5), "yaw": PI / 2 * 0 + rr(-0.2, 0.2), "land": 0.15 + y * 0.08, "dx": -s * 0.3, "w": 0.4}
				box(c + Vector3(0, 0.12 + y * 0.6, 0), Vector3(0.45, 0.04, 2.0), "#6a7068", 6, F)
				var z = -0.85
				while z < 0.8:
					var w = rr(0.12, 0.42)
					var h = rr(0.2, 0.42)
					box(c + Vector3(0, 0.14 + y * 0.6 + h / 2, z + w / 2), Vector3(0.34, h, w - 0.02), ["#a88a5a", "#8a6a40", "#6a3030", "#3a4a6a", "#b8a878"][rng.randi() % 5], 0, drop(8, 28, 1.4))
					z += w + 0.03
	# stůl s promítačkou
	box(Vector3(0.3, 0.72, -11.2), Vector3(1.2, 0.06, 0.8), "#6a4a2c", 2, {"d": 26, "ang": 0.5, "yaw": 0.4, "land": 0.3, "w": 0.5})
	for a in [-1, 1]:
		for b in [-1, 1]:
			box(Vector3(0.3 + a * 0.52, 0.35, -11.2 + b * 0.32), Vector3(0.06, 0.7, 0.06), "#4a3420", 2, {"d": rr(26, 30), "hinge": Vector3(0.3 + a * 0.52, 0, -11.2 + b * 0.32), "yaw": rr(0, 6), "ang": 1.2})
	box(Vector3(0.3, 0.9, -11.2), Vector3(0.3, 0.26, 0.4), "#3a3a3e", 6, drop(26, 30, 0.7))
	for z in [-0.14, 0.14]:
		cyl(Vector3(0.3, 1.16, -11.2 + z), 0.11, 0.04, "#1a1a1e", 6, drop(24, 30, 1.2), 12)
	sign3(get_node("Room_ARCH"), "ARCHIVE 1979 – 1997", Vector3(0, 2.62, -8.14), PI, "#e8e0b0", 0.0024)
	# Emina kresba v rámu
	var kr = Sprite3D.new()
	kr.texture = load("res://models/kresba.png")
	kr.pixel_size = 0.75 / kr.texture.get_width()
	kr.position = Vector3(-1.75, 1.7, -13.86)
	kr.shaded = true
	get_node("Room_ARCH").add_child(kr)
	signs.append([kr, ignite_at(kr.position) + 5.0, Color.WHITE])
	for i in 14:
		box(Vector3(rr(-1.8, 1.8), 0.01, rr(-13.4, -8.8)), Vector3(0.21, 0.004, 0.297), "#d8d0b8", 0, {}, rr(0, 3))
func _x_BACK(x0, x1, z0, z1, H) -> void:
	solid(-2.95, -21.7, -2.45, -19.0)
	solid(2.05, -21.7, 2.85, -19.5)
	for i in 5:
		box(Vector3(-2.7, 1.0, -21.4 + i * 0.52), Vector3(0.5, 2.0, 0.5), "#4a5a62", 6, {} if i % 2 else {"d": rr(24, 38), "hinge": Vector3(-2.45, 0, -21.4 + i * 0.52), "yaw": PI / 2, "ang": -1.35, "w": 1.0})
		box(Vector3(-2.44, 1.05, -21.4 + i * 0.52), Vector3(0.02, 1.8, 0.44), "#5a6c74", 6, drop(18, 30, 0.6))
		for y in 4:
			box(Vector3(-2.425, 1.6 + y * 0.06, -21.4 + i * 0.52), Vector3(0.015, 0.02, 0.26), "#1a2024", 0, drop(18, 30, 0.6))
	crate(Vector3(2.35, 0, -15.2), 0.8, 0.1)
	crate(Vector3(2.4, 0, -16.2), 0.7, -0.2)
	crate(Vector3(2.35, 0.8, -15.3), 0.55, 0.4)
	crate(Vector3(-2.45, 0, -17.3), 0.75, 0.2)
	# ponk s nářadím a díly
	box(Vector3(2.45, 0.86, -20.6), Vector3(0.8, 0.07, 2.2), "#6a4a2c", 2, {"d": 30, "hinge": Vector3(2.45, 0.86, -21.7), "yaw": 0.0, "ang": 0.42, "w": 0.7})
	for z in [-21.5, -19.7]:
		box(Vector3(2.45, 0.42, z), Vector3(0.7, 0.84, 0.09), "#4a3420", 2)
	for i in 9:
		box(Vector3(rr(2.2, 2.7), 0.95, rr(-21.5, -19.7)), Vector3(rr(0.08, 0.22), rr(0.05, 0.14), rr(0.08, 0.25)), ["#8a8a90", "#6a6a40", "#5a7a2a", "#a05030"][i % 4], 6 if i % 2 else 0, drop(14, 30, 1.2), rr(0, 3))
	for i in 6:     # visící kabely a háky
		var c = Vector3(rr(-1.6, 1.6), 0, rr(-21, -15.5))
		var l = rr(0.5, 1.2)
		box(c + Vector3(0, H - l / 2, 0), Vector3(0.025, l, 0.025), ["#a02020", "#2040a0", "#202024"][i % 3], 0, drop(5, 14, 1.4))
	sign3(get_node("Room_BACK"), "STAFF ONLY", Vector3(0, 2.62, -14.14), PI, "#ff4030", 0.0026)
	box(Vector3(0, 0.008, -18.6), Vector3(1.6, 0.01, 1.3), "#3a0a0a", 0, {}, 0.3)
func _x_WC(x0, x1, z0, z1, H) -> void:
	solid(-3.6, -7.1, -3.15, -5.3)
	for i in 3:
		var z = -0.5 + i * 0.9
		box(Vector3(-5.86, 1.0, z), Vector3(0.05, 2.0, 0.78), "#3a6a5c", 2, {} if i == 1 else {"d": rr(20, 32), "hinge": Vector3(-5.86, 0, z), "yaw": PI / 2, "ang": -1.45, "w": 0.8})
		box(Vector3(-5.82, 1.55, z), Vector3(0.02, 0.2, 0.2), "#d8d8d0", 0, drop(10, 20, 1.0))
		box(Vector3(-5.8, 1.0, z + 0.28), Vector3(0.05, 0.05, 0.12), "#c8a050", 6, drop(10, 20, 1.0))
	box(Vector3(-3.4, 0.44, -6.2), Vector3(0.45, 0.06, 1.9), "#7a5a38", 2, {"d": 24, "ang": 0.2, "yaw": 0.0, "land": 0.05, "w": 0.4})
	for z in [-7.0, -5.4]:
		box(Vector3(-3.4, 0.2, z), Vector3(0.4, 0.4, 0.06), "#3a3a3e", 6)
	for i in 4:
		frame(Vector3(-3.12, 1.75, -7.4 + i * 0.75 if i < 3 else 1.0), Vector3(-1, 0, 0), 0.45, 0.6, ["#3a7a4a", "#8a3a3a", "#3a4a8a", "#8a7a3a"][i])
	sign3(get_node("Room_WC"), "◄ EXIT     HIDES ►", Vector3(-4.5, 2.6, 9.86), PI, "#80ffc0", 0.0022)
func _x_OFF(x0, x1, z0, z1, H) -> void:
	solid(-1.35, 6.72, 1.35, 7.68)
	box(Vector3(0, 0.785, 7.2), Vector3(2.7, 0.07, 0.95), "#6a4a2c", 2, {"d": 60, "ang": 0.3, "yaw": 0.0, "land": 0.3, "w": 0.8})
	for x in [-1.28, 1.28]:
		box(Vector3(x, 0.375, 7.2), Vector3(0.07, 0.75, 0.85), "#4a3420", 2)
	box(Vector3(0, 0.45, 6.8), Vector3(2.5, 0.55, 0.04), "#4a3420", 2)
	for y in 3:
		box(Vector3(-2.65, 0.3 + y * 0.45, 9.5), Vector3(0.5, 0.43, 0.6), "#5a625c", 6, {} if y < 2 else drop(40, 50, 0.5))
		box(Vector3(-2.38, 0.36 + y * 0.45, 9.5), Vector3(0.03, 0.03, 0.2), "#b0b0a8", 6)
	for i in 6:
		box(Vector3(-0.9 + i * 0.36 + rr(-0.05, 0.05), 1.9 + rr(-0.25, 0.25), 6.1), Vector3(rr(0.18, 0.28), rr(0.22, 0.3), 0.01), ["#e8e0c0", "#f0e060", "#d0e0f0"][i % 3], 0, drop(6, 14, 1.2))

func _x_STG(x0, x1, z0, z1, H) -> void:
	solid(-24.9, -3.5, -21.45, 5.5)
	for i in 3:
		solid(-19.7 + i * 1.5, -2.7, -19.1 + i * 1.5, 4.7)
	var n = get_node("Room_STG")
	# jeviště
	box(Vector3(-23.2, 0.3, 1), Vector3(3.4, 0.6, 9.0), "#3a2418", 2)
	for i in 18:
		box(Vector3(-23.2, 0.62, -3.25 + i * 0.5), Vector3(3.5, 0.05, 0.485), Color("#7a4c2a").lightened(rr(0, 0.12)), 2, {} if rng.randf() < 0.5 else {"d": rr(18, 40), "hinge": Vector3(-24.9, 0.62, -3.25 + i * 0.5), "yaw": PI / 2, "ang": -rr(0.08, 0.17)})
	box(Vector3(-21.44, 0.3, 1), Vector3(0.05, 0.56, 9.0), "#8a2030", 0)
	for i in 14:
		box(Vector3(-21.4, 0.5, -3.2 + i * 0.65), Vector3(0.05, 0.08, 0.08), "#ffe0a0", 7, drop(8, 20, 1), 0.0, 1.2)
	for i in 34:
		var z = -3.6 + i * 0.275
		var side = absf(z - 1.05)
		var l = 2.5 if side > 2.9 else 0.55 + 0.25 * cos(z * 2.4)
		var F = drop(4, 15, 0.6)
		box(Vector3(-21.7 + 0.06 * (i % 2), 3.15 - l / 2, z), Vector3(0.08, l, 0.28), "#b01c30" if i % 2 else "#8a1424", 0, F)
	for i in 30:
		box(Vector3(-24.86 + 0.04 * (i % 2), 1.9, -3.4 + i * 0.3), Vector3(0.05, 2.5, 0.3), "#3a1a5a" if i % 2 else "#2c1446", 0, drop(10, 24, 0.5))
	sign3(n, "VOXIE'S SHOW", Vector3(-24.78, 2.55, 1), PI / 2, "#ffd060", 0.006)
	for z in [-1.8, 3.8]:      # hvězdy na kulisách
		for a in 5:
			box(Vector3(-24.8, 1.7, z) + Vector3(0, cos(a * TAU / 5), sin(a * TAU / 5)) * 0.22, Vector3(0.03, 0.2, 0.2), "#ffd860", 0, drop(8, 20, 1), 0.0, 0.2)
	# řady sedadel
	for i in 3:
		for j in 6:
			if absf(j - 2.5) < 0.6 and i == 1:
				continue
			var c = Vector3(-19.4 + i * 1.5, 0, -2.4 + j * 1.35)
			var tip = {} if rng.randf() < 0.5 else {"d": rr(16, 34), "hinge": c, "yaw": 0.0, "ang": rr(-1.3, 1.3)}
			box(c + Vector3(0, 0.42, 0), Vector3(0.5, 0.12, 0.56), "#a02036", 0, tip)
			box(c + Vector3(0.24, 0.78, 0), Vector3(0.1, 0.72, 0.56), "#8a182c", 0, tip)
			for s in [-1, 1]:
				box(c + Vector3(0, 0.32, s * 0.31), Vector3(0.46, 0.62, 0.05), "#3a2a20", 2, tip)
	# reflektory
	for i in 4:
		box(Vector3(-20.6, 2.95, -2 + i * 2), Vector3(0.24, 0.26, 0.24), "#1a1a1e", 6, drop(12, 28, 1.2, 0.5))
		box(Vector3(-20.74, 2.9, -2 + i * 2), Vector3(0.03, 0.18, 0.18), ["#ff60a0", "#60d0ff", "#ffe060", "#80ff80"][i], 7, drop(8, 12, 1), 0.0, 1.2)
func _x_PIT(x0, x1, z0, z1, H) -> void:
	solid(13.3, -3.8, 19.1, 2.8)
	var n = get_node("Room_PIT")
	# bazének: polstrovaný okraj a stovky míčků
	var c = Vector3(16.2, 0, -0.5)
	for e in [[Vector3(0, 0.35, -3.1), Vector3(5.4, 0.7, 0.35)], [Vector3(0, 0.35, 3.1), Vector3(5.4, 0.7, 0.35)], [Vector3(-2.7, 0.35, 0), Vector3(0.35, 0.7, 6.5)], [Vector3(2.7, 0.35, 0), Vector3(0.35, 0.7, 6.5)]]:
		box(c + e[0], e[1], "#c83a6a", 0)
		box(c + e[0] + Vector3(0, 0.38, 0), e[1] * Vector3(1.1, 0.12, 1.1) if e[1].x > 1 else e[1] * Vector3(1.3, 0.12, 1.02), "#e8c040", 0, drop(20, 36, 0.4))
	box(c + Vector3(0, 0.2, 0), Vector3(5.1, 0.3, 5.9), "#1a2a5a", 0)
	for i in 420:
		var b = c + Vector3(rr(-2.42, 2.42), rr(0.36, 0.56), rr(-2.85, 2.85))
		_ball(b, 0.09, ["#e04050", "#40a0e8", "#f0c838", "#50c070", "#c060d8", "#f08030"][i % 6], {"d": rr(4, 26), "ang": 1.0, "yaw": rr(0, 6), "land": rr(0.33, 0.4)})
	for i in 24:
		_ball(Vector3(rr(11.6, 19.6), 0.09, rr(-6.6, 5.6)), 0.09, ["#e04050", "#40a0e8", "#f0c838", "#50c070"][i % 4], {})
	# skluzavka
	for i in 7:
		var t = i / 6.0
		box(c + Vector3(1.6, 1.9 - t * 1.25, -2.9 + t * 2.2), Vector3(0.9, 0.06, 0.52), "#40b0d8", 0, drop(10, 24, 0.8), 0.0)
		for s in [-1, 1]:
			box(c + Vector3(1.6 + s * 0.47, 2.0 - t * 1.25, -2.9 + t * 2.2), Vector3(0.06, 0.24, 0.52), "#f0c838", 0, drop(10, 24, 0.8))
	for s in [-1, 1]:
		box(c + Vector3(1.6 + s * 0.45, 0.95, -3.0), Vector3(0.08, 1.9, 0.08), "#c83a6a", 6, {"d": 30, "hinge": c + Vector3(1.6 + s * 0.45, 0, -3.0), "yaw": 0.0, "ang": 0.9})
	sign3(n, "THE BALL PIT", Vector3(19.86, 2.45, -0.5), -PI / 2, "#ffe060", 0.0055)
	sign3(n, "CLOSED SINCE MAY 1997", Vector3(19.86, 1.95, -0.5), -PI / 2, "#ff6050", 0.0024)
	rope(Vector3(12.6, 0, -3.0), Vector3(12.6, 0, -0.6))
	rope(Vector3(12.6, 0, -0.6), Vector3(12.6, 0, 1.6))
	for i in 5:
		frame(Vector3(12.4 + i * 1.6, 1.75, -6.88), Vector3(0, 0, 1), 0.6, 0.6, ["#e0a0b0", "#a0c0e0", "#e0d090", "#a0d0a0", "#c0a0d0"][i])
func _ball(c: Vector3, r: float, col: String, F: Dictionary) -> void:
	var t0 = ignite_at(c)
	var A = [c.x, c.y, c.z, t0]
	var B = [0.0 if F.is_empty() else 1.0, rng.randf(), F.get("yaw", 0.0), F.get("land", 0.0)]
	var D = [0.0, 0.0, t0 + F.get("d", 0.0) * pace, F.get("ang", 0.0)]
	var s = _b.v.size()
	var dirs = [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
	for q in [Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, -1, -1)]:
		dirs.append(q.normalized())
	for v in dirs:
		_b.v.append(c + v * r)
		_b.n.append(v)
		_b.c.append(Color(col))
		_b.u.append(Vector2(v.x, v.z) * r)
		_b.u2.append(Vector2(0, 0))
		_b.a.append_array(A)
		_b.b.append_array(B)
		_b.d.append_array(D)
	# 0 nahoru 1 +x 2 +z 3 -x 4 -z 5 dolů, 6-9 horní rohy, 10-13 dolní rohy
	for f in [[0, 6, 2, 7], [0, 7, 3, 8], [0, 8, 4, 9], [0, 9, 1, 6], [5, 10, 2, 11], [5, 11, 3, 12], [5, 12, 4, 13], [5, 13, 1, 10], [1, 6, 2, 10], [2, 7, 3, 11], [3, 8, 4, 12], [4, 9, 1, 13]]:
		_b.i.append_array([s + f[0], s + f[1], s + f[2], s + f[0], s + f[2], s + f[3]])
func _x_WORK(x0, x1, z0, z1, H) -> void:
	for k in 2:
		solid(-10.7 + k * 3.4, -13.2, -9.7 + k * 3.4, -10.8)
	solid(-11.95, -15.2, -11.5, -8.8)
	solid(-8.8, -15.8, -4.5, -15.2)
	# ponky
	for k in 2:
		var c = Vector3(-10.2 + k * 3.4, 0, -12.0)
		box(c + Vector3(0, 0.86, 0), Vector3(1.0, 0.08, 2.4), "#7a5432", 2, {"d": rr(26, 36), "hinge": c + Vector3(0, 0.86, -1.2), "yaw": 0.0, "ang": 0.36, "w": 0.7})
		for a in [-1, 1]:
			for b in [-1, 1]:
				box(c + Vector3(a * 0.42, 0.41, b * 1.05), Vector3(0.1, 0.82, 0.1), "#4a3420", 2)
		for i in 10:
			box(c + Vector3(rr(-0.4, 0.4), 0.97, rr(-1.1, 1.1)), Vector3(rr(0.08, 0.25), rr(0.05, 0.16), rr(0.08, 0.25)), ["#c89a5a", "#2fae7a", "#8a8a90", "#e8c64a", "#d8c8a8"][i % 5], [0, 0, 6, 0, 0][i % 5], drop(12, 30, 1.3), rr(0, 3))
	# hlavy obleků na polici
	for y in [1.15, 1.85]:
		box(Vector3(-11.75, y, -12), Vector3(0.45, 0.05, 6.4), "#6a4a2c", 2, {"d": rr(22, 34), "hinge": Vector3(-11.75, y, -15.2), "yaw": 0.0, "ang": 0.18, "w": 0.6})
		for i in 6:
			var c = Vector3(-11.72, y + 0.2, -14.6 + i * 1.05)
			var F = drop(12, 30, 1.6, 0.3)
			var col = ["#a87a4a", "#e8c64a", "#6a4a30", "#d8c8b0", "#8a9a50", "#c08a5a"][(i + int(y * 2)) % 6]
			box(c, Vector3(0.32, 0.34, 0.36), col, 0, F)
			box(c + Vector3(0.18, -0.07, 0), Vector3(0.08, 0.14, 0.2), Color(col).lightened(0.3), 0, F)
			for s in [-1, 1]:
				box(c + Vector3(0.02, 0.24, s * 0.12), Vector3(0.08, 0.16 if i % 2 else 0.34, 0.1), Color(col).darkened(0.1), 0, F)
				box(c + Vector3(0.165, 0.06, s * 0.09), Vector3(0.02, 0.07, 0.07), "#101010", 7, F)
	# věšák s kostýmy
	box(Vector3(-6.6, 1.95, -15.5), Vector3(4.2, 0.05, 0.05), "#8a8a90", 6, {"d": 24, "ang": 0.1, "yaw": 0.0, "land": 0.1, "w": 0.4})
	for i in 11:
		box(Vector3(-8.5 + i * 0.37, 1.35, -15.5), Vector3(0.12, 1.1, 0.5), ["#a87a4a", "#5a7a2a", "#e8c64a", "#7a3a5a", "#3a6a8a"][i % 5], 0, drop(5, 18, 1.0))
	for x in [-8.75, -4.5]:
		box(Vector3(x, 1.0, -15.5), Vector3(0.06, 2.0, 0.06), "#8a8a90", 6, {"d": rr(26, 34), "hinge": Vector3(x, 0, -15.5), "yaw": 0.0, "ang": 1.3})
	sign3(get_node("Room_WORK"), "COSTUME WORKSHOP", Vector3(-8.5, 2.65, -8.14), PI, "#ffe0a0", 0.0028)
	crate(Vector3(-3.6, 0, -9.0), 0.8, 0.2)
	crate(Vector3(-4.6, 0, -8.7), 0.65, -0.15)

# ---------------------------------------------------------------- plameny
var _fm: ShaderMaterial
func _flames(node: Node3D, x0: float, x1: float, z0: float, z1: float) -> void:
	if _fm == null:
		_fm = ShaderMaterial.new()
		_fm.shader = Shader.new()
		_fm.shader.code = """shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fire = -1.0; uniform float drop = 0.0; uniform vec4 clear = vec4(0.0, -99.0, 0.0, 0.0); uniform sampler2D noise_tex : repeat_enable, filter_linear; varying float k; varying float sd;
void vertex(){ float t = fire - CUSTOM0.w; k = fire < 0.0 ? 0.0 : smoothstep(0.0, 5.0, t) * (1.0 - 0.75 * smoothstep(CUSTOM1.x, CUSTOM1.x + 14.0, t)); sd = CUSTOM1.y; k *= smoothstep(clear.w, clear.w + 0.6, distance(CUSTOM0.xz, clear.xz));
	vec3 c = CUSTOM0.xyz; c.y *= 1.0 - 0.93 * drop * drop; vec3 r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)); vec2 q = UV - vec2(0.5, 1.0); float s = CUSTOM1.z * k;
	VERTEX = c + r * q.x * s * 0.85 + vec3(0.0, -q.y * s * (1.35 + 0.2 * sin(TIME * 7.0 + sd * 30.0)), 0.0); if (k < 0.01) VERTEX = vec3(0.0, -50.0, 0.0); }
void fragment(){ vec2 q = UV; float y = 1.0 - q.y; float n = texture(noise_tex, vec2(q.x * 0.55 + sd * 7.0, q.y * 0.42 + TIME * 0.62 + sd * 3.0)).r; float n2 = texture(noise_tex, vec2(q.x * 1.3 - sd, q.y * 0.9 + TIME * 1.15)).r;
	float w = abs(q.x - 0.5 + (n - 0.5) * 0.55 * y) * 2.0; w += 9.0 * pow(max(0.0, 0.24 - y), 2.0) + 0.12; float f = (1.0 - w) * 1.35 - y * 1.05 + (n - 0.5) * 1.1 + (n2 - 0.5) * 0.7; f *= smoothstep(1.0, 0.8, w) * smoothstep(0.0, 0.16, y) * smoothstep(1.0, 0.75, y);
	float a = smoothstep(0.02, 0.45, f); vec3 c = mix(vec3(0.75, 0.10, 0.01), vec3(1.0, 0.42, 0.06), smoothstep(0.05, 0.4, f)); c = mix(c, vec3(1.0, 0.74, 0.30), smoothstep(0.5, 1.0, f)); ALBEDO = c * a * (0.62 - 0.22 * smoothstep(0.35, 0.0, y)); ALPHA = 1.0; }"""
		_fm.set_shader_parameter("noise_tex", mat.get_shader_parameter("noise_tex"))
	_new()
	var spots = []
	var x = x0 + 0.5
	while x < x1:
		spots.append(Vector3(x, 0, z0 + 0.3))
		spots.append(Vector3(x, 0, z1 - 0.3))
		x += rr(0.7, 1.3)
	var z = z0 + 0.8
	while z < z1 - 0.5:
		spots.append(Vector3(x0 + 0.3, 0, z))
		spots.append(Vector3(x1 - 0.3, 0, z))
		z += rr(0.7, 1.3)
	for i in int((x1 - x0) * (z1 - z0) / 5.0):
		spots.append(Vector3(rr(x0 + 0.6, x1 - 0.6), 0, rr(z0 + 0.6, z1 - 0.6)))
	for i in int((x1 - x0) * (z1 - z0) / 5.0):       # hoří i strop
		spots.append(Vector3(rr(x0 + 0.4, x1 - 0.4), 3.15, rr(z0 + 0.4, z1 - 0.4)))
	for p in spots:
		if rng.randf() < 0.12:
			continue
		var s = _b.v.size()
		var A = [p.x, p.y, p.z, ignite_at(p) + rr(0, 5)]
		var B = [rr(20, 70), rng.randf(), rr(0.8, 1.9) * (0.7 if p.y > 1 else 1.0), 0]
		for u in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
			_b.v.append(p + Vector3(0, 0.5, 0))
			_b.n.append(Vector3.UP)
			_b.c.append(Color.WHITE)
			_b.u.append(u)
			_b.u2.append(u)
			_b.a.append_array(A)
			_b.b.append_array(B)
			_b.d.append_array([0, 0, 0, 0])
		_b.i.append_array([s, s + 1, s + 2, s, s + 2, s + 3])
	_flush(node, "Plameny")
	var mi = node.get_node("Plameny")
	mi.material_override = _fm
	mi.extra_cull_margin = 60.0
	mi.visible = false
	var l = OmniLight3D.new()
	l.light_color = Color("#ff7a2a")
	l.omni_range = maxf(x1 - x0, z1 - z0) * 0.75 + 2.0
	l.light_energy = 0
	l.position = Vector3((x0 + x1) / 2, 1.5, (z0 + z1) / 2)
	node.add_child(l)
	flames.append([ignite_at(Vector3(clampf(origin.x, x0, x1), 1, clampf(origin.z, z0, z1))), mi, l])

# ---------------------------------------------------------------- průběh požáru
func start_fire(at := 0.0) -> void:
	fire = at
	ev_i = 0
	while ev_i < events.size() and events[ev_i][0] < fire:
		ev_i += 1
	_apply()
func reset() -> void:
	fire = -1.0
	ev_i = 0
	_apply()
func tick(dt: float) -> void:
	_t += dt
	if fire >= 0.0:
		fire += dt
		while ev_i < events.size() and events[ev_i][0] <= fire:
			impact.emit(events[ev_i][1], events[ev_i][2])
			ev_i += 1
	_apply()
func _apply() -> void:
	mat.set_shader_parameter("fire", fire)
	_fm.set_shader_parameter("fire", fire)
	for l in lights:
		var on = fire < 0.0 or fire < l[3]
		var fl = 1.0
		if l[2] and fmod(_t * 1.7 + l[3], 5.0) < 0.35 or fire >= 0.0 and on and l[3] - fire < 4.0:
			fl = 0.25 + 0.75 * randf()
		l[0].light_energy = l[1] * fl if on else 0.0
	for s in signs:
		s[0].modulate = s[2] if fire < s[1] else Color(0, 0, 0, clampf(1.0 - (fire - s[1]) / 4.0, 0, 1))
	for f in flames:
		var on = fire >= 0.0 and fire > f[0]
		f[1].visible = on
		f[2].light_energy = (4.2 + sin(_t * 13.0 + f[0]) * 0.4 + randf() * 0.5) * smoothstep(f[0], f[0] + 6.0, fire) * (1.0 - 0.45 * smoothstep(f[0] + 35.0, f[0] + 70.0, fire)) if on else 0.0
## při zřícení spadnou plameny ze stropu do sutin
func flames_drop(k: float) -> void:
	_fm.set_shader_parameter("drop", k)
