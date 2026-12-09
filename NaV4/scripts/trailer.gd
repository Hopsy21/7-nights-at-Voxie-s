extends RefCounted
## --trailer: automatická ukázka hraní pro trailer (nahrává se přes --write-movie)
static func wait(g, s: float) -> void:
	await g.get_tree().create_timer(s).timeout
static func come(g, who: String, side: String, open: float) -> void:
	var E = g.G[who]
	E.side = side
	E.stage = 2
	E.open = open
	E.lit = 0.0
	E.flinch = 0.0
	E.t = 0.0
static func run(g) -> void:
	if "--lore" in OS.get_cmdline_user_args():
		await lore(g)
		return
	await wait(g, 0.3)
	g.new_night(5)
	g.begin_play()
	g.Q.clear()
	g.line = null
	g.G.vox.t = 1e9
	g.G.bun.t = 1e9
	g.G.view = "closet"
	await wait(g, 1.5)
	g.G.flash = 0.3
	g.audio.sfx("thunder", 0.8, 0.0)
	# Voxie u levých dveří
	come(g, "vox", "left", 0.45)
	g.turn(-1)
	await wait(g, 1.8)
	g.G.light = true
	await wait(g, 1.6)
	g.G.light = false
	await wait(g, 0.6)
	# Hollow Bunny ve skříni
	come(g, "bun", "closet", 0.5)
	g.turn(1)
	await wait(g, 1.8)
	g.G.light = true
	await wait(g, 1.8)
	g.G.light = false
	# zadní pokoj a pak pravé dveře – Voxie otevírá a skočí
	g.turn(1)
	await wait(g, 1.2)
	g.G.flash = 0.3
	g.audio.sfx("thunder", 0.8, 0.0)
	come(g, "vox", "right", 0.75)
	await wait(g, 2.8)
	g.jumpscare("vox")
	await wait(g, 2.6)
	g.get_tree().quit()

static func lore(g) -> void:
	await wait(g, 0.5)
	g.start_d4(true)
	await wait(g, 9.0)
	g.start_d7(true)
	await wait(g, 9.0)
	for k in ["show", "hide", "pit", "shutdown"]:
		g.start_mini(k, true)
		await wait(g, 3.5)
	g.start_build(true)
	await wait(g, 6.0)
	g.get_tree().quit()
