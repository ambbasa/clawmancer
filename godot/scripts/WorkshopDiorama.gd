class_name WorkshopDiorama
extends Node3D

var _leaves_mm: MultiMeshInstance3D
var _leaves_data: Array[Dictionary] = []
var _leaves_t := 0.0

var _paper_mats: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []
var _flames: Array[Node3D] = []
var _popup_flaps: Array[Dictionary] = []
var _smoke_puffs: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _bunting_nodes: Array[Node3D] = []

var _windmill_blades: Node3D = null
var _clock_hand_h: MeshInstance3D = null
var _clock_hand_m: MeshInstance3D = null
var _current_leak: Color = Color("#8f5034")
var _world_t := 0.0

func _ready() -> void:
	_build_workshop_backdrop()
	_build_sky_rays()
	_build_falling_leaves()
	_build_smoke_puffs()
	_build_origami_birds()

func _register_flap(node: Node3D, size_h: float, sway_amp: float = 0.0, rot_y: float = 0.0) -> void:
	var f := PaperMotion.FlapSpring.new()
	f.init(clampf(size_h / 3.2, 0.14, 0.68), randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 1.0)
	_popup_flaps.append({
		"node": node,
		"flap": f,
		"rot_y": rot_y,
		"sway_amp": sway_amp,
		"sway_phase": randf() * TAU,
	})

func trigger_popup_choreography() -> void:
	for i in range(_popup_flaps.size()):
		var entry: Dictionary = _popup_flaps[i]
		var nd: Node3D = entry["node"]
		var f: PaperMotion.FlapSpring = entry["flap"]
		var dist := Vector2(nd.position.x - 3.0, nd.position.z).length()
		var delay := clampf(dist * 0.032 + float(i % 5) * 0.015, 0.02, 0.68)
		f.init(0.38, randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 0.0)
		f.set_target(1, delay)
		nd.rotation.x = f.get_fold_angle(-PI * 0.48)

func apply_mood(preset: Dictionary) -> void:
	var leak: Color = preset.get("leak", Color("#8f5034"))
	_current_leak = leak
	var leak_v := Vector3(leak.r, leak.g, leak.b)
	for sm in _paper_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("leak_color", leak_v)
	var l_energy := float(preset.get("lamp_energy", 0.72))
	for pl in _lamps:
		if is_instance_valid(pl):
			pl.light_energy = l_energy

