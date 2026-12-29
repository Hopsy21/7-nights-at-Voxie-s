extends Node
## Nové scény NaV2: zatčení náčelníkem Králem po odchodu z herny a easter egg po konci 3
## (vězení → pravda o D. → útěk → jumpscare D.).
const People := preload("res://scripts/people.gd")
const Hollow := preload("res://scripts/hollow.gd")
const Show := preload("res://scripts/show.gd")
const SX := 1000.0     # pódium (poslední noc)
var suit: Node3D
var cellR := {}
var sl := {}
var show_n: Node3D
var fired := 0
var game
var road: Node3D
var cell: Node3D
var police_L: OmniLight3D
var police_R: OmniLight3D
var kral: Dictionary
var kral_l: OmniLight3D
var dman: Dictionary
var S := {"k": "", "t": 0.0, "said": 0, "after": 1, "sirenT": 0.0}
const D_LINES := ["They won't find me here... nobody will find me in this.", "It's fine... it's fi...", "No! No, no! The locks! Aaah!", "Let... me... go... please... it hurts...", "I... didn't... mean to..."]
const WX := 600.0      # sklad (budoucí Frights and Hides)
var store: Node3D
var pool: MeshInstance3D
var bl_mm: MultiMeshInstance3D
var bl_p := PackedVector3Array()
var bl_v := PackedVector3Array()
var bl_l := PackedFloat32Array()
var bl_i := 0
const OX := 400.0      # ulice
const PX := -400.0     # vězení
const DX := 800.0      # předměstí (prolog: jízda autem)
const St := preload("res://scripts/street.gd")
var suburb: Node3D
var pcar: Dictionary
var copcar: Dictionary
const DRIVE_SUB_PRO := [
	[1.0, "", "Elm Street. 2:58 AM. Rain just stopped."],
	[4.5, "You", "Hold on, D. I'm almost there…"],
	[9.0, "You", "Why would he go back to the ruins alone?"],
	[13.5, "", "At the end of the street, the burnt sign of Voxie's."],
]
const DRIVE_SUB := [
	[1.0, "", "Elm Street. 6:20 AM. The night is over."],
	[4.5, "You", "Seven nights. It's finally over. I'm going home."],
	[9.0, "You", "I never found D. in there. Nobody was in there."],
	[12.0, "", "Blue and red lights in the mirror."],
	[14.0, "Chief Král", "(megaphone) Driver of the red sedan! Pull over. NOW."],
	[22.5, "Chief Král", "License and registration. …Wait. I know your face."],
	[26.0, "Chief Král", "You're the night guard from Voxie's. Step out of the car. Slowly."],
	[33.0, "You", "Please, you have to listen. D. called me. Burnt Voxie has him!"],
	[37.0, "Chief Král", "D.? He was at the station an hour ago. He said he'd never seen you."],
	[41.0, "Chief Král", "You're under arrest for the arson of Voxie's Fun Factory."],
	[44.5, "", "Click. The cuffs are cold."],
]

const ARREST_SUB := [
	[1.0, "", "Konečně venku. Studený vzduch. Za tebou ještě kouří trosky."],
	[5.0, "", "Jdeš po prázdné silnici domů…"],
	[8.2, "", "Za zády se rozblikala modrá a červená."],
	[12.0, "Náčelník Král", "Policie! Stůjte. Ruce nahoru!"],
	[15.4, "Náčelník Král", "Jsem náčelník Král. Zatýkám vás pro podezření ze žhářství herny Voxie's."],
	[19.6, "Náčelník Král", "Máte právo nevypovídat. Všechno, co řeknete, může být použito proti vám."],
	[23.0, "", "Cvak. Pouta."],
]
const PRISON_SUB := [
	[1.0, "", "County jail. Cell number three. Three days after the arrest."],
	[5.0, "Chief Král", "Guard. Wake up. The lab results are in."],
	[8.6, "Chief Král", "The prints on that gas can aren't yours. They belong to the old night guard. The one they call D."],
	[13.0, "Chief Král", "And camera seven wasn't fully erased. He's on it. Carrying the can."],
	[17.2, "Chief Král", "You're free to go. I'm sorry. Now we're going after him."],
	[21.8, "", "August 2024. D. escaped on the way to court. The trail led to Voxie's old warehouse."],
	[25.4, "Chief Král", "Police! Stop! There's no other way out of this warehouse!"],
	[28.6, "", "Arcade cabinets, pizzeria tables, stage props… and among them, Hollow Bunny."],
	[31.4, "D.", "They won't find me here... nobody will find me in this."],
	[34.6, "", "He climbed in. He knew the locks sometimes let go on their own."],
	[37.2, "D.", "It's fine... it's fi..."],
	[39.4, "", "Click."],
	[40.2, "D.", "No! No, no! The locks! Aaah!"],
	[45.2, "D.", "Let... me... go... please... it hurts..."],
	[51.0, "D.", "I... didn't... mean to..."],
	[55.4, "", "Silence. Only dripping."],
]
## poslední noc: pódium, tři postavy vedle sebe, vzpomínka před požárem, odchod do bílé
const STAGE_SUB := [
	[1.2, "", "6:00 AM. The power came back on. Only the stage lights up."],
	[6.0, "", "They stand side by side. Just like they used to."],
	[15.8, "", "1997. Before the fire."],
	[21.4, "", "Nobody moves. Nobody chases you."],
	[24.6, "Cocoa", "It is over. We can go home now."],
	[28.4, "", "You turn around and walk away."],
]

static func _b(p: Node3D, sz: Vector3, pos: Vector3, c: String, emit := false) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = 0.9
	if emit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	p.add_child(mi)
	return mi

