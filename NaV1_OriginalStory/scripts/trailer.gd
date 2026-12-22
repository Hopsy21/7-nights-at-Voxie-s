extends RefCounted
## --trailer: 2min trailer pro 7 Nights at Voxie's #1 (hudba se přidá ffmpegem: audio/powerout_song.ogg)
static func wait(g, s: float) -> void:
	await g.get_tree().create_timer(s).timeout

static func card(g, text: String, dur: float, sub := "", black := true, logo := false) -> void:
	g.tcard = {"text": text, "sub": sub, "t": 0.0, "dur": dur, "black": black, "logo": logo}
	await wait(g, dur)

static func play_mini(g, n: int, dur: float) -> void:
	g.hud.start_mini(n)
	g.audio.stop_chip()
	await wait(g, 0.6)
	g.hud.M.hold = {"dir": 1}
	await wait(g, dur)
	g.hud.M.hold = null

static func office(g, night: int) -> void:
	g.new_game(night)
	g.scene_ = "play"

static func run(g) -> void:
	AudioServer.set_bus_volume_db(0, -14.0)
	g.st_set("vhs_on", true)
	g.scene_ = "trailer"
	await card(g, "JUNE 14, 1997", 4.0, "Voxie's Fun Factory · Route 12")
	await card(g, "THE STAR OF THE SHOW NEVER LEFT THE STAGE", 3.5)
	g.menu_spots()
	await wait(g, 6.0)
	await card(g, "THE PARTY NEVER ENDED", 3.0, "", false)
	g.stare_t = {"V": 0.3, "C": 0.6, "S": 0.9}
	await wait(g, 4.0)
	await card(g, "YEARS LATER…", 2.5)
	await card(g, "YOU'RE THE NEW NIGHT GUARD", 3.0)
	office(g, 1)
	await wait(g, 1.0)
	g.look_target = 0.9
	await wait(g, 2.0)
	g.set_light("L")
	await wait(g, 1.2)
	g.set_light(null)
	g.look_target = -0.9
	await wait(g, 2.0)
	g.set_light("R")
	await wait(g, 1.0)
	g.set_light(null)
	g.look_target = 0.0
	await wait(g, 1.0)
	g.toggle_cams()
	for c in ["1A", "1B", "7", "6", "3", "2", "4", "8", "9"]:
		await wait(g, 1.3)
		g.select_cam(c)
	await wait(g, 1.3)
	g.toggle_cams()
	await wait(g, 0.8)
	g.toggle_pc()
	await wait(g, 3.0)
	g.toggle_pc()
	await card(g, "EVERY DAY, A MEMORY", 2.8)
	await play_mini(g, 2, 4.0)
	await play_mini(g, 3, 4.0)
	await play_mini(g, 5, 4.0)
	await card(g, "THEY STILL REMEMBER YOU", 3.0)
	g.scene_ = "extras"
	g.hud.EX.page = "chars"
	for i in 3:
		g.hud.EX.idx = i
		await wait(g, 3.0)
	await card(g, "SOMEONE IS STILL INSIDE", 3.0)
	office(g, 6)
	await wait(g, 0.5)
	g.toggle_cams()
	g.select_cam("1A")
	await wait(g, 2.0)
	g.select_cam("8")
	await wait(g, 2.0)
	g.toggle_cams()
	await card(g, "SOMETHING CRAWLS IN THE VENTS", 2.8)
	g.CUSTOM.o = 40
	office(g, 6)
	g.G.t = 60.0
	await wait(g, 0.3)
	g.ov_walk_to(g.OV_VENT_PARTS, "vp")
	g.toggle_cams()
	g.select_cam("4")
	await wait(g, 2.8)
	g.G.ov.pos = "v2"
	g.G.ov.path = []
	await wait(g, 1.6)
	g.toggle_cams()
	g.G.ov.pos = "grate"
	g.G.ov.side = "V"
	g.G.ov.p = g.OV_GRATE
	g.look_target = 0.0
	await wait(g, 2.4)
	g.toggle_vent()
	await wait(g, 1.4)
	await card(g, "CUSTOMIZE YOUR NIGHTMARE", 2.5)
	g.CUSTOM.o = 10
	g.scene_ = "custom"
	await wait(g, 3.5)
	await card(g, "SURVIVE 7 NIGHTS", 3.0)
	for who in ["vox", "coc"]:
		office(g, 2)
		await wait(g, 0.5)
		g.jumpscare(g.G[who])
		await wait(g, 2.4)
	office(g, 7)
	await wait(g, 0.5)
	g.jumpscare(g.G.ov)
	await wait(g, 2.4)
	await card(g, "", 2.0)
	g.scene_ = "trailer"
	g.menu_spots()
	await card(g, "7 NIGHTS AT VOXIE'S #1", 6.0, "OUT NOW", false, true)
	g.get_tree().quit()