func _build_workshop_backdrop() -> void:
	var factory := Node3D.new()
	factory.name = "PapercraftFactoryDiorama"
	add_child(factory)

	# 1. Stepped Layered Paper Ridge Sails (3 depth tiers past viewport edges, zero bare horizon)
	var ridge_specs := [
		[-7.8, "#5d6a8c", 3.6, 44.0, 0.04],
		[-6.7, "#4b5a78", 2.7, 40.0, -0.03],
		[-5.9, "#6a7b6e", 1.85, 36.0, 0.02],
	]
	for rs in ridge_specs:
		var r_tex := PixelHeroArt.get_washi_paper_texture(Color(str(rs[1])))
		var r_mat := PapercraftBuilder.make_card_shader_mat(r_tex, _current_leak)
		var r_mesh := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(rs[3]), float(rs[2]))
		r_mesh.mesh = qm
		r_mesh.material_override = r_mat
		r_mesh.position = Vector3(3.2, float(rs[2]) * 0.44, float(rs[0]))
		r_mesh.rotation.z = float(rs[4])
		r_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		factory.add_child(r_mesh)

	# 2. Background Skyline Landmarks (3D Folded Cardboard Architecture)
	# Clocktower (left-back)
	var clocktower := PapercraftBuilder.build_folded_box(Vector3(1.15, 2.95, 1.15), "#c99b68", "#f0e3ca", "spire", true, _current_leak)
	clocktower.position = Vector3(-4.8, 0.0, -5.2)
	var dial := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.34
	dm.bottom_radius = 0.34
	dm.height = 0.04
	dial.mesh = dm
	dial.material_override = PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#f7f0df")), Vector2.ONE, _current_leak)
	dial.rotation.x = PI * 0.5
	dial.position = Vector3(0.0, 2.32, 0.59)
	clocktower.add_child(dial)
	var hand_mat := StandardMaterial3D.new()
	hand_mat.albedo_color = Color("#2e221b")
	hand_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_clock_hand_h = MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(0.04, 0.20, 0.02)
	_clock_hand_h.mesh = hbm
	_clock_hand_h.material_override = hand_mat
	_clock_hand_h.position = Vector3(0.0, 2.32, 0.62)
	clocktower.add_child(_clock_hand_h)
	_clock_hand_m = MeshInstance3D.new()
	var mbm := BoxMesh.new()
	mbm.size = Vector3(0.03, 0.27, 0.02)
	_clock_hand_m.mesh = mbm
	_clock_hand_m.material_override = hand_mat
	_clock_hand_m.position = Vector3(0.0, 2.32, 0.63)
	clocktower.add_child(_clock_hand_m)
	factory.add_child(clocktower)
	_register_flap(clocktower, 2.95, 0.0)

	# Windmill (center-back)
	var windmill := PapercraftBuilder.build_folded_box(Vector3(1.10, 2.45, 1.10), "#d9c3a3", "#8a4e3c", "spire", true, _current_leak)
	windmill.position = Vector3(0.8, 0.0, -5.4)
	_windmill_blades = Node3D.new()
	_windmill_blades.position = Vector3(0.0, 2.05, 0.62)
	var sail_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#f5ebd6")), Vector2(1.0, 2.0), _current_leak)
	for bi in range(4):
		var blade := MeshInstance3D.new()
		var blm := BoxMesh.new()
		blm.size = Vector3(0.22, 1.05, 0.02)
		blade.mesh = blm
		blade.material_override = sail_mat
		var ang := float(bi) * PI * 0.5
		blade.position = Vector3(cos(ang) * 0.56, sin(ang) * 0.56, 0.0)
		blade.rotation.z = ang + PI * 0.5
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_windmill_blades.add_child(blade)
	windmill.add_child(_windmill_blades)
	factory.add_child(windmill)
	_register_flap(windmill, 2.45, 0.0)

	# Train Station (center-right back)
	var station := PapercraftBuilder.build_folded_box(Vector3(2.2, 1.55, 1.35), "#b97356", "#f2e5ce", "gable", true, _current_leak)
	station.position = Vector3(4.5, 0.0, -5.25)
	factory.add_child(station)
	_register_flap(station, 1.55, 0.0)

	# Folded Paper Train & Rail Ties
	var train_root := Node3D.new()
	train_root.position = Vector3(7.6, 0.0, -4.85)
	var tie_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color("#6b4f3a")), Vector2.ONE, _current_leak)
	for ti in range(-5, 6):
		var tie := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.14, 0.04, 0.72)
		tie.mesh = tm
		tie.material_override = tie_mat
		tie.position = Vector3(float(ti) * 0.42, 0.02, 0.0)
		train_root.add_child(tie)
	var loco := PapercraftBuilder.build_folded_box(Vector3(1.15, 0.85, 0.65), "#3b6e75", "#e8c266", "flat", true, _current_leak)
	loco.position = Vector3(-0.75, 0.04, 0.0)
	train_root.add_child(loco)
	var car := PapercraftBuilder.build_folded_box(Vector3(1.05, 0.72, 0.62), "#c95b48", "#f3e5cd", "gable", false, _current_leak)
	car.position = Vector3(0.55, 0.04, 0.0)
	train_root.add_child(car)
	factory.add_child(train_root)
	_register_flap(train_root, 1.1, 0.0)

	# Paper Mill (far-right back, with chimney + paper forge flame)
	var mill := PapercraftBuilder.build_folded_box(Vector3(1.85, 2.15, 1.45), "#9e7754", "#4f6d6a", "gable", true, _current_leak)
	mill.position = Vector3(10.8, 0.0, -5.45)
	var chimney := PapercraftBuilder.build_folded_box(Vector3(0.38, 1.35, 0.38), "#705344", "#d9c2a3", "flat", false, _current_leak)
	chimney.position = Vector3(0.55, 1.75, -0.25)
	mill.add_child(chimney)
	var mill_flame := PapercraftBuilder.build_paper_flame(0.65)
	mill_flame.position = Vector3(-0.45, 0.05, 0.82)
	mill.add_child(mill_flame)
	_flames.append(mill_flame)
	factory.add_child(mill)
	_register_flap(mill, 2.35, 0.0)

	# 3. Slotted 90-degree Paper Trees & Bushes (clustered in groups of 4-7 with crates & signs)
	var tree_tex := PixelHeroArt.get_prop_texture("paper_trees")
	var tree_spots := [
		[Vector3(-2.5, 0.0, -4.8), 1.65, 0.2],
		[Vector3(-3.3, 0.0, -4.3), 1.25, 0.9],
		[Vector3(-5.3, 0.0, -2.0), 1.55, 0.4],
		[Vector3(-5.1, 0.0, 2.4), 1.35, 1.1],
		[Vector3(2.4, 0.0, -4.2), 1.30, 0.6],
		[Vector3(9.0, 0.0, -4.2), 1.50, 0.1],
		[Vector3(12.2, 0.0, 2.8), 1.60, 0.7],
		[Vector3(-3.6, 0.0, 3.8), 1.35, 0.3],
		[Vector3(6.2, 0.0, 4.45), 1.42, 0.8],
		[Vector3(11.8, 0.0, -3.1), 1.48, 0.5],
	]
	if tree_tex != null:
		for ts in tree_spots:
			var tr := PapercraftBuilder.build_slotted_cross(tree_tex, float(ts[1]), _current_leak)
			tr.position = ts[0]
			tr.rotation.y = float(ts[2])
			factory.add_child(tr)
			_register_flap(tr, float(ts[1]), 0.018, float(ts[2]))

	# 4. Folded Cardboard Cargo Clusters (containers, crates, thick cutouts for signs)
	var cargo_specs := [
		[Vector3(-4.9, 0.0, 0.4), Vector3(0.72, 0.56, 1.15), "#3b7678", "#e8d8be", 0.15],
		[Vector3(-4.6, 0.0, -0.65), Vector3(0.46, 0.46, 0.46), "#c79662", "#f0e1c6", -0.22],
		[Vector3(2.9, 0.0, -4.1), Vector3(0.55, 0.48, 0.55), "#bd6348", "#f0e1c6", 0.10],
		[Vector3(6.2, 0.0, -4.15), Vector3(1.10, 0.62, 0.64), "#4c7c73", "#ebd9bc", 0.0],
		[Vector3(11.9, 0.0, 0.4), Vector3(0.75, 0.62, 1.35), "#c96249", "#f2e4cb", 0.08],
		[Vector3(11.7, 0.0, -1.05), Vector3(0.52, 0.52, 0.52), "#c79662", "#f0e1c6", 0.35],
		# Foreground macro-scale edge pieces overlapping bottom tilt-shift blur band
		[Vector3(-0.8, 0.0, 4.15), Vector3(0.68, 0.52, 0.68), "#b98452", "#f0e1c6", 0.25],
		[Vector3(2.4, 0.0, 4.55), Vector3(1.05, 0.58, 0.65), "#3f7477", "#ebd9bc", -0.08],
		[Vector3(4.1, 0.0, 4.75), Vector3(0.48, 0.44, 0.48), "#d29e67", "#f5e8d0", 0.42],
		[Vector3(8.8, 0.0, 4.45), Vector3(0.72, 0.54, 0.62), "#bd6348", "#f0e1c6", -0.18],
	]
	for cs in cargo_specs:
		var bx := PapercraftBuilder.build_folded_box(cs[1], str(cs[2]), str(cs[3]), "flat", false, _current_leak)
		bx.position = cs[0]
		bx.rotation.y = float(cs[4])
		factory.add_child(bx)
		_register_flap(bx, (cs[1] as Vector3).y, 0.0, float(cs[4]))

	# Gantry Crane Arch framing right enemy approach (inspired by Spaceport diorama)
	var gantry := PapercraftBuilder.build_gantry_arch(3.2, 2.35, _current_leak)
	gantry.position = Vector3(11.55, 0.0, -0.45)
	factory.add_child(gantry)
	_register_flap(gantry, 2.4, 0.0)

	#Thick Cutout Workshop Signs
	var sign_tex := PixelHeroArt.get_prop_texture("signs")
	if sign_tex != null:
		for sg_pos in [Vector3(-4.5, 0.0, 2.2), Vector3(9.6, 0.0, 4.35)]:
			var sg := PapercraftBuilder.build_thick_cutout(sign_tex, 0.95, _current_leak, 0.024)
			sg.position = sg_pos
			factory.add_child(sg)
			_register_flap(sg, 0.95, 0.01)

	# 5. Miniature Paper Streetlamps & Warm Lighting Pools
	var lamp_spots: Array[Vector3] = [
		Vector3(-4.3, 0.0, -2.7),
		Vector3(1.1, 0.0, -4.0),
		Vector3(5.2, 0.0, -4.0),
		Vector3(10.2, 0.0, -4.0),
		Vector3(11.4, 0.0, 1.85),
	]
	var post_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color("#473b35")), Vector2.ONE, _current_leak)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color("#fff3bd")
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color("#ffd166")
	bulb_mat.emission_energy_multiplier = 1.8
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for lp: Vector3 in lamp_spots:
		var l_root := Node3D.new()
		l_root.position = lp
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.08, 1.85, 0.08)
		post.mesh = pm
		post.material_override = post_mat
		post.position.y = 0.92
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		l_root.add_child(post)

		var head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.22, 0.24, 0.22)
		head.mesh = hm
		head.material_override = bulb_mat
		head.position.y = 1.92
		l_root.add_child(head)
		factory.add_child(l_root)
		_register_flap(l_root, 1.95, 0.0)

		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffd591")
		pl.light_energy = 0.72
		pl.omni_range = 4.6
		pl.omni_attenuation = 1.65
		pl.position = lp + Vector3(0.0, 2.0, 0.2)
		factory.add_child(pl)
		_lamps.append(pl)

	# 6. Overhead Paper Bunting Pennants across Back Skyline
	var bunting_cols := [Color("#e06348"), Color("#f2c14e"), Color("#4ea89b"), Color("#f3ead6")]
	for bi in range(11):
		var b_node := Node3D.new()
		var bx := -3.5 + float(bi) * 1.35
		var sag := sin(float(bi) / 10.0 * PI) * 0.42
		b_node.position = Vector3(bx, 3.25 - sag, -4.35)
		var tri := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.26, 0.34, 0.02)
		tri.mesh = pm
		var bm := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(bunting_cols[bi % bunting_cols.size()]), Vector2.ONE, _current_leak)
		tri.material_override = bm
		tri.rotation.x = PI
		b_node.add_child(tri)
		factory.add_child(b_node)
		_bunting_nodes.append(b_node)

	PapercraftBuilder.collect_paper_mats(factory, _paper_mats)