func build() -> void:
	# --- ulice za hernou ---
	road = Node3D.new()
	road.position = Vector3(OX, 0, 0)
	game.add_child(road)
	_b(road, Vector3(8, 0.05, 120), Vector3(0, 0, -40), "#18181a")
	for i in 30:
		_b(road, Vector3(0.15, 0.06, 1.6), Vector3(0, 0.01, 10 - i * 4), "#bbbbaa")
	for s in [-1, 1]:
		_b(road, Vector3(3, 0.15, 120), Vector3(5.5 * s, 0.07, -40), "#3a3a3c")
		for i in 10:
			var z = 6 - i * 12
			_b(road, Vector3(0.12, 4, 0.12), Vector3(6.6 * s, 2, z), "#222222")
			_b(road, Vector3(0.5, 0.12, 0.3), Vector3(6.2 * s, 4, z), "#ffe0a0", true)
			if i % 2 == 0:
				var L = OmniLight3D.new()
				L.light_color = Color("#ffd090")
				L.light_energy = 1.4
				L.omni_range = 9
				L.position = Vector3(6 * s, 3.8, z)
				road.add_child(L)
		for i in 8:
			var h = randf_range(4, 9)
			_b(road, Vector3(8, h, 9), Vector3(12 * s, h / 2, 2 - i * 13), ["#2a2228", "#22262c", "#2c2420"][i % 3])
			for w in 3:
				_b(road, Vector3(0.05, 0.9, 0.9), Vector3((8 - 0.05) * s + 4 * -s + 0.0, randf_range(1.5, h - 1), 2 - i * 13 + (w - 1) * 2.5), "#ffd890" if randf() < 0.35 else "#101018", true)
	# vyhořelá herna vzadu
	_b(road, Vector3(18, 5, 6), Vector3(0, 2.5, 18), "#100c0c")
	_b(road, Vector3(4, 1.2, 0.2), Vector3(0, 4.2, 14.9), "#3a1020", true)
	# policejní auto
	var car = Node3D.new()
	car.position = Vector3(-1.6, 0, 9)
	road.add_child(car)
	_b(car, Vector3(1.9, 0.8, 4.4), Vector3(0, 0.7, 0), "#e8e8ea")
	_b(car, Vector3(1.8, 0.6, 2.4), Vector3(0, 1.4, 0.2), "#1a2a50")
	_b(car, Vector3(1.94, 0.25, 4.42), Vector3(0, 0.75, 0), "#1a4ab0")
	_b(car, Vector3(0.6, 0.15, 0.3), Vector3(-0.35, 1.78, 0.2), "#ff2020", true)
	_b(car, Vector3(0.6, 0.15, 0.3), Vector3(0.35, 1.78, 0.2), "#2040ff", true)
	for x in [-0.95, 0.95]:
		for z in [-1.4, 1.4]:
			_b(car, Vector3(0.25, 0.6, 0.6), Vector3(x, 0.3, z), "#111111")
	police_L = OmniLight3D.new()
	police_L.light_color = Color("#ff1010")
	police_L.omni_range = 18
	police_L.position = Vector3(-0.4, 2.2, 0.2)
	car.add_child(police_L)
	police_R = OmniLight3D.new()
	police_R.light_color = Color("#2040ff")
	police_R.omni_range = 18
	police_R.position = Vector3(0.4, 2.2, 0.2)
	car.add_child(police_R)
	road.visible = false
	# --- vězeňská cela ---
	cell = Node3D.new()
	cell.position = Vector3(PX, 0, 0)
	game.add_child(cell)
	cellR = Show.build_cell(cell)
	cell.visible = false
	_build_store()
	# postavy: náčelník Král a moderní D. (z 1. dílu)
	kral = People.modern("kral_nav2os", "Král")
	game.add_child(kral.root)
	kral.root.visible = false
	kral_l = OmniLight3D.new()
	kral_l.light_color = Color("#ffe2b8")
	kral_l.omni_range = 2.6
	kral_l.light_energy = 0.0
	game.add_child(kral_l)
	dman = People.modern("D_nav3os", "D.")
	game.add_child(dman.root)
	dman.root.visible = false
	# Hollow Bunny v troskách u silnice (ohořelý, z kostiček)
	suit = Hollow.make(true)
	suit.position = Vector3(WX + 0.6, 0, -6.0)
	game.add_child(suit)
	sl = Show.rig_suit(suit)
	suit.visible = false
	for i in 14:
		_b(road, Vector3(randf_range(0.4, 1.4), randf_range(0.2, 1.0), randf_range(0.4, 1.4)), Vector3(randf_range(-0.5, 3.5), 0.2, randf_range(-24, -19.5)), "#141210")
	var rl = OmniLight3D.new()
	rl.light_color = Color("#ffd090")
	rl.light_energy = 1.0
	rl.omni_range = 6
	rl.position = Vector3(1.4, 3.0, -20)
	road.add_child(rl)

var police_store := []
func _build_store() -> void:
	store = Node3D.new()
	store.position = Vector3(WX, 0, 0)
	game.add_child(store)
	_b(store, Vector3(16, 0.1, 20), Vector3(0, 0, -2), "#2a2a2c")
	_b(store, Vector3(16, 6, 0.3), Vector3(0, 3, -12), "#3a3836")
	for x in [-8, 8]:
		_b(store, Vector3(0.3, 6, 20), Vector3(x, 3, -2), "#36342f")
	_b(store, Vector3(5.5, 6, 0.3), Vector3(-5.25, 3, 8), "#3a3836")
	_b(store, Vector3(5.5, 6, 0.3), Vector3(5.25, 3, 8), "#3a3836")
	_b(store, Vector3(5, 2.2, 0.3), Vector3(0, 4.9, 8), "#3a3836")
	_b(store, Vector3(16, 0.2, 20), Vector3(0, 6, -2), "#1a1a1c")
	# regály s krabicemi „VOXIE'S – PIZZERIE“
	for side in [-1, 1]:
		for i in 4:
			var z = 4 - i * 3.6
			_b(store, Vector3(1.0, 2.6, 3.0), Vector3(6.8 * side, 1.3, z), "#4a3a2a")
			for k in 3:
				_b(store, Vector3(0.8, 0.55, 0.9), Vector3(6.8 * side, 0.4 + k * 0.85, z + randf_range(-0.8, 0.8)), ["#8a6a3a", "#7a5a30", "#9a7a44"][k])
	# automaty z herny
	for i in 4:
		var a = Node3D.new()
		a.position = Vector3(-4.5 + i * 1.1, 0, -10.8)
		store.add_child(a)
		_b(a, Vector3(0.9, 1.9, 0.8), Vector3(0, 0.95, 0), "#1a1626")
		_b(a, Vector3(0.7, 0.5, 0.05), Vector3(0, 1.35, 0.41), ["#ff2bd6", "#7ff4ff", "#ffe46b", "#5dff8a"][i], true)
	# stoly z pizzerie s ubrusem a kloboučky
	for p in [[-3.5, -3.0], [-2.8, 0.8], [3.0, -1.2]]:
		_b(store, Vector3(1.6, 0.06, 1.6), Vector3(p[0], 0.78, p[1]), "#c03030")
		_b(store, Vector3(0.12, 0.75, 0.12), Vector3(p[0], 0.38, p[1]), "#333333")
		for k in 3:
			_b(store, Vector3(0.12, 0.22, 0.12), Vector3(p[0] + (k - 1) * 0.4, 0.92, p[1]), ["#ff6b9a", "#7ff4ff", "#ffe46b"][k])
	# kulisy z pódia, ohořelá cedule a plachta budoucí atrakce
	_b(store, Vector3(4.0, 2.8, 0.1), Vector3(3.0, 1.4, -11.6), "#4a1030")
	_b(store, Vector3(3.2, 0.7, 0.08), Vector3(-2.0, 4.2, -11.8), "#2a0f1a")
	var sv = Label3D.new()
	sv.text = "VOXIE'S"
	sv.font_size = 96
	sv.modulate = Color("#ff8bea")
	sv.position = Vector3(-2.0, 4.2, -11.7)
	store.add_child(sv)
	var fh = Label3D.new()
	fh.text = "FRIGHTS & HIDES\nCOMING SOON"
	fh.font_size = 64
	fh.modulate = Color("#ffb030")
	fh.position = Vector3(3.0, 3.6, -11.5)
	store.add_child(fh)
	for z in [-8.0, -2.0, 4.0]:
		_b(store, Vector3(0.4, 0.1, 0.4), Vector3(0, 5.9, z), "#fff3c0", true)
		var L = OmniLight3D.new()
		L.light_color = Color("#ffe0b0")
		L.light_energy = 1.8
		L.omni_range = 9
		L.position = Vector3(0, 5.5, z)
		store.add_child(L)
	for c in [Color("#ff1010"), Color("#2040ff")]:
		var pl = OmniLight3D.new()
		pl.light_color = c
		pl.omni_range = 14
		pl.light_energy = 0.0
		pl.position = Vector3(0, 2.2, 10.5)
		store.add_child(pl)
		police_store.append(pl)
	var sp = SpotLight3D.new()
	sp.light_color = Color("#fff0d0")
	sp.light_energy = 6.0
	sp.spot_range = 9
	sp.spot_angle = 28
	sp.shadow_enabled = true
	store.add_child(sp)
	sp.look_at_from_position(Vector3(1.8, 5.6, -3.0), Vector3(0.6, 0.5, -6.0))
	store.visible = false
	# kaluž krve
	pool = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.01
	cyl.radial_segments = 32
	pool.mesh = cyl
	var pm = StandardMaterial3D.new()
	pm.albedo_color = Color("#7a0808")
	pm.roughness = 0.08
	pm.metallic = 0.2
	pool.material_override = pm
	game.add_child(pool)
	pool.visible = false
	# kapky krve
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 400
	var q = BoxMesh.new()
	q.size = Vector3(0.05, 0.05, 0.05)
	var bm = StandardMaterial3D.new()
	bm.albedo_color = Color("#6a0606")
	bm.roughness = 0.2
	q.material = bm
	mm.mesh = q
	bl_mm = MultiMeshInstance3D.new()
	bl_mm.multimesh = mm
	game.add_child(bl_mm)
	bl_p.resize(400)
	bl_v.resize(400)
	bl_l.resize(400)

