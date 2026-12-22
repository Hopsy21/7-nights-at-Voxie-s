extends RefCounted
## Sedm miniher ve stylu 1. dílu: pohled z boku, velké pixely (6 px), drž vlevo / vpravo.
## 1 zavírací směna · 2 jiskry · 3 plameny · 4 hasiči · 5 deník (stín za zády) · 6 hraješ za D. · 7 srdce
const P := 6.0
const GY := 560.0
const RW := 860.0          # šířka jedné místnosti
var h
var game
var n := 1
var replay := false
var M: Dictionary
var goals := []
var gi := 0
var x := 120.0
var dir := 0
var face := 1
var walk := 0.0
var length := 3000.0
var flames := []
var spray := []
var drips := []
var trail := []
var ghost := -500.0
var msg := ""
var msg_t := 0.0
var hurt := 0.0
var shake := 0.0
var end_t := -1.0
var t := 0.0
var can_spray := false
var burn_x := -9999.0      # šestá minihra: plamen po stopě benzínu
const DEF := {
	1: {"title": "CLOSING SHIFT", "sub": "July 7, 1997 · 9:55 PM", "hero": "guard", "rooms": ["entry", "arcade", "hall", "stage", "office"], "intro": "Closing time. Turn off the machines and report to the office.",
		"goals": [[430, "doorsign", "You lock the front door. It's raining outside.", 0.7], [1080, "cab", "Click. The screen fades to black.", 0.7], [1500, "cab", "This one keeps blinking. Even when it's off.", 0.7], [2900, "cocoa", "Cocoa is still on the stage. Did she just look at you?", 0.0], [3900, "vojtech", "Vojtech: \"Go home. I'll lock up tonight.\"", 0.0]], "end": ["You left early that night.", "You kept the keys in your pocket."]},
	2: {"title": "SPARK", "sub": "11:40 PM", "hero": "vojtech", "rooms": ["office", "storage", "hall", "stage", "storage"], "intro": "The breakers are sparking. Stand still at each one until it stops.",
		"goals": [[1100, "breaker", "The cables don't go to the lights. They go to Voxie's suit.", 2.0], [1960, "breaker", "It smells like burnt fur.", 2.0], [2960, "voxie", "\"Don't worry, Ema. I'll keep the power on.\"", 1.2], [3900, "monitor", "One file is running: HEART.EXE", 1.0]], "end": ["The breaker box sparked again.", "Nobody fixed it."]},
	3: {"title": "FLAMES", "sub": "July 8, 1997 · 12:12 AM", "hero": "guard", "rooms": ["storage", "kitchen", "hall", "stage", "entry"], "fire": 9, "intro": "Find the extinguisher. Get to the stage.",
		"goals": [[420, "ext", "Got it. It sprays wherever you look.", 0.0], [3000, "cocoa", "Cocoa stands in the flames. She's waving. She isn't running.", 0.0], [4080, "door", "The door is locked. From the inside.", 1.2]], "end": ["Cocoa didn't burn like a costume.", "She burned like a person."]},
	4: {"title": "FIREFIGHTERS", "sub": "12:41 AM", "hero": "fireman", "rooms": ["entry", "hall", "kitchen", "arcade", "stage"], "fire": 13, "burnt": true, "intro": "Put out everything that still burns.",
		"goals": [[1300, "keys", "Only two keys exist. Vojtech's... and yours.", 0.0], [2900, "guitar", "Squirm's guitar. The rest of him is under the roof.", 0.6], [3900, "burnt", "Nobody inside. Only Voxie's suit. Still warm.", 1.2]], "end": ["In the morning it was still smoking.", "And the cameras kept recording."]},
	5: {"title": "DIARY", "sub": "Vojtech's notes", "hero": "guard", "rooms": ["hall", "storage", "arcade", "kitchen", "office"], "burnt": true, "dark": true, "ghost": true, "intro": "Three pages. Don't stop. Something walks behind you.",
		"goals": [[1150, "page", "\"The arcade must not close. Ever.\"", 0.0], [2300, "page", "\"I gave it a heart. It beats under the floor.\"", 0.0], [3950, "page", "\"Fire is not the end. Fire is cleansing.\"", 0.0]], "end": ["The last page is burnt.", "Your name is on it."]},
	6: {"title": "GAS CAN", "sub": "July 8, 1997 · 12:03 AM", "hero": "d", "rooms": ["storage", "stage", "hall", "arcade", "entry"], "intro": "You are not the guard this time.",
		"goals": [[420, "can", "Full. It's heavy.", 0.0], [1300, "voxie", "Voxie's eyes follow you.", 0.9], [2150, "table", "Party hats burn fast.", 0.9], [3050, "cab", "GAME OVER, says the screen.", 0.9], [3650, "torch", "The guard's flashlight. It has a name on it. Good.", 0.8], [4120, "door", "Nobody saw you. Camera 7 did.", 0.3]], "end": ["D. poured the gasoline and lit the match.", "Then he made sure they would blame you."]},
	7: {"title": "HEART", "sub": "under the arcade", "hero": "guard", "rooms": ["hall", "storage", "under", "under", "under"], "burnt": true, "dark": true, "beat": true, "intro": "Every beat pushes you back. Move in between.",
		"goals": [[1200, "breaker", "All the cables lead down. Under the main hall.", 0.7], [2300, "shadow", "\"Let me out,\" she whispers.", 0.7], [3900, "heart", "Vojtech: \"As long as it beats, the arcade lives. And so do we.\"", 2.4]], "end": ["It ends tonight.", "One way or another."]},
}
func start(hud_, num: int) -> void:
	h = hud_
	game = h.game
	n = num
	M = DEF[n]
	length = M.rooms.size() * RW
	for g in M.goals: goals.append({"x": float(g[0]), "k": g[1], "text": g[2], "hold": g[3], "p": 0.0})
	seed(40 + n)
	for i in M.get("fire", 0):
		flames.append({"x": 800.0 + i * (length - 1200.0) / M.fire + randf_range(-60, 60), "hp": 1.0, "s": randf_range(0.8, 1.4)})
	randomize()
	can_spray = n == 4
	say(M.intro, 5.0)