func _build_sky_rays() -> void:
	var sh := load("res://scripts/sun_shaft.gdshader") as Shader
	if sh == null:
		return
	var rays_root := Node3D.new()
	rays_root.name = "VolumetricSunShafts"
	add_child(rays_root)

	var ray_specs: Array[Array] = [
		[Vector3(-3.0, 3.6, -1.6), Vector2(2.6, 8.2), Color(1.0, 0.93, 0.76, 0.13)],
		[Vector3(1.2, 4.0, -2.0), Vector2(3.4, 9.2), Color(1.0, 0.94, 0.78, 0.11)],
		[Vector3(5.4, 4.2, -1.8), Vector2(3.8, 9.6), Color(1.0, 0.92, 0.74, 0.12)],
		[Vector3(9.2, 3.9, -1.5), Vector2(3.0, 8.8), Color(1.0, 0.94, 0.80, 0.10)],
		[Vector3(3.4, 3.8, 1.4), Vector2(2.8, 8.4), Color(0.95, 0.95, 1.0, 0.08)],
	]
	for spec: Array in ray_specs:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = spec[1]
		mi.mesh = qm
		var smat := ShaderMaterial.new()
		smat.shader = sh
		smat.set_shader_parameter("ray_color", spec[2])
		smat.set_shader_parameter("shimmer_speed", randf_range(0.35, 0.65))
		mi.material_override = smat
		mi.position = spec[0]
		mi.rotation = Vector3(deg_to_rad(-16.0), deg_to_rad(18.0), deg_to_rad(-34.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rays_root.add_child(mi)

func _build_falling_leaves() -> void:
	var count := 48
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = count

	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.12)
	mm.mesh = qm

	var lmat := StandardMaterial3D.new()
	lmat.vertex_color_use_as_albedo = true
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lmat.roughness = 0.94
	lmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_leaves_mm = MultiMeshInstance3D.new()
	_leaves_mm.multimesh = mm
	_leaves_mm.material_override = lmat
	_leaves_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_leaves_mm)

	var palette: Array[Color] = [
		Color("#d96b43"), Color("#e8a848"), Color("#6d9f71"),
		Color("#f3e7cf"), Color("#c94e4e"), Color("#8fb996")
	]
	_leaves_data.clear()
	for i: int in range(count):
		mm.set_instance_color(i, palette[i % palette.size()])
		_leaves_data.append({
			"base_x": randf_range(-5.5, 12.0),
			"y": randf_range(0.4, 6.2),
			"base_z": randf_range(-4.5, 4.2),
			"fall_spd": randf_range(0.32, 0.62),
			"phase": randf() * TAU,
			"omega": randf_range(1.6, 3.2),
			"slip": randf_range(0.45, 0.95),
			"roll_spd": randf_range(0.9, 2.2),
			"sc": randf_range(0.75, 1.35),
		})