func active() -> bool:
	return game.S in ["arrest", "prison", "drive", "stage"]

func start_stage() -> void:
	if show_n == null:
		show_n = Show.new()
		show_n.position = Vector3(SX, 0, 0)
		game.add_child(show_n)
		show_n.build_stage()
	S = {"k": "stage", "t": 0.0, "said": 0, "after": 5 if (game.G and game.G.heartOff) else 1, "sirenT": 0.0}
	game.fin_pick = null
	game.S = "stage"
	game.scene_t = 0.0
	show_n.visible = true
	game.home.visible = false
	game.speech = null
	game.audio.stop_ambient()
	game.env.fog_depth_end = 26.0

func _finish_stage() -> void:
	show_n.visible = false
	game.SQN.visible = false
	game.VOX.visible = false
	game.COC.visible = false
	game.speech = null
	var af: int = S.after
	start_drive(true)
	S.after = af

func _render_stage(st: float, t: float, dt: float) -> void:
	var cam: Camera3D = game.cam
	var W = Vector3(SX, 0, 0)
	var ez = func(a, b): return game.ease_io(clampf((st - a) / (b - a), 0, 1))
	var past: bool = (st > 15.4 and st < 20.8) or (st > 14.6 and st < 15.4 and int(st * 16) % 3 == 0) or (st >= 20.8 and st < 21.3 and int(st * 18) % 3 == 0)
	show_n.burnt.visible = not past
	show_n.clean.visible = past
	# kamera: příchod sálem, projetí tří tváří, vzpomínka, otočení a odchod
	var walk = st < 6.0 or st > 29.4
	var pos = W + Vector3(0, 1.62, lerpf(11.5, 3.4, ez.call(0.0, 6.2)))
	var look = W + Vector3(0, 1.6, -2.2)
	if st > 6.2:
		pos = pos.lerp(W + Vector3(-2.6, 1.7, 1.5), ez.call(6.4, 8.0)).lerp(W + Vector3(2.7, 1.7, 1.5), ez.call(8.4, 12.6)).lerp(W + Vector3(0, 1.62, 4.2), ez.call(12.8, 14.6))
		look = look.lerp(W + Vector3(-2.0, 1.55, -2.2), ez.call(6.4, 8.0)).lerp(W + Vector3(2.15, 1.7, -2.2), ez.call(8.4, 12.6)).lerp(W + Vector3(0, 1.65, -2.2), ez.call(12.8, 14.6))
	var out = ez.call(29.4, 37.0)
	if st > 28.0:
		var a = PI * ez.call(28.0, 29.6)
		pos.z += out * 7.0
		look = pos + Vector3(sin(a) * 3, -0.05, -cos(a) * 3)
	cam.position = pos + Vector3(0, sin(st * 9.5) * 0.03 if walk else sin(st * 1.3) * 0.008, 0)
	cam.look_at(look)
	# spálené postavy vedle sebe
	var V: Node3D = game.VOX
	var C: Node3D = game.COC
	var Q: Node3D = game.SQN
	var on = [st > 6.6, st > 8.8, st > 10.6]
	for i in 3:
		show_n.spot_b[i].light_energy = (26.0 * (0.25 if randf() < 0.06 else 1.0) if on[i] else 0.0) if st < 29.6 else 26.0
	for e in [[V, "V"], [C, "C"], [Q, "S"]]:
		var n: Node3D = e[0]
		n.visible = not past
		n.position = W + Vector3(Show.XS[e[1]], Show.TOP, -2.2)
		var d = cam.global_position - n.global_position
		n.rotation = Vector3(0, clampf(atan2(d.x, d.z), -0.7, 0.7) * (0.85 if st > 6 else 0.0), sin(st * 0.9 + n.position.x) * 0.012)
	game.vox_pose_anim("Idle")
	if game.sq_rig: game.sq_rig.pose("idle", st)
	game.coc_vis.force = ["Idle", t]
	game.coc_mat.set_shader_parameter("uOp", 0.9)
	game.coc_light.light_energy = 0.8 if not past else 0.0
	game.env.ambient_light_energy = 1.5 if past else 0.9
	if past:
		var bt = st * 2.0 * PI
		var pv = show_n.pre
		pv.C[0].rotation.y = 0.15
		pv.S[0].rotation.y = -0.15
		for k in pv:
			pv[k][0].position.y = Show.TOP + pv[k][1].pose("dance", st).y
		for i in show_n.bulbs.size():
			show_n.bulbs[i].material_override.emission_energy_multiplier = 2.4 if (i + int(st * 6)) % 3 == 0 else 0.5

func start_arrest(after_end: int) -> void:
	S = {"k": "arrest", "t": 0.0, "said": 0, "after": after_end, "sirenT": 0.0}
	game.S = "arrest"
	game.scene_t = 0.0
	road.visible = true
	cell.visible = false
	kral.root.visible = false
	game.VOX.visible = false
	game.COC.visible = false
	game.env.fog_depth_end = 40.0

