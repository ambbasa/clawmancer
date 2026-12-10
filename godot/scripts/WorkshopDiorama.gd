class_name WorkshopDiorama
extends Node3D

var _chapter_root: Node3D = null
var _current_chapter: int = 1

var _paper_mats: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []
var _popup_flaps: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _leaves: Array[Dictionary] = []
var _smoke_puffs: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _ducks: Array[Dictionary] = []
var _firefly_mat: StandardMaterial3D = null

var _current_leak: Color = Color("#4a321e")
var _world_t := 0.0

func _ready() -> void:
	set_chapter(1, false)
	_build_origami_birds()
	_build_falling_leaves()
	_build_butterflies()
	_build_fireflies()

func get_chapter() -> int:
	return _current_chapter

func set_chapter(chapter_idx: int, animate_popup: bool = true) -> void:
	_current_chapter = clampi(chapter_idx, 1, 4)
	if _chapter_root != null and is_instance_valid(_chapter_root):
		_chapter_root.queue_free()
	_chapter_root = Node3D.new()
	_chapter_root.name = "ChapterDiorama_%d" % _current_chapter
	add_child(_chapter_root)

	_popup_flaps.clear()
	_lamps.clear()
	_ducks.clear()
	_smoke_puffs.clear()
	_paper_mats.clear()

	match _current_chapter:
		2:
			_build_chapter_2_foundry()
		3:
			_build_chapter_3_ink_canal()
		4:
			_build_chapter_4_inspection_hall()
		_:
			_build_chapter_1_workshop()

	PapercraftBuilder.collect_paper_mats(_chapter_root, _paper_mats)
	if animate_popup:
		trigger_popup_choreography()

func _register_flap(node: Node3D, size_h: float, sway_amp: float = 0.0) -> void:
	var f := PaperMotion.FlapSpring.new()
	f.init(clampf(size_h / 3.2, 0.14, 0.68), randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 1.0)
	_popup_flaps.append({
		"node": node,
		"flap": f,
		"sway_amp": sway_amp,
		"sway_phase": randf() * TAU,
	})

func trigger_popup_choreography() -> void:
	for i in range(_popup_flaps.size()):
		var entry: Dictionary = _popup_flaps[i]
		var nd: Node3D = entry["node"]
		if not is_instance_valid(nd):
			continue
		var f: PaperMotion.FlapSpring = entry["flap"]
		var dist := Vector2(nd.position.x - 3.5, nd.position.z).length()
		var delay := clampf(dist * 0.026 + float(i % 5) * 0.012, 0.02, 0.62)
		f.init(0.38, randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 0.0)
		f.set_target(1, delay)
		nd.rotation.x = f.get_fold_angle(-PI * 0.48)

func apply_mood(preset: Dictionary) -> void:
	var leak: Color = preset.get("leak", Color("#4a321e"))
	_current_leak = leak
	var leak_v := Vector3(leak.r, leak.g, leak.b)
	for sm in _paper_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("leak_color", leak_v)
	var l_energy := float(preset.get("lamp_energy", 0.85))
	var l_col: Color = preset.get("lamp_color", Color("#ffc468"))
	for pl in _lamps:
		if is_instance_valid(pl):
			pl.light_energy = l_energy * 0.78
			pl.light_color = l_col
	if _firefly_mat != null:
		_firefly_mat.emission = l_col
		_firefly_mat.albedo_color = l_col.lightened(0.35)
		_firefly_mat.emission_energy_multiplier = clampf(0.85 + (l_energy - 0.85) * 1.4, 0.75, 2.2)

func _add_cutout_batch(specs: Array, lean_deg: float = 1.8) -> void:
	for co in specs:
		var fname := str(co[0])
		var pnode := PapercraftStructures.build_paper_cutout_prop(fname, float(co[2]), float(co[3]), _current_leak, lean_deg)
		pnode.position = co[1]
		pnode.rotation.y = float(co[4])
		_chapter_root.add_child(pnode)
		var is_foliage := fname.contains("bush") or fname.contains("terracotta") or fname.contains("tree") or fname.contains("bonsai") or fname.contains("flower")
		_register_flap(pnode, float(co[3]), 0.009 if is_foliage else 0.0)

func _add_tree_batch(specs: Array) -> void:
	for tr in specs:
		var tnode := PapercraftStructures.build_crossed_tree(str(tr[0]), float(tr[2]), _current_leak)
		tnode.position = tr[1]
		_chapter_root.add_child(tnode)
		_register_flap(tnode, float(tr[2]), float(tr[3]))

func _add_canal_strip(z_pos: float, width_z: float, col_tint: Color, use_shader: bool = true) -> void:
	var river := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(42.0, width_z)
	river.mesh = rm
	var river_sh := load("res://scripts/paper_river.gdshader") as Shader
	if use_shader and river_sh != null:
		var rmat := ShaderMaterial.new()
		rmat.shader = river_sh
		rmat.set_shader_parameter("albedo_tex", PapercraftStructures.get_pc_tex("paper_river_strip.png"))
		rmat.set_shader_parameter("leak_color", Vector3(_current_leak.r, _current_leak.g, _current_leak.b))
		river.material_override = rmat
		_paper_mats.append(rmat)
	else:
		river.material_override = PapercraftBuilder.make_ground_shader_mat(
			PixelHeroArt.get_washi_paper_texture(col_tint),
			Vector2(10.0, 1.5),
			_current_leak
		)
	river.position = Vector3(4.2, 0.016, z_pos)
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chapter_root.add_child(river)

func _add_canal_banks(z_list: Array, bank_col: Color) -> void:
	var bank_mat := PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(bank_col), _current_leak, Color.WHITE)
	for bz_v in z_list:
		var bank := MeshInstance3D.new()
		bank.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(40.0, 0.055, 0.34))
		bank.material_override = bank_mat
		bank.position = Vector3(4.2, 0.027, float(bz_v))
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_chapter_root.add_child(bank)

func _add_terraces(specs: Array) -> void:
	for ts in specs:
		var tm := MeshInstance3D.new()
		tm.mesh = PapercraftStructures.make_layered_terrace_mesh(float(ts[1]), float(ts[2]), float(ts[3]), 14, 0.10, int(ts[5]))
		tm.material_override = PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(ts[4]), _current_leak, Color.WHITE)
		tm.position = ts[0]
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_chapter_root.add_child(tm)

func _add_pavers(col_a: Color, col_b: Color) -> void:
	var mat_a := PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(col_a), _current_leak, Color.WHITE)
	var mat_b := PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(col_b), _current_leak, Color.WHITE)
	var path_pts := [
		Vector3(-3.4, 0.0, -3.55), Vector3(-2.1, 0.0, -3.65), Vector3(-0.8, 0.0, -3.72),
		Vector3(0.6, 0.0, -3.75), Vector3(2.0, 0.0, -3.76), Vector3(3.4, 0.0, -3.75),
		Vector3(4.8, 0.0, -3.72), Vector3(6.2, 0.0, -3.68), Vector3(7.6, 0.0, -3.70),
		Vector3(9.0, 0.0, -3.65), Vector3(10.4, 0.0, -3.58),
		Vector3(-0.8, 0.0, 3.88), Vector3(0.6, 0.0, 3.90), Vector3(2.0, 0.0, 3.88),
		Vector3(3.4, 0.0, 3.86), Vector3(4.8, 0.0, 3.88), Vector3(6.2, 0.0, 3.90),
		Vector3(7.6, 0.0, 3.88), Vector3(9.0, 0.0, 3.85),
	]
	for i in range(path_pts.size()):
		var mi := MeshInstance3D.new()
		mi.mesh = PapercraftStructures.make_layered_terrace_mesh(0.84, 0.50, 0.022, 10, 0.12, i * 17 + 5)
		mi.material_override = mat_a if (i % 2 == 0) else mat_b
		mi.position = path_pts[i]
		mi.rotation.y = sin(float(i) * 1.1) * 0.22
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_chapter_root.add_child(mi)