func _build_smoke_puffs() -> void:
	var origins := [Vector3(11.35, 3.15, -5.70), Vector3(6.85, 1.05, -4.85)]
	var smoke_tex := PixelHeroArt.get_washi_paper_texture(Color("#e8e4ec"))
	for oi in range(origins.size()):
		for pi in range(5):
			var puff := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.28, 0.24, 0.04)
			puff.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = smoke_tex
			mat.albedo_color = Color(0.92, 0.90, 0.94, 0.72)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 1.0
			mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			puff.material_override = mat
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(puff)
			_smoke_puffs.append({
				"node": puff,
				"mat": mat,
				"origin": origins[oi],
				"phase": float(pi) * 0.20,
				"speed": 0.26 if oi == 0 else 0.34,
			})

func _build_origami_birds() -> void:
	var bird_cols := ["#f5ebd4", "#f0b86e", "#a2d2cd"]
	for i in range(3):
		var b := PapercraftBuilder.build_origami_bird(bird_cols[i], _current_leak)
		add_child(b)
		PapercraftBuilder.collect_paper_mats(b, _paper_mats)
		_birds.append({
			"node": b,
			"wing_l": b.get_node("WingL"),
			"wing_r": b.get_node("WingR"),
			"phase": float(i) * 2.1,
			"center": Vector3(2.8 + float(i) * 1.4, 3.9 + float(i) * 0.35, -1.6),
			"rx": 3.4 + float(i) * 0.9,
			"rz": 1.8 + float(i) * 0.5,
			"speed": 0.42 + float(i) * 0.08,
		})