func _build_suburb() -> void:
	suburb = Node3D.new()
	suburb.position = Vector3(DX, 0, 0)
	game.add_child(suburb)
	St.build_street(suburb, 220.0)
	pcar = St.car(false, "#6a0f14")
	suburb.add_child(pcar.root)
	copcar = St.car(true)
	suburb.add_child(copcar.root)
	for c in [Color("#ff1010"), Color("#2040ff")]:
		var l = OmniLight3D.new()
		l.light_color = c
		l.omni_range = 16
		l.position = Vector3(-0.4 if c.r > 0.5 else 0.4, 2.0, 0.25)
		copcar.root.add_child(l)
		copcar.lights.append(l)
	suburb.visible = false

## prolog: jízda ulicí, zastaví tě náčelník Král, vystoupíš z auta, zatčení
## cop = false: prolog (jen jízda k herně), cop = true: zatčení po 7. noci (konec hry)
func start_drive(cop := false) -> void:
	if suburb == null:
		_build_suburb()
	S = {"k": "drive", "t": 0.0, "said": 0, "after": 0, "sirenT": 0.0, "cop": cop}
	game.S = "drive"
	game.scene_t = 0.0
	suburb.visible = true
	road.visible = false
	cell.visible = false
	kral.root.visible = false
	game.home.visible = false
	game.env.fog_depth_end = 70.0
	game.audio.stop_ambient()

func _drive_z(st: float) -> float:
	# rychlost 11 m/s, od 15 s brzdí, stojí v 19 s
	if st < 15.0:
		return 10.0 - st * 11.0
	var b = clampf((st - 15.0) / 4.0, 0, 1)
	return 10.0 - 165.0 - 11.0 * 4.0 * (b - b * b / 2.0)

func _finish_drive() -> void:
	if game.S != "drive": return
	suburb.visible = false
	kral.root.visible = false
	game.env.fog_depth_end = 18.0
	if S.cop:
		_finish_arrest()
	else:
		game.new_game(1)
		game.start_boot()

func _render_drive(st: float, t: float, dt: float, talking_k: bool) -> void:
	var cam: Camera3D = game.cam
	var cz = _drive_z(st)
	var pull = clampf((st - 15.0) / 4.0, 0, 1) if S.cop else 0.0
	var cx = 2.0 + 0.9 * game.ease_io(pull)   # k pravé krajnici
	pcar.root.position = Vector3(cx, 0, cz)
	pcar.root.rotation.y = -0.12 * sin(pull * PI)
	# policejní auto dojede zezadu
	var pz = cz + lerpf(60.0, 7.5, game.ease_io(clampf((st - 11.0) / 8.5, 0, 1)))
	copcar.root.position = Vector3(cx - 0.2, 0, pz)
	copcar.root.visible = st > 10.5 and S.cop
	var on = st > 11.5
	var ph = int(t * 7) % 2
	copcar.bar[0].visible = (ph == 0) or not on
	copcar.bar[1].visible = (ph == 1) or not on
	copcar.lights[2].light_energy = (5.0 if ph == 0 else 0.2) if on else 0.0
	copcar.lights[3].light_energy = (5.0 if ph == 1 else 0.2) if on else 0.0
	var P = suburb.position + pcar.root.position
	if st < 27.5:
		# pohled řidiče (vlevo), drobné houpání, ohlédnutí do zrcátka
		var bob = sin(st * 13.0) * 0.008 * (1.0 - pull)
		cam.position = P + Vector3(-0.45, 1.27 + bob, -0.05)
		var yaw = 0.0
		if st > 12.0 and st < 14.5:
			yaw = 0.55 * sin((st - 12.0) / 2.5 * PI)          # podívá se do zrcátka
		if st > 20.5:
			yaw = 1.25 * game.ease_io(clampf((st - 20.5) / 1.2, 0, 1))   # otočí se k oknu (Král)
		cam.rotation = Vector3(-0.04 + 0.10 * clampf(yaw - 0.6, 0, 1) if st > 20.5 else -0.04, yaw, 0)
	else:
		# vystoupí z auta
		var e = game.ease_io(clampf((st - 27.5) / 3.0, 0, 1))
		cam.position = P + Vector3(-0.45 - 1.6 * e, 1.27 + 0.4 * e, -0.05 + 0.3 * e)
		cam.rotation = Vector3(-0.04, lerpf(1.25, 0.7, e), 0)
	# Král vystoupí a jde k oknu řidiče
	kral.root.visible = st > 19.5 and S.cop
	if not S.cop:
		cam.rotation = Vector3(-0.04, 0.0, 0)
		return
	var kp0 = suburb.position + copcar.root.position + Vector3(-1.2, 0, -1.0)
	var kp1 = P + Vector3(-1.95, 0, -0.35)
	var kp2 = P + Vector3(-2.9, 0, -0.9)
	var k = clampf((st - 19.5) / 2.6, 0, 1)
	var kp = kp0.lerp(kp1, k) if st < 28 else kp1.lerp(kp2, clampf((st - 28) / 2.0, 0, 1))
	kral.root.position = kp
	var look_at_p = cam.global_position
	kral.root.rotation.y = atan2(look_at_p.x - kp.x, look_at_p.z - kp.z)
	var walking = (st > 19.5 and st < 22.1) or (st > 28 and st < 30)
	People.animate(kral, t, dt, walking, talking_k, "cuffs" if st > 43.5 else ("point" if (st > 26 and st < 28.5) else ""))
	# skloní se k okénku, ať je mu vidět do tváře i s čepicí
	var bend = game.ease_io(clampf((st - 21.9) / 0.7, 0, 1)) * (1.0 - game.ease_io(clampf((st - 27.3) / 0.8, 0, 1)))
	kral.parts.chest.rotation.x = 0.30 * bend
	kral.parts.head.rotation.x -= 0.24 * bend
	kral.root.position.y = -0.10 * bend
	kral_l.global_position = kp.lerp(look_at_p, 0.45) + Vector3(0, 0.25, 0)
	kral_l.light_energy = 0.9 * k

func start_prison() -> void:
	S = {"k": "prison", "t": 0.0, "said": 0, "after": 3, "sirenT": 0.0}
	game.S = "prison"
	game.scene_t = 0.0
	cell.visible = true
	road.visible = false
	kral.root.visible = false
	dman.root.visible = false
	game.VOX.visible = false
	game.COC.visible = false
	game.audio.stop_ambient()
	game.st_set("v2_egg3", true)
	for r in sl.rods: r.visible = false
	for r in sl.stains: r.visible = false
	for r in sl.eyes: r.visible = false

func subs() -> Array:
	return STAGE_SUB if S.k == "stage" else (DRIVE_SUB if S.cop else DRIVE_SUB_PRO) if S.k == "drive" else (ARREST_SUB if S.k == "arrest" else PRISON_SUB)