func say(s: String, d := 4.5) -> void:
	msg = s
	msg_t = d

func update(dt: float) -> bool:
	t += dt
	msg_t -= dt
	hurt = maxf(0, hurt - dt)
	shake = maxf(0, shake - dt * 1.2)
	if end_t >= 0:
		end_t += dt
		return end_t > 7.5 + M.end.size()
	var k_ = game.keys
	dir = 0
	if h.joy:
		dir = int(signf(h.joy.dx)) if absf(h.joy.dx) > 0.35 else (-1 if h.joy.ox < h.HW / 2 else 1)
	if k_.get("a") or k_.get("left"): dir = -1
	if k_.get("d") or k_.get("right"): dir = 1
	if dir != 0: face = dir
	var sp := 215.0 if n == 6 else 245.0
	x = clampf(x + dir * sp * dt, 60, length - 60)
	if dir != 0:
		var w0 := walk
		walk += dt * 10
		if floor(w0 / PI) != floor(walk / PI): game.audio.sfx("step", 0.14)
		if n == 6 and gi > 0 and gi < 5 and (trail.is_empty() or absf(trail[-1] - x) > 14): trail.append(x)
	# hašení
	for i in range(spray.size() - 1, -1, -1):
		var s = spray[i]
		s.v.y += 420 * dt
		s.p += s.v * dt
		s.l -= dt
		if s.l <= 0 or s.p.y > GY: spray.remove_at(i)
	if can_spray:
		for f in flames:
			var d: float = (f.x - x) * face
			if d > -10 and d < 290:
				for q in 2: spray.append({"p": Vector2(x + face * 34, GY - 62), "v": Vector2(face * randf_range(430, 640), randf_range(-90, 20)), "l": 0.6})
				f.hp -= dt * 1.35
				if randf() < dt * 7: game.audio.sfx("vent", 0.12)
				if f.hp <= 0:
					flames.erase(f)
					game.audio.sfx("whoosh", 0.45)
				break
	for f in flames:
		if absf(f.x - x) < 44 and hurt <= 0: _hit(signf(x - f.x), "It burns! Keep your distance." if can_spray else "Too hot. You need the extinguisher.")
	# stín Voxieho za zády
	if M.get("ghost", false) and t > 3.0:
		ghost = maxf(ghost, x - 900) + (150.0 + gi * 24.0) * dt * (0.2 if hurt > 0 else 1.0)
		var gd := x - ghost
		if floor(t * 1.7) != floor((t - dt) * 1.7): game.audio.sfx("heart", clampf(1.0 - gd / 800.0, 0.08, 0.9))
		if gd < 60 and hurt <= 0:
			_hit(1.0, "RUN.")
			ghost = x - 520
			game.audio.sfx("scare_v", 0.3)
	if M.get("beat", false):
		var b := fmod(t, 1.9)
		if b < dt: game.audio.sfx("heart", 1.1)
		if b < 0.3: 
			x = maxf(60, x - (380.0 + x * 0.12) * dt * (1 - b / 0.3) * 1.6)
			shake = 0.35
	if gi < goals.size():
		var g = goals[gi]
		if absf(g.x - x) < 52:
			g.p += dt
			if g.k == "breaker" and randf() < dt * 8:
				game.audio.sfx("spark", 0.4)
				shake = 0.3
			if g.p >= g.hold: _reach(g)
		else: g.p = maxf(0, g.p - dt * 0.5)
	elif n == 4 and flames.size():
		pass
	elif msg_t <= 1.0:
		if n == 6 and burn_x < -9000:
			burn_x = trail[0] if trail.size() else 0.0
			game.audio.sfx("burnlong", 0.9)
		if n == 6 and burn_x < x - 260:
			burn_x += 1500 * dt
			shake = 0.4
		else:
			end_t = 0.0
			game.audio.sfx("powerdown")
	return false

