extends RefCounted
## Old Voxie (1979) – rozbitý kostičkový medvěd. Pózy skládané z uzlů modelu (bez kostry):
## "sit" (jak leží v Parts & Service), "walk" (kulhá, táhne pravou nohu, škube hlavou),
## "crawl" (leze ventilací po čtyřech), "stand" (stojí u dveří, cuká), "scare" (jumpscare).
## Ulomené ucho a předloktí v modelu nejsou – zůstávají ležet v Parts & Service.

var root: Node3D
var n := {}
var rest := {}

func setup(scene: PackedScene) -> Node3D:
	root = Node3D.new()
	root.name = "OldVoxieWalker"
	var m: Node3D = scene.instantiate()
	root.add_child(m)
	for lost in ["LostEar", "LostForearm"]:
		var x = m.find_child(lost, true, false)
		if x:
			x.get_parent().remove_child(x)
			x.free()
	for k in ["hips", "chest", "head", "jaw", "armL", "armR", "legL", "legR", "earR", "BowTie", "Tag"]:
		var x = m.find_child(k, true, false)
		if x:
			n[k] = x
			rest[k] = [x.position, x.rotation]
	return root

func _h(i: float) -> float:
	return fposmod(sin(i * 127.1 + 311.7) * 43758.5453, 1.0)

## náhodné trhnutí: vrací -1..1, mění se skokem
func _snap(t: float, rate: float, seed: float) -> float:
	var k := floorf(t * rate)
	var p := _h(k + seed)
	if p < 0.6:
		return 0.0
	return (_h(k * 1.7 + seed + 3.0) * 2.0 - 1.0)

func _sp(k: String, pos, rot: Vector3) -> void:
	if not n.has(k):
		return
	n[k].position = rest[k][0] if pos == null else pos
	n[k].rotation = rot

func pose(mode: String, t: float, amt := 1.0) -> void:
	if n.is_empty():
		return
	if mode == "sit":
		for k in rest:
			n[k].position = rest[k][0]
			n[k].rotation = rest[k][1]
		return
	# glitch: občas na chvilku zamrzne (porouchané servo)
	var tt := t
	if _h(floorf(t * 1.3)) > 0.82:
		tt = floorf(t * 1.3) / 1.3
	var tw := _snap(t, 6.0, 1.0)          # škubnutí hlavou
	var tw2 := _snap(t, 4.0, 9.0)
	match mode:
		"walk", "stand":
			var w := 1.0 if mode == "walk" else 0.0
			var ph := tt * 4.2
			var sL := sin(ph) * 0.5 * w
			var sR := sin(ph + PI * 1.15) * 0.22 * w      # pravá noha se táhne
			_sp("hips", Vector3(0, 0.88 + absf(sin(ph)) * 0.05 * w - 0.04 * (1.0 - w), 0), Vector3(0, sin(ph) * 0.12 * w, 0.1 + sin(ph) * 0.08 * w))
			_sp("legL", Vector3(-0.18, -0.05, -0.02), Vector3(-PI / 2 + sL, 0, 0.04))
			_sp("legR", Vector3(0.18, -0.05, -0.02), Vector3(-PI / 2 + sR + 0.12, 0.25, -0.1))
			_sp("chest", Vector3(0, 0.15, 0.0), Vector3(-0.32 + sin(ph * 2.0) * 0.04 * w + tw2 * 0.08, 0.05 + tw2 * 0.1, -0.12 + sin(ph) * 0.06 * w))
			_sp("armL", null, Vector3(-sL * 0.7 + 0.15, 0, -0.18))
			_sp("armR", null, Vector3(sin(ph * 1.3 + 0.7) * 0.5 * w + sin(t * 1.7) * 0.12, 0.2, 0.35 + absf(sin(ph)) * 0.2))
			_sp("head", null, Vector3(0.25 + tw * 0.35 + sin(t * 0.9) * 0.05, 0.2 + tw2 * 0.5, 0.55 + tw * 0.45))
		"crawl":
			var ph := tt * 3.4
			_sp("hips", Vector3(0, 0.55 + absf(sin(ph)) * 0.03, 0.15), Vector3(0, sin(ph) * 0.08, sin(ph) * 0.12))
			_sp("chest", Vector3(0, 0.1, -0.05), Vector3(-PI / 2 + 0.25, sin(ph) * 0.1, sin(ph + 0.5) * 0.08))
			_sp("legL", Vector3(-0.18, -0.1, 0.0), Vector3(PI + 0.55 + sin(ph) * 0.35, 0, 0))
			_sp("legR", Vector3(0.18, -0.1, 0.0), Vector3(PI + 0.65 + sin(ph + PI) * 0.15, 0.2, 0))   # táhne
			_sp("armL", null, Vector3(PI / 2 + sin(ph + PI) * 0.45, 0, -0.1))
			_sp("armR", null, Vector3(PI / 2 + 0.3 + sin(ph) * 0.2, 0.3, 0.25))          # pahýl bez předloktí
			_sp("head", null, Vector3(1.25 + tw * 0.3, 0.2 + tw2 * 0.45, 0.42 + tw * 0.5))
		"scare":
			var sh := sin(t * 60.0) * 0.06
			_sp("hips", Vector3(0, 1.0, 0), Vector3(0, 0, 0.05))
			_sp("legL", Vector3(-0.18, -0.05, 0), Vector3(-PI / 2, 0, 0))
			_sp("legR", Vector3(0.18, -0.05, 0), Vector3(-PI / 2 + 0.1, 0.2, 0))
			_sp("chest", Vector3(0, 0.15, 0), Vector3(-0.12 + sh, sh, sh))
			_sp("armL", null, Vector3(-1.9 + sh * 3, 0, -0.5))
			_sp("armR", null, Vector3(-1.5 + sh * 3, 0, 0.6))
			_sp("head", null, Vector3(0.35 + sh * 4 + tw * 0.2, sh * 5, 0.3 + sh * 6))
			_sp("jaw", null, Vector3(-0.35 - 0.3 * absf(sin(t * 22.0)), 0, -0.07))