func update(dt: float) -> void:
	S.t += dt
	var t: float = S.t
	var L = subs()
	while S.said < L.size() and t >= L[S.said][0]:
		var s = L[S.said]
		if s[1] != "":
			game.speech = {"who": s[1], "text": s[2], "t": 0.0, "dur": clampf(s[2].length() * 0.065 + 1.6, 3, 8), "heard": true}
			var di = D_LINES.find(s[2])
			if s[1] == "D." and di >= 0:
				game.audio.voice_file(game.D.D_SPRING[di][1], 1.0)
			else:
				game.audio.sfx("click", 0.4)
		S.said += 1
	if S.k == "stage":
		if (t < 6.0 or t > 29.6) and floor(t * 1.7) != floor((t - dt) * 1.7):
			game.audio.sfx("step", 0.16)
		for c in [6.6, 8.8, 10.6, 14.6, 20.8]:
			if t > c and t - dt <= c:
				game.audio.sfx("clunk", 0.7)
		if t > 15.4 and t - dt <= 15.4:
			game.audio.sfx("chime", 0.9)
			game.audio.start_menu_song()
		if t > 20.8 and t - dt <= 20.8:
			game.audio.stop_menu_song()
			game.audio.sfx("powerdown", 0.7)
		if t > 24.6 and t - dt <= 24.6:
			game.audio.voice("It is over. We can go home now.", 0.8, -0.2)
		if t > 36.8 and t - dt <= 36.8:
			game.audio.sfx("egg", 0.7)
		var ask: bool = S.after == 1 and not game.replaying
		if ask and game.fin_pick == null and S.t > 41.5:
			S.t = 41.5
		if t > 45.5:
			_finish_stage()
		return
	if S.k == "drive":
		if t < 15 and floor(t * 1.0) != floor((t - dt) * 1.0):
			game.audio.sfx("servo", 0.08)
		if not S.cop:
			if t > 17.0:
				_finish_drive()
			return
		if t > 11.5 and t < 45:
			S.sirenT -= dt
			if S.sirenT <= 0:
				S.sirenT = 3.9
				game.audio.sfx("siren", 0.5 if t < 20 else 0.25)
		if t > 20.0 and t - dt <= 20.0:
			game.audio.sfx("clunk", 0.5)
		if t > 27.6 and t - dt <= 27.6:
			game.audio.sfx("doorcreak", 0.7)
		if t > 44.5 and t - dt <= 44.5:
			game.audio.sfx("cuffs")
		if t > 48.0:
			_finish_drive()
		return
	if S.k == "arrest":
		if t > 8 and t < 26:
			S.sirenT -= dt
			if S.sirenT <= 0:
				S.sirenT = 3.9
				game.audio.sfx("siren", 0.55)
		if t > 23 and t - dt <= 23:
			game.audio.sfx("cuffs")
			game.audio.sfx("clunk", 0.6)
		if t < 8 and floor(t * 1.8) != floor((t - dt) * 1.8):
			game.audio.sfx("step", 0.12)
		if t > 26.5:
			_finish_arrest()
	else:
		if t > 21.5 and t < 28 and floor(t * 3.2) != floor((t - dt) * 3.2):
			game.audio.sfx("step", 0.3)
		if t > 24.5 and t < 39:
			S.sirenT -= dt
			if S.sirenT <= 0:
				S.sirenT = 3.9
				game.audio.sfx("siren", 0.3)
		if t > 18.6 and t - dt <= 18.6:
			game.audio.sfx("cuffs", 0.8)
			game.audio.sfx("doorcreak", 0.8)
		if t < 21 and randf() < dt * 0.25:
			game.audio.sfx("drip", 0.35)
		if t > 5.0 and t < 7.2 and floor(t * 1.9) != floor((t - dt) * 1.9):
			game.audio.sfx("step", 0.25)
		for i in ROD_T.size():
			if t > ROD_T[i] and t - dt <= ROD_T[i]:
				game.audio.sfx("clunk", 1.3)
				game.audio.sfx("cuffs", 1.0)
				game.audio.sfx("hurt", 0.35)
				Input.vibrate_handheld(120)
		if t > 40.2 and t - dt <= 40.2:
			game.audio.sfx("scare_v", 0.4)
			Input.vibrate_handheld(900)
		for c in [48.6, 49.4]:
			if t > c and t - dt <= c:
				game.audio.sfx("clunk", 0.8)
				game.audio.sfx("step", 0.8)
		if t > 40.0 and t < 55.0:
			var hz = 2.2 if t < 48 else (1.2 if t < 53 else 0.6)
			if floor(t * hz) != floor((t - dt) * hz):
				game.audio.sfx("heart", 0.8 if t < 53 else 0.4)
		if t > 49.0 and randf() < dt * 1.6:
			game.audio.sfx("drip", 0.9)
		if t > 57.6 and t - dt <= 57.6:
			game.audio.sfx("servo", 0.7)
			game.audio.sfx("powerdown", 0.5)

const ROD_T := [39.4, 39.75, 40.05, 40.3, 40.6, 40.85, 41.2, 41.5, 42.4, 44.4, 44.6, 45.9, 46.3]

func _finish_arrest() -> void:
	road.visible = false
	kral.root.visible = false
	game.env.fog_depth_end = 18.0
	game.news_end = S.after
	game.S = "news"
	game.scene_t = 0.0

func hide_all() -> void:
	if suburb: suburb.visible = false
	if show_n: show_n.visible = false
	game.SQN.visible = false
	cell.visible = false
	road.visible = false
	dman.root.visible = false
	kral.root.visible = false
	suit.visible = false
	store.visible = false
	pool.visible = false
	for i in 400:
		bl_l[i] = 0.0
	_blood_tick(0.0)
	game.red_light.light_energy = 0.0
	game.env.fog_depth_end = 18.0

func end_prison() -> void:
	cell.visible = false
	road.visible = false
	dman.root.visible = false
	kral.root.visible = false
	suit.visible = false
	store.visible = false
	pool.visible = false
	for i in 400:
		bl_l[i] = 0.0
	_blood_tick(0.0)
	game.red_light.light_energy = 0.0
	game.env.fog_depth_end = 18.0
	game.to_menu()