func _hit(s: float, m: String) -> void:
	hurt = 1.1
	shake = 0.8
	x = clampf(x + s * 120, 60, length - 60)
	game.audio.sfx("hurt")
	Input.vibrate_handheld(80)
	say(m, 2.0)

func _reach(g) -> void:
	gi += 1
	say(g.text, 4.8)
	game.audio.sfx("can" if n == 6 and gi < 5 else "pick")
	if g.k == "ext": can_spray = true
	if g.k == "heart": shake = 1.0
	var V := {"Go home": "„Běž domů. Dnes zamknu já.“", "As long as": "„Dokud tluče, herna žije. A my s ní.“"}
	for k in V:
		if String(g.text).contains(k): game.audio.voice(V[k], 0.5)

# ------------------------------------------------------------------ kreslení
func q(c) -> Color:
	var k := Color(c) if c is String else (c as Color)
	if M.get("burnt", false):
		var g := k.get_luminance()
		return Color(g * 0.42 + 0.035, g * 0.31 + 0.022, g * 0.28 + 0.02, k.a)
	return k
func b(X: float, Y: float, w: float, hh: float, c) -> void:
	if X > h.HW + 40 or X + w < -40: return
	h.rect(floor(X / 2) * 2, floor(Y / 2) * 2, w, hh, q(c))

