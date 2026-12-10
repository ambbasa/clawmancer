class_name WorkshopDiorama
extends Node3D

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
	_build_workshop_backdrop()
	_build_winding_trail()
	_build_origami_birds()
	_build_river_ducks()
	_build_chimney_smoke()
	_build_falling_leaves()
	_build_butterflies()
	_build_fireflies()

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
		var f: PaperMotion.FlapSpring = entry["flap"]
		var dist := Vector2(nd.position.x - 3.0, nd.position.z).length()
		var delay := clampf(dist * 0.028 + float(i % 5) * 0.014, 0.02, 0.68)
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
	for pl in _lamps:
		if is_instance_valid(pl):
			pl.light_energy = l_energy * 0.72
	if _firefly_mat != null:
		_firefly_mat.emission_energy_multiplier = clampf(0.85 + (l_energy - 0.85) * 1.4, 0.75, 2.2)

func _build_workshop_backdrop() -> void:
	var village := Node3D.new()
	village.name = "PapertrailsFactoryWorkshopDiorama"
	add_child(village)

	# 1. Animated Hand-Painted Factory Cooling Canal (Papertrails shader)
	var river := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(40.0, 2.20)
	river.mesh = rm
	var river_sh := load("res://scripts/paper_river.gdshader") as Shader
	if river_sh != null:
		var rmat := ShaderMaterial.new()
		rmat.shader = river_sh
		rmat.set_shader_parameter("albedo_tex", PapercraftStructures.get_pc_tex("paper_river_strip.png"))
		rmat.set_shader_parameter("leak_color", Vector3(_current_leak.r, _current_leak.g, _current_leak.b))
		river.material_override = rmat
		_paper_mats.append(rmat)
	else:
		river.material_override = PapercraftBuilder.make_ground_shader_mat(
			PapercraftStructures.get_pc_tex("paper_river_strip.png"),
			Vector2(6.0, 1.0),
			_current_leak
		)
	river.position = Vector3(4.0, 0.016, -4.95)
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	village.add_child(river)

	# 1b. Warm Layered Cardstock Factory Courtyard Pads (stone, kraft & muted courtyard moss)
	var terrace_specs := [
		# North factory yard elevated cardstock pads
		[Vector3(-4.8, 0.0, -5.9), 4.6, 2.3, 0.08, Color("#b8a382"), 11],
		[Vector3(1.2, 0.0, -6.8), 5.4, 2.5, 0.09, Color("#c2ad8c"), 23],
		[Vector3(9.8, 0.0, -6.5), 5.6, 2.5, 0.08, Color("#b29d7c"), 37],
		[Vector3(4.6, 0.0, -8.3), 7.2, 2.6, 0.15, Color("#9aa480"), 53],
		# South foreground workshop deck pads
		[Vector3(-3.6, 0.0, 4.9), 4.4, 2.1, 0.07, Color("#bca886"), 61],
		[Vector3(2.8, 0.0, 5.1), 4.8, 2.0, 0.06, Color("#c6b392"), 73],
		[Vector3(9.6, 0.0, 4.8), 4.6, 2.1, 0.07, Color("#b6a180"), 89],
		# West & East flank workshop yards
		[Vector3(-5.6, 0.0, 0.3), 3.0, 3.8, 0.06, Color("#b5a07f"), 97],
		[Vector3(12.6, 0.0, 0.5), 3.0, 3.9, 0.06, Color("#b5a07f"), 109],
	]
	for ts in terrace_specs:
		var tm := MeshInstance3D.new()
		tm.mesh = PapercraftStructures.make_layered_terrace_mesh(float(ts[1]), float(ts[2]), float(ts[3]), 14, 0.10, int(ts[5]))
		tm.material_override = PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(ts[4]), _current_leak, Color.WHITE)
		tm.position = ts[0]
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		village.add_child(tm)

	# Stepped stone-and-kraft canal embankments along both shores
	var bank_mat := PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#cbb896")), _current_leak, Color.WHITE)
	for bz: float in [-3.82, -6.08]:
		var bank := MeshInstance3D.new()
		bank.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(38.0, 0.05, 0.36))
		bank.material_override = bank_mat
		bank.position = Vector3(4.0, 0.025, bz)
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		village.add_child(bank)

	# 2. Warm Paper-Plank Trestle Bridge spanning the cooling canal
	var bridge := PapercraftStructures.build_trestle_walkway(7.2, 1.15, _current_leak)
	bridge.position = Vector3(6.6, 0.0, -4.95)
	village.add_child(bridge)
	_register_flap(bridge, 1.5, 0.0)

	# 3. Folded Brick & Shingle Factory Workshop Buildings
	var cottages := [
		[Vector3(-5.2, 0.0, -4.4), 2.15, 1.50, 1.38, 0.22],
		[Vector3(1.1, 0.0, -6.0), 2.35, 1.60, 1.48, -0.05],
		[Vector3(11.9, 0.0, -4.5), 2.15, 1.50, 1.38, -0.24],
	]
	for ct in cottages:
		var cot := PapercraftStructures.build_paper_cottage(float(ct[1]), float(ct[2]), float(ct[3]), _current_leak, _lamps)
		cot.position = ct[0]
		cot.rotation.y = float(ct[4])
		village.add_child(cot)
		_register_flap(cot, float(ct[3]) * 1.4, 0.0)

	# 4. Distant Pop-Up Horizon Layers: Sawtooth Factory Skylines, Watertower Hills & Waterwheel Mill
	var horizon_cutouts := [
		["skyline_factory.png", Vector3(-4.2, 0.0, -8.35), 6.2, 3.05, 0.14],
		["skyline_hills_windmill.png", Vector3(3.8, 0.0, -8.65), 6.8, 2.85, 0.02],
		["skyline_factory.png", Vector3(11.6, 0.0, -8.25), 6.0, 2.95, -0.16],
		["waterwheel_mill.png", Vector3(-1.9, 0.0, -6.25), 3.65, 1.85, 0.06],
		["canal_viaduct_bridge.png", Vector3(9.4, 0.0, -5.65), 3.90, 1.48, -0.04],
	]
	for hc in horizon_cutouts:
		var hnode := PapercraftStructures.build_paper_cutout_prop(str(hc[0]), float(hc[2]), float(hc[3]), _current_leak, 1.2)
		hnode.position = hc[1]
		hnode.rotation.y = float(hc[4])
		village.add_child(hnode)
		_register_flap(hnode, float(hc[3]), 0.0)

	# 5. Crossed Slotted Paper Trees (Autumn Maple, Pine, Blossom) softening the factory courtyard
	var trees := [
		["tree_autumn.png", Vector3(-3.8, 0.0, -4.05), 1.82, 0.013],
		["tree_pine.png", Vector3(-6.0, 0.0, -1.9), 1.92, 0.011],
		["tree_blossom.png", Vector3(-4.9, 0.0, 2.55), 1.74, 0.014],
		["tree_pine.png", Vector3(-2.6, 0.0, -6.45), 1.95, 0.011],
		["tree_autumn.png", Vector3(3.2, 0.0, -4.25), 1.78, 0.013],
		["tree_blossom.png", Vector3(4.8, 0.0, -6.55), 1.84, 0.014],
		["tree_pine.png", Vector3(10.2, 0.0, -6.30), 1.94, 0.011],
		["tree_autumn.png", Vector3(12.5, 0.0, -1.75), 1.80, 0.013],
		["tree_blossom.png", Vector3(12.3, 0.0, 2.35), 1.76, 0.014],
		# South foreground macro trees (tilt-shift depth framing)
		["tree_autumn.png", Vector3(-2.7, 0.0, 4.60), 2.02, 0.012],
		["tree_pine.png", Vector3(6.6, 0.0, 4.75), 1.96, 0.012],
		["tree_blossom.png", Vector3(11.1, 0.0, 4.45), 1.86, 0.013],
	]
	for tr in trees:
		var tnode := PapercraftStructures.build_crossed_tree(str(tr[0]), float(tr[2]), _current_leak)
		tnode.position = tr[1]
		village.add_child(tnode)
		_register_flap(tnode, float(tr[2]), float(tr[3]))

	# 6. Rich Factory & Craft Workshop Die-Cut 2D Props (all 34 official papercraft assets!)
	var cutouts := [
		# --- North Factory Machinery Row (behind canal & north quay) ---
		["smokestack_brick.png", Vector3(-4.2, 0.0, -5.85), 1.62, 2.25, 0.14],
		["steam_boiler_furnace.png", Vector3(-0.6, 0.0, -6.25), 1.72, 1.82, 0.05],
		["clockwork_gear_tower.png", Vector3(2.9, 0.0, -6.30), 1.70, 2.08, -0.04],
		["smokestack_brick.png", Vector3(5.8, 0.0, -6.45), 1.68, 2.32, -0.06],
		["pulley_crane_tower.png", Vector3(8.1, 0.0, -6.20), 1.88, 1.88, -0.10],
		["smokestack_brick.png", Vector3(11.2, 0.0, -5.95), 1.56, 2.18, -0.18],

		# --- North Quay & Canal Walkway Bustling Workshop Props ---
		["workshop_awning_stall.png", Vector3(-2.5, 0.0, -3.72), 1.62, 1.40, 0.12],
		["crate_stack.png", Vector3(-3.65, 0.0, -3.65), 0.96, 0.72, 0.14],
		["oil_barrel.png", Vector3(-4.25, 0.0, -3.45), 0.52, 0.72, 0.10],
		["fence_factory.png", Vector3(-1.25, 0.0, -3.92), 1.38, 0.94, 0.02],
		["signpost.png", Vector3(-0.20, 0.0, -3.86), 0.86, 0.98, 0.08],
		["steam_pipe_arch.png", Vector3(0.85, 0.0, -3.96), 1.46, 1.08, -0.03],
		["craft_workbench.png", Vector3(2.10, 0.0, -3.80), 1.38, 0.88, 0.04],
		["paint_pots_brushes.png", Vector3(2.95, 0.0, -3.70), 0.86, 0.58, -0.06],
		["crossing_gate.png", Vector3(4.15, 0.0, -3.92), 1.48, 0.86, 0.02],
		["paper_roll_stack.png", Vector3(5.25, 0.0, -3.76), 1.04, 0.64, 0.08],
		["wheelbarrow_gears.png", Vector3(8.10, 0.0, -3.78), 1.24, 0.78, -0.08],
		["wooden_stepladder.png", Vector3(9.15, 0.0, -3.86), 0.96, 0.86, 0.06],
		["burlap_cog_sacks.png", Vector3(10.05, 0.0, -3.74), 1.02, 0.66, -0.10],
		["workshop_awning_stall.png", Vector3(11.20, 0.0, -3.55), 1.54, 1.32, -0.20],

		# --- Courtyard Greenery & Streetlamps along North Quay ---
		["workshop_streetlamp.png", Vector3(-3.15, 0.0, -3.88), 0.76, 1.46, 0.08],
		["workshop_streetlamp.png", Vector3(1.50, 0.0, -3.98), 0.76, 1.46, 0.0],
		["workshop_streetlamp.png", Vector3(6.05, 0.0, -3.96), 0.76, 1.46, -0.04],
		["workshop_streetlamp.png", Vector3(10.45, 0.0, -3.86), 0.76, 1.46, -0.12],
		["bush_flowers.png", Vector3(-1.85, 0.0, -4.08), 1.12, 0.76, 0.05],
		["terracotta_herb_pots.png", Vector3(3.52, 0.0, -4.02), 0.88, 0.74, -0.05],
		["rock_cluster.png", Vector3(8.68, 0.0, -4.05), 1.02, 0.70, 0.06],

		# --- West Flank: Blacksmith & Craft Forge Nook ---
		["anvil_bellows.png", Vector3(-4.55, 0.0, -1.65), 1.12, 0.86, 0.22],
		["steam_boiler_furnace.png", Vector3(-5.25, 0.0, -0.45), 1.45, 1.54, 0.28],
		["brick_plank_stack.png", Vector3(-4.35, 0.0, 0.65), 1.16, 0.64, 0.16],
		["wooden_toolbox.png", Vector3(-4.65, 0.0, 1.55), 0.92, 0.76, 0.18],
		["terracotta_herb_pots.png", Vector3(-4.15, 0.0, 2.25), 0.82, 0.70, 0.12],
		["workshop_streetlamp.png", Vector3(-4.25, 0.0, -2.55), 0.74, 1.42, 0.18],

		# --- East Flank: Shipping & Assembly Yard ---
		["pulley_crane_tower.png", Vector3(12.05, 0.0, -0.55), 1.66, 1.66, -0.34],
		["fence_factory.png", Vector3(11.65, 0.0, 0.65), 1.32, 0.90, -0.42],
		["parcel_boxes.png", Vector3(11.45, 0.0, 1.55), 1.08, 0.78, -0.26],
		["workshop_stool_basket.png", Vector3(11.75, 0.0, 2.45), 1.00, 0.68, -0.22],
		["glowing_lantern_crate.png", Vector3(11.35, 0.0, 3.10), 0.80, 0.94, -0.18],
		["workshop_streetlamp.png", Vector3(11.55, 0.0, -1.85), 0.74, 1.42, -0.22],

		# --- South Foreground Macro Workshop Framing (rich tilt-shift depth!) ---
		["craft_workbench.png", Vector3(-1.35, 0.0, 4.42), 1.56, 1.00, 0.08],
		["bush_flowers.png", Vector3(-0.15, 0.0, 4.30), 1.24, 0.84, 0.04],
		["wooden_toolbox.png", Vector3(0.75, 0.0, 4.36), 0.96, 0.80, -0.08],
		["signpost.png", Vector3(1.65, 0.0, 4.38), 0.94, 1.08, -0.10],
		["crate_stack.png", Vector3(2.65, 0.0, 4.48), 1.18, 0.88, -0.05],
		["paint_pots_brushes.png", Vector3(3.65, 0.0, 4.34), 0.98, 0.66, 0.06],
		["wheelbarrow_gears.png", Vector3(4.80, 0.0, 4.42), 1.36, 0.86, 0.08],
		["glowing_lantern_crate.png", Vector3(5.85, 0.0, 4.32), 0.82, 0.96, -0.06],
		["oil_barrel.png", Vector3(7.45, 0.0, 4.36), 0.62, 0.86, 0.08],
		["burlap_cog_sacks.png", Vector3(8.35, 0.0, 4.32), 1.12, 0.72, -0.06],
		["paper_roll_stack.png", Vector3(9.45, 0.0, 4.42), 1.18, 0.72, 0.10],
		["parcel_boxes.png", Vector3(10.35, 0.0, 4.46), 1.14, 0.82, -0.08],
		["rock_cluster.png", Vector3(-3.65, 0.0, 4.28), 1.08, 0.74, 0.10],
	]
	for co in cutouts:
		var fname := str(co[0])
		var pnode := PapercraftStructures.build_paper_cutout_prop(fname, float(co[2]), float(co[3]), _current_leak, 2.0)
		pnode.position = co[1]
		pnode.rotation.y = float(co[4])
		village.add_child(pnode)
		var is_foliage := fname.begins_with("bush") or fname.begins_with("terracotta") or fname.begins_with("tree")
		_register_flap(pnode, float(co[3]), 0.009 if is_foliage else 0.0)

	# 7. Folded 3D Foreground Workshop Corner & Warm Crate Accents
	var crate_specs := [
		[Vector3(-5.15, 0.0, 1.05), Vector3(0.58, 0.52, 0.58), "card_cargo_crate.png", -0.20],
		[Vector3(12.25, 0.0, 3.45), Vector3(0.72, 0.54, 0.86), "card_container_teal.png", -0.18],
	]
	for cs in crate_specs:
		var bx := PapercraftStructures.build_uv_crate(cs[1], str(cs[2]), _current_leak)
		bx.position = cs[0]
		bx.rotation.y = float(cs[3])
		village.add_child(bx)
		_register_flap(bx, (cs[1] as Vector3).y, 0.0)

	var fg_cot := PapercraftStructures.build_paper_cottage(1.90, 1.38, 1.18, _current_leak, _lamps)
	fg_cot.position = Vector3(-5.25, 0.0, 4.95)
	fg_cot.rotation.y = 0.44
	village.add_child(fg_cot)
	_register_flap(fg_cot, 1.65, 0.0)

	# 8. Subtle Warm Omni Lights near key streetlamps & furnaces (mood-responsive)
	var lamp_glow_spots := [
		Vector3(-3.15, 1.35, -3.65),
		Vector3(1.50, 1.35, -3.75),
		Vector3(6.05, 1.35, -3.75),
		Vector3(10.45, 1.35, -3.65),
	]
	for pos: Vector3 in lamp_glow_spots:
		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffc468")
		pl.light_energy = 0.0
		pl.omni_range = 3.2
		pl.omni_attenuation = 1.7
		pl.position = pos
		village.add_child(pl)
		_lamps.append(pl)

	PapercraftBuilder.collect_paper_mats(village, _paper_mats)