func render(t: float, dt: float) -> void:
	var cam: Camera3D = game.cam
	var st: float = S.t
	var talking_k: bool = game.speech != null and game.speech.who in ["Náčelník Král", "Chief Král"] and game.speech.t < game.speech.dur
	var talking_d: bool = game.speech != null and game.speech.who == "D." and game.speech.t < game.speech.dur
	game.flash.light_energy = 0.0
	kral_l.light_energy = 0.0
	game.env.ambient_light_energy = 0.5
	if S.k == "stage":
		_render_stage(st, t, dt)
		return
	if S.k == "drive":
		_render_drive(st, t, dt, talking_k)
		return
	if S.k == "arrest":
		var z = 4.0 - minf(st, 9.0) * 1.1
		var turn = game.ease_io(clampf((st - 9.0) / 1.5, 0, 1))
		cam.position = Vector3(OX + 0.6, 1.62 + (sin(st * 10) * 0.03 if st < 9 else 0.0), z)
		cam.rotation = Vector3(-0.02 + 0.05 * turn, PI * turn, 0)
		var on = st > 8.0
		var ph = int(st * 6) % 2
		police_L.light_energy = (4.0 if ph == 0 else 0.3) if on else 0.0
		police_R.light_energy = (4.0 if ph == 1 else 0.3) if on else 0.0
		# Král vystoupí z auta a dojde k tobě
		kral.root.visible = st > 10.5
		var kz = lerpf(8.0, z + 1.6, clampf((st - 10.5) / 3.0, 0, 1))
		kral.root.position = Vector3(OX + 0.2, 0, kz)
		kral.root.rotation.y = PI
		var walking = st > 10.5 and st < 13.5
		People.animate(kral, t, dt, walking, talking_k, "cuffs" if st > 22.5 else ("point" if st > 12 and st < 15 else ""))
	else:
		var P = Vector3(PX, 0, 0)
		if st < 21.5:
			# probuzení na palandě → posadí se → dveře se otevřou → ven na chodbu
			var up = game.ease_io(clampf((st - 2.6) / 2.4, 0, 1))
			var go = game.ease_io(clampf((st - 19.4) / 2.0, 0, 1))
			cam.position = (P + Vector3(-1.45, 0.85, -1.7)).lerp(P + Vector3(-0.75, 1.3, -1.2), up).lerp(P + Vector3(0.05, 1.62, 1.6), go)
			var look = (P + Vector3(0.9, 1.9, -2.6)).lerp(P + Vector3(0.25, 1.5, 3.0), up).lerp(P + Vector3(1.4, 1.5, 4.0), go)
			cam.look_at(look)
			cam.rotate_object_local(Vector3.FORWARD, sin(st * 0.4) * 0.01 - 0.5 * (1 - up))
			var kw = clampf((st - 4.6) / 2.6, 0, 1)
			kral.root.visible = st > 4.4
			kral.root.position = P + Vector3(lerpf(4.6, 0.35, kw) + go * 1.6, 0, 3.35 + go * 0.5)
			kral.root.rotation.y = lerp_angle(-PI / 2, PI, clampf((st - 6.8) / 0.6, 0, 1))
			People.animate(kral, t, dt, (kw > 0 and kw < 1) or (go > 0 and go < 1), talking_k, "cuffs" if st > 17.8 and st < 19 else "")
			cellR.door.position.x = 0.05 - 1.35 * game.ease_io(clampf((st - 18.6) / 1.1, 0, 1))
			var fl = 0.15 if fmod(st, 5.3) < 0.5 and int(st * 21) % 3 == 0 else 1.0
			cellR.tubes[0][1].light_energy = 1.1 * fl
			cellR.tubes[0][0].material_override.emission_energy_multiplier = 1.6 * fl
			game.env.ambient_light_energy = 0.35
			dman.root.visible = false
			cell.visible = true
			road.visible = false
		else:
			_render_store(st, t, dt, talking_d)