func _process(delta: float) -> void:
	_world_t += delta
	if _windmill_blades != null:
		_windmill_blades.rotation.z += delta * 0.85
	if _clock_hand_h != null:
		_clock_hand_h.rotation.z = -_world_t * 0.12
	if _clock_hand_m != null:
		_clock_hand_m.rotation.z = -_world_t * 0.75

	for fi in range(_flames.size()):
		var fl: Node3D = _flames[fi]
		if is_instance_valid(fl):
			var wob := 1.0 + sin(_world_t * 11.0 + float(fi) * 1.7) * 0.12
			fl.scale = Vector3(0.65, 0.65 * wob, 0.65)
			fl.rotation.z = sin(_world_t * 8.3 + float(fi)) * 0.09

	for pf in _popup_flaps:
		var f: PaperMotion.FlapSpring = pf["flap"]
		var nd: Node3D = pf["node"]
		if not is_instance_valid(nd):
			continue
		var sway_amp := float(pf["sway_amp"])
		if not f.still:
			f.step_dt(delta)
			nd.rotation.x = f.get_fold_angle(-PI * 0.48)
		elif sway_amp > 0.0:
			nd.rotation.x = sin(_world_t * 1.65 + float(pf["sway_phase"])) * sway_amp
			nd.rotation.z = cos(_world_t * 1.15 + float(pf["sway_phase"])) * sway_amp * 0.5

	for bi in range(_bunting_nodes.size()):
		var bn: Node3D = _bunting_nodes[bi]
		if is_instance_valid(bn):
			bn.rotation.x = sin(_world_t * 2.1 + float(bi) * 0.55) * 0.14

	for sp in _smoke_puffs:
		var t_p := fmod(_world_t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var nd: MeshInstance3D = sp["node"]
		var mat: StandardMaterial3D = sp["mat"]
		var org: Vector3 = sp["origin"]
		nd.position = org + Vector3(sin(t_p * TAU) * 0.28 + t_p * 0.55, t_p * 1.95, cos(t_p * 4.0) * 0.14)
		nd.rotation.z = t_p * 1.6
		var sc := 0.45 + t_p * 1.25
		nd.scale = Vector3(sc, sc, 1.0)
		mat.albedo_color.a = (1.0 - t_p) * 0.68

	for bd in _birds:
		var nd: Node3D = bd["node"]
		var ang := _world_t * float(bd["speed"]) + float(bd["phase"])
		var c: Vector3 = bd["center"]
		var rx := float(bd["rx"])
		var rz := float(bd["rz"])
		var nx := c.x + cos(ang) * rx
		var nz := c.z + sin(ang * 2.0) * rz * 0.55
		var ny := c.y + sin(ang * 1.5) * 0.25
		var dx := -sin(ang) * rx * float(bd["speed"])
		var dz := cos(ang * 2.0) * rz * 1.1 * float(bd["speed"])
		nd.position = Vector3(nx, ny, nz)
		nd.rotation.y = atan2(dx, dz)
		nd.rotation.z = -sin(ang) * 0.18
		var flap_a := sin(_world_t * 8.5 + float(bd["phase"])) * 0.52
		(bd["wing_l"] as Node3D).rotation.z = flap_a
		(bd["wing_r"] as Node3D).rotation.z = -flap_a

func step_leaves(delta: float) -> void:
	if _leaves_mm == null or _leaves_data.is_empty():
		return
	_leaves_t += delta
	var mm := _leaves_mm.multimesh
	var wind_x := sin(_leaves_t * 0.35) * 0.25
	for i: int in range(_leaves_data.size()):
		var lf: Dictionary = _leaves_data[i]
		lf["y"] = float(lf["y"]) - float(lf["fall_spd"]) * delta
		if float(lf["y"]) < 0.30:
			lf["y"] = randf_range(5.4, 6.6)
			lf["base_x"] = randf_range(-5.5, 12.0)
			lf["base_z"] = randf_range(-4.5, 4.2)
		var omega := float(lf["omega"])
		var angle := float(lf["phase"]) + omega * _leaves_t
		var side_off := -(float(lf["slip"]) / omega) * cos(angle)
		var pos := Vector3(
			float(lf["base_x"]) + side_off + wind_x * (6.2 - float(lf["y"])) * 0.18,
			float(lf["y"]),
			float(lf["base_z"]) + sin(angle * 0.65) * 0.35
		)
		var b := Basis.from_euler(Vector3(angle, _leaves_t * float(lf["roll_spd"]), sin(angle) * 0.85))
		b = b.scaled(Vector3.ONE * float(lf["sc"]))
		mm.set_instance_transform(i, Transform3D(b, pos))