func _add_lamps(spots: Array, col: Color, energy: float = 0.6) -> void:
	for pos_v in spots:
		var pl := OmniLight3D.new()
		pl.light_color = col
		pl.light_energy = energy
		pl.omni_range = 3.6
		pl.omni_attenuation = 1.65
		pl.position = pos_v
		_chapter_root.add_child(pl)
		_lamps.append(pl)

func _add_smoke_origins(origins: Array, puff_col: Color) -> void:
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.13
	puff_mesh.height = 0.22
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 4
	var puff_mat := StandardMaterial3D.new()
	puff_mat.albedo_color = puff_col
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.roughness = 1.0
	puff_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for oi in range(origins.size()):
		for pi in range(4):
			var p := MeshInstance3D.new()
			p.mesh = puff_mesh
			p.material_override = puff_mat
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_chapter_root.add_child(p)
			_smoke_puffs.append({
				"node": p,
				"origin": origins[oi],
				"phase": float(pi) / 4.0 + float(oi) * 0.31,
				"speed": 0.22 + float(oi % 3) * 0.02,
			})

# ==============================================================================
# CHAPTER 1: SKY PAPER WORKSHOP & CANAL QUAY (Dense Cozy Papercraft Village)
# ==============================================================================
func _build_chapter_1_workshop() -> void:
	_add_canal_strip(-4.95, 2.05, Color("#4a9894"), true)
	_add_canal_banks([-3.88, -6.02], Color("#cbb896"))
	_add_pavers(Color("#d8c8a8"), Color("#c4b08e"))
	_add_terraces([
		[Vector3(-4.6, 0.0, -5.8), 5.0, 2.5, 0.08, Color("#b8a382"), 11],
		[Vector3(1.4, 0.0, -6.7), 5.8, 2.6, 0.09, Color("#c2ad8c"), 23],
		[Vector3(9.6, 0.0, -6.5), 5.8, 2.6, 0.08, Color("#b29d7c"), 37],
		[Vector3(4.6, 0.0, -8.3), 8.2, 2.7, 0.14, Color("#9aa480"), 53],
		[Vector3(-3.6, 0.0, 4.9), 4.8, 2.2, 0.07, Color("#bca886"), 61],
		[Vector3(2.8, 0.0, 5.0), 5.2, 2.1, 0.06, Color("#c6b392"), 73],
		[Vector3(9.4, 0.0, 4.9), 5.0, 2.2, 0.07, Color("#b6a180"), 89],
		[Vector3(-5.2, 0.0, 0.2), 3.4, 4.4, 0.06, Color("#b5a07f"), 97],
		[Vector3(12.4, 0.0, 0.3), 3.4, 4.4, 0.06, Color("#b5a07f"), 109],
	])

	# Wooden Trestle Canal Bridge right behind the board
	var bridge := PapercraftStructures.build_trestle_walkway(6.2, 1.12, _current_leak)
	bridge.position = Vector3(6.2, 0.0, -4.95)
	_chapter_root.add_child(bridge)
	_register_flap(bridge, 1.5, 0.0)

	# 5 Cozy Folded 3D Timber-and-Terracotta Workshops hugging NW, N, NE, SW, SE
	var cottages := [
		[Vector3(-4.7, 0.0, -3.9), 2.15, 1.52, 1.42, 0.26],
		[Vector3(-0.2, 0.0, -6.2), 2.30, 1.58, 1.48, 0.06],
		[Vector3(11.6, 0.0, -4.0), 2.18, 1.52, 1.42, -0.26],
		[Vector3(-4.8, 0.0, 4.65), 1.98, 1.42, 1.24, 0.38],
		[Vector3(11.4, 0.0, 4.55), 1.96, 1.40, 1.22, -0.34],
	]
	for ct in cottages:
		var cot := PapercraftStructures.build_paper_cottage(float(ct[1]), float(ct[2]), float(ct[3]), _current_leak, _lamps)
		cot.position = ct[0]
		cot.rotation.y = float(ct[4])
		_chapter_root.add_child(cot)
		_register_flap(cot, float(ct[3]) * 1.4, 0.0)

	# Horizon & Mid-Ground Signature Landmarks (Waterwheel Mill, Clockwork Tower, Viaduct)
	_add_cutout_batch([
		["skyline_factory.png", Vector3(-4.2, 0.0, -8.25), 6.6, 3.15, 0.12],
		["skyline_hills_windmill.png", Vector3(3.6, 0.0, -8.55), 7.2, 2.95, 0.0],
		["skyline_factory.png", Vector3(11.4, 0.0, -8.20), 6.4, 3.05, -0.14],
		["waterwheel_mill.png", Vector3(2.5, 0.0, -5.55), 3.85, 2.05, 0.04],
		["clockwork_gear_tower.png", Vector3(9.4, 0.0, -5.65), 2.15, 2.65, -0.06],
		["canal_viaduct_bridge.png", Vector3(-2.3, 0.0, -5.45), 3.65, 1.52, 0.06],
		["smokestack_brick.png", Vector3(-5.0, 0.0, -6.25), 1.65, 2.35, 0.14],
		["steam_boiler_furnace.png", Vector3(5.1, 0.0, -6.35), 1.85, 1.95, -0.02],
		["pulley_crane_tower.png", Vector3(7.6, 0.0, -6.15), 2.00, 2.02, -0.08],
		["smokestack_brick.png", Vector3(11.5, 0.0, -6.15), 1.65, 2.30, -0.16],
	], 1.2)

	# 16 Crossed-Card Autumn/Blossom/Pine Trees framing every cluster
	_add_tree_batch([
		["tree_autumn.png", Vector3(-3.3, 0.0, -3.95), 1.88, 0.013],
		["tree_pine.png", Vector3(-5.9, 0.0, -2.15), 1.96, 0.011],
		["tree_blossom.png", Vector3(-5.6, 0.0, 2.15), 1.82, 0.014],
		["tree_autumn.png", Vector3(-2.2, 0.0, -6.45), 1.95, 0.012],
		["tree_autumn.png", Vector3(4.3, 0.0, -4.10), 1.80, 0.013],
		["tree_blossom.png", Vector3(6.8, 0.0, -6.55), 1.86, 0.014],
		["tree_pine.png", Vector3(10.6, 0.0, -6.25), 1.98, 0.011],
		["tree_autumn.png", Vector3(12.2, 0.0, -2.25), 1.86, 0.013],
		["tree_blossom.png", Vector3(12.4, 0.0, 2.15), 1.82, 0.014],
		["tree_pine.png", Vector3(13.2, 0.0, 0.15), 1.92, 0.011],
		["tree_autumn.png", Vector3(-2.9, 0.0, 4.45), 2.06, 0.012],
		["tree_blossom.png", Vector3(0.4, 0.0, 4.75), 1.88, 0.013],
		["tree_pine.png", Vector3(4.8, 0.0, 4.78), 1.96, 0.012],
		["tree_autumn.png", Vector3(8.5, 0.0, 4.68), 1.98, 0.012],
		["tree_blossom.png", Vector3(12.6, 0.0, 4.25), 1.84, 0.013],
		["tree_pine.png", Vector3(-6.2, 0.0, 0.35), 1.94, 0.011],
	])

	# Dense Cozy Perimeter Clusters right around all 4 sides of the battle board & claw machine
	_add_cutout_batch([
		# North Quay Cluster A (left of bridge)
		["workshop_awning_stall.png", Vector3(-2.15, 0.0, -3.72), 1.68, 1.44, 0.10],
		["crate_stack.png", Vector3(-3.05, 0.0, -3.52), 0.98, 0.74, 0.14],
		["oil_barrel.png", Vector3(-3.65, 0.0, -3.38), 0.56, 0.76, 0.10],
		["workshop_streetlamp.png", Vector3(-1.30, 0.0, -3.78), 0.76, 1.46, 0.04],
		["bush_flowers.png", Vector3(-0.75, 0.0, -3.88), 1.12, 0.76, 0.05],
		["craft_workbench.png", Vector3(0.35, 0.0, -3.74), 1.42, 0.90, 0.04],
		["paint_pots_brushes.png", Vector3(1.18, 0.0, -3.65), 0.88, 0.60, -0.05],
		["steam_pipe_arch.png", Vector3(1.95, 0.0, -3.88), 1.48, 1.12, -0.02],
		["signpost.png", Vector3(2.85, 0.0, -3.78), 0.88, 1.02, 0.06],
		["paper_roll_stack.png", Vector3(3.55, 0.0, -3.68), 1.08, 0.68, 0.08],
		# North Quay Cluster B (right of bridge)
		["crossing_gate.png", Vector3(5.15, 0.0, -3.86), 1.48, 0.88, 0.02],
		["workshop_streetlamp.png", Vector3(7.35, 0.0, -3.85), 0.76, 1.46, -0.04],
		["wheelbarrow_gears.png", Vector3(8.05, 0.0, -3.72), 1.28, 0.80, -0.08],
		["wooden_stepladder.png", Vector3(8.95, 0.0, -3.82), 0.98, 0.88, 0.05],
		["burlap_cog_sacks.png", Vector3(9.75, 0.0, -3.68), 1.04, 0.68, -0.10],
		["workshop_awning_stall.png", Vector3(10.75, 0.0, -3.55), 1.62, 1.38, -0.18],
		["terracotta_herb_pots.png", Vector3(1.55, 0.0, -3.96), 0.90, 0.76, -0.04],
		["rock_cluster.png", Vector3(7.65, 0.0, -4.02), 1.04, 0.72, 0.06],

		# West Flank Cluster (hugging Claw Machine)
		["workshop_streetlamp.png", Vector3(-3.85, 0.0, -2.35), 0.74, 1.42, 0.18],
		["anvil_bellows.png", Vector3(-4.25, 0.0, -1.45), 1.18, 0.90, 0.22],
		["steam_boiler_furnace.png", Vector3(-4.95, 0.0, -0.25), 1.52, 1.62, 0.26],
		["brick_plank_stack.png", Vector3(-4.05, 0.0, 0.75), 1.18, 0.66, 0.16],
		["wooden_toolbox.png", Vector3(-4.35, 0.0, 1.65), 0.94, 0.78, 0.18],
		["terracotta_herb_pots.png", Vector3(-3.85, 0.0, 2.45), 0.86, 0.72, 0.12],
		["craft_workbench.png", Vector3(-4.35, 0.0, 3.25), 1.40, 0.88, 0.22],

		# East Flank Cluster (hugging Enemy Gate)
		["workshop_streetlamp.png", Vector3(11.45, 0.0, -2.10), 0.74, 1.42, -0.20],
		["pulley_crane_tower.png", Vector3(11.95, 0.0, -0.75), 1.72, 1.72, -0.32],
		["fence_factory.png", Vector3(11.55, 0.0, 0.55), 1.36, 0.92, -0.38],
		["parcel_boxes.png", Vector3(11.35, 0.0, 1.45), 1.12, 0.80, -0.24],
		["workshop_stool_basket.png", Vector3(11.65, 0.0, 2.35), 1.04, 0.72, -0.20],
		["glowing_lantern_crate.png", Vector3(11.25, 0.0, 3.10), 0.86, 0.98, -0.16],

		# South Foreground Macro Clusters (lush bottom framing!)
		["rock_cluster.png", Vector3(-3.55, 0.0, 4.10), 1.10, 0.76, 0.10],
		["craft_workbench.png", Vector3(-1.75, 0.0, 4.22), 1.58, 1.02, 0.08],
		["bush_flowers.png", Vector3(-0.65, 0.0, 4.05), 1.24, 0.84, 0.04],
		["wooden_toolbox.png", Vector3(0.95, 0.0, 4.18), 0.98, 0.82, -0.06],
		["signpost.png", Vector3(1.85, 0.0, 4.24), 0.94, 1.08, -0.10],
		["workshop_awning_stall.png", Vector3(2.95, 0.0, 4.45), 1.66, 1.42, -0.05],
		["paint_pots_brushes.png", Vector3(3.95, 0.0, 4.12), 0.98, 0.66, 0.06],
		["wheelbarrow_gears.png", Vector3(5.65, 0.0, 4.25), 1.38, 0.88, 0.08],
		["glowing_lantern_crate.png", Vector3(6.65, 0.0, 4.15), 0.86, 0.98, -0.06],
		["oil_barrel.png", Vector3(7.45, 0.0, 4.20), 0.64, 0.88, 0.08],
		["burlap_cog_sacks.png", Vector3(9.25, 0.0, 4.18), 1.14, 0.74, -0.06],
		["paper_roll_stack.png", Vector3(10.15, 0.0, 4.28), 1.20, 0.74, 0.10],
		["crate_stack.png", Vector3(-0.10, 0.0, 4.38), 1.14, 0.84, 0.06],
	], 1.8)

	# 3D Folded Crate Accents
	for cs in [
		[Vector3(-4.65, 0.0, 1.15), Vector3(0.62, 0.54, 0.62), "card_cargo_crate.png", -0.20],
		[Vector3(10.45, 0.0, 3.92), Vector3(0.72, 0.56, 0.84), "card_container_teal.png", -0.18],
	]:
		var bx := PapercraftStructures.build_uv_crate(cs[1], str(cs[2]), _current_leak)
		bx.position = cs[0]
		bx.rotation.y = float(cs[3])
		_chapter_root.add_child(bx)
		_register_flap(bx, (cs[1] as Vector3).y, 0.0)

	_add_lamps([
		Vector3(-1.30, 1.35, -3.55), Vector3(2.50, 1.45, -4.65),
		Vector3(7.35, 1.35, -3.65), Vector3(11.45, 1.35, -1.95),
	], Color("#ffc468"), 0.55)
	_add_smoke_origins([
		Vector3(-4.7, 2.38, -3.9), Vector3(-5.0, 2.35, -6.25),
		Vector3(-0.2, 2.55, -6.2), Vector3(11.5, 2.30, -6.15),
	], Color(0.97, 0.94, 0.87, 0.72))
	_build_river_ducks()

