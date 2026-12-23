extends RefCounted
## Noční můry 4. hry: modely z tools/nightmare_generator.py a tools/dark_nighttime_generator.py
static func _load(path: String, nm: String) -> Node3D:
	var g: Node3D = load(path).instantiate()
	g.name = nm
	return g
static func make_voxie() -> Node3D:
	return _load("res://models/nightmare_voxie.glb", "NightmareVoxie")
static func make_bunny() -> Node3D:
	return _load("res://models/nightmare_hollow_bunny.glb", "NightmareHollowBunny")
static func make_dark() -> Node3D:
	return _load("res://models/dark_nighttime.glb", "DarkNighttime")
static func make_rewind() -> Node3D:
	return _load("res://models/dj_rewind.glb", "DJRewind")
## [uzly, výchozí natočení]
static func parts(n: Node3D) -> Array:
	var p := {}
	var b := {}
	for q in n.find_children("*", "Node3D", true, false):
		if not p.has(String(q.name)):
			p[String(q.name)] = q
			b[String(q.name)] = q.rotation
	return [p, b]
