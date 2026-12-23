extends "res://scripts/budova.gd"
## Herna Voxie's z první hry (mapa 1): Main Hall s pódiem, arkáda, chodba, Parts & Service a kuchyň. Shoří ve vzpomínce před 1. nocí.
const PLAN := {
	"weak": [], "cams": {},
	"style": {"HAL1": ["#4a1a66", "#24103a", "#7a5a9a"], "ARC1": ["#241c66", "#120e34", "#5a4a9e"], "COR": ["#6a2c88", "#30143e", "#d8d8d0"], "PNS": ["#4a4a54", "#2a2a30", "#5a5a62"], "KIT": ["#7a3c22", "#341810", "#d8ccb8"]},
	"rooms": {
		"HAL1": {"x0": -9, "x1": 9, "z0": -28.5, "z1": -8.5, "h": 4.6, "doors": {"s": [[-1.2, 1.2]]}},
		"ARC1": {"x0": 10, "x1": 26, "z0": -18.5, "z1": -8.5, "h": 3.2, "doors": {"s": [[19.2, 20.8]]}},
		"COR": {"x0": -20, "x1": 24, "z0": -8.5, "z1": -5.5, "h": 3.2, "doors": {"n": [[-1.2, 1.2], [19.2, 20.8]], "s": [[-14.8, -13.2], [14.2, 15.8]]}},
		"PNS": {"x0": -20, "x1": -8, "z0": -5.5, "z1": 2.5, "h": 3.2, "doors": {"n": [[-14.8, -13.2]]}},
		"KIT": {"x0": 8, "x1": 22, "z0": -5.5, "z1": 4.5, "h": 3.2, "doors": {"n": [[14.2, 15.8]]}},
	},
}
func build() -> Node3D:
	make(PLAN, Vector3(-13.6, 0, -1.2), 1.0)
	name = "Voxies1"
	return self
func table(c: Vector3, cloth: String) -> void:
	box(c + Vector3(0, 0.74, 0), Vector3(2.4, 0.06, 0.95), cloth, 2)
	box(c + Vector3(0, 0.36, 0), Vector3(0.12, 0.7, 0.5), "#3a3a40", 6)
	for i in 4:
		var p = c + Vector3(-0.9 + i * 0.6, 0, 0)
		chair(p + Vector3(0, 0, 0.75), PI, "#c02a7a")
		chair(p + Vector3(0, 0, -0.75), 0, "#2a9ac0")
		cyl(p + Vector3(0, 0.78, rr(-0.2, 0.2)), 0.12, 0.015, "#f0f0f0")
		var F = drop(14, 30, 1.4)
		cyl(p + Vector3(0, 0.88, 0.32), 0.07, 0.2, ["#ff3aa0", "#ffd040", "#3ad0ff"][i % 3], 0, F, 7)
func _x_HAL1(x0, x1, z0, z1, H) -> void:
	# pódium, opona, stoly s party čepičkami, vlaječky a reflektory
	prop_d = 40.0
	for i in 6:
		box(Vector3(-7.5 + i * 3.0, 0.42, -25.0), Vector3(2.98, 0.84, 6.6), "#5a3018", 2)
	prop_d = 0.0
	box(Vector3(0, 0.88, -21.72), Vector3(17.6, 0.1, 0.12), "#ffcf4a", 0, drop(16, 30, 1.0), 0.0, 0.9)
	for i in 34:
		var x = -8.7 + i * 0.527
		var l = 3.4 if absf(x) > 5.2 else 0.9
		box(Vector3(x, H - 0.1 - l / 2, -21.9 + 0.09 * (i % 2)), Vector3(0.54, l, 0.09), "#a81840" if i % 2 else "#7c1030", 0, drop(6, 18, 0.6))
	for i in 24:
		box(Vector3(-8.6 + i * 0.75, 2.6, -28.3), Vector3(0.7, 3.4, 0.05), "#3a1a66" if i % 2 else "#4a2482", 0, drop(8, 20, 0.6))
	for i in 9:
		var a = -4.0 + i
		box(Vector3(a, 3.1 + 0.5 * cos(a * 0.35), -28.2), Vector3(0.24, 0.24, 0.06), "#ffd040", 7, drop(10, 22), 0.7, 1.2)
	sign3(get_node("Room_HAL1"), "VOXIE'S", Vector3(0, 3.5, -28.1), 0, "#ff4ab0", 0.0075, 1.6)
	for i in 6:
		table(Vector3(-5.2 + (i % 2) * 10.4 if i < 4 else -5.2 + (i - 4) * 10.4, 0, [-19.2, -19.2, -15.8, -15.8, -12.2, -12.2][i]), "#7a2a9a" if i % 2 else "#2a6a9a")
	for k in 5:
		for i in 17:
			var t = (i + 0.5) / 17.0
			var p = Vector3(lerpf(-8.8, 8.8, t), H - 0.25 - sin(t * PI) * 0.7, -20.4 + k * 2.6)
			slab([p + Vector3(-0.2, 0, 0), p + Vector3(0, -0.38, 0), p + Vector3(0.2, 0, 0)], Vector3(0, 0, 1), 0.008, Color(["#ff3a8a", "#3ad0c0", "#ffd040", "#a05aff"][(i + k) % 4]), 0, [Vector2(0, 0), Vector2(0.2, 0.3), Vector2(0.4, 0)], drop(3, 9, 1.2))
	for i in 8:
		var s = -1 if i < 4 else 1
		frame(Vector3(s * 8.88, 1.9, -19.5 + (i % 4) * 2.8), Vector3(-s, 0, 0), 0.9, 1.15, ["#8a4a20", "#c05a9a", "#4a8ac0", "#c0a030"][i % 4])
	var sp = SpotLight3D.new()
	sp.position = Vector3(0, 4.3, -17.5)
	sp.light_color = Color("#ffd0f0")
	sp.light_energy = 5
	sp.spot_range = 14
	sp.spot_angle = 48
	get_node("Room_HAL1").add_child(sp)
	sp.look_at_from_position(sp.position, Vector3(0, 1.6, -25.0))