# ==============================================================================
# CHAPTER 2: SHREDDER CORP SORTING YARD & ROLLER FOUNDRY
# ==============================================================================
func _build_chapter_2_foundry() -> void:
	_add_canal_strip(-5.05, 1.85, Color("#3e3a44"), false)
	_add_canal_banks([-4.08, -6.02], Color("#7d7268"))
	_add_pavers(Color("#9e9284"), Color("#867b70"))
	_add_terraces([
		[Vector3(-4.6, 0.0, -5.8), 5.2, 2.6, 0.08, Color("#887b70"), 12],
		[Vector3(1.8, 0.0, -6.6), 6.0, 2.6, 0.09, Color("#7e7368"), 24],
		[Vector3(9.4, 0.0, -6.4), 6.0, 2.6, 0.08, Color("#84766a"), 36],
		[Vector3(-3.6, 0.0, 4.9), 5.0, 2.2, 0.07, Color("#8c7f73"), 62],
		[Vector3(3.2, 0.0, 5.0), 5.4, 2.1, 0.06, Color("#94877a"), 74],
		[Vector3(9.6, 0.0, 4.9), 5.0, 2.2, 0.07, Color("#84776c"), 86],
		[Vector3(-5.2, 0.0, 0.2), 3.4, 4.4, 0.06, Color("#82756a"), 98],
		[Vector3(12.4, 0.0, 0.3), 3.6, 4.6, 0.07, Color("#7c6f64"), 110],
	])

	# Horizon Foundry Skylines, Smokestacks, Warehouses & Gantry Cranes
	_add_cutout_batch([
		["act2_props/act2_skyline_foundry.png", Vector3(-3.8, 0.0, -8.15), 6.8, 3.25, 0.10],
		["act2_props/act2_skyline_foundry.png", Vector3(3.8, 0.0, -8.35), 7.2, 3.35, 0.0],
		["act2_props/act2_skyline_foundry.png", Vector3(11.4, 0.0, -8.10), 6.8, 3.25, -0.12],
		["act2_props/act2_furnace_smokestack.png", Vector3(-4.4, 0.0, -5.85), 2.55, 2.65, 0.14],
		["act2_props/act2_gantry_crane.png", Vector3(-1.4, 0.0, -5.75), 2.45, 2.65, 0.08],
		["act2_props/act2_cargo_warehouse.png", Vector3(2.4, 0.0, -5.95), 3.35, 2.42, 0.02],
		["act2_props/act2_furnace_smokestack.png", Vector3(6.2, 0.0, -6.10), 2.65, 2.75, -0.04],
		["act2_props/act2_gantry_crane.png", Vector3(9.4, 0.0, -5.80), 2.50, 2.68, -0.10],
		["act2_props/act2_steel_paperweight_tower.png", Vector3(11.8, 0.0, -5.45), 1.85, 2.75, -0.16],
	], 1.2)

	# HERO LANDMARKS: Giant Shredder Roller Gate at East Entrance + Sorting Line on North!
	_add_cutout_batch([
		["act2_props/act2_shredder_roller_gate.png", Vector3(11.55, 0.0, -0.15), 3.45, 2.65, -0.26],
		["act2_props/act2_shredder_roller_gate.png", Vector3(5.65, 0.0, -4.35), 3.05, 2.28, -0.02],
		["act2_props/act2_inspection_tag_arch.png", Vector3(0.45, 0.0, -4.25), 2.35, 1.98, 0.04],
		["act2_props/act2_inspection_tag_arch.png", Vector3(9.45, 0.0, -4.18), 2.25, 1.90, -0.08],
		["act2_props/act2_gantry_crane.png", Vector3(-5.05, 0.0, -1.55), 2.35, 2.52, 0.24],
		["act2_props/act2_gantry_crane.png", Vector3(12.25, 0.0, 2.45), 2.35, 2.52, -0.28],
		["act2_props/act2_furnace_smokestack.png", Vector3(-5.35, 0.0, 2.15), 2.35, 2.45, 0.26],
	], 1.4)

	# Dense Industrial Perimeter Clusters (Conveyors, Containers, Barricades, Bales, Gears)
	_add_cutout_batch([
		# North Sorting Deck
		["act2_props/act2_red_shipping_crate.png", Vector3(-3.35, 0.0, -3.95), 1.65, 1.62, 0.14],
		["act2_props/act2_cardboard_bale_stack.png", Vector3(-2.05, 0.0, -3.72), 1.15, 1.05, 0.08],
		["act2_props/act2_hazard_barricade.png", Vector3(-0.95, 0.0, -3.68), 1.12, 0.82, 0.04],
		["act2_props/act2_conveyor_sorter.png", Vector3(2.35, 0.0, -3.88), 2.45, 1.02, 0.02],
		["act2_props/act2_warning_lamp_post.png", Vector3(3.85, 0.0, -3.90), 0.88, 1.55, 0.0],
		["act2_props/act2_shredder_chute.png", Vector3(7.45, 0.0, -3.92), 1.38, 1.38, -0.06],
		["act2_props/act2_stamped_file_boxes.png", Vector3(8.45, 0.0, -3.72), 1.12, 1.02, -0.08],
		["act2_props/act2_red_shipping_crate.png", Vector3(10.85, 0.0, -3.85), 1.62, 1.58, -0.18],

		# West Flank (hugging Claw Machine)
		["act2_props/act2_warning_lamp_post.png", Vector3(-3.85, 0.0, -2.65), 0.84, 1.50, 0.18],
		["act2_props/act2_conveyor_sorter.png", Vector3(-4.45, 0.0, 0.35), 2.35, 0.98, 0.24],
		["act2_props/act2_cogwheel_pile.png", Vector3(-3.85, 0.0, -0.85), 1.12, 1.12, 0.16],
		["act2_props/act2_hazard_barricade.png", Vector3(-3.75, 0.0, 1.55), 1.08, 0.78, 0.18],
		["act2_props/act2_scrap_cart.png", Vector3(-4.35, 0.0, 2.75), 1.24, 1.14, 0.22],
		["act2_props/act2_red_shipping_crate.png", Vector3(-4.95, 0.0, 4.25), 1.72, 1.68, 0.30],

		# East Flank (around Giant Shredder Gate)
		["act2_props/act2_warning_lamp_post.png", Vector3(11.35, 0.0, -2.35), 0.84, 1.50, -0.18],
		["act2_props/act2_cogwheel_pile.png", Vector3(12.25, 0.0, -1.65), 1.18, 1.18, -0.22],
		["act2_props/act2_cardboard_bale_stack.png", Vector3(11.45, 0.0, 1.65), 1.18, 1.08, -0.20],
		["act2_props/act2_shredder_chute.png", Vector3(11.85, 0.0, 3.25), 1.38, 1.38, -0.24],

		# South Foreground Macro Industrial Framing
		["act2_props/act2_cardboard_bale_stack.png", Vector3(-2.65, 0.0, 4.25), 1.28, 1.18, 0.10],
		["act2_props/act2_hazard_barricade.png", Vector3(-1.25, 0.0, 4.05), 1.18, 0.86, 0.06],
		["act2_props/act2_cogwheel_pile.png", Vector3(0.05, 0.0, 4.28), 1.20, 1.20, 0.04],
		["act2_props/act2_conveyor_sorter.png", Vector3(1.85, 0.0, 4.35), 2.55, 1.06, 0.0],
		["act2_props/act2_hazard_barricade.png", Vector3(3.55, 0.0, 4.08), 1.18, 0.86, -0.05],
		["act2_props/act2_stamped_file_boxes.png", Vector3(4.85, 0.0, 4.25), 1.22, 1.12, 0.04],
		["act2_props/act2_warning_lamp_post.png", Vector3(5.95, 0.0, 4.28), 0.88, 1.56, -0.04],
		["act2_props/act2_scrap_cart.png", Vector3(7.15, 0.0, 4.28), 1.32, 1.22, -0.08],
		["act2_props/act2_cardboard_bale_stack.png", Vector3(8.55, 0.0, 4.25), 1.28, 1.18, -0.06],
		["act2_props/act2_red_shipping_crate.png", Vector3(10.15, 0.0, 4.45), 1.72, 1.68, -0.16],
	], 1.8)

	# 3D Folded Steel Shipping Containers
	for cs in [
		[Vector3(-3.85, 0.0, 3.65), Vector3(1.25, 0.88, 0.78), "card_container_teal.png", 0.22],
		[Vector3(11.35, 0.0, 4.55), Vector3(1.30, 0.90, 0.82), "card_container_orange.png", -0.24],
	]:
		var bx := PapercraftStructures.build_uv_crate(cs[1], str(cs[2]), _current_leak)
		bx.position = cs[0]
		bx.rotation.y = float(cs[3])
		_chapter_root.add_child(bx)
		_register_flap(bx, (cs[1] as Vector3).y, 0.0)

	_add_lamps([
		Vector3(-3.85, 1.45, -2.45), Vector3(3.85, 1.45, -3.70),
		Vector3(5.65, 1.75, -4.05), Vector3(11.35, 1.55, -0.15),
		Vector3(5.95, 1.45, 4.05),
	], Color("#ff9838"), 1.35)
	_add_smoke_origins([
		Vector3(-4.4, 2.75, -5.85), Vector3(6.2, 2.85, -6.10),
		Vector3(-5.35, 2.55, 2.15), Vector3(11.55, 2.45, -0.15),
	], Color(0.45, 0.40, 0.44, 0.72))

