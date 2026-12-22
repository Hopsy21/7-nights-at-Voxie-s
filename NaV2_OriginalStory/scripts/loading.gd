extends CanvasLayer
## Načítání při spuštění: nejdřív „preloading“ (tmavá záře), pak animovaný Voxie dané hry, pak menu.
## Snímky jsou v res://loading/ (pre00.jpg…, vox00.jpg…), délky v timing.txt.

var frames_pre := []
var frames_vox := []
var dur_pre := 4.5
var dur_vox := 2.16
var t := 0.0
var rect: TextureRect

func _ready() -> void:
	layer = 100
	var tm = FileAccess.get_file_as_string("res://loading/timing.txt").split(" ")
	var n_pre = int(tm[0]) if tm.size() > 3 else 45
	var n_vox = int(tm[2]) if tm.size() > 3 else 24
	if tm.size() > 3:
		dur_pre = float(tm[1]) / 1000.0
		dur_vox = float(tm[3]) / 1000.0
	for i in n_pre:
		frames_pre.append(load("res://loading/pre%02d.jpg" % i))
	for i in n_vox:
		frames_vox.append(load("res://loading/vox%02d.jpg" % i))
	var bg = ColorRect.new()
	bg.color = Color(0.07, 0.047, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	rect = TextureRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(rect)
	_show()

func _show() -> void:
	if t < dur_pre:
		rect.texture = frames_pre[mini(frames_pre.size() - 1, int(t / dur_pre * frames_pre.size()))]
	else:
		var k = (t - dur_pre) / dur_vox
		rect.texture = frames_vox[mini(frames_vox.size() - 1, int(k * frames_vox.size()))]

func _process(delta: float) -> void:
	t += minf(delta, 0.1)
	if t >= dur_pre + dur_vox + 0.3:
		queue_free()
		return
	_show()

## během načítání nic nepouštět do hry (dotyky, klávesy)
func _input(_e: InputEvent) -> void:
	get_viewport().set_input_as_handled()
