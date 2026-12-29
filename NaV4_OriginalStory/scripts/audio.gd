extends Node
## Zvuk NaV2: efekty a hlas pana Vojtěcha jsou předrenderované z původního syntezátoru Remasteru.

var game
var AUD: Dictionary
var cache = {}
var NV := {}          # text -> soubor
var NVL := []         # [kdo, kdy, text]
var ambient: AudioStreamPlayer
var menu: AudioStreamPlayer
const PANS = [-1.0, -0.6, -0.3, 0.0, 0.3, 0.6, 1.0]

func _ready() -> void:
	AUD = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
	var nv = JSON.parse_string(FileAccess.get_file_as_string("res://data/nightmare_voices.json"))
	# původní nahrávky Emy, anglické titulky
	NV = {"Mum? Dad?": "e0.wav", "That storm again.": "e1.wav", "Something is behind the door.": "e2.wav", "They are scared of the light. Dad said so.": "e3.wav", "It's morning. It was just a dream.": "e4.wav"}
	for f in nv:
		NV[nv[f][2]] = f
		NVL.append(nv[f])
	# věty z miniher: „kdo|text“ -> soubor
	var mv = JSON.parse_string(FileAccess.get_file_as_string("res://data/mini_voices.json"))
	for f in mv:
		NV[mv[f][0] + "|" + mv[f][2]] = f
	for p in PANS:
		var i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, "pan" + str(p))
		AudioServer.set_bus_send(i, "Master")
		if p != 0.0:
			var e = AudioEffectPanner.new()
			e.pan = p
			AudioServer.add_bus_effect(i, e)
	for b in ["amb", "music"]:
		var i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_send(i, "Master")
	ambient = AudioStreamPlayer.new()
	ambient.bus = "amb"
	var s: AudioStreamWAV = _stream("res://sfx/ambient.wav").duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	ambient.stream = s
	add_child(ambient)
	menu = AudioStreamPlayer.new()
	menu.bus = "music"
	var ms = load("res://audio/menu.mp3")
	if ms is AudioStreamMP3:
		ms.loop = true
	menu.stream = ms
	add_child(menu)

func _bus(pan: float) -> String:
	var best = 0.0
	var bd = 9.0
	for p in PANS:
		if absf(p - pan) < bd:
			bd = absf(p - pan)
			best = p
	return "pan" + str(best)

func _stream(path: String) -> AudioStream:
	if not cache.has(path):
		cache[path] = load(path)
	return cache[path]

func _play(stream: AudioStream, vol: float, pan: float) -> AudioStreamPlayer:
	var p = AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = linear_to_db(maxf(0.0001, vol))
	p.bus = _bus(pan)
	p.set_meta("fr", Engine.get_process_frames())
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p

## vol = poměr k nahrané hlasitosti
func sfx(name: String, vol := 1.0, pan := 0.0) -> void:
	if not ResourceLoader.exists("res://sfx/" + name + ".wav"):
		return
	_play(_stream("res://sfx/" + name + ".wav"), clampf(vol, 0.02, 2.5) * float(game.st_get("vol_sfx", 1.0)), pan)

## nahrávka ve voice/ podle názvu (wav, ogg nebo mp3), jinak ""
func _file(f: String) -> String:
	for e in [".wav", ".mp3", ".ogg"]:
		if ResourceLoader.exists("res://voice/" + f.get_basename() + e):
			return "res://voice/" + f.get_basename() + e
	return ""
func _say(path: String, vol: float, pan: float) -> float:
	var st = _stream(path)
	# nové nahrávky (mp3) jsou o hodně hlasitější než původní wav, srovnané s bouřkou a ukolébavkou
	if path.ends_with(".mp3"):
		vol *= 0.6
	_play(st, vol / 0.9 * float(game.st_get("vol_voice", 1.0)), pan)
	return st.get_length()

## hlas: vrací délku v sekundách
func voice(text: String, vol := 0.55, pan := 0.0) -> float:
	var v = AUD.voice.get(text)
	if v == null and NV.has(text):
		# hlasy nočních můr: stačí nahrát soubor do voice/, do té doby jen titulek
		var p = _file("en_" + NV[text])
		if p == "":
			p = _file(NV[text])
		return _say(p, vol, pan) if p != "" else clampf(text.length() * 0.055, 1.8, 5.0)
	if v == null:
		sfx("click", 0.5)
		return clampf(text.length() * 0.07, 2.0, 8.0)
	# anglická verze má přednost před původní českou
	var en = _file("en_" + v.f)
	return _say(en if en != "" else "res://voice/" + v.f, vol, pan)

const MINI_WHO := {"E": "ema", "F": "vojtech", "B": "hollow", "G": "d", "A": "anicka", "K": "dite", "C": "cocoa", "V": "voxie", "N": "kazeta"}
## věta z minihry; 0.0 = zatím bez nahrávky
func mini_voice(who: String, text: String, vol := 0.85) -> float:
	var p = _file(NV.get(MINI_WHO.get(who, who) + "|" + text, "-"))
	return _say(p, vol, 0.0) if p != "" else 0.0

func apply_volumes() -> void:
	for b in ["amb", "music"]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), linear_to_db(maxf(0.0001, game.st_get("vol_" + b, 1.0))))

func start_ambient() -> void:
	if not ambient.playing:
		ambient.play()
func stop_ambient() -> void:
	ambient.stop()
func start_menu_song() -> void:
	if menu.playing:
		return
	menu.volume_db = -40
	menu.play()
	if menu_tw:
		menu_tw.kill()
	menu_tw = create_tween()
	menu_tw.tween_property(menu, "volume_db", linear_to_db(0.8), 1.5)
var menu_tw: Tween
func stop_menu_song() -> void:
	kill_menu_song()     # hned a vždy: doběh tlumení dřív přesahoval do hry

# ------------------------------------------------------------------ hlídač zvuku
## Volá se každý snímek: písnička z menu ani hlasy nesmí přesáhnout do jiné scény.
const MENU_OK := ["menu", "extras", "custom", "settings", "devmenu", "loading"]
const QUIET := ["menu", "extras", "custom", "settings", "devmenu", "mini", "tape", "win", "news", "ending", "end"]
const HUSH := ["menu", "extras", "custom", "settings", "devmenu", "win"]     # tady nová věta nikdy nezačíná s příchodem
var _g_key := ""
var _g_line = null
var _g_fr := 0
func guard(scene: String, key: String, line = null) -> void:
	if menu.playing and not scene in MENU_OK:
		kill_menu_song()
	if ambient.playing and scene in QUIET:
		ambient.stop()
	if key != _g_key:
		if scene in HUSH:
			_g_fr = Engine.get_process_frames() + 1
		if line == null or scene in QUIET:
			cut_voices(scene in ["menu", "extras"] or _g_key in ["menu", "extras"])
	elif _g_line != null and not is_same(line, _g_line):
		cut_voices()       # přeskočená věta domluví hned
	_g_key = key
	_g_line = line
	_g_fr = Engine.get_process_frames()
## utne rozjeté hlasy (all = i dlouhé efekty); co začalo teď s novou scénou, hraje dál
func cut_voices(all := false) -> void:
	for c in get_children():
		if c is AudioStreamPlayer and c.has_meta("fr") and int(c.get_meta("fr")) < _g_fr and (all or c.stream.resource_path.begins_with("res://voice/")):
			c.remove_meta("fr")
			var t := create_tween()
			t.tween_property(c, "volume_db", -50.0, 0.15)
			t.tween_callback(c.queue_free)
func kill_menu_song() -> void:
	if menu_tw:
		menu_tw.kill()
		menu_tw = null
	menu.stop()