# ==============================================================================
# CHAPTER 3: INK CANAL & ANTIQUE LETTERPRESS PRINTWORKS
# ==============================================================================
func _build_chapter_3_ink_canal() -> void:
	# Deep Indigo-Teal Ink Canals wrapping North & South
	_add_canal_strip(-4.85, 2.15, Color("#203a4c"), false)
	_add_canal_strip(5.15, 1.80, Color("#203a4c"), false)
	_add_canal_banks([-3.78, -5.92, 4.25], Color("#8b8a84"))
	_add_pavers(Color("#a89f90"), Color("#8e877c"))
	_add_terraces([
		[Vector3(-4.5, 0.0, -6.2), 5.2, 2.6, 0.09, Color("#787f84"), 13],
		[Vector3(2.0, 0.0, -6.8), 6.2, 2.6, 0.09, Color("#7e868a"), 25],
		[Vector3(9.6, 0.0, -6.4), 5.8, 2.6, 0.09, Color("#747c82"), 37],
		[Vector3(-5.2, 0.0, 0.2), 3.4, 4.5, 0.07, Color("#848886"), 99],
		[Vector3(12.4, 0.0, 0.2), 3.6, 4.6, 0.07, Color("#848886"), 111],
	])

	# Horizon Printworks Skylines & Canal Citadels
	_add_cutout_batch([
		["act3_props/act3_skyline_printworks.png", Vector3(-3.8, 0.0, -8.15), 6.8, 3.10, 0.10],
		["act3_props/act3_skyline_printworks.png", Vector3(3.8, 0.0, -8.35), 7.2, 3.15, 0.0],
		["act3_props/act3_skyline_printworks.png", Vector3(11.4, 0.0, -8.10), 6.8, 3.10, -0.12],
		["act3_props/act3_letterpress_citadel.png", Vector3(-3.8, 0.0, -6.15), 2.85, 2.55, 0.14],
		["act3_props/act3_antique_bookshop.png", Vector3(-0.6, 0.0, -6.25), 1.95, 2.65, 0.06],
		["act3_props/act3_letterpress_citadel.png", Vector3(2.8, 0.0, -6.30), 2.95, 2.65, 0.0],
		["act3_props/act3_antique_bookshop.png", Vector3(10.2, 0.0, -6.15), 1.95, 2.65, -0.12],
	], 1.2)

	# HERO LANDMARKS: Giant Ink-Bottle Sluice Gate, Quill Watchtower, Scroll Bridges & Teal Gate
	_add_cutout_batch([
		["act3_props/act3_ink_bottle_sluice.png", Vector3(7.15, 0.0, -4.85), 3.15, 2.95, -0.04],
		["act3_props/act3_quill_watchtower.png", Vector3(11.85, 0.0, -2.55), 1.85, 3.55, -0.18],
		["act3_props/act3_scroll_bridge.png", Vector3(1.65, 0.0, -4.80), 2.85, 2.05, 0.02],
		["act3_props/act3_scroll_bridge.png", Vector3(10.25, 0.0, -4.75), 2.75, 1.98, -0.06],
		["act3_props/act3_teal_lantern_gate.png", Vector3(11.45, 0.0, 0.35), 2.45, 2.45, -0.26],
		["act3_props/act3_letterpress_citadel.png", Vector3(-4.85, 0.0, -1.85), 2.55, 2.28, 0.24],
		["act3_props/act3_type_case_shelf.png", Vector3(-4.75, 0.0, 1.35), 1.95, 2.15, 0.22],
		["act3_props/act3_antique_bookshop.png", Vector3(11.85, 0.0, 3.15), 1.88, 2.45, -0.24],
		["act3_props/act3_letterpress_citadel.png", Vector3(-4.65, 0.0, 4.35), 2.45, 2.18, 0.30],
	], 1.4)

	# 14 Crossed-Card Pressed-Flower Bonsai Trees
	_add_tree_batch([
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(-2.65, 0.0, -3.95), 1.72, 0.013],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(4.35, 0.0, -4.05), 1.78, 0.013],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(8.95, 0.0, -4.02), 1.74, 0.013],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(-5.85, 0.0, -0.35), 1.85, 0.012],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(-5.65, 0.0, 2.75), 1.76, 0.013],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(12.65, 0.0, -0.95), 1.82, 0.012],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(12.75, 0.0, 1.85), 1.78, 0.013],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(-2.45, 0.0, 4.18), 1.82, 0.012],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(4.25, 0.0, 4.22), 1.78, 0.013],
		["act3_props/act3_pressed_flower_bonsai.png", Vector3(9.85, 0.0, 4.18), 1.82, 0.012],
	])

	# Cozy Canal-Side Printworks Clusters (Type Blocks, Ink Jars, Boats, Drying Lines, Lanterns)
	_add_cutout_batch([
		# North Ink Canal Bank
		["act3_props/act3_teal_paper_lantern.png", Vector3(-3.45, 0.0, -3.72), 0.78, 1.65, 0.12],
		["act3_props/act3_drying_paper_line.png", Vector3(-1.35, 0.0, -3.78), 1.48, 1.24, 0.08],
		["act3_props/act3_wood_type_blocks.png", Vector3(-0.25, 0.0, -3.62), 1.05, 1.08, 0.04],
		["act3_props/act3_ink_jar_crate.png", Vector3(3.35, 0.0, -3.65), 1.08, 0.88, -0.04],
		["act3_props/act3_teal_paper_lantern.png", Vector3(5.25, 0.0, -3.78), 0.78, 1.65, 0.0],
		["act3_props/act3_scroll_rack.png", Vector3(8.15, 0.0, -3.72), 1.02, 1.18, -0.06],
		["act3_props/act3_teal_paper_lantern.png", Vector3(11.15, 0.0, -3.65), 0.78, 1.65, -0.14],
		# Floating Ink Canal Boats
		["act3_props/act3_ink_canal_boat.png", Vector3(-1.85, 0.0, -4.85), 1.45, 0.74, 0.08],
		["act3_props/act3_ink_canal_boat.png", Vector3(4.85, 0.0, -5.05), 1.42, 0.72, -0.06],
		["act3_props/act3_ink_canal_boat.png", Vector3(1.25, 0.0, 5.10), 1.52, 0.78, 0.06],
		["act3_props/act3_ink_canal_boat.png", Vector3(7.65, 0.0, 5.05), 1.50, 0.76, -0.08],

		# West Flank (hugging Claw Machine)
		["act3_props/act3_quill_pot_desk.png", Vector3(-3.95, 0.0, -0.45), 1.18, 1.22, 0.18],
		["act3_props/act3_scroll_rack.png", Vector3(-3.85, 0.0, 0.65), 1.02, 1.18, 0.16],
		["act3_props/act3_wood_type_blocks.png", Vector3(-3.75, 0.0, 2.15), 1.05, 1.08, 0.16],
		["act3_props/act3_teal_paper_lantern.png", Vector3(-3.65, 0.0, 3.25), 0.78, 1.65, 0.14],

		# East Flank
		["act3_props/act3_drying_paper_line.png", Vector3(11.35, 0.0, -1.35), 1.42, 1.20, -0.20],
		["act3_props/act3_ink_jar_crate.png", Vector3(11.25, 0.0, 1.75), 1.08, 0.88, -0.18],
		["act3_props/act3_quill_pot_desk.png", Vector3(11.35, 0.0, 2.55), 1.15, 1.18, -0.20],

		# South Foreground Canal Quay
		["act3_props/act3_scroll_bridge.png", Vector3(-0.65, 0.0, 4.75), 2.75, 1.98, 0.06],
		["act3_props/act3_wood_type_blocks.png", Vector3(2.35, 0.0, 4.08), 1.12, 1.15, 0.04],
		["act3_props/act3_teal_paper_lantern.png", Vector3(3.35, 0.0, 4.18), 0.80, 1.68, 0.0],
		["act3_props/act3_type_case_shelf.png", Vector3(5.65, 0.0, 4.35), 1.85, 2.05, -0.04],
		["act3_props/act3_ink_jar_crate.png", Vector3(6.95, 0.0, 4.12), 1.12, 0.92, -0.06],
		["act3_props/act3_scroll_bridge.png", Vector3(8.65, 0.0, 4.75), 2.75, 1.98, -0.08],
		["act3_props/act3_teal_paper_lantern.png", Vector3(10.85, 0.0, 4.12), 0.80, 1.68, -0.14],
	], 1.8)

	_add_lamps([
		Vector3(-3.45, 1.55, -3.55), Vector3(5.25, 1.55, -3.60),
		Vector3(7.15, 1.85, -4.55), Vector3(11.45, 1.65, 0.35),
		Vector3(3.35, 1.55, 3.95), Vector3(10.85, 1.55, 3.95),
	], Color("#56e8d4"), 1.30)

