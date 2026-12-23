extends SceneTree
## Předpočítá trasy zajíce mezi místnostmi (data/cesty.json), aby nikdy nechodil zdí ani nábytkem.
## godot --headless --path . -s tools/cesty.gd
const X0 := -26.0
const Z0 := -23.0
const C := 0.15
func _initialize(): go()
func go():
	var g = load("res://main.tscn").instantiate(); root.add_child(g)
	for i in 4: await process_frame
	g.new_night(2)
	var W := int(47.0 / C); var H := int(34.0 / C)
	var a := AStarGrid2D.new(); a.region = Rect2i(0, 0, W, H); a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; a.update()
	var free := {}
	for i in W: for j in H:
		if g.sys.walkable(X0 + i * C, Z0 + j * C, true): free[Vector2i(i, j)] = true
		else: a.set_point_solid(Vector2i(i, j))
	for p in free:      # dál od překážek je to levnější
		var near := 0
		for q in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:
			if not free.has(p + q): near += 1
		a.set_point_weight_scale(p, 1.0 + near * 1.5)
	var cell = func(v: Vector3) -> Vector2i:
		var c := Vector2i(roundi((v.x - X0) / C), roundi((v.z - Z0) / C)); var b := c; var bd := 1e9
		if free.has(c): return c
		for p in free:
			var d := Vector2(p - c).length()
			if d < bd: bd = d; b = p
		return b
	var clear = func(p: Vector2i, q: Vector2i) -> bool:
		var n := int(Vector2(q - p).length() * 2) + 1
		for i in n + 1:
			var m := Vector2(p).lerp(Vector2(q), i / float(n)); var r := Vector2i(roundi(m.x), roundi(m.y))
			for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not free.has(r + o): return false
		return true
	var out := {}; var nodes := {}
	for n in g.NODES:
		if not n in ["VENT", "VENTDOOR"]:
			var c: Vector2i = cell.call(g.NODES[n]); nodes[n] = [snappedf(X0 + c.x * C, 0.01), snappedf(Z0 + c.y * C, 0.01)]
			if Vector2(nodes[n][0] - g.NODES[n].x, nodes[n][1] - g.NODES[n].z).length() > 0.25: print("posun uzlu ", n, " ", g.NODES[n], " -> ", nodes[n])
	for s in g.LINKS: for t in g.LINKS[s]:
		if "VENT" in s or "VENT" in t or out.has(t + "-" + s): continue
		var path: Array = Array(a.get_id_path(cell.call(g.NODES[s]), cell.call(g.NODES[t])))
		if path.is_empty(): print("NENI CESTA ", s, "-", t); continue
		var r := [path[0]]; var i := 0
		while i < path.size() - 1:
			var k := path.size() - 1
			while k > i + 1 and not clear.call(path[i], path[k]): k -= 1
			r.append(path[k]); i = k
		out[s + "-" + t] = r.slice(1, -1).map(func(p): return [snappedf(X0 + p.x * C, 0.01), snappedf(Z0 + p.y * C, 0.01)])
	var fa := FileAccess.open("res://data/cesty.json", FileAccess.WRITE); fa.store_string(JSON.stringify({"via": out, "nodes": nodes})); fa.close()
	print("hotovo ", out.size()); quit()
