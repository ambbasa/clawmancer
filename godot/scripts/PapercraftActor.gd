class_name PapercraftActor
extends RefCounted

static func _make_net_mat(tex: Texture2D, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := PapercraftBuilder.make_ground_shader_mat(tex, Vector2.ONE, leak)
	sm.set_shader_parameter("wrap_amount", 0.36)
	sm.set_shader_parameter("tint_color", tint)
	return sm

static func _make_net_box(size: Vector3, tex: Texture2D, leak: Color, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PapercraftStructures.make_net_box_mesh(size)
	mi.material_override = _make_net_mat(tex, leak, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _make_tapered_box(bot: Vector2, top: Vector2, h: float, tex: Texture2D, leak: Color, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PapercraftStructures.make_tapered_net_box_mesh(bot, top, h)
	mi.material_override = _make_net_mat(tex, leak, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _make_wedge(size: Vector3, tex: Texture2D, leak: Color, tint: Color = Color.WHITE, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PapercraftStructures.make_folded_wedge_mesh(size)
	mi.material_override = _make_net_mat(tex, leak, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _net_or_fallback(unit_id: String, part: String, family: String) -> Texture2D:
	var p1 := "res://assets/pc_v2/nets/%s_%s.png" % [unit_id, part]
	if ResourceLoader.exists(p1):
		return PapercraftStructures.get_net_tex("%s_%s.png" % [unit_id, part])
	return PapercraftStructures.get_net_tex("%s_%s.png" % [family, part])

static func build_actor(_tex: Texture2D, scale_val: float, star_tier: int, unit_id: String, _tier3_id: String, leak: Color, fold_ratio: float, fold_patches: Array) -> Node3D:
	var root := Node3D.new()

	# Soft dark-indigo contact shadow disc
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.34 if star_tier >= 3 else 0.30
	cm.bottom_radius = cm.top_radius
	cm.height = 0.008
	sh.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.05, 0.07, 0.14, 0.45)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.position.y = 0.008
	root.add_child(sh)

	# 2-Star Teal / 3-Star Gold Foil Base Plinth Ring
	if star_tier >= 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.28
		tm.outer_radius = 0.36 if star_tier >= 3 else 0.33
		ring.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color("#ffd93d") if star_tier >= 3 else Color("#72efdd")
		rmat.emission_enabled = true
		rmat.emission = Color("#ffb703") if star_tier >= 3 else Color("#38b2ac")
		rmat.emission_energy_multiplier = 0.65 if star_tier >= 3 else 0.40
		rmat.roughness = 0.40
		ring.material_override = rmat
		ring.position.y = 0.022
		root.add_child(ring)

	if fold_ratio >= 0.80 and star_tier < 3:
		var ready_ring := MeshInstance3D.new()
		var rtm := TorusMesh.new()
		rtm.inner_radius = 0.37
		rtm.outer_radius = 0.43
		ready_ring.mesh = rtm
		var rrmat := StandardMaterial3D.new()
		rrmat.albedo_color = Color("#ffd93d")
		rrmat.emission_enabled = true
		rrmat.emission = Color("#ffb703")
		rrmat.emission_energy_multiplier = 0.85
		ready_ring.material_override = rrmat
		ready_ring.position.y = 0.032
		root.add_child(ready_ring)

	var hinge := Node3D.new()
	hinge.name = "Hinge"

	if unit_id.begins_with("enemy:") or unit_id.begins_with("boss:"):
		_build_enemy_origami(hinge, unit_id, leak)
	else:
		_build_hero_origami(hinge, unit_id if unit_id != "" else "warrior", star_tier, leak, fold_ratio, fold_patches)

	var all_mats: Array[ShaderMaterial] = []
	PapercraftBuilder.collect_paper_mats(hinge, all_mats)
	hinge.set_meta("cutout_mats", all_mats)
	root.add_child(hinge)
	root.scale = Vector3.ONE * (scale_val * 1.15 * (1.0 + clampf(fold_ratio, 0.0, 1.0) * 0.08))
	return root

static func _build_hero_origami(hinge: Node3D, unit_id: String, star_tier: int, leak: Color, fold_ratio: float, fold_patches: Array) -> void:
	var u_def := GameData.get_unit(unit_id)
	var family := str(u_def.get("family", unit_id))
	if family == "":
		family = "warrior"
	var head_tex := _net_or_fallback(unit_id, "head", family)
	var torso_tex := _net_or_fallback(unit_id, "torso", family)
	var limb_tex := _net_or_fallback(unit_id, "limb", family)
	var kraft_tex := PapercraftStructures.get_net_tex("prop_kraft_tape.png")
	var gold_tex := PapercraftStructures.get_net_tex("prop_gold_foil.png")
	var ruler_tex := PapercraftStructures.get_net_tex("prop_ruler.png")
	var pencil_tex := PapercraftStructures.get_net_tex("prop_pencil.png")
	var news_tex := PapercraftStructures.get_net_tex("prop_newspaper.png")
	var blade_tex := PapercraftStructures.get_net_tex("prop_blade_silver.png")
	var horse_tex := PapercraftStructures.get_net_tex("prop_origami_horse.png")

	var model_root := Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = 0.52
	hinge.add_child(model_root)

	var is_cavalry := (family == "cavalry")
	var y_off := 0.16 if is_cavalry else 0.0

	# Legs
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	leg_l.position = Vector3(-0.10, 0.28 + y_off, 0.0)
	var ll_m := _make_net_box(Vector3(0.13, 0.27, 0.14), limb_tex, leak)
	ll_m.position.y = -0.135
	leg_l.add_child(ll_m)
	model_root.add_child(leg_l)

	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	leg_r.position = Vector3(0.10, 0.28 + y_off, 0.0)
	var lr_m := _make_net_box(Vector3(0.13, 0.27, 0.14), limb_tex, leak, Color("#f2ece2"))
	lr_m.position.y = -0.135
	leg_r.add_child(lr_m)
	model_root.add_child(leg_r)

	# Cavalry 3D Folded Origami Horse or Clockwork Tank Mount
	if is_cavalry:
		var mount := Node3D.new()
		mount.position = Vector3(0.0, 0.22, 0.04)
		if unit_id == "clockwork":
			var hull := _make_tapered_box(Vector2(0.46, 0.64), Vector2(0.38, 0.52), 0.26, torso_tex, leak)
			mount.add_child(hull)
			var cannon := _make_net_box(Vector3(0.08, 0.08, 0.38), blade_tex, leak)
			cannon.position = Vector3(0.0, 0.10, 0.34)
			mount.add_child(cannon)
			var wkey := _make_net_box(Vector3(0.18, 0.12, 0.04), gold_tex, leak)
			wkey.name = "SpinProp"
			wkey.position = Vector3(0.0, 0.06, -0.36)
			mount.add_child(wkey)
		else:
			var hbody := _make_tapered_box(Vector2(0.32, 0.62), Vector2(0.28, 0.56), 0.24, horse_tex, leak)
			mount.add_child(hbody)
			var hneck := _make_wedge(Vector3(0.16, 0.28, 0.26), horse_tex, leak)
			hneck.position = Vector3(0.0, 0.20, 0.28)
			hneck.rotation.x = -0.35
			mount.add_child(hneck)
			var htail := _make_wedge(Vector3(0.10, 0.14, 0.24), gold_tex, leak)
			htail.position = Vector3(0.0, 0.08, -0.34)
			htail.rotation.x = 0.45
			mount.add_child(htail)
		model_root.add_child(mount)

	# Torso + 3D Folded Backpack
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0.0, 0.44 + y_off, 0.0)
	if family == "mage":
		torso.add_child(_make_tapered_box(Vector2(0.42, 0.30), Vector2(0.32, 0.24), 0.34, torso_tex, leak))
	else:
		torso.add_child(_make_net_box(Vector3(0.36, 0.31, 0.25), torso_tex, leak))
	var pack := _make_net_box(Vector3(0.26, 0.26, 0.13), kraft_tex, leak)
	pack.position = Vector3(0.0, 0.02, -0.18)
	torso.add_child(pack)

	# Physical Fold-Merge ("덧접기") 3D Origami Armor Layers
	for pi in range(mini(fold_patches.size(), 4)):
		var p_tex := PixelHeroArt.get_washi_paper_texture(Color(str(fold_patches[pi])))
		if pi < 2:
			var sx := -0.22 if pi == 0 else 0.22
			var pauldron := _make_net_box(Vector3(0.16, 0.10, 0.22), p_tex, leak)
			pauldron.position = Vector3(sx, 0.13, 0.0)
			pauldron.rotation.z = 0.24 if pi == 0 else -0.24
			torso.add_child(pauldron)
		else:
			var fin := _make_wedge(Vector3(0.12, 0.18, 0.22), p_tex, leak)
			fin.position = Vector3(-0.08 if pi == 2 else 0.08, 0.12, -0.26)
			fin.rotation.x = -0.35
			torso.add_child(fin)
	if fold_ratio >= 0.5:
		var wax := _make_net_box(Vector3(0.10, 0.10, 0.03), PixelHeroArt.get_washi_paper_texture(Color("#d94e4e")), leak)
		wax.position = Vector3(0.0, 0.04, -0.25)
		wax.rotation.z = 0.785
		torso.add_child(wax)

	# 3-Star Gold Foil Origami Wings
	if star_tier >= 3:
		var gw := Node3D.new()
		gw.name = "GoldWings"
		gw.position = Vector3(0.0, 0.08, -0.24)
		for side: float in [-1.0, 1.0]:
			for wi in range(3):
				var vane := _make_wedge(Vector3(0.14, 0.42 - float(wi) * 0.06, 0.05), gold_tex, leak)
				vane.position = Vector3(side * (0.18 + float(wi) * 0.12), 0.14 - float(wi) * 0.08, -0.02 * float(wi))
				vane.rotation.z = side * (0.42 + float(wi) * 0.28)
				vane.rotation.y = side * 0.22
				gw.add_child(vane)
		torso.add_child(gw)
	model_root.add_child(torso)

	# Head + Class 3D Folded Headgear
	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.0, 0.65 + y_off, 0.02)
	var hbox := _make_net_box(Vector3(0.42, 0.39, 0.38), head_tex, leak)
	hbox.position.y = 0.19
	head.add_child(hbox)

	match family:
		"warrior":
			for side: float in [-1.0, 1.0]:
				var flap_tex := gold_tex if unit_id == "paladin" else kraft_tex
				if unit_id == "berserker":
					var horn := _make_wedge(Vector3(0.11, 0.24, 0.14), PixelHeroArt.get_washi_paper_texture(Color("#d62828")), leak)
					horn.position = Vector3(side * 0.22, 0.42, 0.02)
					horn.rotation.z = side * -0.45
					head.add_child(horn)
				else:
					var flap := _make_net_box(Vector3(0.22, 0.04, 0.28), flap_tex, leak)
					flap.position = Vector3(side * 0.18, 0.41, 0.0)
					flap.rotation.z = side * 0.36
					head.add_child(flap)
		"archer":
			var visor := _make_net_box(Vector3(0.44, 0.07, 0.22), kraft_tex, leak)
			visor.position = Vector3(0.0, 0.36, 0.16)
			visor.rotation.x = 0.22
			head.add_child(visor)
			for side: float in [-1.0, 1.0]:
				var gog := _make_net_box(Vector3(0.14, 0.10, 0.08), PixelHeroArt.get_washi_paper_texture(Color("#90e0ef")), leak)
				gog.position = Vector3(side * 0.11, 0.27, 0.21)
				head.add_child(gog)
		"spearman":
			for side: float in [-1.0, 1.0]:
				var crest := _make_wedge(Vector3(0.10, 0.22, 0.16), gold_tex, leak)
				crest.position = Vector3(side * 0.16, 0.43, 0.08)
				crest.rotation.z = side * -0.52
				head.add_child(crest)
		"mage":
			var brim := _make_net_box(Vector3(0.56, 0.04, 0.54), news_tex, leak)
			brim.position = Vector3(0.0, 0.38, -0.02)
			brim.rotation.x = -0.14
			head.add_child(brim)
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02; cm.bottom_radius = 0.21; cm.height = 0.42; cm.radial_segments = 6
			cone.mesh = cm
			cone.material_override = _make_net_mat(news_tex, leak)
			cone.position = Vector3(0.0, 0.58, -0.05)
			cone.rotation.x = -0.22
			head.add_child(cone)
		"cavalry":
			var plume := _make_wedge(Vector3(0.12, 0.20, 0.30), gold_tex, leak)
			plume.position = Vector3(0.0, 0.44, -0.04)
			plume.rotation.x = -0.25
			head.add_child(plume)
		"duelist":
			for side: float in [-1.0, 1.0]:
				var scarf := _make_wedge(Vector3(0.10, 0.08, 0.34), kraft_tex, leak, Color("#2ec4b6"))
				scarf.position = Vector3(side * 0.10, 0.10, -0.26)
				scarf.rotation.y = side * -0.28
				head.add_child(scarf)

	if star_tier >= 3:
		var crown := _make_net_box(Vector3(0.24, 0.10, 0.24), gold_tex, leak)
		crown.position = Vector3(0.0, 0.45, 0.0)
		head.add_child(crown)
	model_root.add_child(head)

	# ArmL + Off-hand
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	arm_l.position = Vector3(-0.24, 0.56 + y_off, 0.02)
	var al_m := _make_net_box(Vector3(0.11, 0.24, 0.11), limb_tex, leak, Color("#ebe2d2"))
	al_m.position = Vector3(-0.02, -0.10, 0.0)
	arm_l.add_child(al_m)
	if family == "warrior":
		var sh := _make_net_box(Vector3(0.06, 0.30, 0.26), gold_tex if unit_id == "paladin" else kraft_tex, leak)
		sh.position = Vector3(-0.07, -0.12, 0.10)
		arm_l.add_child(sh)
	elif family == "spearman":
		var buck := _make_net_box(Vector3(0.05, 0.22, 0.20), kraft_tex, leak)
		buck.position = Vector3(-0.06, -0.10, 0.08)
		arm_l.add_child(buck)
	elif family == "mage":
		var book := _make_net_box(Vector3(0.07, 0.18, 0.15), news_tex, leak)
		book.position = Vector3(-0.05, -0.14, 0.10)
		arm_l.add_child(book)
	elif family == "duelist":
		var off_b := _make_net_box(Vector3(0.03, 0.30, 0.08), blade_tex, leak)
		off_b.position = Vector3(-0.05, -0.18, 0.16)
		off_b.rotation.x = 1.1
		arm_l.add_child(off_b)
	model_root.add_child(arm_l)

	# ArmR + Stationery / Origami Weapon
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	arm_r.position = Vector3(0.24, 0.56 + y_off, 0.02)
	var ar_m := _make_net_box(Vector3(0.11, 0.24, 0.11), limb_tex, leak)
	ar_m.position = Vector3(0.02, -0.10, 0.0)
	arm_r.add_child(ar_m)

	var weap := Node3D.new()
	weap.position = Vector3(0.04, -0.18, 0.10)
	match family:
		"warrior":
			var hilt := _make_net_box(Vector3(0.14, 0.05, 0.06), kraft_tex, leak)
			weap.add_child(hilt)
			var blade := _make_net_box(Vector3(0.04, 0.54, 0.12), blade_tex if unit_id == "berserker" else ruler_tex, leak)
			blade.position = Vector3(0.0, 0.28, 0.0)
			weap.add_child(blade)
			weap.rotation.x = 0.65
		"archer":
			var plane := _make_wedge(Vector3(0.32, 0.08, 0.46), gold_tex if unit_id == "marksman" else news_tex, leak)
			plane.position = Vector3(0.0, 0.04, 0.12)
			weap.add_child(plane)
		"spearman":
			var shaft := MeshInstance3D.new()
			var scm := CylinderMesh.new()
			scm.top_radius = 0.038; scm.bottom_radius = 0.038; scm.height = 0.68; scm.radial_segments = 6
			shaft.mesh = scm
			shaft.material_override = _make_net_mat(gold_tex if unit_id == "dragoon" else pencil_tex, leak)
			shaft.position = Vector3(0.0, 0.18, 0.0)
			weap.add_child(shaft)
			var tip := _make_wedge(Vector3(0.08, 0.16, 0.08), blade_tex, leak)
			tip.position = Vector3(0.0, 0.58, 0.0)
			tip.rotation.x = -PI * 0.5
			weap.add_child(tip)
			weap.rotation.x = 0.85
		"mage":
			var staff := _make_net_box(Vector3(0.06, 0.58, 0.06), kraft_tex, leak)
			staff.position = Vector3(0.0, 0.18, 0.0)
			weap.add_child(staff)
			var orb := _make_net_box(Vector3(0.16, 0.16, 0.16), gold_tex, leak)
			orb.position = Vector3(0.0, 0.50, 0.0)
			orb.rotation = Vector3(0.4, 0.7, 0.4)
			weap.add_child(orb)
			weap.rotation.x = 0.35
		"cavalry":
			var lance := _make_net_box(Vector3(0.05, 0.68, 0.05), pencil_tex, leak)
			lance.position = Vector3(0.0, 0.22, 0.0)
			weap.add_child(lance)
			weap.rotation.x = 0.95
		"duelist":
			if unit_id == "blademaster":
				var pw := Node3D.new()
				pw.name = "SpinProp"
				pw.position = Vector3(0.0, 0.16, 0.12)
				for wi in range(4):
					var fblade := _make_wedge(Vector3(0.09, 0.24, 0.03), blade_tex, leak)
					fblade.rotation.z = float(wi) * PI * 0.5
					fblade.position = Vector3(cos(float(wi) * PI * 0.5) * 0.10, sin(float(wi) * PI * 0.5) * 0.10, 0.0)
					pw.add_child(fblade)
				weap.add_child(pw)
			else:
				var sb := _make_net_box(Vector3(0.03, 0.38, 0.09), blade_tex, leak)
				sb.position = Vector3(0.0, 0.18, 0.0)
				weap.add_child(sb)
				weap.rotation.x = 0.85
	arm_r.add_child(weap)
	model_root.add_child(arm_r)

	hinge.set_meta("is_volumetric", true)
	hinge.set_meta("base_yaw", 0.52)
	hinge.set_meta("model_root", model_root)
	hinge.set_meta("leg_l", leg_l)
	hinge.set_meta("leg_r", leg_r)
	hinge.set_meta("arm_l", arm_l)
	hinge.set_meta("arm_r", arm_r)
	hinge.set_meta("torso", torso)
	hinge.set_meta("head", head)

static func _build_enemy_origami(hinge: Node3D, unit_id: String, leak: Color) -> void:
	var key := unit_id.replace("enemy:", "").replace("boss:", "")
	var tex_name := "boss_%s.png" % key if unit_id.begins_with("boss:") else "enemy_%s.png" % key
	var etex := PapercraftStructures.get_net_tex(tex_name)
	var blade_tex := PapercraftStructures.get_net_tex("prop_blade_silver.png")
	var kraft_tex := PapercraftStructures.get_net_tex("prop_kraft_tape.png")

	var model_root := Node3D.new()
	model_root.name = "ModelRoot"
	model_root.rotation.y = -0.52
	hinge.add_child(model_root)

	var leg_l := Node3D.new(); leg_l.name = "LegL"; leg_l.position = Vector3(-0.12, 0.24, 0.0)
	var ll := _make_net_box(Vector3(0.13, 0.22, 0.14), etex, leak, Color("#e8e0d5"))
	ll.position.y = -0.11; leg_l.add_child(ll); model_root.add_child(leg_l)

	var leg_r := Node3D.new(); leg_r.name = "LegR"; leg_r.position = Vector3(0.12, 0.24, 0.0)
	var lr := _make_net_box(Vector3(0.13, 0.22, 0.14), etex, leak)
	lr.position.y = -0.11; leg_r.add_child(lr); model_root.add_child(leg_r)

	var torso := Node3D.new(); torso.name = "Torso"; torso.position = Vector3(0.0, 0.44, 0.0)
	var head := Node3D.new(); head.name = "HeadPivot"; head.position = Vector3(0.0, 0.64, 0.0)
	var arm_l := Node3D.new(); arm_l.name = "ArmL"; arm_l.position = Vector3(-0.26, 0.46, 0.0)
	var arm_r := Node3D.new(); arm_r.name = "ArmR"; arm_r.position = Vector3(0.26, 0.46, 0.0)

	match key:
		"dust":
			torso.add_child(_make_net_box(Vector3(0.36, 0.42, 0.26), etex, leak))
		"mold":
			torso.add_child(_make_net_box(Vector3(0.46, 0.46, 0.42), etex, leak))
			var shield := _make_net_box(Vector3(0.08, 0.36, 0.36), kraft_tex, leak)
			shield.position = Vector3(-0.10, -0.02, 0.12)
			arm_l.add_child(shield)
		"screw":
			torso.add_child(_make_net_box(Vector3(0.34, 0.24, 0.56), etex, leak))
			var jaw := _make_net_box(Vector3(0.32, 0.14, 0.52), blade_tex, leak)
			jaw.position = Vector3(0.0, 0.18, 0.04)
			jaw.rotation.x = -0.18
			head.add_child(jaw)
		"vac":
			torso.add_child(_make_tapered_box(Vector2(0.52, 0.52), Vector2(0.38, 0.38), 0.48, etex, leak))
		"collector":
			torso.add_child(_make_tapered_box(Vector2(0.46, 0.36), Vector2(0.22, 0.14), 0.46, etex, leak))
			for side: float in [-1.0, 1.0]:
				var ear := _make_net_box(Vector3(0.04, 0.26, 0.18), blade_tex, leak)
				ear.position = Vector3(side * 0.12, 0.24, 0.0)
				ear.rotation.z = side * -0.20
				head.add_child(ear)
		"red_stamp":
			torso.add_child(_make_net_box(Vector3(0.72, 0.32, 0.56), etex, leak))
			var handle := _make_tapered_box(Vector2(0.28, 0.28), Vector2(0.42, 0.42), 0.52, kraft_tex, leak)
			handle.position = Vector3(0.0, 0.38, 0.0)
			head.add_child(handle)
		"shred_roller":
			torso.add_child(_make_net_box(Vector3(0.76, 0.62, 0.58), etex, leak))
			var drum := MeshInstance3D.new()
			drum.name = "SpinProp"
			var dcm := CylinderMesh.new()
			dcm.top_radius = 0.22; dcm.bottom_radius = 0.22; dcm.height = 0.72; dcm.radial_segments = 10
			drum.mesh = dcm
			drum.material_override = _make_net_mat(blade_tex, leak)
			drum.rotation.z = PI * 0.5
			drum.position = Vector3(0.0, -0.06, 0.30)
			torso.add_child(drum)

	model_root.add_child(torso)
	model_root.add_child(head)
	model_root.add_child(arm_l)
	model_root.add_child(arm_r)

	hinge.set_meta("is_volumetric", true)
	hinge.set_meta("base_yaw", -0.52)
	hinge.set_meta("model_root", model_root)
	hinge.set_meta("leg_l", leg_l)
	hinge.set_meta("leg_r", leg_r)
	hinge.set_meta("arm_l", arm_l)
	hinge.set_meta("arm_r", arm_r)
	hinge.set_meta("torso", torso)
	hinge.set_meta("head", head)

static func _linear_leg_angle(phase: float, amp: float) -> float:
	var u := fmod(phase / PI, 2.0)
	if u < 0.0:
		u += 2.0
	if u >= 1.0:
		return amp * (3.0 - 2.0 * u)
	var e := u * u * (3.0 - 2.0 * u)
	return amp * (2.0 * e - 1.0)

static func step_actor_anim(hinge: Node3D, ent: Dictionary, real_dt: float, base_x: float, base_z: float, reduce_flash: bool) -> float:
	var state: String = str(ent.get("anim_state", "idle"))
	var atk_pitch := 0.0
	var atk_swing := 0.0
	if state == "attack":
		ent["anim_t"] = float(ent.get("anim_t", 0.0)) + real_dt
		var at := float(ent["anim_t"])
		if at < 0.095:
			var p := at / 0.095
			atk_pitch = 0.14 * p
			atk_swing = lerpf(0.0, -1.15, p)
		elif at < 0.28:
			var p := (at - 0.095) / 0.185
			atk_pitch = lerpf(0.14, -0.22, p)
			atk_swing = lerpf(-1.15, 1.35, p)
		else:
			ent["anim_state"] = "idle"
			ent["anim_t"] = 0.0

	var ft := float(ent.get("flash_t", 0.0))
	if ft > 0.0:
		ft = maxf(0.0, ft - real_dt)
		ent["flash_t"] = ft
	var flash_v := clampf(ft / 0.13, 0.0, 1.0) * (0.55 if reduce_flash else 1.0)
	var tint := Color.WHITE
	if float(ent.get("buff_t", 0.0)) > 0.0:
		tint = Color(1.08, 1.05, 0.88, 1.0)
	elif float(ent.get("sealed_t", 0.0)) > 0.0:
		tint = Color(0.62, 0.58, 0.72, 1.0)
	if hinge.has_meta("cutout_mats"):
		for sm: ShaderMaterial in hinge.get_meta("cutout_mats"):
			if is_instance_valid(sm):
				sm.set_shader_parameter("flash_amount", flash_v)
				sm.set_shader_parameter("tint_color", tint)

	var px := float(ent.get("prev_x", base_x))
	var pz := float(ent.get("prev_z", base_z))
	var moved := Vector2(base_x - px, base_z - pz).length()
	ent["prev_x"] = base_x
	ent["prev_z"] = base_z
	var wp := float(ent.get("walk_phase", 0.0))
	if moved > 0.0005:
		wp += moved / 0.54 * PI
		ent["walk_phase"] = wp

	var f: PaperMotion.FlapSpring = ent.get("flap")
	var flap_fold := 0.0
	var flap_twist := 0.0
	if f != null:
		f.step_dt(real_dt)
		flap_fold = f.get_fold_angle(-PI * 0.48)
		flap_twist = f.get_twist_angle(0.08)

	var walking := bool(ent.get("is_walking", false))
	var lean_res := PaperMotion.step_lean_spring(float(ent.get("lean", 0.0)), float(ent.get("lean_vel", 0.0)), -0.075 if walking else 0.0, real_dt)
	ent["lean"] = lean_res.x
	ent["lean_vel"] = lean_res.y

	var bt := float(ent.get("breath_t", 0.0)) + real_dt * 2.0
	ent["breath_t"] = bt
	var hpitch := float(ent.get("hit_pitch", 0.0))
	if absf(hpitch) > 0.002:
		hpitch = lerpf(hpitch, 0.0, clampf(13.0 * real_dt, 0.0, 1.0))
		ent["hit_pitch"] = hpitch

	var skill_y := 0.0
	var skill_yaw := 0.0
	var sk_t := float(ent.get("skill_anim_t", 0.0))
	if sk_t > 0.0:
		sk_t = maxf(0.0, sk_t - real_dt)
		ent["skill_anim_t"] = sk_t
		var prog := 1.0 - (sk_t / 0.44)
		skill_y = sin(prog * PI) * 0.36
		skill_yaw = prog * TAU

	var cheer_y := 0.0
	var cheer_yaw := 0.0
	var ch_t := float(ent.get("cheer_t", 0.0))
	if ch_t > 0.0:
		ch_t = maxf(0.0, ch_t - real_dt)
		ent["cheer_t"] = ch_t
		var cp := 1.0 - (ch_t / 0.55)
		cheer_y = absf(sin(cp * PI * 2.0)) * 0.24
		cheer_yaw = cp * TAU

	var w_bob := 0.0
	if hinge.has_meta("is_volumetric"):
		var model_root: Node3D = hinge.get_meta("model_root") as Node3D
		var leg_l: Node3D = hinge.get_meta("leg_l") as Node3D
		var leg_r: Node3D = hinge.get_meta("leg_r") as Node3D
		var arm_l: Node3D = hinge.get_meta("arm_l") as Node3D
		var arm_r: Node3D = hinge.get_meta("arm_r") as Node3D
		var torso: Node3D = hinge.get_meta("torso") as Node3D
		var head: Node3D = hinge.get_meta("head") as Node3D
		var base_yaw := float(hinge.get_meta("base_yaw", 0.52))

		if walking:
			w_bob += absf(sin(wp)) * 0.048
			leg_l.rotation.x = _linear_leg_angle(wp, 0.52)
			leg_r.rotation.x = _linear_leg_angle(wp + PI, 0.52)
			arm_l.rotation.x = -cos(wp) * 0.42
			arm_r.rotation.x = cos(wp) * 0.36 + atk_swing
			torso.rotation.y = sin(wp) * 0.08
			head.rotation.z = sin(wp * 2.0) * 0.04
		else:
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, clampf(16.0 * real_dt, 0.0, 1.0))
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, clampf(16.0 * real_dt, 0.0, 1.0))
			arm_l.rotation.x = lerpf(arm_l.rotation.x, sin(bt * 0.8) * 0.06, clampf(12.0 * real_dt, 0.0, 1.0))
			arm_r.rotation.x = lerpf(arm_r.rotation.x, atk_swing + cos(bt * 0.8) * 0.06, clampf(20.0 * real_dt, 0.0, 1.0))
			torso.rotation.y = lerpf(torso.rotation.y, 0.0, clampf(12.0 * real_dt, 0.0, 1.0))
			head.rotation.z = sin(bt * 0.63) * 0.03
		if is_instance_valid(model_root):
			model_root.rotation.y = base_yaw + skill_yaw + cheer_yaw + flap_twist
			var sp_node := model_root.find_child("SpinProp", true, false)
			if sp_node != null:
				(sp_node as Node3D).rotation.z += real_dt * 5.2
			var gw_node := model_root.find_child("GoldWings", true, false)
			if gw_node != null:
				(gw_node as Node3D).rotation.x = sin(bt * 2.2) * 0.08

	var breath_fold := sin(bt) * 0.015
	hinge.rotation.x = flap_fold + lean_res.x + hpitch + atk_pitch + breath_fold
	hinge.rotation.z = sin(wp) * 0.045 if walking else sin(bt * 0.7) * 0.018
	hinge.scale = Vector3.ONE
	return w_bob + skill_y + cheer_y