func room(k: String, ox: float, cx: float) -> void:
	if ox > h.HW or ox + RW < 0: return
	var WALL: Array = {"entry": ["#3b1d6e", "#ff2bd6"], "arcade": ["#160f30", "#7ff4ff"], "hall": ["#4a1a4e", "#ffcf3a"], "stage": ["#3a1240", "#ffcf3a"], "office": ["#2e3a44", "#6a7a88"], "storage": ["#33302c", "#5a544a"], "kitchen": ["#6a7a78", "#d8e4e0"], "under": ["#1c1210", "#3a1410"]}[k]
	b(ox, 96, RW, GY - 96, WALL[0])
	for i in 11: b(ox + i * 80, 96, 6, GY - 96, Color(0, 0, 0, 0.16))
	b(ox, 96, RW, 12, WALL[1])
	b(ox, 392, RW, 10, WALL[1])
	b(ox, 402, RW, GY - 402, Color(0, 0, 0, 0.28))
	match k:
		"entry":
			b(ox + 330, 230, 200, 330, "#20303e"); b(ox + 342, 242, 84, 318, "#5a90b8"); b(ox + 434, 242, 84, 318, "#5a90b8"); b(ox + 414, 390, 8, 40, "#ffe46b"); b(ox + 438, 390, 8, 40, "#ffe46b")
			for i in 26: b(ox + 344 + (i * 37) % 170, 246 + fmod(i * 53 + t * 260, 300), 3, 14, Color(0.8, 0.95, 1, 0.5))
			b(ox + 318, 160, 224, 54, "#120818"); h.txt("VOXIE'S" if not M.get("burnt", false) else "V XI 'S", ox + 430, 200, 36, q("#ff2bd6"), "center")
			b(ox + 90, 300, 130, 90, "#e8d8b0"); h.txt("HAVE FUN!", ox + 155, 350, 18, q("#a02060"), "center"); b(ox + 660, 400, 30, 160, "#1a6a2a"); b(ox + 630, 330, 90, 90, "#2a8a3a")
		"arcade":
			for i in 5:
				var X := ox + 40 + i * 164
				b(X, 260, 108, 300, "#1d1a2a"); b(X + 6, 266, 96, 30, ["#ff2bd6", "#7ff4ff", "#ffe46b"][i % 3]); b(X + 14, 306, 80, 70, Color.from_hsv(fmod(t * 0.1 + i * 0.2, 1), 0.7, 0.7 if sin(t * 3 + i) > -0.6 else 0.3)); b(X + 10, 392, 88, 20, "#3a3452"); b(X + 22, 396, 10, 10, "#ff3b3b"); b(X + 44, 396, 10, 10, "#ffe46b")
				for j in 4: b(X + 24 + (int(t * 4) + j * 19) % 60, 320 + j * 13, 8, 6, "#ffffff")
			for i in 9: b(ox + i * 96, 130 + sin(i * 2.0) * 20, 40, 6, ["#ff2bd6", "#7ff4ff", "#ffe46b"][i % 3])
		"hall":
			for i in 18: b(ox + i * 48, 120 + absf(sin(i * 0.7)) * 30, 24, 24, ["#ff3b5a", "#ffe46b", "#3bb2ff", "#5ae070"][i % 4])
			for i in 3:
				var X := ox + 60 + i * 280
				b(X + 50, 190, 110, 130, "#ffe8c0"); b(X + 58, 198, 94, 114, ["#c04070", "#3070c0", "#309060"][i]); b(X + 84, 230, 42, 42, "#8a5a2b"); b(X + 92, 240, 8, 8, "#ffffff"); b(X + 110, 240, 8, 8, "#ffffff")
				b(X, 462, 200, 14, "#fff6e6"); b(X, 476, 200, 26, "#e0c8a0"); b(X + 90, 502, 18, 58, "#6a6a7a")
				for j in 3: b(X + 24 + j * 62, 430, 22, 32, ["#ff3b5a", "#3bb2ff", "#ffe46b"][j]); b(X + 31 + j * 62, 420, 8, 10, "#ffffff")
		"stage":
			b(ox + 40, 130, RW - 80, 430, "#1a0a20")
			for i in 26: b(ox + 48 + i * 30, 130, 16, 400, "#b01828"); b(ox + 64 + i * 30, 130, 14, 400, "#80101c")
			b(ox + 20, 110, RW - 40, 34, "#ffcf3a")
			for i in 20: b(ox + 34 + i * 41, 120, 12, 12, "#ffffff" if (i + int(t * 5)) % 3 == 0 else "#ff7a3a")
			b(ox + 20, 520, RW - 40, 40, "#8a5628")
			for i in 27: b(ox + 24 + i * 31, 520, 4, 40, "#5a3416")
			if not M.get("burnt", false):
				if n in [1, 6]: spr("voxie", ox + (520 if n == 1 else 600), 522, sin(t * 2), 1) if n == 1 else spr("cocoa", ox + 620, 522, sin(t * 2), 1)
				if n == 1 or n == 2 or n == 6: spr("squirm", ox + 720 if n != 6 else ox + 180, 522, sin(t * 2.4), 1)
				if n == 2: spr("cocoa", ox + 200, 522, 0, 1)
		"office":
			b(ox + 80, 180, 200, 130, "#1a2430")
			for i in 6: b(ox + 80, 184 + i * 22, 200, 8, "#8a98a4")
			b(ox + 420, 430, 260, 16, "#8a5c30"); b(ox + 430, 446, 24, 114, "#6a4422"); b(ox + 646, 446, 24, 114, "#6a4422"); b(ox + 480, 350, 110, 80, "#c8c0a8"); b(ox + 490, 358, 90, 58, "#103020"); b(ox + 498, 370, 50 if int(t * 2) % 2 else 58, 5, "#50ff80"); b(ox + 498, 384, 34, 5, "#50ff80")
			b(ox + 730, 330, 90, 230, "#5a6670")
			for i in 4: b(ox + 738, 340 + i * 54, 74, 44, "#46525c"); b(ox + 766, 358 + i * 54, 18, 6, "#c0c8d0")
			b(ox + 330, 210, 70, 90, "#d8d0b0"); b(ox + 340, 222, 50, 50, "#a0522d")
		"storage":
			for r in 2:
				b(ox + 60, 270 + r * 110, 330, 12, "#7a6a50")
				for i in 5: b(ox + 72 + i * 62, 216 + r * 110, 50, 54, ["#8a683e", "#7a5a34", "#9a7848"][i % 3]); b(ox + 72 + i * 62, 238 + r * 110, 50, 8, "#5a4020")
			b(ox + 60, 260, 10, 300, "#4a4238"); b(ox + 384, 260, 10, 300, "#4a4238")
			b(ox + 560, 440, 130, 120, "#3a4a5a"); b(ox + 570, 380, 60, 60, "#6a4420"); b(ox + 580, 398, 10, 10, "#111111"); b(ox + 608, 398, 10, 10, "#111111")
			for i in 4: b(ox + 460 + i * 100, 108, 6, 60 + (i * 47) % 90, ["#c03030", "#3050a0", "#c0a030"][i % 3])
		"kitchen":
			for i in 14:
				for j in 6: b(ox + i * 62, 120 + j * 44, 58, 40, "#8a9a98" if (i + j) % 2 else "#7a8a88")
			b(ox + 60, 400, 480, 160, "#a8b4b4"); b(ox + 60, 392, 480, 14, "#e8f0f0"); b(ox + 100, 430, 140, 100, "#2a2a30"); b(ox + 112, 442, 116, 60, "#ff7a18" if sin(t * 9) > -0.4 else "#c04a10")
			b(ox + 330, 360, 90, 32, "#c0c8c8"); b(ox + 620, 220, 150, 340, "#d8e0e0"); b(ox + 632, 232, 126, 130, "#b8c4c4"); b(ox + 740, 280, 8, 60, "#606870")
		"under":
			for i in 12: b(ox + i * 74, 108, 10, 150 + (i * 61) % 180, ["#6a1a1a", "#1a2a5a", "#5a4a1a"][i % 3])
			for i in 5: b(ox + i * 180, 440 + sin(i * 1.7) * 30, 180, 10, "#7a1a1a")
			var bt := exp(-fmod(t, 1.9) * 4.0)
			b(ox, 300, RW, 260, Color(0.8, 0, 0.05, 0.05 + bt * 0.2))
	if M.get("burnt", false):
		for i in 16:
			var X := ox + (i * 137) % int(RW)
			b(X, 520 - (i * 31) % 420, 30 + (i * 23) % 60, 12 + (i * 11) % 30, "#050303"); b(X * 1.0, GY - 10 - (i * 7) % 24, 34 + (i * 13) % 50, 34, "#1a1412")

