extends RefCounted
## --trailer: minihry a jumpscary pro trailer
static func wait(g, s: float) -> void:
	await g.get_tree().create_timer(s).timeout
static func run(g) -> void:
	await wait(g, 1.0)
	for n in [1, 2, 3, 4, 5, 6, 7]:
		g.hud.start_mini(n)
		await wait(g, 2.4)
	for who in ["V", "C"]:
		g.new_game(3)
		g.begin_play()
		await wait(g, 0.8)
		g.jumpscare(who)
		await wait(g, 2.8)
	g.get_tree().quit()