func _x_ARC1(x0, x1, z0, z1, H) -> void:
	var c = [["#8a1a3a", "#ff5a8a"], ["#1a3a8a", "#5ac0ff"], ["#6a1a8a", "#d05aff"], ["#1a6a4a", "#5affa0"], ["#8a5a10", "#ffd050"]]
	for i in 9:
		var q = c[i % 5]
		arcade(Vector3(11.4 + i * 1.65, 0, -17.9), 0, q[0], q[1])
	for i in 5:
		var q = c[(i + 2) % 5]
		arcade(Vector3(12.4 + i * 1.5, 0, -13.4), 0, q[0], q[1])
		arcade(Vector3(12.4 + i * 1.5, 0, -12.6), PI, c[(i + 3) % 5][0], c[(i + 3) % 5][1])
	sign3(get_node("Room_ARC1"), "ARCADE 1997", Vector3(18, 2.75, -18.3), 0, "#5ae0ff", 0.006, 1.4)
	for i in 4:
		crate(Vector3(24.8, 0, -16.8 + i * 1.7), rr(0.5, 0.8), rr(-0.2, 0.2))
func _x_COR(x0, x1, z0, z1, H) -> void:
	for i in 9:
		var x = -18 + i * 4.6
		frame(Vector3(x, 1.75, -5.62), Vector3(0, 0, -1), 0.7, 0.9, ["#8a4a20", "#c05a9a", "#4a8ac0", "#c0a030"][i % 4])
	for i in 5:
		frame(Vector3(-17 + i * 3.1, 1.75, -8.38), Vector3(0, 0, 1), 0.7, 0.9, ["#a03a5a", "#3a7a9a", "#8a7a2a"][i % 3])
	sign3(get_node("Room_COR"), "PARTS & SERVICE", Vector3(-14, 2.6, -5.62), PI, "#ffd050", 0.0032)
	sign3(get_node("Room_COR"), "MAIN HALL", Vector3(0, 2.6, -8.38), 0, "#ff6ac0", 0.0036)
func _x_PNS(x0, x1, z0, z1, H) -> void:
	# regály s díly, pracovní stůl, hlavy a ruce animatroniků, bedny
	for k in 3:
		var c = Vector3(-18.6 + k * 3.3, 0, 2.05)
		for y in [0.3, 1.0, 1.7]:
			box(c + Vector3(0, y, 0), Vector3(2.6, 0.05, 0.6), "#6a6a72", 6)
			for i in 5:
				var p = c + Vector3(-1.05 + i * 0.5, y + 0.17, rr(-0.1, 0.1))
				if rng.randf() < 0.45:
					box(p, Vector3(0.3, 0.28, 0.3), ["#7a4a26", "#e6a0c8", "#d8c060", "#5a5a66"][i % 4], 0, drop(12, 30))
					for e in [-1, 1]:
						box(p + Vector3(e * 0.07, 0.03, -0.16), Vector3(0.05, 0.05, 0.02), "#f4f0e0", 0, drop(12, 30))
						box(p + Vector3(e * 0.1, 0.19, 0), Vector3(0.08, 0.12, 0.06), "#5a3a20", 0, drop(12, 30))
				else:
					box(p - Vector3(0, 0.05, 0), Vector3(0.12, 0.12, 0.42), "#8a8a92", 6, drop(12, 30), rr(-0.4, 0.4))
		for s in [-1, 1]:
			box(c + Vector3(s * 1.3, 1.05, 0), Vector3(0.05, 2.1, 0.6), "#4a4a50", 6)
	box(Vector3(-9.0, 0.85, -1.5), Vector3(1.0, 0.08, 3.2), "#6a4a2a", 2)
	for z in [-2.9, -0.1]:
		box(Vector3(-9.0, 0.42, z), Vector3(0.9, 0.82, 0.08), "#4a3420", 2)
	for i in 7:
		box(Vector3(rr(-9.3, -8.7), 0.94, -2.8 + i * 0.42), Vector3(rr(0.08, 0.3), 0.08, rr(0.06, 0.2)), ["#c02020", "#8a8a92", "#d8b040"][i % 3], 6, drop(10, 30), rr(0, 3))
	crate(Vector3(-18.9, 0, -4.4), 0.85, 0.1)
	crate(Vector3(-18.9, 0, -3.3), 0.7, -0.2)
	crate(Vector3(-17.9, 0, -4.7), 0.6, 0.4)
	sign3(get_node("Room_PNS"), "NO OPEN FLAME", Vector3(-19.88, 1.9, -1.0), PI / 2, "#ff5030", 0.004)
func _x_KIT(x0, x1, z0, z1, H) -> void:
	for i in 4:
		box(Vector3(10.2 + i * 1.7, 0.45, 4.0), Vector3(1.65, 0.9, 0.8), "#a8acb4", 6)
	table(Vector3(12, 0, 0), "#a03a2a")
	table(Vector3(18, 0, 0), "#a03a2a")