## sklad: D. vběhne dovnitř, oblékne Hollow Bunnyho, springlocky selžou (krev, kaluž, umírání)
func _render_store(st: float, t: float, dt: float, talking_d: bool) -> void:
	var cam: Camera3D = game.cam
	cell.visible = false
	road.visible = false
	kral.root.visible = false
	store.visible = true
	suit.visible = true
	var W = Vector3(WX, 0, 0)
	var spos = W + Vector3(0.6, 0, -6.0)
	var ph = int(st * 6) % 2
	police_store[0].light_energy = (3.5 if ph == 0 else 0.3) if st > 24.5 else 0.0
	police_store[1].light_energy = (3.5 if ph == 1 else 0.3) if st > 24.5 else 0.0
	# D. vběhne dveřmi kolem kamery ke kostýmu
	var run = clampf((st - 22.0) / 5.0, 0, 1)
	var into = clampf((st - 35.6) / 1.4, 0, 1)
	var dpos = (W + Vector3(-0.6, 0, 7.5)).lerp(spos + Vector3(0, 0, 1.0), run).lerp(spos, into)
	dman.root.visible = st > 22.0 and st < 36.9
	dman.root.position = dpos
	dman.root.rotation.y = PI if run < 1 else lerp_angle(PI, 0.0, clampf((st - 30.5) / 0.8, 0, 1))
	People.animate(dman, t, dt, (run > 0 and run < 1) or (into > 0 and into < 1), talking_d)
	var ez = func(a, b): return game.ease_io(clampf((st - a) / (b - a), 0, 1))
	var hd: Node3D = suit.get_node("head")
	var ch: Node3D = suit.get_node("chest")
	# křeče: každý zámek trhne celým tělem
	var hit = 0.0
	var n_in = 0
	for i in ROD_T.size():
		var rt: float = st - ROD_T[i]
		var rod: Node3D = sl.rods[i]
		if rt > 0:
			n_in += 1
			hit = maxf(hit, exp(-rt * 5.0))
			rod.visible = true
			rod.position.y = -0.34 * clampf(rt / 0.05, 0, 1) + 0.03 * exp(-rt * 9.0) * sin(rt * 70)   # trn zajede do těla a pruží
		else:
			rod.visible = false
	for i in sl.stains.size():
		var m: MeshInstance3D = sl.stains[i]
		var st0: float = ROD_T[mini(int(i / 6.0), ROD_T.size() - 1)] if i < 78 else 42.0
		var gr = clampf((st - st0) / 5.0, 0, 1)
		m.visible = gr > 0
		var sz: Vector3 = m.get_meta("sz")
		m.scale = Vector3(sz.x, maxf(0.01, sz.y * gr), sz.z)
		m.position.y = m.get_meta("y") - sz.y * gr * 0.5
	for i in 2:
		var ey: Node3D = sl.eyes[i]
		ey.visible = st > 36.8 and st < 57.0
		var wide = 1.25 if st > 39.4 and st < 53 else 1.0
		ey.scale = Vector3.ONE * wide * (1.0 if fmod(st, 2.7) > 0.12 or st > 52 else 0.1)
		ey.rotation = Vector3(-0.5 * ez.call(53.0, 54.5), sin(st * 9.0) * 0.45 if st < 50 else 0.0, 0)
	var pain = 0.0 if st < 39.4 else (1.0 if st < 47.0 else (0.55 if st < 53.0 else 0.0))
	var w1 = sin(st * 23.0) * 0.6 + sin(st * 37.0) * 0.4
	var w2 = sin(st * 19.0 + 1.0) * 0.6 + sin(st * 41.0) * 0.4
	var w3 = sin(st * 5.3)
	var breath = sin(st * 2.2) * 0.02
	var step = ez.call(43.6, 45.2) * 0.5 + ez.call(46.4, 48.0) * 0.5
	var knee = ez.call(48.0, 48.7)
	var fall = game.ease_io(clampf((st - 49.1) / 0.45, 0, 1))
	var dead = ez.call(53.2, 55.0)
	var crawl = ez.call(50.4, 51.6) * 0.18 + ez.call(52.0, 53.0) * 0.14
	var born = clampf((st - 57.6) / 0.25, 0, 1)
	var base = spos + Vector3(-0.25 * step, 0, 1.3 * step + crawl)
	suit.position = base + Vector3(w1 * hit * 0.06, 0.05 - 0.36 * knee * (1 - fall) + 0.16 * fall, w2 * hit * 0.05)
	suit.rotation = Vector3(-0.25 * hit + 0.12 * pain * (1 - fall) + 1.42 * fall, w2 * pain * 0.1 + w3 * pain * 0.16 * (1 - fall), w1 * pain * 0.07 + 0.1 * step * (1 - knee))
	hd.rotation = Vector3(0.1 - 0.7 * ez.call(40.2, 40.7) * (1 - ez.call(42.4, 43.4)) + 0.35 * ez.call(44.0, 45.0) * (1 - fall) - 0.75 * fall * (1 - dead) + 0.3 * dead * fall + w1 * hit * 0.4, w2 * pain * 0.32 + 0.4 * dead, 0.05 + w3 * pain * 0.25 + 0.35 * dead)
	if born > 0:
		hd.rotation = hd.rotation.lerp(Vector3(-1.3, 0.0, 0.12), born)
	ch.rotation = Vector3(0.05 + breath + 0.45 * ez.call(41.0, 43.0) * (1 - fall) + w1 * hit * 0.2, w2 * pain * 0.1, 0)
	for an in ["arm_L", "arm_R"]:
		var sg = -1.0 if an == "arm_L" else 1.0
		var ar: Node3D = ch.get_node(an)
		var up = ez.call(39.5, 40.0)
		var grab = ez.call(41.4, 42.2) * (1 - fall)               # svírá si hruď
		var reach = fall * (1.0 if sg > 0 else 0.55) * (1 - dead * 0.25)
		ar.rotation = Vector3(-1.9 * up * (1 - grab) * (1 - fall) - 1.1 * grab - 2.75 * reach + w1 * pain * 0.35 * (1 - fall), sg * -0.35 * grab, sg * (0.1 + 0.7 * up * (1 - grab) * (1 - fall) - 0.45 * grab) + w2 * pain * 0.2)
		var fo: Node3D = ar.get_node("forearm")
		fo.rotation.x = -0.4 * up * (1 - grab) * (1 - fall) - 1.35 * grab + (sin(st * 7.0) * 0.12 * (1 - dead) - 0.15) * fall
	for ln in ["leg_L", "leg_R"]:
		var sg = -1.0 if ln == "leg_L" else 1.0
		var lg: Node3D = suit.get_node(ln)
		lg.rotation.x = -1.2 * knee * (1 - fall) + sin(st * 6.0) * 0.35 * sg * (1.0 if step > 0.02 and step < 0.98 and absf(step - 0.5) > 0.02 else 0.0) * (1 - knee) + sin(st * 11.0 * (1 - dead * 0.7)) * 0.08 * fall * (1.0 - dead)
		lg.get_node("shin").rotation.x = 1.9 * knee * (1 - fall) + 0.15 * fall
	# kamera: střihy
	var jolt = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (hit * 0.035 + pain * 0.006)
	var fov = 62.0
	if st < 26.0:
		cam.position = W + Vector3(1.6, 1.62, 6.0)
		cam.look_at(dpos + Vector3(0, 1.3, -2))
	elif st < 36.9:
		cam.position = (W + Vector3(1.6, 1.62, 6.0)).lerp(spos + Vector3(1.3, 1.45, 3.2), ez.call(27.0, 30.0))
		cam.look_at((dpos + Vector3(0, 1.3, -2)).lerp(spos + Vector3(0, 1.1, 0), ez.call(26.0, 28.0)))
	elif st < 40.2:          # detail zámků na hrudi
		cam.position = spos + Vector3(-0.55 + (st - 36.9) * 0.1, 1.45, 1.25) + jolt
		cam.look_at(spos + Vector3(0, 1.38, 0.2))
		fov = 50.0
	elif st < 43.4:          # tvář: oči D. uvnitř
		cam.position = hd.global_position + Vector3(0.28, 0.12, 1.25 - (st - 40.2) * 0.08) + jolt
		cam.look_at(hd.global_position + Vector3(0, 0.22, 0.1))
		fov = 48.0
	elif st < 49.0:          # potácí se ke kameře
		cam.position = spos + Vector3(1.5 - (st - 43.4) * 0.12, 0.75, 4.1) + jolt
		cam.look_at(base + Vector3(0, 1.05 - 0.35 * knee, 0))
	elif st < 53.4:          # na zemi: natahuje ruku k nám
		cam.position = spos + Vector3(0.55, 0.28, 5.1) + jolt * 0.5
		cam.look_at(base + Vector3(0.1, 0.35, 1.6))
		fov = 50.0
	elif st < 57.3:          # shora, kaluž roste
		var u = ez.call(53.4, 57.6)
		cam.position = base + Vector3(0.9, 2.3 + u * 1.5, 1.9)
		cam.look_at(base + Vector3(0.0, 0.0, 0.8))
	else:                     # Hollow Hare zvedne hlavu
		cam.position = spos + Vector3(0.15, 0.42, 5.0 - ez.call(57.6, 58.0) * 0.45) + jolt
		cam.look_at(hd.global_position + Vector3(0, 0.15, 0.1))
		fov = 46.0
	cam.fov = fov
	# krev: stříkne z každého trnu, pak vytéká
	if st > 39.4 and st < 52.0:
		for i in n_in:
			var rt: float = st - ROD_T[i]
			var rate = 160.0 * exp(-rt * 3.0) + (10.0 if st < 49 else 3.0)
			if randf() < rate * dt:
				var nd: Node3D = sl.rods[i].get_parent()
				for q in (4 if rt < 0.15 else 1):
					_spurt(nd.global_position, nd.global_transform.basis.y.normalized() * (2.2 * exp(-rt * 2.0) + 0.4))
	_blood_tick(dt)
	var pr = clampf((st - 44.0) / 12.0, 0, 1)
	pool.visible = pr > 0
	pool.global_position = Vector3(base.x, 0.062, base.z + 0.3 + 0.8 * fall)
	pool.scale = Vector3(1.0, 1.0, 1.25) * maxf(0.01, pr * 1.9)
	if st > 36.9:
		var key = 1.5 if st < 57.3 else 0.35
		game.red_light.light_energy = key if (st < 39.4 or st > 47.0 or int(st * 9) % 4 != 0) else 0.25
		game.red_light.light_color = Color("#ffb090") if st < 39.4 else Color("#ff5a48")
		game.red_light.omni_range = 7.0
		game.red_light.global_position = base + Vector3(1.1, 2.1, 2.2)
	if born > 0:
		game.coc_light.global_position = hd.global_position + Vector3(0, 0.3, 0.9)

func _spurt(p: Vector3, dir := Vector3.ZERO) -> void:
	var i = bl_i % 400
	bl_i += 1
	bl_p[i] = p
	var a = randf() * TAU
	bl_v[i] = Vector3(cos(a) * randf_range(0.4, 1.6), randf_range(0.5, 2.6), abs(sin(a)) * randf_range(0.4, 1.6))
	if dir != Vector3.ZERO:
		bl_v[i] = dir * randf_range(0.5, 1.2) + Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 1.2), randf_range(-0.5, 0.5))
	bl_l[i] = randf_range(1.2, 6.0)

