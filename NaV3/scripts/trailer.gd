extends RefCounted
## --trailer: automatická ukázka hraní pro trailer (nahrává se přes --write-movie)
static func wait(g, s: float) -> void:
	await g.get_tree().create_timer(s).timeout
static func hare_at(g, n: String) -> void:
	g.G.hare.node = n
	g.G.hare.path = []
	g.hare.position = g.NODES[n]
	g.hare.visible = true
static func look(g, v: float) -> void:
	g.G.lookT = v if v != 0.0 else 0.0001
static func run(g) -> void:
	if "--lore" in OS.get_cmdline_user_args():
		g.start_arrive()
		await wait(g, 14.0)
		g.new_night(1)
		g.start_tour()
		await wait(g, 14.0)
		g.get_tree().quit()
		return
	await wait(g, 0.3)
	g.new_night(5)
	g.begin_play()
	g.G.kroupa = false
	g.kroupa.root.visible = false
	g.Q.clear()
	g.line = null
	g.DEV.freeze = true
	g.DEV.god = true
	hare_at(g, "BACK")
	await wait(g, 2.0)
	# kamery
	g.toggle_mon()
	g.G.app = "cam"
	for c in [["08", "BACK"], ["07", "ARCH"], ["04", "HALL"], ["05", "PIZ"], ["01", "LOBBY"]]:
		g.G.cam = c[0]
		hare_at(g, c[1])
		await wait(g, 1.6)
	g.G.app = "desk"
	g.toggle_mon()
	await wait(g, 0.8)
	# dveře se světlem – zajíc stojí ve dveřích
	hare_at(g, "DOOR")
	look(g, g.LOOK_DOOR)
	await wait(g, 1.2)
	g.G.dl = true
	await wait(g, 2.0)
	g.G.door = true
	g.G.dl = false
	await wait(g, 1.2)
	# větrání
	hare_at(g, "VENTDOOR")
	look(g, g.LOOK_VENT)
	await wait(g, 1.4)
	g.G.vl = true
	await wait(g, 1.8)
	g.G.vl = false
	look(g, 0.0)
	await wait(g, 1.2)
	g.jumpscare()
	await wait(g, 2.6)
	g.get_tree().quit()