# ==============================================================================
# CHAPTER 4: STATIONERY EMPIRE CENTRAL INSPECTION HALL
# ==============================================================================
func _build_chapter_4_inspection_hall() -> void:
	# Crisp Pale Silver-Slate Precision Moat
	_add_canal_strip(-4.85, 1.75, Color("#bfc4cc"), false)
	_add_canal_strip(4.85, 1.55, Color("#bfc4cc"), false)
	_add_canal_banks([-3.95, -5.75, 4.08], Color("#e4ded2"))
	_add_pavers(Color("#ebe5d8"), Color("#d8d1c2"))
	_add_terraces([
		[Vector3(-4.6, 0.0, -6.1), 5.4, 2.6, 0.09, Color("#dfd8ca"), 14],
		[Vector3(2.0, 0.0, -6.7), 6.4, 2.6, 0.09, Color("#e6e0d2"), 26],
		[Vector3(9.6, 0.0, -6.3), 6.0, 2.6, 0.09, Color("#dfd8ca"), 38],
		[Vector3(-5.2, 0.0, 0.2), 3.4, 4.5, 0.07, Color("#e4ddd0"), 100],
		[Vector3(12.4, 0.0, 0.2), 3.6, 4.6, 0.07, Color("#e4ddd0"), 112],
	])

	# Horizon Binder Castle Battlements & Fortress Walls
	_add_cutout_batch([
		["act4_props/act4_skyline_headquarters.png", Vector3(-3.8, 0.0, -8.05), 6.8, 3.30, 0.10],
		["act4_props/act4_skyline_headquarters.png", Vector3(3.8, 0.0, -8.25), 7.2, 3.35, 0.0],
		["act4_props/act4_skyline_headquarters.png", Vector3(11.4, 0.0, -8.00), 6.8, 3.30, -0.12],
		["act4_props/act4_binder_fortress_wall.png", Vector3(-3.4, 0.0, -6.05), 3.65, 2.15, 0.10],
		["act4_props/act4_binder_fortress_wall.png", Vector3(1.2, 0.0, -6.20), 3.75, 2.20, 0.02],
		["act4_props/act4_binder_fortress_wall.png", Vector3(9.2, 0.0, -6.15), 3.75, 2.20, -0.08],
		["act4_props/act4_drafting_clock_tower.png", Vector3(-5.0, 0.0, -4.65), 2.15, 2.85, 0.18],
		["act4_props/act4_drafting_clock_tower.png", Vector3(11.8, 0.0, -4.55), 2.15, 2.85, -0.18],
	], 1.2)

	# HERO LANDMARKS: Giant Guillotine Cutter Gate, Crimson Stamp Altar, Ruler Bridges & Bulldog Clip Arches
	_add_cutout_batch([
		["act4_props/act4_guillotine_cutter_gate.png", Vector3(11.55, 0.0, -0.10), 3.35, 2.80, -0.24],
		["act4_props/act4_crimson_stamp_altar.png", Vector3(5.30, 0.0, -5.05), 2.85, 2.75, 0.0],
		["act4_props/act4_ruler_viaduct_bridge.png", Vector3(1.15, 0.0, -4.78), 3.05, 1.38, 0.02],
		["act4_props/act4_ruler_viaduct_bridge.png", Vector3(9.35, 0.0, -4.75), 3.05, 1.38, -0.04],
		["act4_props/act4_bulldog_clip_arch.png", Vector3(-4.65, 0.0, 2.95), 2.25, 2.55, 0.28],
		["act4_props/act4_bulldog_clip_arch.png", Vector3(11.95, 0.0, 3.05), 2.25, 2.55, -0.28],
		["act4_props/act4_wax_seal_obelisk.png", Vector3(-4.65, 0.0, -2.05), 1.15, 2.65, 0.18],
		["act4_props/act4_wax_seal_obelisk.png", Vector3(11.85, 0.0, -2.15), 1.15, 2.65, -0.18],
	], 1.4)

	# 12 Crossed-Card Ivory Vellum Wax-Seal Trees
	_add_tree_batch([
		["act4_props/act4_white_vellum_tree.png", Vector3(-3.35, 0.0, -3.95), 1.84, 0.012],
		["act4_props/act4_white_vellum_tree.png", Vector3(3.25, 0.0, -4.08), 1.80, 0.012],
		["act4_props/act4_white_vellum_tree.png", Vector3(7.45, 0.0, -4.08), 1.80, 0.012],
		["act4_props/act4_white_vellum_tree.png", Vector3(-5.55, 0.0, 0.45), 1.92, 0.011],
		["act4_props/act4_white_vellum_tree.png", Vector3(12.75, 0.0, 1.55), 1.88, 0.012],
		["act4_props/act4_white_vellum_tree.png", Vector3(-2.85, 0.0, 4.35), 1.92, 0.012],
		["act4_props/act4_white_vellum_tree.png", Vector3(5.30, 0.0, 4.45), 1.94, 0.012],
		["act4_props/act4_white_vellum_tree.png", Vector3(10.35, 0.0, 4.35), 1.88, 0.012],
	])

	# Ceremonial Stationery Clusters (Paperclip Fences, Inkpad Ponds, File Cabinets, Compasses)
	_add_cutout_batch([
		# North Precision Border
		["act4_props/act4_silver_paperclip_fence.png", Vector3(-1.75, 0.0, -3.72), 1.55, 0.80, 0.02],
		["act4_props/act4_brass_compass_statue.png", Vector3(-0.35, 0.0, -3.80), 0.88, 1.85, 0.04],
		["act4_props/act4_silver_paperclip_fence.png", Vector3(1.15, 0.0, -3.72), 1.55, 0.80, 0.0],
		["act4_props/act4_gilded_desk_lamp.png", Vector3(2.35, 0.0, -3.78), 0.78, 1.65, 0.0],
		["act4_props/act4_vermilion_inkpad_pond.png", Vector3(4.15, 0.0, -3.85), 1.38, 1.38, 0.0],
		["act4_props/act4_vermilion_inkpad_pond.png", Vector3(6.45, 0.0, -3.85), 1.38, 1.38, 0.0],
		["act4_props/act4_gilded_desk_lamp.png", Vector3(8.25, 0.0, -3.78), 0.78, 1.65, -0.04],
		["act4_props/act4_silver_paperclip_fence.png", Vector3(9.45, 0.0, -3.72), 1.55, 0.80, -0.04],
		["act4_props/act4_file_cabinet_stack.png", Vector3(10.75, 0.0, -3.78), 0.98, 1.95, -0.14],

		# West Flank (hugging Claw Machine)
		["act4_props/act4_file_cabinet_stack.png", Vector3(-4.15, 0.0, -0.75), 0.98, 1.95, 0.18],
		["act4_props/act4_sealed_dossier_crates.png", Vector3(-3.85, 0.0, 0.45), 1.12, 1.42, 0.16],
		["act4_props/act4_rejected_stamp_pillar.png", Vector3(-3.95, 0.0, 1.65), 0.85, 1.82, 0.18],

		# East Flank (around Giant Guillotine Gate)
		["act4_props/act4_rejected_stamp_pillar.png", Vector3(11.35, 0.0, -1.45), 0.85, 1.82, -0.18],
		["act4_props/act4_sealed_dossier_crates.png", Vector3(11.35, 0.0, 1.65), 1.12, 1.42, -0.20],

		# South Foreground Ceremonial Framing
		["act4_props/act4_vermilion_inkpad_pond.png", Vector3(-1.35, 0.0, 4.35), 1.48, 1.48, 0.06],
		["act4_props/act4_ruler_viaduct_bridge.png", Vector3(0.75, 0.0, 4.65), 2.95, 1.35, 0.04],
		["act4_props/act4_silver_paperclip_fence.png", Vector3(2.65, 0.0, 4.02), 1.58, 0.82, 0.02],
		["act4_props/act4_brass_compass_statue.png", Vector3(3.95, 0.0, 4.25), 0.92, 1.92, 0.0],
		["act4_props/act4_silver_paperclip_fence.png", Vector3(6.65, 0.0, 4.02), 1.58, 0.82, -0.02],
		["act4_props/act4_ruler_viaduct_bridge.png", Vector3(8.55, 0.0, 4.65), 2.95, 1.35, -0.06],
		["act4_props/act4_vermilion_inkpad_pond.png", Vector3(11.25, 0.0, 4.35), 1.48, 1.48, -0.12],
	], 1.8)

	_add_lamps([
		Vector3(2.35, 1.55, -3.60), Vector3(8.25, 1.55, -3.60),
		Vector3(5.30, 1.95, -4.85), Vector3(11.55, 1.75, -0.10),
	], Color("#ffe29a"), 0.55)