func _blood_tick(dt: float) -> void:
	var mm = bl_mm.multimesh
	for i in 400:
		if bl_l[i] <= 0:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
			continue
		bl_l[i] -= dt
		var v = bl_v[i]
		v.y -= 9.8 * dt
		var p = bl_p[i] + v * dt
		if p.y < 0.07:
			p.y = 0.07
			v = Vector3.ZERO
			pass
		bl_v[i] = v
		bl_p[i] = p
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(1.6, 0.2, 1.6) if p.y <= 0.075 else Vector3.ONE), p))

func draw(h, t: float) -> void:
	var st: float = S.t
	h.vignette(0.7)
	if st < 1.2:
		h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, 1 - st / 1.2))
	var cur = null
	for s in subs():
		if st >= s[0] and st < s[0] + 3.6:
			cur = s
	if cur:
		var bw: float = clampf(h.tw(cur[2], 18) + 50, 500, 1180)
		h.rr(h.HW / 2 - bw / 2, 592, bw, 60, 4, Color(0.02, 0, 0, 0.8))
		h.rect(h.HW / 2 - bw / 2, 592, 4, 60, h.R_MAIN)
		if cur[1] != "":
			h.txt(cur[1], h.HW / 2 - bw / 2 + 18, 612, 14, "#9fd0ff" if cur[1] != "D." else "#ff8080")
		h.txt(cur[2], h.HW / 2, 638, 18, "#ffffff", "center")
	if S.k == "drive":
		if st < 3.0:
			h.vhs_title("ELM STREET", h.HW / 2, 330, 44, "center")
			h.txt("6:20 AM" if S.cop else "2:58 AM", h.HW / 2, 372, 20, "#ffb0b0", "center")
		if not S.cop and st > 15.5:
			h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, clampf((st - 15.5) / 1.4, 0, 1)))
		if st > 11.5 and st < 44 and S.cop:
			h.rect(0, 0, h.HW, h.HH, Color(1, 0, 0, 0.05) if int(st * 7) % 2 == 0 else Color(0, 0.1, 1, 0.05))
		if st > 46.0 and S.cop:
			h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, clampf((st - 46.0) / 1.5, 0, 1)))
		h.big_btn(h.HW - 200, 660, 176, 40, "SKIP ▶", "dskip", _finish_drive, true, 16, true)
		return
	if S.k == "stage":
		if st > 15.4 and st < 20.8:
			h.txt("▶ PLAY   JUN 08 1997", 40, 60, 24, "#ffffff")
			h.noise(0.03)
		elif (st > 14.6 and st < 15.4) or (st > 20.8 and st < 21.4):
			h.noise(0.22)
		var wh = clampf((st - 32.0) / 5.0, 0, 1)
		if wh > 0:
			h.rect(0, 0, h.HW, h.HH, Color(1, 1, 1, wh))
		if st > 37.4:
			h.txt("6:00 AM", h.HW / 2, 300, 96, "#141414", "center")
			h.txt("NIGHT 7 COMPLETE", h.HW / 2, 350, 26, "#7a0000", "center")
			if S.after == 1 and not game.replaying:
				h.txt("Vojtech: The arcade lives… You'll come back.", h.HW / 2, 410, 20, "#2a2a2a", "center")
				if game.fin_pick == null:
					for i in game.D.FIN_C.size():
						var k: String = game.D.FIN_C[i][0]
						h.rect(h.HW / 2 - 190, 440 + i * 62, 380, 52, "#1a0404")
						h.big_btn(h.HW / 2 - 190, 440 + i * 62, 380, 52, game.D.FIN_C[i][1], "fc" + k, func(): game.fin_choose(k), true, 18, true)
				elif game.D.FIN_R.has(game.fin_pick):
					h.txt(game.D.FIN_R[game.fin_pick], h.HW / 2, 470, 20, "#7a0000", "center")
		else:
			h.big_btn(h.HW - 200, 660, 176, 40, "SKIP ▶", "stskip", func(): S.t = maxf(S.t, 37.0), true, 16, true)
		return
	if S.k == "arrest":
		if st > 8 and st < 24:
			h.rect(0, 0, h.HW, h.HH, Color(1, 0, 0, 0.06) if int(st * 6) % 2 == 0 else Color(0, 0.1, 1, 0.06))
		if st > 24.5:
			h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, clampf((st - 24.5) / 1.5, 0, 1)))
		h.btn(h.HW - 220, 24, 196, 44, "SKIP ▶", "askip", _finish_arrest, true, 16)
	else:
		if st > 20.6 and st < 21.6:
			h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, 1.0 - absf(st - 21.1) * 2))
		if st > 39.4 and st < 53.0:
			h.noise(0.02 + randf() * 0.03)
			for i in ROD_T.size():
				var rt: float = st - ROD_T[i]
				if rt > 0 and rt < 0.09:
					h.rect(0, 0, h.HW, h.HH, Color(0.75, 0, 0, 0.4))
			_lens(h, st)
		if st > 53.4 and st < 53.7:
			h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, 1 - (st - 53.4) / 0.3))
		if st > 57.0 and st < 57.5:
			h.rect(0, 0, h.HW, h.HH, "#000000")
		if st > 59.0:
			h.rect(0, 0, h.HW, h.HH, "#000000")
			if st > 60.0:
				h.vhs_title("THE TRUTH", h.HW / 2, 270, 52, "center")
				h.txt("It was D. You were just the one meant to return to the scene of the crime.", h.HW / 2, 340, 19, "#dddddd", "center")
				h.txt("D. stayed trapped inside Hollow Bunny. That is how Hollow Hare was born.", h.HW / 2, 374, 19, "#ff8080", "center")
				h.txt("A new owner bought the warehouse, with him still inside.", h.HW / 2, 408, 18, "#ffb030", "center")
				h.txt("October 2024. It opens as a horror attraction: FRIGHTS & HIDES.", h.HW / 2, 436, 18, "#ffb030", "center")
			if st > 61.5:
				h.big_btn(h.HW / 2 - 150, 490, 300, 56, "MENU", "pmenu", end_prison, true, 20, true)
		else:
			h.big_btn(h.HW - 200, 660, 176, 40, "SKIP ▶", "pskip", func(): S.t = 59.5, true, 16, true)

## krev na objektivu při potácení
func _lens(h, st: float) -> void:
	if st < 41.2: return
	seed(9)
	for i in 16:
		var born: float = 41.2 + i * 0.35
		var x = randf() * h.HW
		var y = randf() * h.HH * 0.8
		var r = randf_range(5, 26)
		if st > born and st < 49.0:
			var a = 0.75 * (1.0 - clampf((st - 47.5) / 1.5, 0, 1))
			var run = minf(60, (st - born) * randf_range(4, 16))
			h.draw_circle(Vector2(x, y), r, Color(0.35, 0, 0.01, a))
			h.draw_circle(Vector2(x + r * 0.3, y + r * 0.4), r * 0.75, Color(0.5, 0.01, 0.02, a))
			h.rect(x - r * 0.18, y, r * 0.36, r + run, Color(0.4, 0, 0.01, a))
	randomize()