func spr(k: String, X: float, Y: float, tt: float, f := 1) -> void:
	if X < -140 or X > h.HW + 140: return
	var st := 1 if sin(tt) > 0 else 0
	var R = func(L: Array):
		for e in L: h.rect(X + (e[0] if f > 0 else -e[0] - e[2]) * P, Y + e[1] * P, e[2] * P, e[3] * P, C2(e[4]))
	match k:
		"guard", "fireman", "vojtech", "d":
			var c: Array = {"guard": ["#1a2a5a", "#2a3a7a", "#1a1a2a", "#ffe46b"], "fireman": ["#c02818", "#d8a020", "#2a2a30", "#f0f0a0"], "vojtech": ["#6a6a70", "#d8ccb8", "#4a3828", "#8a2030"], "d": ["#1c1c22", "#5a5a64", "#1a1a20", "#3a3a42"]}[k]
			R.call([[-3, -23, 6, 2, c[0]], [-3, -21, 6, 5, "#e0b090"], [0, -19, 1, 1, "#111111"], [2, -19, 1, 1, "#111111"], [-4, -16, 8, 9, c[1]], [-1, -15, 2, 1, c[3]], [-3, -7, 2, 7 - st, c[2]], [1, -7, 2, 6 + st, c[2]], [-1, -14, 2, 6, Color(0, 0, 0, 0.18)]])
			if k == "guard": R.call([[2, -22, 3, 1, c[0]]])
			if k == "fireman": R.call([[-4, -22, 8, 1, "#8a1a10"], [-4, -10, 8, 1, "#f0f0a0"], [3, -13, 3, 1, "#303038"]])
			if k == "vojtech": R.call([[-3, -21, 1, 3, "#6a6a70"], [0, -17, 3, 1, "#8a8a90"]])
			if k == "d": R.call([[-4, -22, 1, 7, "#5a5a64"], [-4, -23, 7, 1, "#5a5a64"], [1, -22, 4, 1, "#101014"], [0, -20, 3, 1, Color(0, 0, 0, 0.5)]])
		"voxie":
			R.call([[-4, -24, 3, 3, "#5a3716"], [1, -24, 3, 3, "#5a3716"], [-4, -22, 8, 7, "#8a5a2b"], [-3, -20, 2, 2, "#ffffff"], [1, -20, 2, 2, "#ffffff"], [-2, -20, 1, 1, "#111111"], [2, -20, 1, 1, "#111111"], [-1, -17, 2, 1, "#2a1608"], [-4, -15, 8, 8, "#8a5a2b"], [-2, -14, 4, 1, "#ff2bd6"], [-2, -12, 4, 4, "#d6a064"], [-3, -7, 2, 7 - st, "#8a5a2b"], [1, -7, 2, 6 + st, "#8a5a2b"], [-6, -14, 2, 6, "#7a4e24"], [4, -14, 2, 6, "#7a4e24"]])
		"cocoa":
			R.call([[-5, -22, 2, 13, "#7a3a20"], [3, -22, 2, 13, "#7a3a20"], [-4, -23, 8, 8, "#a0522d"], [-3, -24, 6, 1, "#fff4ec"], [-3, -21, 2, 3, "#ffffff"], [1, -21, 2, 3, "#ffffff"], [-2, -20, 1, 2, "#111111"], [1, -20, 1, 2, "#111111"], [-1, -17, 2, 1, "#4a1c10"], [-3, -15, 6, 1, "#ffffff"], [-1, -15, 2, 1, "#ff70a0"], [-3, -14, 6, 7, "#a0522d"], [-5, -14 - (4 if n == 3 and sin(t * 7) > 0 else 0), 2, 5, "#a0522d"], [3, -14, 2, 5, "#a0522d"], [-3, -7, 2, 7 - st, "#8a4426"], [1, -7, 2, 6 + st, "#8a4426"]])
		"squirm":
			R.call([[-4, -27, 2, 3, "#37c8a3"], [2, -27, 2, 3, "#37c8a3"], [-1, -31, 2, 5, "#ff5a90"], [-4, -26, 8, 2, "#fff4ec"], [-4, -24, 8, 7, "#2a5ad0"], [-3, -21, 6, 4, "#80e040"], [-3, -22, 2, 2, "#ffffff"], [1, -22, 2, 2, "#ffffff"], [-2, -21, 1, 1, "#111111"], [2, -21, 1, 1, "#111111"], [-4, -17, 8, 2, "#2aa184"], [-4, -15, 8, 9, "#2a5ad0"], [-4, -6, 3, 6, "#80e040"], [1, -6, 3, 6, "#80e040"], [-1, -13, 5, 5, "#1a3a9a"], [4, -16, 4, 1, "#c08040"]])
		"burnt":
			R.call([[-4, -24, 3, 3, "#1a120a"], [-4, -22, 8, 7, "#2a1c10"], [-3, -20, 2, 2, "#ff3b3b"], [1, -20, 2, 2, "#111111"], [-1, -17, 2, 1, "#000000"], [-4, -15, 8, 8, "#2a1c10"], [-3, -13, 1, 3, "#d01020"], [2, -11, 1, 3, "#37c8a3"], [0, -12, 1, 4, "#ffd040"], [-3, -7, 2, 7, "#2a1c10"], [1, -7, 2, 7, "#2a1c10"], [-1, -28 - (int(t * 2) % 2), 1, 2, Color(0.6, 0.6, 0.6, 0.4)]])
		"shadow": R.call([[-5, -23, 2, 14, "#000000"], [3, -23, 2, 14, "#000000"], [-4, -24, 8, 9, "#000000"], [-3, -22, 2, 3, "#ffffff"], [1, -22, 2, 3, "#ffffff"], [-2, -21, 1, 1, "#000000"], [2, -21, 1, 1, "#000000"], [-3, -15, 6, 8, "#000000"], [-3, -7, 2, 6, "#000000"], [1, -7, 2, 6, "#000000"]])
		"ghostv": R.call([[-5, -28, 3, 3, "#000000"], [2, -28, 3, 3, "#000000"], [-5, -26, 10, 9, "#000000"], [-3, -23, 2, 2, "#ff1010"], [1, -23, 2, 2, "#ff1010"], [-6, -17, 12, 10, "#000000"], [-7, -16, 2, 10 + st, "#000000"], [5, -16, 2, 11 - st, "#000000"], [-4, -7, 3, 7 - st, "#000000"], [1, -7, 3, 6 + st, "#000000"]])
		"cab": R.call([[-5, -28, 10, 28, "#1d1a2a"], [-4, -27, 8, 2, "#ff2bd6"], [-4, -24, 8, 7, Color.from_hsv(fmod(t * 0.5, 1), 0.8, 0.8)], [-4, -15, 8, 2, "#3a3452"], [-3, -15, 1, 1, "#ff3b3b"], [-1, -15, 1, 1, "#ffe46b"]])
		"breaker": R.call([[-5, -24, 10, 16, "#4a525c"], [-4, -23, 8, 14, "#2a3038"], [-3, -21, 2, 3, "#ffe46b"], [1, -21, 2, 3, "#ff3b3b"], [-3, -16, 2, 3, "#ffe46b"], [1, -16, 2, 3, "#3bff70"], [-3, -8, 1, 8, "#c03030"], [0, -8, 1, 8, "#3050a0"], [2, -8, 1, 8, "#c0a030"]])
		"monitor": R.call([[-6, -8, 12, 2, "#6a4a2a"], [-5, -6, 1, 6, "#4a3018"], [4, -6, 1, 6, "#4a3018"], [-4, -18, 9, 10, "#c8c0a8"], [-3, -17, 7, 6, "#200404"], [-1, -16, 1, 2, "#ff2030"], [1, -16, 1, 2, "#ff2030"], [-1, -15, 3, 2, "#ff2030"], [0, -13, 1, 1, "#ff2030"]])
		"ext": R.call([[-2, -9, 4, 9, "#e02020"], [-1, -11, 2, 2, "#202020"], [1, -11, 3, 1, "#202020"], [-2, -6, 4, 2, "#ffffff"]])
		"can": R.call([[-3, -8, 6, 8, "#d02818"], [-2, -10, 3, 2, "#a01c10"], [2, -10, 2, 2, "#202020"], [-1, -5, 2, 3, "#ffd040"]])
		"keys": R.call([[-3, -4, 3, 3, "#ffd040"], [-2, -3, 1, 1, "#403000"], [0, -3, 4, 1, "#ffd040"], [2, -2, 1, 1, "#ffd040"], [3, -2, 1, 1, "#ffd040"]])
		"torch": R.call([[-4, -2, 5, 2, "#40444c"], [1, -3, 2, 4, "#ffd040"]])
		"page": R.call([[-3, -9, 6, 8, "#efe4c8"], [-2, -8, 4, 1, "#40342a"], [-2, -6, 4, 1, "#40342a"], [-2, -4, 3, 1, "#40342a"], [2, -3, 1, 2, "#3a2010"]])
		"guitar": R.call([[-3, -5, 6, 5, "#1a3a9a"], [-1, -4, 2, 2, "#80e040"], [3, -4, 7, 1, "#5a3a20"], [10, -5, 2, 3, "#30a040"]])
		"table": R.call([[-9, -13, 18, 2, "#fff6e6"], [-1, -11, 2, 11, "#6a6a7a"], [-6, -18, 3, 5, "#ff3b5a"], [2, -18, 3, 5, "#3bb2ff"]])
		"doorsign", "door": R.call([[-6, -34, 12, 34, "#3a2a1a"], [-5, -33, 10, 32, "#5a4028"], [-4, -39, 8, 4, "#1a6a2a"], [-3, -38, 6, 2, "#c0ffd0"], [3, -17, 1, 2, "#ffe46b"]])
		"heart":
			var s := 1.0 + 0.3 * exp(-fmod(t, 1.9) * 4.0)
			for e in [[-6, -20, 5, 6], [1, -20, 5, 6], [-7, -17, 14, 6], [-5, -11, 10, 3], [-3, -8, 6, 3], [-1, -5, 2, 2]]: h.rect(X + e[0] * P * s, Y - 30 + (e[1] + 12) * P * s - 60, e[2] * P * s, e[3] * P * s, "#d01020")
			for e in [[-5, -19, 2, 2], [2, -18, 1, 4]]: h.rect(X + e[0] * P * s, Y - 30 + (e[1] + 12) * P * s - 60, e[2] * P * s, e[3] * P * s, "#ff6070")