# ==============================================================================
# AMBIENT LIVING WORLD (Ducks, Origami Birds, Falling Leaves, Butterflies, Fireflies)
# ==============================================================================
func _build_river_ducks() -> void:
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.24, 0.11, 0.14)
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.10, 0.10, 0.10)
	var beak_mesh := PrismMesh.new()
	beak_mesh.size = Vector3(0.06, 0.08, 0.05)
	var body_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#e8dcc0")), Vector2.ONE, _current_leak)
	var head_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#2e6a56")), Vector2.ONE, _current_leak)
	var beak_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#e08b36")), Vector2.ONE, _current_leak)
	for i in range(2):
		var d := Node3D.new()
		var b := MeshInstance3D.new(); b.mesh = body_mesh; b.material_override = body_mat; b.position.y = 0.055; d.add_child(b)
		var h := MeshInstance3D.new(); h.mesh = head_mesh; h.material_override = head_mat; h.position = Vector3(0.11, 0.14, 0.0); d.add_child(h)
		var bk := MeshInstance3D.new(); bk.mesh = beak_mesh; bk.material_override = beak_mat; bk.position = Vector3(0.18, 0.13, 0.0); bk.rotation.z = -PI * 0.5; d.add_child(bk)
		_chapter_root.add_child(d)
		_ducks.append({
			"node": d, "base_x": -1.4 + float(i) * 4.4, "base_z": -4.75 - float(i) * 0.35,
			"phase": float(i) * 2.4, "speed": 0.42 + float(i) * 0.10,
		})

