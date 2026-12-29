extends SceneTree
# čisté záběry pro trailery: -- x <hra> <část>   (render běží jen uvnitř clip(), jména a snímky vypíše MARK)
var g; var n := 0
func w(s: float):
	for i in int(round(s * 24)): await process_frame
func clip(nm: String, dur: float, hud := false):
	g.hud.visible = hud
	RenderingServer.render_loop_enabled = true
	print("MARK %d.%s %d %.2f" % [n, nm, Engine.get_process_frames(), dur]); await w(dur)
	RenderingServer.render_loop_enabled = false
func cuts(nm: String, L: Array, hud := false):     # [[od, délka]…] v čase scény
	var t := 0.0
	for c in L:
		await w(c[0] - t); await clip("%s_%d" % [nm, int(c[0])], c[1], hud); t = c[0] + c[1]
func sc(): return g.scene_ if n == 1 else g.S
func night4():
	g.start_night(5); g.begin_play(); g.G.vox.t = 1e9; g.G.bun.t = 1e9; g.G.dn.t = 1e9; g.Q.clear(); g.line = null
func _initialize():
	var a = OS.get_cmdline_user_args(); n = int(a[1]); var part = a[2]
	g = load("res://main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 400:
		await process_frame
		if sc() in ["menu", "warning"]: break
	g.to_menu(); await w(1.5)
	match [n, part]:
		[1, "a"]:
			await clip("menu", 5.0); await clip("menuh", 2.0, true)
			g.new_game(5); g.scene_ = "play"; g.scene_t = 0.0; g.G.call.on = false; await w(.5); await clip("office", 2.0, true)
			for k in ["vox", "coc"]:
				var A = g.G[k]; A.pos = g.D(A).door; g.set_spot(g.D(A).ch, A.pos); g.look_target = .9 if k == "vox" else -.9; await w(1.2)
				await clip("dark" + k, .7, true); g.set_light("L" if k == "vox" else "R"); await clip("light" + k, 1.6, true); g.set_light(null)
			g.new_game(5); g.scene_ = "play"; g.G.call.on = false; await w(.3); g.toggle_cams(); await w(.8)
			for c in ["1A", "3", "7", "4"]: g.select_cam(c); await w(.3); await clip("cam" + c, 1.2, true)
			for q in ["vox", "coc", "sq"]:
				g.new_game(5); g.scene_ = "play"; await w(.4); g.jumpscare(g.G[q]); await clip("scare" + q, 1.3)
			g.to_menu(); g.scene_ = "custom"; await w(.4); await clip("custom", 2.0, true); g.to_menu()
			for i in [2, 3]:
				g.hud.start_mini(i); g.hud.M.extras = true; await w(1.2); g.hud.M.hold = {"dir": 1}; await clip("mini%d" % i, 4.5, true); g.to_menu()
		[2, "a"]:
			await clip("menu", 5.0); await clip("menuh", 2.0, true)
			g.replay("home"); await cuts("home", [[2.5, 2.5], [17.5, 3.0]], true); await cuts("homew", [[2.0, 1.5], [8.0, 3.5]]); g.back_to_extras()
			g.replay("drive"); await cuts("drive", [[4.0, 4.0]]); g.back_to_extras()
			g.replay("stage"); await cuts("stage", [[4.0, 10.0], [17.0, 3.0]]); g.back_to_extras()
			g.new_game(4); g.begin_play(); await w(.6); g.toggle_mon(); await w(1.0)
			for c in ["2", "3", "9"]: g.G.cam = c; await w(.4); await clip("cam" + c, 1.4, true)
			g.toggle_mon(); await w(.4); g.DEV.god = true; g.leave_desk(); await w(1.0); await clip("roam", 2.5, true)
		[2, "b"]:
			g.replay("prison"); await cuts("prison", [[8.0, 2.5], [20.0, 1.8], [28.5, 5.0], [36.5, 13.0], [51.0, 5.0]]); g.back_to_extras()
			g.replay("cop"); await cuts("cop", [[11.5, 4.0], [18.5, 5.0]]); g.back_to_extras()
			g.new_game(4); g.begin_play(); await w(.6); g.DEV.god = true; g.leave_desk(); await w(.5); g.G.can = true; g.start_burn(); await cuts("burn", [[3.0, 6.5], [13.0, 5.0]])
			g.DEV.god = false
			for q in ["V", "S"]:
				g.new_game(4); g.begin_play(); await w(.6); g.jumpscare(q); await clip("scare" + q, 1.4)
		[3, "a"]:
			await clip("menu", 5.0); await clip("menuh", 2.0, true)
			g.start_extras(); g.play_scene("1"); await cuts("s1", [[4.0, 3.0], [14.5, 4.5], [20.5, 8.0]]); g.to_menu()
			g.start_extras(); g.play_scene("3"); await cuts("s3", [[5.0, 2.5], [13.0, 3.0], [45.0, 3.0], [75.0, 3.0]]); g.to_menu()
		[3, "b"]:
			g.start_extras(); g.play_scene("4"); await cuts("s4", [[3.0, 2.0], [16.5, 11.5], [32.0, 5.0], [41.0, 9.0]]); g.to_menu()
			g.start_arrive(); await cuts("arrive", [[2.0, 8.0]]); g.new_night(1); g.start_tour(); await cuts("tour", [[3.0, 3.0], [11.5, 2.5], [24.5, 3.5], [36.5, 5.0]])
			g.new_night(5); g.begin_play(); g.G.kroupa = false; g.kroupa.root.visible = false; g.Q.clear(); g.line = null; g.DEV.freeze = true; g.DEV.god = true
			g.toggle_mon(); g.G.app = "cam"
			for c in [["05", "PIZ"], ["04", "HALL"], ["08", "BACK"]]:
				g.G.cam = c[0]; g.G.hare.node = c[1]; g.G.hare.path = []; g.hare.position = g.NODES[c[1]]; g.hare.visible = true; await w(.6); await clip("cam" + c[0], 1.4, true)
			g.G.app = "desk"; g.toggle_mon(); await w(.8)
			g.G.hare.node = "DOOR"; g.G.hare.path = []; g.hare.position = g.NODES.DOOR; g.hare.visible = true; g.G.lookT = g.LOOK_DOOR; await w(1.4); await clip("doord", .6, true); g.G.dl = true; await clip("door", 1.6, true); g.G.dl = false
			g.DEV.god = false; g.jumpscare(); await clip("scare", 2.0)
		[3, "c"]:
			g.start_extras(); g.play_scene("end"); await cuts("end", [[4.0, 6.0], [13.0, 5.0], [25.0, 4.0], [34.0, 3.0], [43.0, 6.0], [67.0, 9.0], [81.0, 6.0], [88.0, 3.0]])
		[4, "a"]:
			await clip("menu", 5.0); await clip("menuh", 2.0, true)
			for v in [["door", "vox"], ["window", "vox"], ["closet", "bun"]]:
				night4(); g.G.view = v[0]; g.G.yaw = g.VIEWS[v[0]]; await w(.6)
				var E = g.G[v[1]]; E.side = v[0]; E.stage = 1; E.t = .1; await clip("open" + v[0], 4.0, true); g.G.light = true; await clip("lit" + v[0], 1.4, true)
			night4(); g.G.view = "closet"; await w(.8); g.G.dn.stage = 1; g.G.dn.w = true; g.G.dn.t = 1.5; g.G.dn.t0 = 2.5; g.G.dn.k = 1.0; g.rewind.visible = true; await clip("dn_warn", 1.6); g.set_hide(true); await clip("dn_in", 3.0); await clip("dn_walk", 9.0)
			g.to_menu(); g.start_d7(true); await cuts("d7", [[24.0, 13.0]]); g.to_menu()
			for q in ["vox", "bun", "dn"]:
				night4(); await w(.5); g.jumpscare(q); await clip("scare" + q, 1.5)
		[4, "b"]:
			g.start_build(true); await cuts("build", [[1.0, 2.0], [4.5, 6.0]]); g.build.finish(); g.to_menu()
			for k in ["hide", "rewind", "car", "pit", "tenth"]:
				g.start_extras(); g.start_mini(k, true); await w(1.5); await clip("m_" + k, 4.0, true); g.to_menu()
		[1, "g"]:      # hraní: noc 1 → 7
			g.new_game(1); g.scene_ = "play"; g.scene_t = 0.0; await clip("p1call", 4.0, true)
			g.G.call.on = false; g.look_target = .9; await clip("p1look", 1.2, true); g.set_light("L"); await clip("p1light", 1.2, true); g.set_light(null); g.toggle_door("L"); await clip("p1door", 1.6, true); g.toggle_door("L"); g.look_target = 0.0
			g.new_game(2); g.scene_ = "play"; g.G.call.on = false; g.G.t = g.HOUR * 1.2; await w(.4); await clip("p2a", .8, true); g.toggle_cams(); await clip("p2cam", 1.0, true)
			for c in ["1A", "1B", "2", "3"]: g.select_cam(c); await clip("p2c" + c, .8, true)
			g.toggle_cams(); await w(.6); g.toggle_pc(); await clip("p2pc", 2.0, true); g.toggle_pc()
			g.new_game(3); g.scene_ = "play"; g.G.call.on = false; g.G.t = g.HOUR * 2.3; g.DEV.god = true; await w(.4); g.toggle_roam(); await clip("p3up", 1.0, true); g.roam.joy = {"ox": 180.0, "oy": 560.0, "dx": 0.0, "dy": -1.0}; g.roam.yaw = PI
			await clip("p3walk", 6.0, true)
			g.DEV.god = false; g.new_game(6); g.scene_ = "play"; g.G.call.on = false; g.G.t = g.HOUR * 4.1; g.G.power = 9.0; await w(.4); g.toggle_vent(); await clip("p6vent", 1.6, true); g.toggle_door("L"); g.toggle_door("R"); await clip("p6doors", 2.0, true)
			g.new_game(7); g.scene_ = "play"; g.G.call.on = false; g.G.t = g.HOUR * 6 - .3; await clip("p7win", 5.0, true)
		[2, "g"]:
			g.new_game(1); g.start_boot(); await clip("p1boot", 5.0, true)
			g.new_game(2); g.begin_play(); await w(.6); await clip("p2desk", 1.2, true); g.toggle_mon(); await clip("p2mon", 1.2, true)
			for c in ["1A", "2", "3", "4"]: g.G.cam = c; await clip("p2c" + c, .9, true)
			g.lure(); await clip("p2lure", 1.6, true); g.toggle_mon(); await w(.4); g.G.look = 1.0; await clip("p2look", 1.2, true)
			g.new_game(3); g.begin_play(); g.DEV.god = true; await w(.6); g.leave_desk(); await w(.5); g.hud.joy = {"ox": 180.0, "oy": 560.0, "dx": 0.0, "dy": -1.0}; await clip("p3walk", 3.0, true); g.G.rp.yaw += PI * .5; await clip("p3walkb", 3.0, true); g.G.rp.yaw += PI; await clip("p3walkc", 3.0, true); g.hud.joy = null
			g.DEV.god = false; g.new_game(5); g.begin_play(); await w(.4); g.win_night(); await clip("p5win", 4.0, true)
		[3, "g"]:
			g.new_night(2); g.begin_play(); g.G.kroupa = false; g.kroupa.root.visible = false; g.Q.clear(); g.line = null; g.DEV.freeze = true; g.DEV.god = true; await w(.5)
			await clip("p2desk", 1.4, true); g.toggle_mon(); await clip("p2mon", 1.4, true); g.G.app = "cam"
			for c in ["01", "02", "03", "06"]: g.G.cam = c; await clip("p2c" + c, .9, true)
			g.G.app = "desk"; g.toggle_mon(); await w(.5); g.G.lookT = g.LOOK_DOOR; await clip("p2turn", 1.2, true); g.G.door = true; await clip("p2door", 1.4, true); g.G.door = false
			g.G.lookT = g.LOOK_VENT; await clip("p2turnv", 1.0, true); g.G.vent = true; await clip("p2vent", 1.4, true); g.G.vent = false; g.G.lookT = .0001; await w(1.0)
			g.new_night(5); g.begin_play(); g.G.kroupa = false; g.kroupa.root.visible = false; g.Q.clear(); g.line = null; await w(.4); g.sys.stand_up(); await w(.4); g.hud.joy = {"ox": 180.0, "oy": 560.0, "dx": 0.0, "dy": -1.0}; await clip("p5walk", 6.0, true); g.hud.joy = null
			g.win_night(); await clip("p5win", 4.0, true)
		[4, "g"]:
			g.start_night(1); g.begin_play(); await w(.3); await clip("p1a", 2.0, true)
			for v in ["door", "window", "closet"]: g.G.view = v; await clip("p1" + v, 1.0, true); g.G.light = true; await clip("p1l" + v, .8, true); g.G.light = false
			g.set_hide(true); await clip("p1hide", 2.2, true); g.set_hide(false)
			g.start_night(3); g.begin_play(); g.G.t = g.HOUR * 3.1; g.G.bun.side = "behind"; g.G.bun.stage = 2; g.G.bun.t = 9.0; await w(.5); await clip("p3behind", 2.5, true)
			g.win_night(); await clip("p3win", 4.0, true)
		[2, "c"], [4, "c"]:
			await w(.5)
			if n == 1: g.scene_ = "custom"
			elif n == 3: g.start_custom()
			else: g.S = "custom"; g.scene_t = 0.0
			await w(.8)
			var cu: Dictionary = g.CUST if "CUST" in g else g.CUSTOM
			var ks = cu.keys().filter(func(k): return cu[k] is int and k != "preset")
			for k in ks: cu[k] = 0
			g.hud.visible = true; RenderingServer.render_loop_enabled = true
			print("MARK %d.custom %d 4.0" % [n, Engine.get_process_frames()])
			for i in 72:
				for j in ks.size(): cu[ks[j]] = clampi(int((i - j * 6) * .85), 0, 40)
				await process_frame
			await w(1.0)
		[2, "p"]:
			g.replay("prison"); await cuts("prison", [[8.0, 2.5], [18.0, 3.8], [28.5, 5.0], [36.5, 13.0], [51.0, 5.0]]); g.back_to_extras()
		[2, "q"]:
			g.replay("cop"); await cuts("cop", [[11.5, 4.0], [18.5, 5.0], [24.0, 2.0]]); g.back_to_extras()
		[2, "m"]:
			for q in [[6, 5.0], [3, 9.0], [4, 6.0], [7, 6.0]]:
				g.hud.start_mini(q[0]); g.keys[KEY_RIGHT] = true; g.keys[KEY_D] = true; g.keys["right"] = true; await w(q[1]); await clip("mini%d" % q[0], 3.0, true); g.keys.clear(); g.hud.MG = null; g.to_menu(); await w(.2)
		[1, "x"]:
			g.new_game(3); g.scene_ = "play"; g.G.call.on = false; g.G.t = g.HOUR * 2.3; g.DEV.god = true; await w(.4); g.toggle_roam(); await w(3.0); g.roam.pos = Vector3(0.0, 1.6, -10.5); g.roam.yaw = 0.0; g.roam.joy = {"ox": 180.0, "oy": 560.0, "dx": 0.0, "dy": -1.0}; await w(.2); await clip("walk", 4.0, true)
		[3, "x"]:
			g.new_night(5); g.begin_play(); g.G.kroupa = false; g.kroupa.root.visible = false; g.Q.clear(); g.line = null; g.DEV.freeze = true; g.DEV.god = true; g.G.door = false; await w(1.2); g.sys.stand_up(); await w(.4); g.G.rp.x = 0.4; g.G.rp.z = -2.0; g.G.rp.yaw = 0.05; g.G.hare.node = "ARCH"; g.G.hare.path = []; g.hare.position = g.NODES.ARCH; g.hare.visible = true; await w(.3); g.hud.joy = {"ox": 180.0, "oy": 560.0, "dx": 0.0, "dy": -1.0}; await clip("walk", 6.0, true); g.hud.joy = null
		[1, "u"], [2, "u"], [3, "u"], [4, "u"]:      # UI: extras, nastavení, custom night
			if n == 1: g.scene_ = "extras"
			elif g.has_method("start_extras"): g.start_extras()
			else: g.S = "extras"
			for pg in ([["chars", "mini", "tapes", "song"], ["chars", "mini", "tapes", "scenes"], ["chars", "tapes", "scenes", "lore"], ["chars", "mini", "secrets", "tapes"]][n - 1]):
				if "ex_page" in g: g.ex_page = pg
				else: g.hud.EX.page = pg
				await w(.8); await clip("ux_" + pg, 1.8, true)
			g.to_menu(); await w(.3)
			if n == 1: g.scene_ = "settings"
			else: g.S = "settings"
			await w(.8); await clip("settings", 1.8, true); g.to_menu(); await w(.3)
			if n == 1: g.scene_ = "custom"
			elif n == 3: g.start_custom()
			else: g.S = "custom"; g.scene_t = 0.0
			await w(.8)
			var cu: Dictionary = g.CUST if "CUST" in g else g.CUSTOM
			var ks = cu.keys().filter(func(k): return cu[k] is int and k != "preset")
			for k in ks: cu[k] = 0
			g.hud.visible = true; RenderingServer.render_loop_enabled = true
			print("MARK %d.custom %d 4.0" % [n, Engine.get_process_frames()])
			for i in 72:
				for j in ks.size(): cu[ks[j]] = clampi(int((i - j * 6) * .85), 0, 40)
				await process_frame
			await w(1.0)
	print("HOTOVO ", n, part); quit()