func _build_winding_trail() -> void:
	# Layered cardstock sandstone stepping pavers along the north canal quay & south apron
	var trail_root := Node3D.new()
	trail_root.name = "WindingPaperTrail"
	var trail_mat := PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#d8c8a8")), _current_leak, Color.WHITE)
	var edge_mat := PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#c4b08e")), _current_leak, Color.WHITE)
	_paper_mats.append(trail_mat)
	_paper_mats.append(edge_mat)

	var path_pts := [
		Vector3(-3.6, 0.0, -3.15), Vector3(-2.4, 0.0, -3.35), Vector3(-1.2, 0.0, -3.55),
		Vector3(0.0, 0.0, -3.65), Vector3(1.3, 0.0, -3.72), Vector3(2.6, 0.0, -3.72),
		Vector3(3.9, 0.0, -3.68), Vector3(5.2, 0.0, -3.65), Vector3(6.5, 0.0, -3.55),
		Vector3(6.7, 0.0, -2.55),
		Vector3(-0.2, 0.0, 3.85), Vector3(1.1, 0.0, 3.88), Vector3(2.4, 0.0, 3.85),
		Vector3(3.7, 0.0, 3.82), Vector3(5.0, 0.0, 3.85), Vector3(6.3, 0.0, 3.88),
	]
	for i in range(path_pts.size()):
		var mi := MeshInstance3D.new()
		mi.mesh = PapercraftStructures.make_layered_terrace_mesh(0.76, 0.48, 0.024, 10, 0.12, i * 17 + 5)
		mi.material_override = trail_mat if (i % 2 == 0) else edge_mat
		mi.position = path_pts[i]
		mi.rotation.y = sin(float(i) * 1.1) * 0.25
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		trail_root.add_child(mi)
	add_child(trail_root)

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
	_paper_mats.append(body_mat)
	_paper_mats.append(head_mat)
	_paper_mats.append(beak_mat)

	for i in range(2):
		var d := Node3D.new()
		var b := MeshInstance3D.new()
		b.mesh = body_mesh
		b.material_override = body_mat
		b.position.y = 0.055
		d.add_child(b)
		var h := MeshInstance3D.new()
		h.mesh = head_mesh
		h.material_override = head_mat
		h.position = Vector3(0.11, 0.14, 0.0)
		d.add_child(h)
		var bk := MeshInstance3D.new()
		bk.mesh = beak_mesh
		bk.material_override = beak_mat
		bk.position = Vector3(0.18, 0.13, 0.0)
		bk.rotation.z = -PI * 0.5
		d.add_child(bk)
		add_child(d)
		_ducks.append({
			"node": d,
			"base_x": -1.8 + float(i) * 4.2,
			"base_z": -4.75 - float(i) * 0.35,
			"phase": float(i) * 2.4,
			"speed": 0.42 + float(i) * 0.10,
		})