func _build_falling_leaves() -> void:
	var colors := ["#d9822b", "#c8552a", "#e0a83a", "#a8452a", "#b98a2e"]
	var mats: Array[ShaderMaterial] = []
	for col_hex: String in colors:
		var m := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color(col_hex)), Vector2.ONE, _current_leak)
		mats.append(m)
	var leaf_mesh := QuadMesh.new()
	leaf_mesh.size = Vector2(0.15, 0.11)
	for i in range(22):
		var lf := MeshInstance3D.new()
		lf.mesh = leaf_mesh
		lf.material_override = mats[i % mats.size()]
		lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lf)
		_leaves.append({
			"node": lf, "x": randf_range(-5.5, 12.5), "y": randf_range(0.4, 4.6), "z": randf_range(-5.5, 4.5),
			"fall": randf_range(0.36, 0.62), "sway": randf_range(0.28, 0.50), "tumble": randf_range(1.2, 2.2), "phase": randf() * TAU,
		})

func _build_butterflies() -> void:
	var b_cols := ["#f5d98c", "#f2a680", "#b8dcd6", "#f7e6b8", "#e8a888"]
	var wing_mesh := QuadMesh.new()
	wing_mesh.size = Vector2(0.10, 0.08)
	for i in range(5):
		var root := Node3D.new()
		var mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color(b_cols[i])), Vector2.ONE, _current_leak)
		var wl := MeshInstance3D.new(); wl.mesh = wing_mesh; wl.material_override = mat; wl.position.x = -0.05; wl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(wl)
		var wr := MeshInstance3D.new(); wr.mesh = wing_mesh; wr.material_override = mat; wr.position.x = 0.05; wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(wr)
		add_child(root)
		_butterflies.append({
			"node": root, "wl": wl, "wr": wr,
			"center": Vector3(-2.5 + float(i) * 3.1, 0.72 + float(i % 2) * 0.25, 3.6 if i % 2 == 0 else -3.6),
			"phase": float(i) * 1.37, "speed": 0.95 + float(i) * 0.14,
		})

