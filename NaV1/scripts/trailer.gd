extends RefCounted
## --trailer: minihry a jumpscary pro trailer (nahrává se přes --write-movie)
static func wait(g, s: float) -> void:
	await g.get_tree().create_timer(s).timeout
static func run(g) -> void:
	await wait(g, 0.5)
	for n in [2, 3, 4, 5]:
		g.hud.start_mini(n)
		await wait(g, 0.6)
		g.hud.M.hold = {"dir": 1}
		await wait(g, 3.4)
		g.hud.M.hold = null
	for who in ["vox", "coc"]:
		g.new_game(2)
		g.scene_ = "play"
		await wait(g, 0.6)
		g.jumpscare(g.G[who])
		await wait(g, 2.8)
	g.get_tree().quit()