func _build_chimney_smoke() -> void:
	# Soft warm-parchment paper smoke puffs rising from the factory smokestacks & workshop chimneys
	var origins := [
		Vector3(-5.0, 2.38, -4.3),
		Vector3(-4.2, 2.28, -5.85),
		Vector3(1.1, 2.58, -5.9),
		Vector3(5.8, 2.35, -6.45),
		Vector3(11.2, 2.22, -5.95),
		Vector3(11.7, 2.38, -4.4),
	]
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.13
	puff_mesh.height = 0.22
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 4

	var puff_mat := StandardMaterial3D.new()
	puff_mat.albedo_color = Color(0.97, 0.94, 0.87, 0.72)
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
			add_child(p)
			_smoke_puffs.append({
				"node": p,
				"origin": origins[oi],
				"phase": float(pi) / 4.0 + float(oi) * 0.31,
				"speed": 0.22 + float(oi % 3) * 0.02,
			})

func _build_falling_leaves() -> void:
	var colors := ["#d9822b", "#c8552a", "#e0a83a", "#a8452a", "#b98a2e"]
	var mats: Array[ShaderMaterial] = []
	for col_hex: String in colors:
		var m := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color(col_hex)), Vector2.ONE, _current_leak)
		mats.append(m)
		_paper_mats.append(m)

	var leaf_mesh := QuadMesh.new()
	leaf_mesh.size = Vector2(0.15, 0.11)

	for i in range(24):
		var lf := MeshInstance3D.new()
		lf.mesh = leaf_mesh
		lf.material_override = mats[i % mats.size()]
		lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lf)
		_leaves.append({
			"node": lf,
			"x": randf_range(-5.5, 12.5),
			"y": randf_range(0.4, 4.6),
			"z": randf_range(-5.5, 4.5),
			"fall": randf_range(0.36, 0.62),
			"sway": randf_range(0.28, 0.50),
			"tumble": randf_range(1.2, 2.2),
			"phase": randf() * TAU,
		})