func _build_fireflies() -> void:
	var ff_mesh := SphereMesh.new()
	ff_mesh.radius = 0.032
	ff_mesh.height = 0.064
	ff_mesh.radial_segments = 5
	ff_mesh.rings = 3
	_firefly_mat = StandardMaterial3D.new()
	_firefly_mat.albedo_color = Color("#fff0b0")
	_firefly_mat.emission_enabled = true
	_firefly_mat.emission = Color("#ffd570")
	_firefly_mat.emission_energy_multiplier = 1.0
	_firefly_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(14):
		var ff := MeshInstance3D.new()
		ff.mesh = ff_mesh
		ff.material_override = _firefly_mat
		ff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ff)
		_fireflies.append({
			"node": ff, "base": Vector3(randf_range(-4.5, 11.5), randf_range(0.55, 2.2), randf_range(-4.8, 4.2)),
			"phase": randf() * TAU, "speed": randf_range(0.55, 1.05),
		})

func _build_origami_birds() -> void:
	var bird_cols := ["#f5ebd4", "#e6b468", "#8eb8b0"]
	for i in range(3):
		var b := PapercraftBuilder.build_origami_bird(bird_cols[i], _current_leak)
		add_child(b)
		_birds.append({
			"node": b, "wing_l": b.get_node("WingL"), "wing_r": b.get_node("WingR"),
			"phase": float(i) * 2.1, "center": Vector3(2.8 + float(i) * 1.4, 3.8 + float(i) * 0.35, -1.6),
			"rx": 3.4 + float(i) * 0.9, "rz": 1.8 + float(i) * 0.5, "speed": 0.40 + float(i) * 0.08,
		})

func _process(delta: float) -> void:
	_world_t += delta
	for pf in _popup_flaps:
		var f: PaperMotion.FlapSpring = pf["flap"]
		var nd: Node3D = pf["node"]
		if not is_instance_valid(nd):
			continue
		var sway_amp := float(pf["sway_amp"])
		if not f.still or f.wait >= 0.0:
			f.step_dt(delta)
			nd.rotation.x = f.get_fold_angle(-PI * 0.48)
		elif sway_amp > 0.0:
			nd.rotation.x = sin(_world_t * 1.65 + float(pf["sway_phase"])) * sway_amp
			nd.rotation.z = cos(_world_t * 1.15 + float(pf["sway_phase"])) * sway_amp * 0.5

	for bd in _birds:
		var nd: Node3D = bd["node"]
		var ang := _world_t * float(bd["speed"]) + float(bd["phase"])
		var c: Vector3 = bd["center"]
		var nx := c.x + cos(ang) * float(bd["rx"])
		var nz := c.z + sin(ang) * float(bd["rz"])
		var ny := c.y + sin(ang * 2.0) * 0.22
		var dx := -sin(ang) * float(bd["rx"])
		var dz := cos(ang) * float(bd["rz"])
		nd.position = Vector3(nx, ny, nz)
		nd.rotation.y = atan2(dx, dz)
		var flap := sin(_world_t * 6.5 + float(bd["phase"])) * 0.48
		(bd["wing_l"] as Node3D).rotation.z = flap
		(bd["wing_r"] as Node3D).rotation.z = -flap

	for dk in _ducks:
		var nd: Node3D = dk["node"]
		if not is_instance_valid(nd):
			continue
		var t := _world_t * float(dk["speed"]) + float(dk["phase"])
		nd.position = Vector3(float(dk["base_x"]) + sin(t) * 1.15, 0.02 + sin(t * 3.1) * 0.015, float(dk["base_z"]) + cos(t * 0.7) * 0.14)
		nd.rotation.y = 0.0 if cos(t) >= 0.0 else PI

	for sp in _smoke_puffs:
		var nd: Node3D = sp["node"]
		if not is_instance_valid(nd):
			continue
		var u := fposmod(_world_t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var orig: Vector3 = sp["origin"]
		nd.position = orig + Vector3(sin(u * 4.5 + orig.x) * 0.22 * u, u * 1.65, cos(u * 3.2) * 0.12 * u)
		var sc := lerpf(0.35, 1.35, u) * (1.0 - maxf(0.0, (u - 0.72) / 0.28))
		nd.scale = Vector3.ONE * maxf(0.02, sc)

	for lf in _leaves:
		var nd: Node3D = lf["node"]
		var ph := float(lf["phase"])
		var y := float(lf["y"]) - float(lf["fall"]) * delta
		if y < 0.08:
			y = randf_range(3.8, 4.8)
			lf["x"] = randf_range(-5.5, 12.5)
			lf["z"] = randf_range(-5.5, 4.5)
		lf["y"] = y
		nd.position = Vector3(float(lf["x"]) + sin(_world_t * 1.4 + ph) * float(lf["sway"]), y, float(lf["z"]) + cos(_world_t * 1.1 + ph) * float(lf["sway"]) * 0.6)
		nd.rotation = Vector3(_world_t * float(lf["tumble"]) + ph, _world_t * 0.9 + ph, sin(_world_t * 2.1 + ph) * 0.8)

	for bf in _butterflies:
		var nd: Node3D = bf["node"]
		var t := _world_t * float(bf["speed"]) + float(bf["phase"])
		var c: Vector3 = bf["center"]
		nd.position = c + Vector3(sin(t) * 0.75, sin(t * 2.3) * 0.18, cos(t * 0.85) * 0.55)
		nd.rotation.y = atan2(cos(t) * 0.75, -sin(t * 0.85) * 0.55)
		var wf := absf(sin(_world_t * 13.0 + float(bf["phase"]))) * 0.95
		(bf["wl"] as Node3D).rotation.z = wf
		(bf["wr"] as Node3D).rotation.z = -wf

	for ff in _fireflies:
		var nd: Node3D = ff["node"]
		var t := _world_t * float(ff["speed"]) + float(ff["phase"])
		var b: Vector3 = ff["base"]
		nd.position = b + Vector3(sin(t) * 0.35, sin(t * 1.7) * 0.22, cos(t * 0.9) * 0.35)
		var pulse := 0.55 + 0.45 * sin(_world_t * 3.8 + float(ff["phase"]))
		nd.scale = Vector3.ONE * pulse