var _tint := false
func C2(c):
	return c

func flame(X: float, s: float, i: int) -> void:
	for k in 6:
		var fh := (6 + int(absf(sin(t * 7 + k * 1.7 + i)) * 9)) * s
		h.rect(X + (-6 + k * 2) * P, GY - fh * P, 2 * P, fh * P, "#ff4a00" if k % 2 == 0 else "#ff8a10")
	for k in 3:
		var fh := (4 + int(absf(sin(t * 9 + k * 2.1 + i)) * 5)) * s
		h.rect(X + (-3 + k * 2) * P, GY - fh * P, 2 * P, fh * P, "#ffe46b")
	h.rect(X - 90, GY - 150 * s, 180, 150 * s, Color(1, 0.4, 0.05, 0.08 + randf() * 0.03))

func draw(_t: float) -> void:
	var cx := clampf(x - h.HW / 2, 0, length - h.HW)
	h.rect(0, 0, h.HW, h.HH, "#07040c")
	h.save_()
	if shake > 0: h.translate(randf_range(-10, 10) * shake, randf_range(-7, 7) * shake)
	for i in M.rooms.size(): room(M.rooms[i], i * RW - cx, cx)
	# podlaha
	var fx := -fmod(cx, 96.0)
	h.rect(0, GY, h.HW, h.HH - GY, q("#2a1626"))
	while fx < h.HW:
		h.rect(fx, GY, 48, 18, q("#5a2a4a"))
		h.rect(fx + 48, GY + 18, 48, 18, q("#4a2240"))
		h.rect(fx, GY + 36, 48, 18, q("#3a1a32"))
		fx += 96
	h.rect(0, GY, h.HW, 4, q("#7a4a6a"))
	for i in range(1, M.rooms.size()):    # sloupy mezi místnostmi
		var X := i * RW - cx
		b(X - 16, 96, 32, GY - 96, "#140c18"); b(X - 10, 96, 6, GY - 96, "#30203a")
	for tx in trail:
		h.rect(tx - cx - 9, GY + 4, 18, 6, Color(0.8, 0.6, 0.15, 0.75))
		if tx < burn_x and tx > cx - 60 and tx < cx + h.HW + 60 and int(tx) % 3 == 0: flame(tx - cx, 0.7, int(tx))
	for i in goals.size():
		var g = goals[i]
		var X: float = g.x - cx
		var pickup: bool = g.k in ["ext", "can", "keys", "page"]
		if pickup and i < gi: continue
		if g.k == "torch" and i >= gi: continue
		var gy := GY - (38 if g.k in ["voxie", "cocoa", "burnt"] and M.rooms[int(g.x / RW)] == "stage" else 0) - (absf(sin(t * 3)) * 6 if pickup else 0.0)
		spr(g.k, X, gy, 0.0 if g.k != "cocoa" else sin(t * 4), -1 if x < g.x and g.k in ["vojtech", "voxie"] else 1)
		if i == gi:
			var top := gy - (70 if pickup or g.k in ["torch", "guitar"] else (260 if g.k in ["door", "doorsign"] else 200)) + sin(t * 5) * 5
			h.txt("▼", X, top, 24, "#ffe46b", "center")
			if g.k == "breaker":
				for e in 7: h.rect(X + randf_range(-40, 40), gy - randf_range(40, 160), 6, 6, ["#ffffff", "#7ff4ff", "#ffe46b"][e % 3])
			if g.hold > 0 and g.p > 0:
				h.rect(X - 48, top + 14, 96, 12, "#200808")
				h.rect(X - 45, top + 17, 90 * clampf(g.p / g.hold, 0, 1), 6, "#ff3030")
	for i in flames.size(): 
		if absf(flames[i].x - x) < 900: flame(flames[i].x - cx, flames[i].s * (0.45 + 0.55 * flames[i].hp), i)
	for s in spray: h.rect(s.p.x - cx, s.p.y, 9, 9, Color(0.75, 0.9, 1, 0.85))
	if M.get("ghost", false) and t > 3.0: spr("ghostv", ghost - cx, GY, t * 7, 1)
	if hurt <= 0 or int(t * 14) % 2 == 0:
		if M.hero == "guard" and M.get("dark", false):
			h.draw_colored_polygon(PackedVector2Array([Vector2(x - cx + face * 24, GY - 78), Vector2(x - cx + face * 520, GY - 230), Vector2(x - cx + face * 520, GY + 20)]), Color(1, 0.95, 0.77, 0.2))
		spr(M.hero, x - cx, GY, walk, face)
		if n == 6 and gi > 0 and gi < 5: spr("can", x - cx + face * 30, GY - 24, 0)
		if can_spray and n == 3: spr("ext", x - cx + face * 28, GY - 30, 0)
	if M.get("dark", false):
		for i in 9:
			var d := 210.0 + i * 55
			h.rect(0, 0, maxf(0, x - cx - d * (0.7 if face > 0 else 1.2)), h.HH, Color(0, 0, 0, 0.17))
			var r := x - cx + d * (1.2 if face > 0 else 0.7)
			h.rect(r, 0, maxf(0, h.HW - r), h.HH, Color(0, 0, 0, 0.17))
	if M.get("beat", false):
		var bt := fmod(t, 1.9)
		if bt < 0.5: h.rect(0, 0, h.HW, h.HH, Color(1, 0, 0, 0.2 * (1 - bt * 2)))
	h.restore_()
	for y in range(0, 720, 4): h.rect(0, y, h.HW, 1, Color(0, 0, 0, 0.22))
	h.noise(0.05)
	h.vignette(0.8)
	h.txt(M.title, h.HW / 2, 46, 28, "#ff5a5a", "center")
	h.txt(M.sub, h.HW / 2, 72, 15, "#c0a0a0", "center")
	if n == 4: h.txt("FIRES LEFT: " + str(flames.size()), 40, 46, 18, "#ffb030")
	if end_t < 0:
		if msg_t > 0:
			var ls = h.wrapt(msg, 760, 21)
			h.rr(h.HW / 2 - 400, 84, 800, ls.size() * 28 + 20, 4, Color(0.03, 0, 0, 0.85))
			h.rect(h.HW / 2 - 400, 84, 5, ls.size() * 28 + 20, h.R_MAIN)
			for i in ls.size(): h.txt(ls[i], h.HW / 2, 112 + i * 28, 21, "#ffffff", "center")
		h.txt("◀ hold left · hold right ▶", h.HW / 2, 694, 16, "#888888", "center")
		if hurt > 0.8: h.rect(0, 0, h.HW, h.HH, Color(1, 0.1, 0, 0.25))
	else:
		h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, minf(0.92, end_t * 0.7)))
		if randf() < 0.1: h.noise(0.3)
		for i in M.end.size():
			if end_t > 1 + i * 2.2: h.txt(M.end[i], h.HW / 2, 320 + i * 56, 26, "#ff5a5a" if i == M.end.size() - 1 else "#ffffff", "center")