func _build_butterflies() -> void:
	var b_cols := ["#f5d98c", "#f2a680", "#b8dcd6", "#f7e6b8", "#e8a888"]
	var wing_mesh := QuadMesh.new()
	wing_mesh.size = Vector2(0.10, 0.08)

	for i in range(5):
		var root := Node3D.new()
		var mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color(b_cols[i])), Vector2.ONE, _current_leak)
		_paper_mats.append(mat)
		var wl := MeshInstance3D.new()
		wl.mesh = wing_mesh
		wl.material_override = mat
		wl.position.x = -0.05
		wl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wl)
		var wr := MeshInstance3D.new()
		wr.mesh = wing_mesh
		wr.material_override = mat
		wr.position.x = 0.05
		wr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wr)
		add_child(root)
		_butterflies.append({
			"node": root,
			"wl": wl,
			"wr": wr,
			"center": Vector3(-2.5 + float(i) * 3.1, 0.72 + float(i % 2) * 0.25, 3.6 if i % 2 == 0 else -3.6),
			"phase": float(i) * 1.37,
			"speed": 0.95 + float(i) * 0.14,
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
			"node": ff,
			"base": Vector3(randf_range(-4.5, 11.5), randf_range(0.55, 2.2), randf_range(-4.8, 4.2)),
			"phase": randf() * TAU,
			"speed": randf_range(0.55, 1.05),
		})

