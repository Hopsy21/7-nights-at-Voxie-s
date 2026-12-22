extends RefCounted
## --trailer: trailer pro 7 Night's at Voxie's 1 (nahrává se přes --write-movie)
static func wait(g, s: float) -> void:
	await g.get_tree().create_timer(s).timeout

static func card(g, text: String, dur: float, sub := "", black := true, logo := false) -> void:
	g.tcard = {"text": text, "sub": sub, "t": 0.0, "dur": dur, "black": black, "logo": logo}
	await wait(g, dur)

static func run(g) -> void:
	g.st_set("vhs_on", true)
	g.scene_ = "trailer"
	g.audio.start_menu_song()
	await card(g, "JUNE 14, 1997", 3.0, "Voxie's Fun Factory · Route 12")
	# pódium – tančí
	g.menu_spots()
	await wait(g, 4.5)
	await card(g, "THE PARTY NEVER ENDED", 2.6, "", false)
	g.stare_t = {"V": 0.3, "C": 0.6, "S": 0.9}
	await wait(g, 3.2)
	g.audio.stop_menu_song()
	await card(g, "YOU'RE THE NEW NIGHT GUARD", 2.8)
	# kancelář
	g.new_game(1)
	g.scene_ = "play"
	await wait(g, 1.0)
	g.G.look = 0.0
	g.look_target = 0.9
	await wait(g, 1.6)
	g.set_light("L")
	await wait(g, 1.0)
	g.set_light(null)
	g.look_target = -0.9
	await wait(g, 1.6)
	g.look_target = 0.0
	await wait(g, 0.8)
	g.toggle_cams()
	for c in ["1A", "1B", "7", "3", "2", "8"]:
		await wait(g, 1.1)
		g.select_cam(c)
	await wait(g, 1.2)
	g.toggle_cams()
	await card(g, "THEY STILL REMEMBER YOU", 2.6)
	# noc 4 – Squirm sleduje
	g.new_game(4)
	g.scene_ = "play"
	await wait(g, 0.5)
	if not g.roam.on:
		g.toggle_roam()
	g.roam.pos = Vector3(-12.0, 1.6, -0.9)
	g.roam.yaw = atan2(-(g.SQ_N4.x + 12.0), -(g.SQ_N4.z + 0.9))
	g.roam.pitch = -0.1
	await wait(g, 3.0)
	# denní minihra
	g.hud.start_mini(2)
	await wait(g, 0.5)
	g.hud.M.hold = {"dir": 1}
	await wait(g, 3.0)
	g.hud.M.hold = null
	await card(g, "SURVIVE 7 NIGHTS", 2.4)
	for who in ["vox", "coc"]:
		g.new_game(2)
		g.scene_ = "play"
		await wait(g, 0.5)
		g.jumpscare(g.G[who])
		await wait(g, 2.2)
	g.scene_ = "trailer"
	g.menu_spots()
	g.audio.start_menu_song()
	await card(g, "", 5.5, "COMING SOON", false, true)
	g.get_tree().quit()
