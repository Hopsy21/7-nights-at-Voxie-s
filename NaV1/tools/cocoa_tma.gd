extends SceneTree
# Testovací místnost: Cocoa ve tmě – kontrola svítících očí.
# godot --path NaV1 -s tools/cocoa_tma.gd
var heads = []
var tex = {}
func _init():
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.01, 0.015)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.05, 0.05, 0.08)
	e.glow_enabled = true
	env.environment = e
	root.add_child(env)
	# podlaha a zeď
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(8, 8); fl.mesh = pm
	root.add_child(fl)
	var lamp := OmniLight3D.new(); lamp.position = Vector3(1.5, 2.2, 1.5); lamp.light_energy = 0.0; lamp.omni_range = 6
	root.add_child(lamp)
	var coc: Node3D = load("res://models/cocoa.glb").instantiate()
	root.add_child(coc)
	tex.open = load("res://models/cocoa_open.png")
	tex.blink = load("res://models/cocoa_blink.png")
	tex.glow = load("res://models/cocoa_open_glow.png")
	for mi in coc.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var head = String(m.name).begins_with("Head") or String(m.get_parent().name).begins_with("Head")
		for si in m.mesh.get_surface_count():
			var sm = m.get_active_material(si)
			if sm is StandardMaterial3D:
				var lo: StandardMaterial3D = sm.duplicate()
				lo.metallic = 0.0; lo.metallic_specular = 0.3; lo.roughness = 0.75
				m.set_surface_override_material(si, lo)
				if head and lo.albedo_texture != null: heads.append(lo)
	if heads.is_empty():
		for mi in coc.find_children("*", "MeshInstance3D", true, false):
			for si in mi.mesh.get_surface_count():
				var mm = mi.get_surface_override_material(si)
				if mm is StandardMaterial3D and mm.albedo_texture != null: heads.append(mm)
	var aabb := AABB()
	for mi in coc.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge(mi.global_transform * mi.get_aabb())
	var c := aabb.get_center(); var h := aabb.size.y
	var cam := Camera3D.new(); root.add_child(cam)
	cam.position = c + Vector3(0, h * 0.1, h * 2.6); cam.look_at(c)
	print("heads: ", heads.size())
	for i in 3: await process_frame
	var shots = [["1_tma_oci_otevrene", false, 0.0], ["2_tma_oci_zavrene", true, 0.0], ["3_lampa_oci_otevrene", false, 1.2]]
	for s in shots:
		set_eyes(s[1]); lamp.light_energy = s[2]
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png("user://" + s[0] + ".png")
	quit()
func set_eyes(closed):
	for m in heads:
		m.albedo_texture = tex.blink if closed else tex.open
		m.next_pass = null
		m.emission_enabled = not closed
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
		m.emission_energy_multiplier = 1.6
		m.emission_texture = tex.glow