func _build_origami_birds() -> void:
	var bird_cols := ["#f5ebd4", "#e6b468", "#8eb8b0"]
	for i in range(3):
		var b := PapercraftBuilder.build_origami_bird(bird_cols[i], _current_leak)
		add_child(b)
		PapercraftBuilder.collect_paper_mats(b, _paper_mats)
		_birds.append({
			"node": b,
			"wing_l": b.get_node("WingL"),
			"wing_r": b.get_node("WingR"),
			"phase": float(i) * 2.1,
			"center": Vector3(2.8 + float(i) * 1.4, 3.8 + float(i) * 0.35, -1.6),
			"rx": 3.4 + float(i) * 0.9,
			"rz": 1.8 + float(i) * 0.5,
			"speed": 0.40 + float(i) * 0.08,
		})

func _process(delta: float) -> void:
	_world_t += delta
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

	for dk in _ducks:
		var dn: Node3D = dk["node"]
		var t := _world_t * float(dk["speed"]) + float(dk["phase"])
		var dx := float(dk["base_x"]) + sin(t) * 1.4
		var dz := float(dk["base_z"]) + cos(t * 0.7) * 0.18
		dn.position = Vector3(dx, 0.02 + sin(t * 2.6) * 0.012, dz)
		dn.rotation.y = 0.0 if cos(t) >= 0.0 else PI
		dn.rotation.z = sin(t * 2.6) * 0.06

	for sp in _smoke_puffs:
		var pn: Node3D = sp["node"]
		var u := fmod(_world_t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var orig: Vector3 = sp["origin"]
		pn.position = orig + Vector3(u * 0.65 + sin(u * TAU + float(sp["phase"]) * 4.0) * 0.10, u * 1.55, -u * 0.22)
		var sc := lerpf(0.45, 1.45, sin(u * PI))
		pn.scale = Vector3.ONE * maxf(0.05, sc)

	for lf in _leaves:
		var ln: Node3D = lf["node"]
		var y := float(lf["y"]) - float(lf["fall"]) * delta
		var x := float(lf["x"]) + (0.42 + sin(_world_t * 1.4 + float(lf["phase"])) * float(lf["sway"])) * delta
		var z := float(lf["z"]) + cos(_world_t * 1.1 + float(lf["phase"])) * 0.18 * delta
		if y < 0.04 or x > 13.2:
			y = randf_range(3.6, 5.0)
			x = randf_range(-6.0, 10.5)
			z = randf_range(-5.5, 4.5)
		lf["x"] = x
		lf["y"] = y
		lf["z"] = z
		ln.position = Vector3(x, y, z)
		var tb := _world_t * float(lf["tumble"]) + float(lf["phase"])
		ln.rotation = Vector3(sin(tb) * 0.9, tb * 0.7, cos(tb * 0.85) * 0.8)

	for bf in _butterflies:
		var bn: Node3D = bf["node"]
		var t := _world_t * float(bf["speed"]) + float(bf["phase"])
		var c: Vector3 = bf["center"]
		bn.position = c + Vector3(sin(t) * 0.65, sin(t * 2.3) * 0.18, cos(t * 0.8) * 0.45)
		bn.rotation.y = atan2(cos(t) * 0.65, -sin(t * 0.8) * 0.45)
		var fl := sin(_world_t * 15.0 + float(bf["phase"])) * 0.68
		(bf["wl"] as Node3D).rotation.y = fl
		(bf["wr"] as Node3D).rotation.y = -fl

	for ff in _fireflies:
		var fn: Node3D = ff["node"]
		var t := _world_t * float(ff["speed"]) + float(ff["phase"])
		var b: Vector3 = ff["base"]
		fn.position = b + Vector3(sin(t) * 0.45, sin(t * 1.6) * 0.22, cos(t * 0.9) * 0.35)
		var pulse := 0.55 + 0.45 * sin(t * 3.1)
		fn.scale = Vector3.ONE * pulse
