class_name BattleBoard
extends Node3D

signal shop_damaged(amount: int)
signal coins_earned(amount: int)
signal boss_emergency_claw()
signal wave_cleared(is_final_boss: bool)
signal caption_requested(msg: String)
signal feedback_requested(tier: String, pos: Vector3, sfx_tag: String)

# Expanded 11.0m x 6.8m Tactical Cutting Mat Arena (Free-form 3-lane placement!)
const ARENA_MIN_X := 0.98
const ARENA_MAX_X := 5.65
const ARENA_MIN_Z := -3.05
const ARENA_MAX_Z := 3.05
const UNIT_SEP_DIST := 0.62
const LANE_ZS: Array[float] = [-2.05, 0.0, 2.05]
const ENEMY_TARGETABLE_X := 8.65
const REDEPLOY_COOLDOWN := 6.0

const DMG_POOL_SIZE := 28
const PARTICLE_POOL_SIZE := 56
const RING_POOL_SIZE := 16
const VFX_POOL_SIZE := 24
const SCORCH_POOL_SIZE := 16

var mat_mesh: MeshInstance3D
var mat_material: ShaderMaterial
var _current_leak: Color = Color("#7a7066")
var _arena_paper_mats: Array[ShaderMaterial] = []
var _active_collapses: Array[Dictionary] = []
var _pending_strikes: Array[Dictionary] = []
var _status_vfx_t: float = 0.0
var total_squads: int = 3
var squads_spawned: int = 0
var _next_squad_telegraphed: bool = false
var redeploy_cd: float = 0.0
var dragged_unit_uid: int = -1
var _hitstop_timer: float = 0.0
var drop_preview_ring: MeshInstance3D
var merge_preview: MeshInstance3D
var units_root: Node3D
var enemies_root: Node3D
var fx_root: Node3D
var terrain_root: Node3D
var telegraph_root: Node3D

var terrain_features: Array[Dictionary] = []
var _telegraph_arrows: Array[Node3D] = []
var _telegraph_t := 0.0
var _wave_spd_mult := 1.0
var _wave_dmg_mult := 1.0
var _meta_dps_mult := 1.0
var _meta_aspd_mult := 1.0
var current_subphase := 1
var breaches_this_wave := 0
var _shared_proj_mesh: SphereMesh
var _shared_unbox_box_mesh: BoxMesh = null
var _shared_fold_sheet_mesh: BoxMesh = null
var _shared_unbox_sheet_mesh: BoxMesh = null
var _unbox_box_mat_cache: Dictionary = {}
var _washi_mat_cache: Dictionary = {}

func _get_washi_mat(hex_str: String, roughness_val: float = 0.80, tint_albedo: bool = false) -> StandardMaterial3D:
	var key := "%s_%.2f_%s" % [hex_str, roughness_val, str(tint_albedo)]
	if _washi_mat_cache.has(key):
		return _washi_mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	if tint_albedo:
		m.albedo_color = Color(hex_str)
	m.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color(hex_str))
	m.roughness = roughness_val
	_washi_mat_cache[key] = m
	return m

func _get_unbox_box_mat(unit_id: String) -> StandardMaterial3D:
	if _unbox_box_mat_cache.has(unit_id):
		return _unbox_box_mat_cache[unit_id] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = PixelHeroArt.get_box_front_texture(unit_id, false)
	m.roughness = 0.78
	_unbox_box_mat_cache[unit_id] = m
	return m
var _proj_mat_normal: StandardMaterial3D
var _proj_mat_pierce: StandardMaterial3D
var _proj_mat_aoe: StandardMaterial3D
var _proj_mat_enemy: StandardMaterial3D
var _lane_tell_strip: MeshInstance3D

var board_units: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var boss: Dictionary = {}
var projectiles: Array[Dictionary] = []
var _dying_rigs: Array[Dictionary] = []

var spawn_queue: Array[Dictionary] = []
var spawn_timer := 0.0
var battle_timer := 0.0
var sudden_death := false
var wave_active := false
var current_wave := 1
var next_uid := 1

var reduce_flash := false
var active_cores: Array[String] = []
var _frost_freeze_t := 0.0
var _dark_ls := 0.0

var _pixel_font: Font
var vfx_pool: BattleVfxPool

var _tell_marker: Node3D
var _tell_ring_mat: StandardMaterial3D
var _tell_t := 0.0

func _ready() -> void:
	_pixel_font = load("res://fonts/Galmuri11.ttf") as Font
	_build_cutting_mat_arena()
	units_root = Node3D.new()
	enemies_root = Node3D.new()
	fx_root = Node3D.new()
	vfx_pool = BattleVfxPool.new()
	terrain_root = Node3D.new()
	telegraph_root = Node3D.new()
	add_child(terrain_root)
	add_child(telegraph_root)
	add_child(units_root)
	add_child(enemies_root)
	add_child(fx_root)
	add_child(vfx_pool)
	_init_fx_pools()
	_init_tell_marker()
	_setup_wave_terrain(1)

func _make_checkerboard_tex() -> ImageTexture:
	var cols := 10
	var rows := 6
	var tile_px := 64
	var w := cols * tile_px
	var h := rows * tile_px
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var c_mint := Color("#cde5d0")
	var c_cream := Color("#f6eedc")
	var c_grout := Color("#b5c7b8")
	for y in range(h):
		var r := y / tile_px
		var ly := y % tile_px
		for x in range(w):
			var c := x / tile_px
			var lx := x % tile_px
			var is_border := (lx < 2 or ly < 2 or lx >= tile_px - 2 or ly >= tile_px - 2)
			var base_col := c_mint if ((r + c) % 2 == 0) else c_cream
			img.set_pixel(x, y, base_col.lerp(c_grout, 0.45) if is_border else base_col)
	return ImageTexture.create_from_image(img)

func _build_cutting_mat_arena() -> void:
	# Sculpted Rounded-Corner Tabletop Board-Game Tray GLB (Gold Trim + Riveted Red Skirt + Walnut Corner Handrails)
	var cx := 5.72
	var tray_mat := StandardMaterial3D.new()
	tray_mat.vertex_color_use_as_albedo = true
	tray_mat.roughness = 0.28
	tray_mat.metallic = 0.12
	tray_mat.clearcoat_enabled = true
	tray_mat.clearcoat = 0.65
	tray_mat.clearcoat_roughness = 0.18
	var tray_inst := AssetPaths.instantiate_stage("stage_3d/battle_tray_frame.glb", tray_mat)
	if tray_inst != null:
		tray_inst.position = Vector3(cx, 0.0, 0.0)
		add_child(tray_inst)

	# Pastel Mint x Warm Cream Checkerboard Playfield (zero parchment compass!)
	var sb := StaticBody3D.new()
	sb.collision_layer = 8
	sb.collision_mask = 0
	sb.position = Vector3(cx, 0.30, 0.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(10.20, 0.06, 6.8)
	cs.shape = sh
	sb.add_child(cs)

	mat_mesh = MeshInstance3D.new()
	var mm := PlaneMesh.new()
	mm.size = Vector2(10.20, 6.8)
	mat_mesh.mesh = mm
	var check_mat := StandardMaterial3D.new()
	var chk_png := load(AssetPaths.resolve("stage_3d/board_checker_mint_cream.png")) as Texture2D
	check_mat.albedo_texture = chk_png if chk_png != null else _make_checkerboard_tex()
	check_mat.albedo_color = Color("#cddad0")
	check_mat.uv1_scale = Vector3(0.8, 1.0, 1.0)
	check_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	check_mat.roughness = 0.82
	check_mat.metallic = 0.0
	check_mat.clearcoat_enabled = false
	mat_mesh.material_override = check_mat
	mat_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat_mesh.position.y = 0.048
	sb.add_child(mat_mesh)
	add_child(sb)

	# Boss Wave 10 Lane-Sweep Warning Strip (hidden until tell_t active)
	_lane_tell_strip = MeshInstance3D.new()
	var lsm := BoxMesh.new()
	lsm.size = Vector3(9.80, 0.014, 2.2)
	_lane_tell_strip.mesh = lsm
	var ls_mat := StandardMaterial3D.new()
	ls_mat.albedo_color = Color(0.98, 0.22, 0.24, 0.42)
	ls_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ls_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lane_tell_strip.material_override = ls_mat
	_lane_tell_strip.position = Vector3(5.72, 0.275, 0.0)
	_lane_tell_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lane_tell_strip.visible = false
	add_child(_lane_tell_strip)

	# Free-drag drop preview ring
	drop_preview_ring = MeshInstance3D.new()
	var prm := CylinderMesh.new()
	prm.top_radius = 0.42
	prm.bottom_radius = 0.42
	prm.height = 0.025
	drop_preview_ring.mesh = prm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.95, 0.86, 0.58, 0.65)
	pmat.roughness = 1.0
	pmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_preview_ring.material_override = pmat
	drop_preview_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop_preview_ring.visible = false
	add_child(drop_preview_ring)

	merge_preview = MeshInstance3D.new()
	var mpm := TorusMesh.new()
	mpm.inner_radius = 0.42
	mpm.outer_radius = 0.52
	merge_preview.mesh = mpm
	var mp_mat := StandardMaterial3D.new()
	mp_mat.albedo_color = Color("#d9a441")
	mp_mat.roughness = 0.95
	mp_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	merge_preview.material_override = mp_mat
	merge_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	merge_preview.position.y = 0.295
	merge_preview.visible = false
	add_child(merge_preview)

func set_drop_preview(active: bool, world_xz: Vector2 = Vector2.ZERO) -> void:
	drop_preview_ring.visible = active
	if active:
		drop_preview_ring.position = Vector3(clampf(world_xz.x, ARENA_MIN_X, ARENA_MAX_X), 0.28, clampf(world_xz.y, ARENA_MIN_Z, ARENA_MAX_Z))

func set_merge_preview(vis: bool, pos_xz: Vector2 = Vector2.ZERO) -> void:
	if merge_preview != null:
		merge_preview.visible = vis
		if vis:
			merge_preview.position.x = pos_xz.x
			merge_preview.position.z = pos_xz.y

func highlight_tiles(active: bool) -> void:
	if mat_material != null:
		mat_material.set_shader_parameter("tint_color", Color(1.0, 0.99, 0.96, 1.0) if active else Color(0.95, 0.94, 0.92, 1.0))

func apply_mood(preset: Dictionary) -> void:
	var leak: Color = preset.get("leak", Color("#8f5034"))
	_current_leak = leak
	var leak_v := Vector3(leak.r, leak.g, leak.b)
	for sm in _arena_paper_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("leak_color", leak_v)
	var all_ents: Array[Dictionary] = []
	all_ents.append_array(board_units)
	all_ents.append_array(enemies)
	if not boss.is_empty():
		all_ents.append(boss)
	for ent in all_ents:
		var nd: Node3D = ent.get("node")
		if not is_instance_valid(nd) or not nd.has_node("Hinge"):
			continue
		var h: Node3D = nd.get_node("Hinge")
		if h.has_meta("cutout_mats"):
			for cm: ShaderMaterial in h.get_meta("cutout_mats"):
				if is_instance_valid(cm):
					cm.set_shader_parameter("leak_color", leak_v)

func clamp_arena_pos(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x, ARENA_MIN_X, ARENA_MAX_X), clampf(pos.y, ARENA_MIN_Z, ARENA_MAX_Z))

func clamp_battle_pos(pos: Vector2, max_x: float = 6.20) -> Vector2:
	return Vector2(clampf(pos.x, 0.35, max_x), clampf(pos.y, ARENA_MIN_Z, ARENA_MAX_Z))

func _get_role_max_x(u: Dictionary) -> float:
	var fam: String = str(u.get("family", ""))
	if float(u.get("range", 1.5)) > 2.4:
		return 4.60
	if fam == "cavalry" or fam == "duelist":
		return 7.20
	return 6.20

func preview_wave(wave_num: int) -> void:
	for c in telegraph_root.get_children():
		c.queue_free()
	_telegraph_arrows.clear()
	_setup_wave_terrain(wave_num)

	var wdef: Dictionary = GameData.WAVES[clampi(wave_num - 1, 0, GameData.WAVES.size() - 1)]
	var lanes: Array = wdef.get("lanes", [1])
	var lane_names: Array[String] = ["상단", "중앙", "하단"]
	var types: Array = wdef["types"]
	var tnames: Array[String] = []
	for t_id in types:
		tnames.append(str(GameData.ENEMY_DEFS[str(t_id)]["short"]))
	var summary := "·".join(tnames.slice(0, 3))

	var arr_mat := StandardMaterial3D.new()
	arr_mat.albedo_color = Color("#9e352b") if bool(wdef.get("judgement", false)) or bool(wdef.get("boss", false)) else Color("#a6632a")
	arr_mat.roughness = 0.94
	arr_mat.metallic = 0.0
	arr_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	arr_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var sign_card_mat := StandardMaterial3D.new()
	sign_card_mat.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color("#ebd9b8"))
	sign_card_mat.roughness = 0.94
	sign_card_mat.metallic = 0.0
	sign_card_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	sign_card_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var sign_post_mat := StandardMaterial3D.new()
	sign_post_mat.albedo_color = Color("#6e4b2d")
	sign_post_mat.roughness = 0.92
	sign_post_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	for lane_idx in lanes:
		var li: int = clampi(int(lane_idx), 0, 2)
		var lz: float = LANE_ZS[li]
		var marker := Node3D.new()
		marker.position = Vector3(9.78, 0.275, lz)
		# Grounded matte-ink die-cut paper chevron flush on the parchment board
		var shaft := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.72, 0.012, 0.19)
		shaft.mesh = sm
		shaft.material_override = arr_mat
		shaft.position = Vector3(0.16, 0.0, 0.0)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(shaft)

		var head := MeshInstance3D.new()
		var hm := PrismMesh.new()
		hm.size = Vector3(0.48, 0.44, 0.016)
		head.mesh = hm
		head.material_override = arr_mat
		head.rotation = Vector3(PI * 0.5, 0.0, PI * 0.5)
		head.position = Vector3(-0.34, 0.0, 0.0)
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(head)

		# Compact standing folded-parchment signboard sitting inside the 3D diorama (no floating debug overlay!)
		var post := MeshInstance3D.new()
		var pm_s := BoxMesh.new()
		pm_s.size = Vector3(0.06, 0.34, 0.06)
		post.mesh = pm_s
		post.material_override = sign_post_mat
		post.position = Vector3(0.22, 0.17, -0.34)
		marker.add_child(post)

		var board := MeshInstance3D.new()
		var bm_s := BoxMesh.new()
		bm_s.size = Vector3(1.18, 0.42, 0.04)
		board.mesh = bm_s
		board.material_override = sign_card_mat
		board.position = Vector3(0.22, 0.44, -0.34)
		board.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		marker.add_child(board)

		var lbl := Label3D.new()
		lbl.text = "◀ %s 진입\n%s" % [lane_names[li], summary]
		lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		lbl.no_depth_test = false
		lbl.shaded = false
		lbl.font_size = 18
		lbl.outline_size = 3
		lbl.outline_modulate = Color("#efe0c2")
		lbl.modulate = Color("#3a2415")
		lbl.pixel_size = 0.0068
		if _pixel_font != null:
			lbl.font = _pixel_font
		lbl.position = Vector3(0.22, 0.44, -0.31)
		lbl.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		marker.add_child(lbl)

		telegraph_root.add_child(marker)
		_telegraph_arrows.append(marker)

func _setup_wave_terrain(wave_num: int) -> void:
	for c in terrain_root.get_children():
		c.queue_free()
	terrain_features.clear()

	# Deterministic wave-varied papercraft tactical terrain on center skirmish mat
	var layouts: Array[Array] = [
		[
			{"kind": "barricade", "x": 5.85, "z": -0.15, "hx": 0.28, "hz": 0.85},
			{"kind": "glue", "x": 7.45, "z": 1.15, "r": 0.78},
			{"kind": "magnet", "x": 3.35, "z": 1.35, "r": 0.62},
		],
		[
			{"kind": "barricade", "x": 6.1, "z": -1.45, "hx": 0.28, "hz": 0.78},
			{"kind": "glue", "x": 7.2, "z": 0.85, "r": 0.78},
			{"kind": "magnet", "x": 3.45, "z": -0.65, "r": 0.62},
		],
		[
			{"kind": "barricade", "x": 6.2, "z": 0.0, "hx": 0.28, "hz": 0.85},
			{"kind": "glue", "x": 7.5, "z": -1.15, "r": 0.78},
			{"kind": "magnet", "x": 3.40, "z": 1.05, "r": 0.62},
		],
	]
	var chosen: Array = layouts[(wave_num - 1) % layouts.size()]
	for f_raw in chosen:
		var feat: Dictionary = (f_raw as Dictionary).duplicate()
		var kind: String = str(feat["kind"])
		var fx: float = float(feat["x"])
		var fz: float = float(feat["z"])
		var root := Node3D.new()
		root.position = Vector3(fx, 0.35, fz)

		if kind == "glue":
			var r: float = float(feat["r"])
			var sl_ps := load(AssetPaths.resolve("stage_3d/prop_slime_puddle.glb")) as PackedScene
			if sl_ps != null:
				var sl_inst := sl_ps.instantiate() as Node3D
				sl_inst.scale = Vector3(r * 1.9, r * 1.6, r * 1.9)
				sl_inst.position.y = 0.02
				var sl_m := StandardMaterial3D.new()
				sl_m.vertex_color_use_as_albedo = true
				sl_m.albedo_color = Color("#22c55e", 0.82)
				sl_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				sl_m.roughness = 0.05
				sl_m.clearcoat_enabled = true
				sl_m.clearcoat = 1.0
				sl_m.emission_enabled = true
				sl_m.emission = Color("#16a34a")
				sl_m.emission_energy_multiplier = 0.25
				for ch in sl_inst.get_children():
					if ch is MeshInstance3D:
						(ch as MeshInstance3D).material_override = sl_m
				root.add_child(sl_inst)

			var lbl := Label3D.new()
			lbl.text = "슬라임 점액 -42%"
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.shaded = false; lbl.font_size = 13; lbl.outline_size = 4
			lbl.outline_modulate = Color("#f5ebd4"); lbl.modulate = Color("#14532d")
			lbl.pixel_size = 0.008
			if _pixel_font != null: lbl.font = _pixel_font
			lbl.position = Vector3(0.0, 0.22, 0.0)
			root.add_child(lbl)
		elif kind == "magnet":
			var r: float = float(feat["r"])
			var ar_ps := load(AssetPaths.resolve("stage_3d/prop_arrow_tile.glb")) as PackedScene
			if ar_ps != null:
				var ar_inst := ar_ps.instantiate() as Node3D
				ar_inst.scale = Vector3(r * 1.45, 1.0, r * 1.45)
				ar_inst.position.y = 0.02
				var ar_m := StandardMaterial3D.new()
				ar_m.vertex_color_use_as_albedo = true
				ar_m.roughness = 0.16
				ar_m.metallic = 0.25
				ar_m.clearcoat_enabled = true
				ar_m.clearcoat = 0.90
				ar_m.emission_enabled = true
				ar_m.emission = Color("#38bdf8")
				ar_m.emission_energy_multiplier = 0.45
				for ch in ar_inst.get_children():
					if ch is MeshInstance3D:
						(ch as MeshInstance3D).material_override = ar_m
				root.add_child(ar_inst)

			var lbl := Label3D.new()
			lbl.text = "자석 공속+25%"
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.shaded = false; lbl.font_size = 13; lbl.outline_size = 4
			lbl.outline_modulate = Color("#f5ebd4"); lbl.modulate = Color("#0c4a6e")
			lbl.pixel_size = 0.008
			if _pixel_font != null: lbl.font = _pixel_font
			lbl.position = Vector3(0.0, 0.26, 0.0)
			root.add_child(lbl)
		elif kind == "barricade":
			var hx: float = float(feat["hx"])
			var hz: float = float(feat["hz"])
			var bw: float = hx * 2.0
			var bd: float = hz * 2.0
			var bsh := PapercraftStructures.make_soft_contact_shadow(maxf(bw, bd) * 0.68)
			bsh.position.y = 0.006
			root.add_child(bsh)

			# Vibrant glossy multi-color 3D Lego brick barricade with real circular studs
			var lego_cols := [Color("#ef4444"), Color("#facc15"), Color("#3b82f6"), Color("#22c55e")]
			var brick_h := 0.165
			var brick_w := maxf(0.32, bw * 0.88)
			var brick_len := maxf(0.40, bd * 0.34)
			var rows := 3
			var stud_m := CylinderMesh.new()
			stud_m.top_radius = 0.048
			stud_m.bottom_radius = 0.048
			stud_m.height = 0.036
			stud_m.radial_segments = 12
			for ly in range(rows):
				var n_bricks := 3 if (ly % 2 == 0) else 2
				var total_span := float(n_bricks) * brick_len + float(n_bricks - 1) * 0.016
				var lego_mats: Array[StandardMaterial3D] = []
				for lc: Color in lego_cols:
					var lmat := StandardMaterial3D.new()
					lmat.albedo_color = lc
					lmat.roughness = 0.12
					lmat.metallic = 0.02
					lmat.clearcoat_enabled = true
					lmat.clearcoat = 1.0
					lmat.clearcoat_roughness = 0.06
					lego_mats.append(lmat)
				var shared_brick_mesh := BoxMesh.new()
				shared_brick_mesh.size = Vector3(brick_w, brick_h - 0.008, brick_len)
				for bi in range(n_bricks):
					var lm: StandardMaterial3D = lego_mats[(ly * 2 + bi) % lego_mats.size()]
					var cz := -total_span * 0.5 + brick_len * 0.5 + float(bi) * (brick_len + 0.016)
					var by := brick_h * 0.5 + float(ly) * brick_h
					var b_mi := MeshInstance3D.new()
					b_mi.mesh = shared_brick_mesh
					b_mi.material_override = lm
					b_mi.position = Vector3(0.0, by, cz)
					b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					root.add_child(b_mi)
					for sx_s: float in [-0.08, 0.08]:
						for sz_s: float in [-brick_len * 0.25, brick_len * 0.25]:
							var st_mi := MeshInstance3D.new()
							st_mi.mesh = stud_m
							st_mi.material_override = lm
							st_mi.position = Vector3(sx_s, by + brick_h * 0.5 + 0.012, cz + sz_s)
							st_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
							root.add_child(st_mi)
		terrain_root.add_child(root)
		terrain_features.append(feat)

func get_dps_report() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var total_dmg := 0
	for u: Dictionary in board_units:
		var d: int = int(u.get("wave_dmg", 0))
		total_dmg += d
		rows.append({
			"uid": int(u["uid"]),
			"name": str(u["name"]),
			"star": int(u.get("star", 1)),
			"dmg": d,
			"tank": int(u.get("wave_tank", 0)),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["dmg"]) > int(b["dmg"]))
	var out: Array[Dictionary] = []
	for i: int in range(mini(5, rows.size())):
		var r: Dictionary = rows[i]
		r["pct"] = (float(r["dmg"]) / float(maxi(1, total_dmg))) if total_dmg > 0 else 0.0
		out.append(r)
	return out

func find_unit_near(pos_xz: Vector2, radius: float = 0.56, exclude_uid: int = -1) -> Dictionary:
	var best: Dictionary = {}
	var best_d := radius
	for u: Dictionary in board_units:
		if exclude_uid != -1 and int(u.get("uid", -1)) == exclude_uid:
			continue
		var d := Vector2(float(u["x"]) - pos_xz.x, float(u["z"]) - pos_xz.y).length()
		if d < best_d:
			best_d = d
			best = u
	return best

func resolve_unit_separation(moved_u: Dictionary) -> void:
	for _pass in range(3):
		for other: Dictionary in board_units:
			if other == moved_u:
				continue
			var diff := Vector2(float(moved_u["x"]) - float(other["x"]), float(moved_u["z"]) - float(other["z"]))
			var d := diff.length()
			if d < UNIT_SEP_DIST:
				var dir := (diff / d) if d > 0.001 else Vector2(1.0, 0.0)
				var push := (UNIT_SEP_DIST - d) * 0.55
				var p1 := clamp_arena_pos(Vector2(float(moved_u["x"]), float(moved_u["z"])) + dir * push)
				moved_u["x"] = p1.x; moved_u["z"] = p1.y
				moved_u["home_x"] = p1.x; moved_u["home_z"] = p1.y

func _init_fx_pools() -> void:
	_shared_proj_mesh = SphereMesh.new()
	_shared_proj_mesh.radius = 0.10
	_shared_proj_mesh.height = 0.20
	_shared_proj_mesh.radial_segments = 8
	_shared_proj_mesh.rings = 4
	_proj_mat_normal = StandardMaterial3D.new()
	_proj_mat_normal.albedo_color = Color("#d9a441")
	_proj_mat_normal.roughness = 1.0
	_proj_mat_normal.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_proj_mat_pierce = StandardMaterial3D.new()
	_proj_mat_pierce.albedo_color = Color("#5c928f")
	_proj_mat_pierce.roughness = 1.0
	_proj_mat_pierce.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_proj_mat_aoe = StandardMaterial3D.new()
	_proj_mat_aoe.albedo_color = Color("#c4623e")
	_proj_mat_aoe.roughness = 1.0
	_proj_mat_aoe.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_proj_mat_enemy = StandardMaterial3D.new()
	_proj_mat_enemy.albedo_color = Color("#8a383e")
	_proj_mat_enemy.roughness = 1.0
	_proj_mat_enemy.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

func _init_tell_marker() -> void:
	_tell_marker = Node3D.new()
	_tell_marker.visible = false
	var ring := MeshInstance3D.new()
	ring.mesh = vfx_pool.shared_ring_mesh
	_tell_ring_mat = StandardMaterial3D.new()
	_tell_ring_mat.albedo_color = Color(1.0, 0.25, 0.30, 0.78)
	_tell_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tell_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = _tell_ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tell_marker.add_child(ring)

	for rot_y: float in [0.0, PI * 0.5]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.95, 0.035, 0.09)
		bar.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color("#ffd93d")
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bar.material_override = bmat
		bar.rotation.y = rot_y
		bar.position.y = 0.02
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tell_marker.add_child(bar)

	vfx_pool.add_child(_tell_marker)

func _reset_pools() -> void:
	vfx_pool.reset()
	_tell_marker.visible = false

func spawn_damage_popup(pos: Vector3, text: String, col: Color, is_big: bool = false) -> void:
	vfx_pool.spawn_damage_popup(pos, text, col, is_big)

func spawn_particle_burst(pos: Vector3, count: int, col_a: Color, col_b: Color, speed_min: float = 1.3, speed_max: float = 2.8, up_min: float = 1.6, up_max: float = 3.4, life_sec: float = 0.48) -> void:
	vfx_pool.spawn_particle_burst(pos, count, col_a, col_b, speed_min, speed_max, up_min, up_max, life_sec)

func spawn_ring_fx(pos: Vector3, col: Color, start_sc: float = 0.4, end_sc: float = 2.1, duration: float = 0.34, rise_speed: float = 0.0) -> void:
	vfx_pool.spawn_ring_fx(pos, col, start_sc, end_sc, duration, rise_speed)

func spawn_paper_vfx(vfx_name: String, pos: Vector3, world_size: float = 0.95, start_sc: float = 0.45, end_sc: float = 1.25, duration: float = 0.28, spin_z: float = 0.0, rise: float = 0.22, tint: Color = Color.WHITE, is_priority: bool = false) -> void:
	vfx_pool.spawn_paper_vfx(vfx_name, pos, world_size, start_sc, end_sc, duration, spin_z, rise, tint, is_priority)

func spawn_paper_confetti(pos: Vector3, count: int, palette: Array[Color], spread: float = 2.4, up_min: float = 2.2, up_max: float = 4.4, life_sec: float = 1.5) -> void:
	vfx_pool.spawn_paper_confetti(pos, count, palette, spread, up_min, up_max, life_sec)

func spawn_scorch_decal(pos_xz: Vector2, scale_r: float = 1.15, col: Color = Color(0.18, 0.12, 0.09, 0.48)) -> void:
	vfx_pool.spawn_scorch_decal(pos_xz, scale_r, col)

func spawn_slash_arc(pos: Vector3, yaw: float, col: Color, scale_mult: float = 1.0, is_crit: bool = false) -> void:
	if vfx_pool != null:
		vfx_pool.spawn_slash_arc(pos, yaw, col, scale_mult, is_crit)

func spawn_star_sparks(pos: Vector3, count: int, col_a: Color, col_b: Color, radius: float = 0.55) -> void:
	if vfx_pool != null:
		vfx_pool.spawn_star_sparks(pos, count, col_a, col_b, radius)

func spawn_unbox_burst_at(pos_xz: Vector2) -> void:
	var pos := Vector3(pos_xz.x, 0.36, pos_xz.y)
	spawn_particle_burst(pos, 12, Color("#ffd93d"), Color("#f6efe2"), 1.2, 2.5, 2.2, 3.6, 0.55)
	spawn_ring_fx(Vector3(pos.x, 0.30, pos.z), Color(1.0, 0.85, 0.24, 0.85), 0.35, 1.75, 0.32, 0.25)

func spawn_unfold_sacrifice_fx(from_xz: Vector2, to_xz: Vector2, unit_id: String, star: int, paper_hex: String) -> void:
	var frames := PixelHeroArt.get_unit_anim_frames(unit_id, star, "idle")
	var root := Node3D.new()
	root.position = Vector3(from_xz.x, 0.28, from_xz.y)
	var hinge := Node3D.new()
	var sp := Sprite3D.new()
	sp.texture = frames[0]
	sp.pixel_size = 0.96 / maxf(64.0, float(frames[0].get_height()))
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = false
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.position.y = 0.45
	hinge.add_child(sp)
	root.add_child(hinge)

	# Flat unfolded origami sheet underneath that expands as the unit flattens!
	var sheet := MeshInstance3D.new()
	if _shared_fold_sheet_mesh == null:
		_shared_fold_sheet_mesh = BoxMesh.new()
		_shared_fold_sheet_mesh.size = Vector3(0.74, 0.018, 0.74)
	sheet.mesh = _shared_fold_sheet_mesh
	sheet.material_override = _get_washi_mat(paper_hex, 0.82, true)
	sheet.scale = Vector3(0.25, 1.0, 0.25)
	sheet.position.y = 0.015
	root.add_child(sheet)
	add_child(root)

	var tw := create_tween()
	# Phase 1 (0~0.20s): Sacrifice unfolds backward & flattens into a wide flat paper sheet
	tw.tween_property(hinge, "rotation:x", -PI * 0.5, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hinge, "scale", Vector3(1.28, 0.22, 1.18), 0.18)
	tw.parallel().tween_property(sheet, "scale", Vector3(1.18, 1.0, 1.18), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Phase 2 (0.20~0.44s): Flat sheet glides into target unit and folds inward!
	tw.tween_property(root, "position", Vector3(to_xz.x, 0.56, to_xz.y), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(root, "rotation:y", PI * 0.85, 0.24)
	tw.parallel().tween_property(root, "scale", Vector3(0.08, 0.08, 0.08), 0.24)
	tw.tween_callback(func():
		spawn_unbox_burst_at(to_xz)
		root.queue_free())

func pick_random_open_spot() -> Vector2:
	var best_pos := Vector2(randf_range(1.1, 4.8), randf_range(-2.2, 2.2))
	var best_min_d := -1.0
	for _try in range(18):
		var cand := Vector2(randf_range(0.95, 5.10), randf_range(-2.35, 2.35))
		var min_d := 99.0
		for u: Dictionary in board_units:
			var d := cand.distance_to(Vector2(float(u.get("x", 0.0)), float(u.get("z", 0.0))))
			if d < min_d:
				min_d = d
		if min_d > best_min_d:
			best_min_d = min_d
			best_pos = cand
		if min_d >= 1.15:
			break
	return clamp_arena_pos(best_pos)

var _origami_net_mat: StandardMaterial3D = null

func _get_origami_net_mat() -> StandardMaterial3D:
	if _origami_net_mat != null:
		return _origami_net_mat
	var tex := PapercraftStructures.get_pc_tex("origami_net_sheet.png")
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color("#fffdf7")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.92
	m.metallic = 0.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission = Color("#fff6e0")
	m.emission_energy_multiplier = 0.18
	_origami_net_mat = m
	return m

func _make_uv_panel(w: float, d: float, u0: float, v0: float, u1: float, v1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w * 0.5
	var hd := d * 0.5
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(-hw, 0.0, -hd))
	st.set_uv(Vector2(u1, v0)); st.add_vertex(Vector3(hw, 0.0, -hd))
	st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(hw, 0.0, hd))
	st.set_uv(Vector2(u0, v0)); st.add_vertex(Vector3(-hw, 0.0, -hd))
	st.set_uv(Vector2(u1, v1)); st.add_vertex(Vector3(hw, 0.0, hd))
	st.set_uv(Vector2(u0, v1)); st.add_vertex(Vector3(-hw, 0.0, hd))
	return st.commit()

func spawn_chute_unbox_origami_fx(unit_id: String, rarity: String, chute_world_xz: Vector2, target_xz: Vector2 = Vector2(-99.0, 0.0), on_land: Callable = Callable()) -> void:
	var u_def := GameData.get_unit(unit_id)
	var pal: Dictionary = u_def.get("pal", {}) as Dictionary
	var armor_hex := str(pal.get("armor", "#c89f72"))
	var rim_c := Color("#b388ff") if rarity == "epic" else (Color("#4cc9f0") if rarity == "rare" else Color("#ffd93d"))
	var net_mat := _get_origami_net_mat()

	var root := Node3D.new()
	# Start high above the claw chute & 0.88m stone bench wall (zero wall clipping!)
	root.position = Vector3(chute_world_xz.x, 1.38, chute_world_xz.y)
	add_child(root)

	# 1) Popping @papercraft unit prize box at chute exit
	var box_node := Node3D.new()
	if _shared_unbox_box_mesh == null:
		_shared_unbox_box_mesh = BoxMesh.new()
		_shared_unbox_box_mesh.size = Vector3(0.46, 0.46, 0.46)
	var b_mesh := MeshInstance3D.new()
	b_mesh.mesh = _shared_unbox_box_mesh
	b_mesh.material_override = _get_unbox_box_mat(unit_id)
	box_node.add_child(b_mesh)
	root.add_child(box_node)

	# 2) TRUE 9-Panel Crease-Aligned @papercraft Origami Sheet (3x3 UV-mapped to origami_net_sheet.png!)
	#    Center cell (0.33..0.67), 4 cardinal hinged flaps, and 4 nested corner flaps that fold along real crease lines!
	var sheet_root := Node3D.new()
	sheet_root.visible = false
	root.add_child(sheet_root)

	var cell := 0.46 # Total unfolded sheet = 1.38m x 1.38m (dramatic & clearly readable!)
	var center_mi := MeshInstance3D.new()
	center_mi.mesh = _make_uv_panel(cell, cell, 0.333, 0.333, 0.667, 0.667)
	center_mi.material_override = net_mat
	sheet_root.add_child(center_mi)

	# Left hinge + left flap + nested top-left & bottom-left corner flaps
	var flap_l := Node3D.new()
	flap_l.position = Vector3(-cell * 0.5, 0.0, 0.0)
	var fl_mi := MeshInstance3D.new()
	fl_mi.mesh = _make_uv_panel(cell, cell, 0.0, 0.333, 0.333, 0.667)
	fl_mi.position = Vector3(-cell * 0.5, 0.0, 0.0); fl_mi.material_override = net_mat
	flap_l.add_child(fl_mi); sheet_root.add_child(flap_l)

	var corner_tl := Node3D.new()
	corner_tl.position = Vector3(-cell * 0.5, 0.0, -cell * 0.5)
	var ctl_mi := MeshInstance3D.new()
	ctl_mi.mesh = _make_uv_panel(cell, cell, 0.0, 0.0, 0.333, 0.333)
	ctl_mi.position = Vector3(0.0, 0.0, -cell * 0.5); ctl_mi.material_override = net_mat
	corner_tl.add_child(ctl_mi); flap_l.add_child(corner_tl)

	var corner_bl := Node3D.new()
	corner_bl.position = Vector3(-cell * 0.5, 0.0, cell * 0.5)
	var cbl_mi := MeshInstance3D.new()
	cbl_mi.mesh = _make_uv_panel(cell, cell, 0.0, 0.667, 0.333, 1.0)
	cbl_mi.position = Vector3(0.0, 0.0, cell * 0.5); cbl_mi.material_override = net_mat
	corner_bl.add_child(cbl_mi); flap_l.add_child(corner_bl)

	# Right hinge + right flap + nested top-right & bottom-right corner flaps
	var flap_r := Node3D.new()
	flap_r.position = Vector3(cell * 0.5, 0.0, 0.0)
	var fr_mi := MeshInstance3D.new()
	fr_mi.mesh = _make_uv_panel(cell, cell, 0.667, 0.333, 1.0, 0.667)
	fr_mi.position = Vector3(cell * 0.5, 0.0, 0.0); fr_mi.material_override = net_mat
	flap_r.add_child(fr_mi); sheet_root.add_child(flap_r)

	var corner_tr := Node3D.new()
	corner_tr.position = Vector3(cell * 0.5, 0.0, -cell * 0.5)
	var ctr_mi := MeshInstance3D.new()
	ctr_mi.mesh = _make_uv_panel(cell, cell, 0.667, 0.0, 1.0, 0.333)
	ctr_mi.position = Vector3(0.0, 0.0, -cell * 0.5); ctr_mi.material_override = net_mat
	corner_tr.add_child(ctr_mi); flap_r.add_child(corner_tr)

	var corner_br := Node3D.new()
	corner_br.position = Vector3(cell * 0.5, 0.0, cell * 0.5)
	var cbr_mi := MeshInstance3D.new()
	cbr_mi.mesh = _make_uv_panel(cell, cell, 0.667, 0.667, 1.0, 1.0)
	cbr_mi.position = Vector3(0.0, 0.0, cell * 0.5); cbr_mi.material_override = net_mat
	corner_br.add_child(cbr_mi); flap_r.add_child(corner_br)

	# Front (+Z) & Back (-Z) hinged flaps
	var flap_f := Node3D.new()
	flap_f.position = Vector3(0.0, 0.0, cell * 0.5)
	var ff_mi := MeshInstance3D.new()
	ff_mi.mesh = _make_uv_panel(cell, cell, 0.333, 0.667, 0.667, 1.0)
	ff_mi.position = Vector3(0.0, 0.0, cell * 0.5); ff_mi.material_override = net_mat
	flap_f.add_child(ff_mi); sheet_root.add_child(flap_f)

	var flap_b := Node3D.new()
	flap_b.position = Vector3(0.0, 0.0, -cell * 0.5)
	var fb_mi := MeshInstance3D.new()
	fb_mi.mesh = _make_uv_panel(cell, cell, 0.333, 0.0, 0.667, 0.333)
	fb_mi.position = Vector3(0.0, 0.0, -cell * 0.5); fb_mi.material_override = net_mat
	flap_b.add_child(fb_mi); sheet_root.add_child(flap_b)

	# 3) Latest 3D Papercraft Hero Actor (unfolds upright out of the folded origami packet!)
	var hero_holder := Node3D.new()
	var hero_3d := PapercraftActor.build_actor(null, 0.94, 1, unit_id, "", _current_leak, 0.0, [], true)
	hero_holder.add_child(hero_3d)
	hero_holder.scale = Vector3(1.15, 0.04, 0.12)
	hero_holder.rotation.x = deg_to_rad(-72.0)
	hero_holder.visible = false
	root.add_child(hero_holder)

	var apex_pos := Vector3(1.85, 2.85, lerpf(chute_world_xz.y, 0.0, 0.45))
	var center_pos := Vector3(5.15 + randf_range(-0.30, 0.30), 1.55, randf_range(-0.30, 0.30))
	var tw := create_tween()

	# Step 1 (0.00 ~ 0.18s): Box pops up out of claw chute & releases the unfolded crease-pattern sheet
	tw.tween_property(root, "position", Vector3(chute_world_xz.x + 0.15, 1.92, chute_world_xz.y), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(box_node, "rotation:y", PI * 0.85, 0.18)
	tw.parallel().tween_property(box_node, "scale", Vector3(1.42, 0.10, 1.42), 0.18)
	tw.tween_callback(func():
		spawn_particle_burst(root.position, 10, rim_c, Color("#f6efe2"), 1.0, 2.2, 1.8, 3.0, 0.45)
		box_node.visible = false
		sheet_root.visible = true
		sheet_root.scale = Vector3(0.42, 1.0, 0.42))

	# Step 2 (0.18 ~ 0.64s): Crease-pattern sheet glides HIGH over the castle wall to battlefield center, fluttering its wings!
	tw.tween_property(root, "position", apex_pos, 0.23).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(sheet_root, "scale", Vector3(1.0, 1.0, 1.0), 0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(sheet_root, "rotation", Vector3(0.22, 0.35, -0.24), 0.23)
	tw.parallel().tween_property(flap_l, "rotation:z", -0.36, 0.23)
	tw.parallel().tween_property(flap_r, "rotation:z", 0.36, 0.23)

	tw.tween_property(root, "position", center_pos, 0.23).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(sheet_root, "rotation", Vector3(0.28, 0.0, 0.0), 0.23)
	tw.parallel().tween_property(flap_l, "rotation:z", 0.0, 0.23)
	tw.parallel().tween_property(flap_r, "rotation:z", 0.0, 0.23)

	# Step 3A (0.64 ~ 0.86s): REAL ORIGAMI FOLD 1 — 4 Corner Flaps fold crisply inward 172 deg!
	tw.tween_property(corner_tl, "rotation:x", deg_to_rad(172.0), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(corner_tr, "rotation:x", deg_to_rad(172.0), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(corner_bl, "rotation:x", deg_to_rad(-172.0), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(corner_br, "rotation:x", deg_to_rad(-172.0), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		spawn_ring_fx(Vector3(center_pos.x, center_pos.y, center_pos.z), Color("#ffe299"), 0.22, 1.15, 0.22, 0.05))

	# Step 3B (0.86 ~ 1.08s): REAL ORIGAMI FOLD 2 — Left & Right wings crease cleanly inward 168 deg!
	tw.tween_property(flap_l, "rotation:z", deg_to_rad(-168.0), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(flap_r, "rotation:z", deg_to_rad(168.0), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(sheet_root, "rotation:y", PI * 0.5, 0.20)

	# Step 3C (1.08 ~ 1.28s): REAL ORIGAMI FOLD 3 — Front & Back flaps snap shut into a 3D origami cube -> Hero pops UP!
	tw.tween_property(flap_f, "rotation:x", deg_to_rad(-168.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(flap_b, "rotation:x", deg_to_rad(168.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(sheet_root, "rotation:y", PI, 0.18)
	tw.tween_callback(func():
		spawn_ring_fx(Vector3(center_pos.x, center_pos.y - 0.12, center_pos.z), rim_c, 0.28, 1.75, 0.30, 0.12)
		spawn_particle_burst(center_pos, 16, rim_c, Color(armor_hex), 1.3, 2.6, 1.8, 3.2, 0.52)
		hero_holder.visible = true)
	tw.tween_property(sheet_root, "scale", Vector3(0.05, 0.05, 0.05), 0.16)
	tw.parallel().tween_property(hero_holder, "rotation:x", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_holder, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): sheet_root.visible = false)

	# Step 4 (1.28 ~ 1.62s): Newly folded 3D Papercraft Hero arcs smoothly from center onto its random open battlefield spot!
	if target_xz.x > -50.0:
		var hop_mid := Vector3((center_pos.x + target_xz.x) * 0.5, 2.02, (center_pos.z + target_xz.y) * 0.5)
		tw.tween_property(root, "position", hop_mid, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "position", Vector3(target_xz.x, 0.28, target_xz.y), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			spawn_unbox_burst_at(target_xz)
			if on_land.is_valid():
				on_land.call()
			root.queue_free())
	else:
		tw.tween_property(root, "position", Vector3(0.16, 1.25, 0.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			spawn_unbox_burst_at(Vector2(0.16, 0.0))
			root.queue_free())

func spawn_merge_effect_at(pos_xz: Vector2, star: int, unit_name: String) -> void:
	var cx := pos_xz.x
	var cz := pos_xz.y
	var pos := Vector3(cx, 0.34, cz)
	if star >= 3:
		vfx_pool.spawn_pillar(cx, cz)
		spawn_ring_fx(Vector3(cx, 0.30, cz), Color(1.0, 0.90, 0.32, 0.92), 0.4, 3.2, 0.55, 0.35)
		spawn_ring_fx(Vector3(cx, 0.55, cz), Color(1.0, 0.98, 0.80, 0.85), 0.3, 2.4, 0.42, 1.1)
		spawn_particle_burst(pos, 26, Color("#ffd93d"), Color("#fff8d6"), 1.6, 4.0, 2.6, 5.2, 0.85)
		spawn_damage_popup(Vector3(cx, 0.65, cz), "★★★ %s 골드 크롬 각성!" % unit_name, Color("#ffd93d"), true)
		feedback_requested.emit("large", pos, "merge3")
	else:
		spawn_ring_fx(Vector3(cx, 0.30, cz), Color(1.0, 0.85, 0.30, 0.85), 0.35, 2.1, 0.38, 0.4)
		spawn_particle_burst(pos, 14, Color("#ffd93d"), Color("#ffe8a3"), 1.3, 2.8, 2.0, 3.8, 0.60)
		spawn_damage_popup(Vector3(cx, 0.55, cz), "★★ %s 2성 진화!" % unit_name, Color("#ffe66d"), true)
		feedback_requested.emit("medium", pos, "merge2")

func create_standee_node(tex: Texture2D, scale_val: float = 1.0, star_tier: int = 1, unit_id: String = "", tier3_id: String = "", fold_ratio: float = 0.0, fold_patches: Array = [], show_pedestal: bool = false) -> Node3D:
	return PapercraftActor.build_actor(tex, scale_val, star_tier, unit_id, tier3_id, _current_leak, fold_ratio, fold_patches, show_pedestal)

func _init_anim_fields(ent: Dictionary, idle_frames: Array[Texture2D], atk_frames: Array[Texture2D]) -> void:
	ent["idle_frames"] = idle_frames
	ent["attack_frames"] = atk_frames
	ent["anim_state"] = "idle"
	ent["anim_t"] = randf() * 0.8
	ent["anim_idx"] = -1
	ent["flash_t"] = 0.0
	ent["kb_x"] = 0.0
	ent["lunge_x"] = 0.0
	ent["lunge_z"] = 0.0
	ent["sq_scale"] = Vector3.ONE
	ent["hop_y"] = 0.0
	ent["walk_phase"] = randf() * TAU
	ent["is_walking"] = false
	ent["breath_t"] = randf() * TAU
	ent["hit_pitch"] = 0.0
	ent["skill_anim_t"] = 0.0
	ent["cheer_t"] = 0.0
	ent["prev_x"] = float(ent.get("x", 0.0))
	ent["prev_z"] = float(ent.get("z", 0.0))
	ent["lean"] = 0.0
	ent["lean_vel"] = 0.0
	var f := PaperMotion.FlapSpring.new()
	f.init(0.42, randf_range(-1.0, 1.0), randf_range(0.88, 1.12), 0.0)
	f.set_target(1, 0.02)
	ent["flap"] = f

func _trigger_attack_anim(ent: Dictionary, lunge_scale: Vector3 = Vector3(1.22, 0.82, 1.0)) -> void:
	PapercraftActor.rig_event(ent, "attack")
	ent["anim_state"] = "attack"
	ent["anim_t"] = 0.0
	ent["anim_idx"] = -1
	ent["sq_scale"] = lunge_scale

func _trigger_attack_lunge(ent: Dictionary, tx: float, tz: float, amt: float = 0.36) -> void:
	var dir := Vector2(tx - float(ent["x"]), tz - float(ent["z"]))
	if dir.length() > 0.01:
		dir = dir.normalized()
	else:
		dir = Vector2(1.0, 0.0)
	ent["lunge_x"] = dir.x * amt
	ent["lunge_z"] = dir.y * amt

func _trigger_skill_anim(ent: Dictionary) -> void:
	ent["skill_anim_t"] = 0.44
	PapercraftActor.rig_event(ent, "attack")
	ent["anim_state"] = "attack"
	ent["anim_t"] = 0.0
	ent["anim_idx"] = -1
	ent["flash_t"] = 0.18
	ent["sq_scale"] = Vector3(0.82, 1.30, 1.0)

func _trigger_hit_react(ent: Dictionary, kb_dir: float) -> void:
	PapercraftActor.rig_event(ent, "hit")
	ent["flash_t"] = 0.13
	ent["kb_x"] = clampf(float(ent.get("kb_x", 0.0)) + kb_dir * 0.28, -0.48, 0.48)
	ent["hit_pitch"] = 0.36
	var f: PaperMotion.FlapSpring = ent.get("flap")
	if f != null:
		f.impulse(-3.8)

func spawn_death_collapse_fx(pos_xz: Vector2, tex: Texture2D, scale_val: float = 0.95) -> void:
	if tex == null:
		return
	var root := Node3D.new()
	root.position = Vector3(pos_xz.x, 0.28, pos_xz.y)
	var hinge := Node3D.new()
	var cutout := PapercraftBuilder.build_thick_cutout(tex, 1.08, _current_leak, 0.024)
	hinge.add_child(cutout)
	root.add_child(hinge)
	root.scale = Vector3.ONE * scale_val
	add_child(root)

	var f := PaperMotion.FlapSpring.new()
	f.init(0.42, randf_range(-0.6, 0.6), 1.0, 1.0)
	f.set_target(0, 0.0)
	_active_collapses.append({
		"root": root,
		"hinge": hinge,
		"flap": f,
		"life": 0.65,
	})

func _update_entity_visual(ent: Dictionary, real_dt: float, base_x: float, base_z: float) -> void:
	var node: Node3D = ent.get("node")
	if not is_instance_valid(node):
		return
	var hinge: Node3D = node.get_node("Hinge")
	var kbx := float(ent.get("kb_x", 0.0))
	if absf(kbx) > 0.001:
		kbx = lerpf(kbx, 0.0, clampf(14.0 * real_dt, 0.0, 1.0))
		if absf(kbx) < 0.004:
			kbx = 0.0
		ent["kb_x"] = kbx
	var lx := float(ent.get("lunge_x", 0.0))
	var lz := float(ent.get("lunge_z", 0.0))
	if absf(lx) > 0.002 or absf(lz) > 0.002:
		lx = lerpf(lx, 0.0, clampf(15.0 * real_dt, 0.0, 1.0))
		lz = lerpf(lz, 0.0, clampf(15.0 * real_dt, 0.0, 1.0))
		ent["lunge_x"] = lx
		ent["lunge_z"] = lz
	var w_bob := PapercraftActor.step_actor_anim(hinge, ent, real_dt, base_x, base_z, reduce_flash)
	var hf := float(ent.get("hit_flash", 0.0))
	var st_t := float(ent.get("stun_t", 0.0))
	if hf > 0.005 or st_t > 0.005:
		var amp := clampf(hf * 4.5, 0.0, 1.0) if hf > 0.005 else 0.48
		var ph := Time.get_ticks_msec() * 0.042 + float(ent.get("uid", 0))
		var cr := sin(ph) * 0.14 * amp
		hinge.scale = Vector3(
			hinge.scale.x * (1.0 + cr),
			hinge.scale.y * (1.0 - absf(cr) * 1.15),
			hinge.scale.z * (1.0 - cr * 0.65)
		)
	node.position = Vector3(base_x + kbx + lx, 0.35 + w_bob, base_z + lz)

func rebuild_unit_meshes() -> void:
	var alive_nodes: Dictionary = {}
	for u: Dictionary in board_units:
		var nd: Node3D = u.get("node")
		var t3_id := str(u.get("tier3_id", ""))
		var f_xp := int(u.get("xp", 0))
		var f_need := maxi(1, int(u.get("xp_next", 20 if int(u["star"]) == 2 else 10)))
		var f_ratio := clampf(float(f_xp) / float(f_need), 0.0, 1.0)
		var f_patches: Array = u.get("fold_patches", [])
		var f_stage := int(floor(f_ratio * 4.0))
		var key := "%s_%d_%s_%d_%d" % [str(u["id"]), int(u["star"]), t3_id, f_stage, f_patches.size()]
		if is_instance_valid(nd) and str(u.get("_mesh_key", "")) == key:
			alive_nodes[nd.get_instance_id()] = true
			continue
		if is_instance_valid(nd):
			nd.queue_free()
		var sc := 1.22 if int(u["star"]) == 3 else (1.06 if int(u["star"]) == 2 else 0.90)
		var idle_f := PixelHeroArt.get_unit_anim_frames(str(u["id"]), int(u["star"]), "idle")
		var atk_f := PixelHeroArt.get_unit_anim_frames(str(u["id"]), int(u["star"]), "attack")
		var node := create_standee_node(idle_f[0], sc, int(u["star"]), str(u["id"]), t3_id, f_ratio, f_patches)
		var hx := float(u.get("home_x", u.get("x", 2.0)))
		var hz := float(u.get("home_z", u.get("z", 0.0)))
		u["x"] = hx; u["z"] = hz
		u["home_x"] = hx; u["home_z"] = hz
		node.position = Vector3(hx, 0.35, hz)
		var hinge: Node3D = node.get_node("Hinge")
		hinge.rotation.x = float(u["pop_angle"])
		units_root.add_child(node)
		u["node"] = node
		u["_mesh_key"] = key
		_init_anim_fields(u, idle_f, atk_f)
		alive_nodes[node.get_instance_id()] = true
	for c in units_root.get_children():
		if not alive_nodes.has(c.get_instance_id()):
			c.queue_free()

func _queue_dying_rig(ent: Dictionary, free_on_done: bool) -> void:
	var nd: Node3D = ent.get("node")
	if not is_instance_valid(nd):
		return
	PapercraftActor.rig_event(ent, "death")
	var dur := clampf(PapercraftActor.rig_death_duration(ent), 0.35, 1.80)
	_dying_rigs.append({"node": nd, "t": dur, "free_on_done": free_on_done})

func _flush_dying_rigs() -> void:
	for dr: Dictionary in _dying_rigs:
		var dnd: Node3D = dr.get("node")
		if is_instance_valid(dnd) and bool(dr.get("free_on_done", true)):
			dnd.queue_free()
	_dying_rigs.clear()

func return_units_home() -> void:
	_flush_dying_rigs()
	for u: Dictionary in board_units:
		u["is_walking"] = false
		u["_dying_queued"] = false
		u["x"] = float(u.get("home_x", u["x"]))
		u["z"] = float(u.get("home_z", u["z"]))
		u["hop_y"] = 0.0
		u["_dying_queued"] = false
		if is_instance_valid(u.get("node")):
			u["node"].visible = true
		PapercraftActor.rig_reset(u)
		PapercraftActor.rig_reset(u)

func start_wave(wave_num: int, syn_counts: Dictionary, meta_bonuses: Dictionary = {}) -> void:
	current_wave = wave_num
	_flush_dying_rigs()
	enemies.clear()
	boss = {}
	projectiles.clear()
	sudden_death = false
	wave_active = true
	drop_preview_ring.visible = false
	for c in enemies_root.get_children():
		c.queue_free()
	for c in fx_root.get_children():
		c.queue_free()
	_reset_pools()
	_pending_strikes.clear()
	_status_vfx_t = 0.0
	_frost_freeze_t = float((GameData.SYNERGY_TIERS["빙결4_freeze"] as Dictionary)["every"])
	_dark_ls = 0.0

	var wdef: Dictionary = GameData.WAVES[clampi(wave_num - 1, 0, GameData.WAVES.size() - 1)]
	_wave_spd_mult = float(wdef.get("spd_mult", 1.0))
	_wave_dmg_mult = float(wdef.get("dmg_mult", 1.0))
	_meta_dps_mult = 1.0
	_meta_aspd_mult = 1.0
	var meta_hp_mult := 1.0
	var bond_map: Dictionary = meta_bonuses.get("bond_mults", {})
	current_subphase = 1
	breaches_this_wave = 0
	battle_timer = float(wdef["time"])
	_lane_tell_strip.visible = false
	if terrain_features.is_empty():
		_setup_wave_terrain(wave_num)
	var hp_mult := GameData.syn_tier("철벽_hp", int(syn_counts.get("철벽", 0)))
	var light4: Dictionary = GameData.SYNERGY_TIERS["성광4"]
	var light_on := int(syn_counts.get("성광", 0)) >= 4
	var light_shield := int(light4["shield"]) if light_on else 0

	for u: Dictionary in board_units:
		u["x"] = float(u.get("home_x", u["x"]))
		u["z"] = float(u.get("home_z", u["z"]))
		var b_mult := float(bond_map.get(str(u.get("family", "")), 1.0))
		u["_bond_mult"] = b_mult
		var mhp := int(round(float(u["max_hp"]) * hp_mult * meta_hp_mult * b_mult))
		u["hp"] = mhp
		var init_sh := int(u.get("start_shield", 0)) + light_shield
		if _has_imprint(u, "aegis_start"):
			init_sh += int(round(float(mhp) * 0.22))
		if active_cores.has("paper_fortress"):
			init_sh += int(round(float(mhp) * 0.25))
		if active_cores.has("lone_crown") and board_units.size() <= 3:
			init_sh += int(round(float(mhp) * 0.20))
		u["shield"] = init_sh
		u["wave_bonus_dps"] = 0
		u["wave_dmg"] = 0
		u["wave_tank"] = 0
		u["taunt_t"] = 0.0
		u["sealed_t"] = 0.0
		u["buff_t"] = float(light4["buff"]) if light_on else 0.0
		u["atk_t"] = 0.2
		u["flash_t"] = 0.0
		u["kb_x"] = 0.0
		u["hop_y"] = 0.0
		u["hop_phase"] = randf() * TAU
		u["sq_scale"] = Vector3.ONE
		if is_instance_valid(u.get("node")):
			u["node"].visible = true

	spawn_queue.clear()
	redeploy_cd = 0.0
	_next_squad_telegraphed = false
	var types: Array = wdef["types"]
	var lanes: Array = wdef.get("lanes", [1])
	var total_cnt: int = int(wdef["count"])
	total_squads = maxi(2, int(wdef.get("squads", 3)))
	squads_spawned = 0
	var squad_gap: float = float(wdef.get("squad_gap", 5.8))
	var base_per := int(total_cnt / total_squads)
	var rem_per := total_cnt % total_squads
	var type_cursor := 0
	for sq_i: int in range(total_squads):
		var sq_cnt := base_per + (1 if sq_i < rem_per else 0)
		var members: Array[Dictionary] = []
		var sq_lanes: Array[int] = []
		for m_i: int in range(sq_cnt):
			var li: int = clampi(int(lanes[(sq_i + m_i) % lanes.size()]), 0, 2)
			if not sq_lanes.has(li):
				sq_lanes.append(li)
			var etype: String = str(types[type_cursor % types.size()])
			type_cursor += 1
			members.append({"type": etype, "lane": li, "elite": false})
		if sq_i == total_squads - 1 and bool(wdef.get("mini_boss", false)):
			var cap_type := "mold" if types.has("mold") else ("vac" if types.has("vac") else str(types[types.size() - 1]))
			members.append({"type": cap_type, "lane": 1, "elite": true})
			if not sq_lanes.has(1):
				sq_lanes.append(1)
		spawn_queue.append({
			"squad_idx": sq_i + 1,
			"members": members,
			"lanes": sq_lanes,
			"delay": squad_gap
		})
	spawn_timer = 0.35

	if bool(wdef.get("judgement", false)):
		caption_requested.emit(str(wdef.get("rule", "[심판] 심판 웨이브! 파쇄단 정예의 맹공을 버텨내세요!")))
	if bool(wdef["boss"]):
		var b_id: String = str(wdef.get("boss_id", "red_stamp"))
		var is_roller := (b_id == "shred_roller")
		var b_idle := PixelHeroArt.get_enemy_anim_frames(b_id, true, "idle")
		var b_atk := PixelHeroArt.get_enemy_anim_frames(b_id, true, "attack")
		var bnode := create_standee_node(b_idle[0], 1.75 if is_roller else 1.55, 1, "boss:" + b_id)
		bnode.position = Vector3(9.85, 0.35, 0.0)
		enemies_root.add_child(bnode)
		var bdef: Dictionary = GameData.BOSSES.get(b_id, GameData.BOSSES["red_stamp"])
		var adds_cfg: Dictionary = bdef.get("adds", {})
		var b_hp := int(bdef["hp"])
		boss = {
			"boss_id": b_id,
			"name": "대형 파쇄 롤러" if is_roller else "붉은 검수 도장",
			"max_hp": b_hp, "hp": b_hp,
			"x": 9.85, "z": 0.0, "spd": float(bdef["spd"]),
			"ec_done": false, "skill_t": 4.2, "tell_t": 0.0, "tell_uid": -1, "tell_lane_z": 0.0,
			"adds_t": float(adds_cfg.get("every", 12.0)), "adds_lane": 0,
			"node": bnode
		}
		_init_anim_fields(boss, b_idle, b_atk)
		var b_hinge := bnode.get_node_or_null("Hinge") as Node3D
		if b_hinge != null:
			b_hinge.rotation.x = -PI * 0.48
			b_hinge.scale = Vector3(0.45, 0.16, 0.45)
			var btw := create_tween().set_parallel(true)
			btw.tween_property(b_hinge, "rotation:x", 0.0, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			btw.tween_property(b_hinge, "scale", Vector3.ONE, 0.56).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_queue_staggered_rings(Vector3(9.85, 0.32, 0.0), Color("#ff4757"), Color("#ffd93d"), 2.4)
		feedback_requested.emit("medium", Vector3(9.85, 0.65, 0.0), "boss_spawn")
		if is_roller:
			caption_requested.emit("[보스] 최종 보스: 「대형 파쇄 롤러」 (레인 광역 강타 주의!)")
		else:
			caption_requested.emit("[보스] 보스 출현: 「붉은 검수 도장」 (후열 최장거리 유닛 저격!)")

func step_visuals(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)

	for u in board_units:
		var node: Node3D = u.get("node")
		if is_instance_valid(node):
			u["pop_angle"] = lerpf(float(u["pop_angle"]), 0.0, clampf(11.0 * real_dt, 0.0, 1.0))
			var hinge: Node3D = node.get_node("Hinge")
			if absf(float(u["pop_angle"])) > 0.02:
				hinge.rotation.x = float(u["pop_angle"])
			_update_entity_visual(u, real_dt, float(u["x"]), float(u["z"]))
			if int(u.get("uid", -1)) == dragged_unit_uid:
				node.position.y += 0.38
				node.rotation.z = lerpf(node.rotation.z, -0.09, clampf(14.0 * real_dt, 0.0, 1.0))
			elif absf(node.rotation.z) > 0.004:
				node.rotation.z = lerpf(node.rotation.z, 0.0, clampf(14.0 * real_dt, 0.0, 1.0))

	for e in enemies:
		_update_entity_visual(e, real_dt, float(e["x"]), float(e["z"]))

	if not boss.is_empty() and int(boss["hp"]) > 0:
		_update_entity_visual(boss, real_dt, float(boss["x"]), float(boss["z"]))

	vfx_pool.step(real_dt)

	for ci in range(_active_collapses.size() - 1, -1, -1):
		var cd: Dictionary = _active_collapses[ci]
		cd["life"] = float(cd["life"]) - real_dt
		var cf: PaperMotion.FlapSpring = cd["flap"]
		cf.step_dt(real_dt)
		var ch: Node3D = cd["hinge"]
		if is_instance_valid(ch):
			ch.rotation.x = cf.get_fold_angle(-PI * 0.48)
		if float(cd["life"]) <= 0.0:
			var cr: Node3D = cd["root"]
			if is_instance_valid(cr):
				cr.queue_free()
			_active_collapses.remove_at(ci)

	if not _telegraph_arrows.is_empty():
		_telegraph_t += real_dt
		var bob := sin(_telegraph_t * 4.5) * 0.18
		for m: Node3D in _telegraph_arrows:
			if is_instance_valid(m):
				m.visible = not wave_active
				m.position.x = 9.85 + bob

	if _tell_marker.visible:
		_tell_t += real_dt
		_tell_marker.rotation.y += real_dt * 3.8
		var pulse := 1.0 + sin(_tell_t * 16.0) * 0.14
		_tell_marker.scale = Vector3(pulse, 1.0, pulse)

func _imprint_lv(u: Dictionary, imp_id: String) -> int:
	for imp: Dictionary in u.get("imprints", []):
		if str(imp.get("id", "")) == imp_id:
			return int(imp.get("lv", 1))
	return 0

func _has_imprint(u: Dictionary, imp_id: String) -> bool:
	return _imprint_lv(u, imp_id) > 0

func _apply_damage_to_enemy(target: Dictionary, dmg: int, is_crit: bool = false, is_skill: bool = false, attacker: Dictionary = {}, all_targets: Array[Dictionary] = []) -> void:
	var final_dmg := dmg
	if not attacker.is_empty():
		if _has_imprint(attacker, "executioner") and float(target["hp"]) <= float(target["max_hp"]) * 0.35:
			final_dmg = int(round(float(final_dmg) * 1.35))
		var vamp_lv := _imprint_lv(attacker, "vampire")
		var lone_on := active_cores.has("lone_crown") and board_units.size() <= 3
		var ls := float(attacker.get("lifesteal", 0.0)) + (0.05 + 0.05 * float(vamp_lv) if vamp_lv > 0 else 0.0) + (0.12 if lone_on else 0.0) + _dark_ls
		if ls > 0.0 and int(attacker.get("hp", 0)) > 0:
			var heal := maxi(1, int(round(float(final_dmg) * ls)))
			attacker["hp"] = mini(int(attacker["max_hp"]), int(attacker["hp"]) + heal)
		if _has_imprint(attacker, "heavy_blow") and target != boss and randf() < 0.20:
			target["x"] = minf(10.2, float(target["x"]) + 0.55)

	var was_alive := int(target["hp"]) > 0
	target["hp"] = int(target["hp"]) - final_dmg
	if not attacker.is_empty():
		attacker["wave_dmg"] = int(attacker.get("wave_dmg", 0)) + final_dmg
	var pos := Vector3(float(target["x"]), 0.48, float(target["z"]))
	_trigger_hit_react(target, 1.0)
	var col := Color("#ffd93d") if is_crit else (Color("#ff9f43") if is_skill else Color.WHITE)
	var txt := "%d!" % final_dmg if is_crit else "%d" % final_dmg
	spawn_damage_popup(pos, txt, col, is_crit or is_skill)
	spawn_particle_burst(pos, 7 if (is_crit or is_skill) else 4, col, Color("#fff5d6"), 1.0, 2.3, 1.2, 2.5, 0.34)
	var atk_yaw := 0.0
	if not attacker.is_empty():
		atk_yaw = atan2(float(target["z"]) - float(attacker.get("z", target["z"])), float(target["x"]) - float(attacker.get("x", float(target["x"]) - 1.0)))
	if is_crit:
		spawn_paper_vfx("vfx_impact", pos + Vector3(0.0, 0.16, 0.08), 1.15, 0.45, 1.30, 0.30, 2.2, 0.25)
		spawn_slash_arc(pos, atk_yaw, Color("#ffe873"), 1.25, true)
		spawn_star_sparks(pos, 3 if reduce_flash else 6, Color("#fff4b8"), Color("#ff9f43"), 0.65)
		if not reduce_flash:
			spawn_paper_confetti(pos, 5, [Color("#ffd93d"), Color("#fff5d6"), Color("#ff6b6b")], 1.8, 1.8, 3.2, 0.95)
			trigger_hitstop(0.042)
	elif is_skill:
		spawn_paper_vfx("vfx_impact", pos + Vector3(0.0, 0.12, 0.08), 0.92, 0.42, 1.12, 0.26, 1.5, 0.18, Color.WHITE, true)
		spawn_slash_arc(pos, atk_yaw, Color("#ff9f43"), 1.05, false)
		spawn_star_sparks(pos, 2 if reduce_flash else 4, Color("#ffe66d"), Color("#4cc9f0"), 0.52)
		if not reduce_flash:
			trigger_hitstop(0.028)
	else:
		spawn_paper_vfx("vfx_impact", pos + Vector3(0.0, 0.08, 0.06), 0.65, 0.40, 0.95, 0.20, 0.8, 0.12, Color.WHITE, false)
		if not reduce_flash and not attacker.is_empty() and float(attacker.get("range", 1.2)) <= 1.85:
			spawn_slash_arc(pos, atk_yaw, Color("#fff5e6"), 0.82, false)
	if is_crit:
		feedback_requested.emit("medium", pos, "crit")
		if not attacker.is_empty() and _has_imprint(attacker, "chain_bolt") and not all_targets.is_empty():
			var bolt_dmg := maxi(4, int(round(float(final_dmg) * (0.20 + 0.20 * float(_imprint_lv(attacker, "chain_bolt"))))))
			for o: Dictionary in all_targets:
				if o != target and int(o["hp"]) > 0 and Vector2(float(o["x"]) - float(target["x"]), float(o["z"]) - float(target["z"])).length() <= 1.6:
					o["hp"] = int(o["hp"]) - bolt_dmg
					var opos := Vector3(float(o["x"]), 0.50, float(o["z"]))
					spawn_damage_popup(opos, "*%d" % bolt_dmg, Color("#4cc9f0"), false)
					break
	elif is_skill:
		feedback_requested.emit("medium", pos, "hit_heavy")
	else:
		feedback_requested.emit("small", pos, "hit")

	if was_alive and int(target["hp"]) <= 0 and not attacker.is_empty():
		if active_cores.has("scissor_frenzy"):
			for au: Dictionary in board_units:
				if int(au["hp"]) > 0:
					au["buff_t"] = maxf(float(au.get("buff_t", 0.0)), 2.5)
		if _has_imprint(attacker, "soul_harvest"):
			attacker["wave_bonus_dps"] = int(attacker.get("wave_bonus_dps", 0)) + 3
		if _has_imprint(attacker, "gold_touch") and randf() < 0.35:
			coins_earned.emit(2)
			spawn_damage_popup(pos + Vector3(0, 0.25, 0), "+2G", Color("#ffd93d"), false)

func trigger_hitstop(duration: float = 0.038) -> void:
	if reduce_flash:
		return
	# Per game-feel rule: avoid stacking/locking on rapid multi-hits; only accept if idle or a clearly heavier tier
	if _hitstop_timer > 0.0 and duration <= _hitstop_timer + 0.015:
		return
	_hitstop_timer = clampf(duration, 0.0, 0.12)

func step_battle(delta: float, syn: Dictionary, speed_mult: float) -> void:
	if not wave_active:
		return
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return
	var dt := delta * speed_mult
	if redeploy_cd > 0.0:
		redeploy_cd = maxf(0.0, redeploy_cd - dt)
	for u_iv: Dictionary in board_units:
		if float(u_iv.get("redeploy_invuln_t", 0.0)) > 0.0:
			u_iv["redeploy_invuln_t"] = maxf(0.0, float(u_iv["redeploy_invuln_t"]) - dt)
	battle_timer = maxf(0.0, battle_timer - dt)
	if battle_timer <= 0.0 and not sudden_death:
		sudden_death = true
		caption_requested.emit("[경고] 서든데스! 파쇄단 가속!")

	_step_spawn_queue(dt)

	var mods_ctx := _compute_synergy_mods(syn)
	_dark_ls = float(mods_ctx["dark_ls"])
	var alive: Array[Dictionary] = []
	for u in board_units:
		if int(u["hp"]) > 0:
			alive.append(u)

	var targets: Array[Dictionary] = []
	for e in enemies:
		if int(e["hp"]) > 0:
			targets.append(e)
	if not boss.is_empty() and int(boss["hp"]) > 0:
		targets.append(boss)

	_step_allies(dt, alive, targets, syn, mods_ctx)
	_step_pending_strikes(dt, targets)
	if bool(mods_ctx["frost_freeze"]):
		var fcfg: Dictionary = GameData.SYNERGY_TIERS["빙결4_freeze"]
		_frost_freeze_t -= dt
		if _frost_freeze_t <= 0.0:
			_frost_freeze_t += float(fcfg["every"])
			var fdur: float = float(fcfg["dur"])
			for fe: Dictionary in enemies:
				if int(fe["hp"]) > 0:
					fe["stun_t"] = maxf(float(fe.get("stun_t", 0.0)), fdur)
	_step_enemies(dt, alive, targets, mods_ctx)
	if _step_boss(dt, alive):
		return
	_step_projectiles(dt, alive, targets)
	_step_status_overlays(dt, alive, targets)

	var boss_dead := boss.is_empty() or int(boss["hp"]) <= 0
	if not boss.is_empty() and int(boss["hp"]) <= 0 and not bool(boss.get("death_fx_done", false)):
		boss["death_fx_done"] = true
		trigger_hitstop(0.085)
		_tell_marker.visible = false
		var bpos := Vector3(float(boss["x"]), 0.65, float(boss["z"]))
		spawn_particle_burst(bpos, 32, Color("#ffd93d"), Color("#ff4757"), 1.8, 4.5, 2.4, 5.0, 0.90)
		spawn_paper_confetti(bpos, 28, [Color("#ff4757"), Color("#ffd93d"), Color("#f6efe2"), Color("#ff9f1c")], 3.4, 3.0, 5.6, 2.1)
		spawn_ring_fx(Vector3(bpos.x, 0.34, bpos.z), Color(1.0, 0.85, 0.25, 0.95), 0.5, 3.8, 0.60, 0.2)
		feedback_requested.emit("large", bpos, "boss_die")
		if is_instance_valid(boss.get("node")):
			if PapercraftActor.has_rig(boss):
				_queue_dying_rig(boss, true)
			else:
				boss["node"].visible = false

	if spawn_queue.is_empty() and enemies.is_empty() and boss_dead:
		wave_active = false
		_pending_strikes.clear()
		_tell_marker.visible = false
		_lane_tell_strip.visible = false
		spawn_paper_confetti(Vector3(4.5, 0.95, 0.0), 22, [Color("#ffd93d"), Color("#ff6b6b"), Color("#4ecdc4"), Color("#f6efe2")], 3.8, 2.6, 4.8, 1.9)
		feedback_requested.emit("wave_finish", Vector3(4.5, 0.7, 0.0), "wave_finish")
		return_units_home()
		for vu: Dictionary in board_units:
			if int(vu["hp"]) > 0:
				vu["cheer_t"] = 0.55
		wave_cleared.emit(not boss.is_empty())

func _compute_synergy_mods(syn: Dictionary) -> Dictionary:
	var atk_syn := GameData.syn_tier("질풍_aspd", int(syn.get("질풍", 0)))
	var arm_syn := GameData.syn_tier("기계_arm", int(syn.get("기계", 0)))
	var mag_syn := GameData.syn_tier("화염_dmg", int(syn.get("화염", 0)))
	var crit_syn := GameData.syn_tier("암흑_crit", int(syn.get("암흑", 0)))
	var dark_ls := float(GameData.SYNERGY_TIERS["암흑4_ls"]) if int(syn.get("암흑", 0)) >= 4 else 0.0
	var frost_slow := GameData.syn_tier("빙결_slow", int(syn.get("빙결", 0)))
	var frost_freeze := int(syn.get("빙결", 0)) >= 4
	var arcane_skill := GameData.syn_tier("비전_skill", int(syn.get("비전", 0)))
	var light_cdr := GameData.syn_tier("성광_cdr", int(syn.get("성광", 0)))
	var lone_add := 0.45 if (active_cores.has("lone_crown") and board_units.size() <= 3) else 0.0
	var prism_add := 0.0
	var core_crit_add := 0.15 if active_cores.has("wax_master") else 0.0
	var core_crit_dmg_add := 0.35 if active_cores.has("wax_master") else 0.0
	if active_cores.has("prism_resonance"):
		var active_syn_n := 0
		for k in syn.keys():
			if int(syn[k]) >= 2:
				active_syn_n += 1
		atk_syn *= (1.0 + 0.14 * float(active_syn_n))
		prism_add = minf(0.60, 0.12 * float(active_syn_n))
	var core_dmg_mult := minf(2.35, 1.0 + lone_add + prism_add + (mag_syn - 1.0))
	return {
		"atk_syn": atk_syn, "arm_syn": arm_syn, "mag_syn": mag_syn, "crit_syn": crit_syn,
		"dark_ls": dark_ls, "frost_slow": frost_slow, "frost_freeze": frost_freeze,
		"arcane_skill": arcane_skill, "light_cdr": light_cdr,
		"core_dmg_mult": core_dmg_mult, "core_crit_add": core_crit_add, "core_crit_dmg_add": core_crit_dmg_add,
	}

func can_early_call() -> bool:
	return wave_active and (not spawn_queue.is_empty()) and spawn_timer > 1.15 and (enemies.size() <= 2 or spawn_timer > 2.2)

func trigger_early_call() -> int:
	if not can_early_call():
		return 0
	spawn_timer = 0.0
	for u: Dictionary in board_units:
		if int(u.get("hp", 0)) > 0:
			u["skill_t"] = maxf(0.1, float(u.get("skill_t", 1.0)) - 1.2)
			spawn_ring_fx(Vector3(float(u["x"]), 0.32, float(u["z"])), Color(1.0, 0.88, 0.30, 0.85), 0.28, 1.05, 0.30, 0.35)
	return 5

func get_squad_progress() -> Dictionary:
	var crisis := false
	for e: Dictionary in enemies:
		if int(e.get("hp", 0)) > 0 and float(e.get("x", 9.9)) <= 5.5:
			crisis = true
			break
	if not crisis and not boss.is_empty() and int(boss.get("hp", 0)) > 0 and float(boss.get("x", 9.9)) <= 6.2:
		crisis = true
	return {
		"done": squads_spawned,
		"total": total_squads,
		"next_t": spawn_timer,
		"frontline_crisis": crisis,
		"redeploy_cd": redeploy_cd,
	}

func execute_tactical_redeploy(u: Dictionary, target_xz: Vector2) -> bool:
	if redeploy_cd > 0.0 or u.is_empty() or int(u.get("hp", 0)) <= 0:
		return false
	var dst := clamp_arena_pos(target_xz)
	u["x"] = dst.x
	u["z"] = dst.y
	u["home_x"] = dst.x
	u["home_z"] = dst.y
	u["redeploy_invuln_t"] = 0.65
	u["sq_scale"] = Vector3(1.26, 0.72, 1.0)
	redeploy_cd = REDEPLOY_COOLDOWN
	var pos := Vector3(dst.x, 0.34, dst.y)
	spawn_ring_fx(pos, Color("#2ec4b6"), 0.32, 1.65, 0.36, 0.25)
	spawn_particle_burst(pos + Vector3(0.0, 0.2, 0.0), 10, Color("#2ec4b6"), Color("#f6efe2"), 1.0, 2.2, 1.6, 3.0, 0.42)
	spawn_damage_popup(pos + Vector3(0.0, 0.45, 0.0), "전술 이동!", Color("#2ec4b6"), false)
	return true

func _step_spawn_queue(dt: float) -> void:
	if spawn_queue.is_empty():
		return
	spawn_timer -= dt
	if spawn_timer <= 1.8 and spawn_timer > 0.0 and not _next_squad_telegraphed:
		_next_squad_telegraphed = true
		var peek_sq: Dictionary = spawn_queue[0]
		var peek_lanes: Array = peek_sq.get("lanes", [1])
		for li_v in peek_lanes:
			var lz := LANE_ZS[clampi(int(li_v), 0, 2)]
			spawn_ring_fx(Vector3(9.35, 0.33, lz), Color(1.0, 0.28, 0.24, 0.92), 0.45, 1.95, 0.65, 0.15)
	if spawn_timer > 0.0:
		return
	_next_squad_telegraphed = false
	var sq: Dictionary = spawn_queue.pop_front()
	squads_spawned = int(sq.get("squad_idx", squads_spawned + 1))
	current_subphase = squads_spawned
	var members: Array = sq.get("members", [])
	var wdef: Dictionary = GameData.get_wave(current_wave)
	if squads_spawned == 1:
		caption_requested.emit("[%d/%d파] 파쇄단 선봉 편대(%d체) 돌격!" % [squads_spawned, total_squads, members.size()])
	elif squads_spawned == total_squads:
		caption_requested.emit("[%d/%d파] 최종 정예 편대(%d체) 총공세!" % [squads_spawned, total_squads, members.size()])
	else:
		caption_requested.emit("[%d/%d파] 파쇄단 증원 편대(%d체) 진입!" % [squads_spawned, total_squads, members.size()])

	var lane_counts: Dictionary = {}
	for mem in members:
		var m_dict: Dictionary = mem
		var etype: String = str(m_dict["type"])
		var ed: Dictionary = GameData.ENEMY_DEFS[etype]
		var is_elite := bool(m_dict.get("elite", false))
		var lane_i: int = clampi(int(m_dict.get("lane", 1)), 0, 2)
		var slot_in_lane := int(lane_counts.get(lane_i, 0))
		lane_counts[lane_i] = slot_in_lane + 1
		var sk: String = str(ed["skill"])
		# Formation rows: Tanks front (9.45), Skirmishers mid (10.10), Ranged back (10.75)
		var row_x := 9.45 if (sk == "tank" or sk == "knockback" or is_elite) else (10.75 if sk == "ranged" else 10.10)
		var spread_z := (0.0 if slot_in_lane == 0 else ((-1.0 if slot_in_lane % 2 == 1 else 1.0) * 0.58 * float(int((slot_in_lane + 1) / 2))))
		var ez := clampf(LANE_ZS[lane_i] + spread_z + randf_range(-0.18, 0.18), ARENA_MIN_Z, ARENA_MAX_Z)
		var spawn_x := row_x + randf_range(-0.18, 0.22)
		_spawn_enemy_unit(etype, ed, wdef, spawn_x, ez, is_elite)
	spawn_timer = float(sq.get("delay", 5.8))

func _spawn_enemy_unit(etype: String, ed: Dictionary, wdef: Dictionary, spawn_x: float, ez: float, is_elite: bool) -> void:
	var e_idle := PixelHeroArt.get_enemy_anim_frames(etype, false, "idle")
	var e_atk := PixelHeroArt.get_enemy_anim_frames(etype, false, "attack")
	var enode := create_standee_node(e_idle[0], 1.32 if is_elite else 0.92, 1, "enemy:" + etype)
	enode.position = Vector3(spawn_x, 0.35, ez)
	enemies_root.add_child(enode)
	var ehp := int(round(float(wdef["hp"]) * float(ed["hp_mult"]) * (3.8 if is_elite else 1.0)))
	var edmg := int(round(float(ed["dmg"]) * _wave_dmg_mult * (1.42 if is_elite else 1.0)))
	var enemy_dict := {
		"type": etype, "max_hp": ehp, "hp": ehp, "elite": is_elite,
		"spd": float(ed["spd"]) * _wave_spd_mult * (0.90 if is_elite else 1.0), "dmg": edmg, "range": float(ed["range"]),
		"skill": str(ed["skill"]), "x": spawn_x, "z": ez,
		"atk_t": 0.55, "wobble": randf() * TAU, "node": enode
	}
	_init_anim_fields(enemy_dict, e_idle, e_atk)
	enemies.append(enemy_dict)

func _step_allies(dt: float, alive: Array[Dictionary], targets: Array[Dictionary], syn: Dictionary, m: Dictionary) -> void:
	var atk_syn: float = m["atk_syn"]
	var mag_syn: float = m["mag_syn"]
	var crit_syn: float = m["crit_syn"]
	var core_dmg_mult: float = m["core_dmg_mult"]
	var core_crit_add: float = m["core_crit_add"]
	var core_crit_dmg_add: float = m["core_crit_dmg_add"]

	for u in alive:
		if float(u["sealed_t"]) > 0.0:
			u["sealed_t"] -= dt
			u["hop_y"] = 0.0
			if is_instance_valid(u.get("node")):
				u["node"].get_node("Hinge").rotation.x = -0.6
			continue
		if float(u["taunt_t"]) > 0.0:
			u["taunt_t"] -= dt
		if float(u["buff_t"]) > 0.0:
			u["buff_t"] -= dt

		var fam: String = str(u.get("family", ""))
		var is_flanker := (fam == "cavalry" or fam == "duelist")
		var nearest_e: Dictionary = {}
		var best_score := 999.0
		var nearest_d := 999.0
		var role_max_x := _get_role_max_x(u)
		for e in targets:
			if int(e["hp"]) <= 0:
				continue
			if float(e["x"]) > ENEMY_TARGETABLE_X and e != boss:
				continue
			var d := Vector2(float(e["x"]) - float(u["x"]), float(e["z"]) - float(u["z"])).length()
			var score := d
			if is_flanker and (str(e.get("skill", "")) == "ranged" or e == boss) and d < 7.2:
				score -= 2.4
			if score < best_score:
				best_score = score
				nearest_d = d
				nearest_e = e

		var tgt: Dictionary = {}
		u["is_walking"] = false
		if not nearest_e.is_empty():
			var u_range := float(u["range"])
			var is_ranged := u_range > 2.4
			if nearest_d <= u_range + 0.30:
				tgt = nearest_e
				if is_ranged and nearest_d < 1.50 and float(u["x"]) > 0.55:
					var away := Vector2(float(u["x"]) - float(nearest_e["x"]), float(u["z"]) - float(nearest_e["z"])).normalized()
					var kpos := clamp_battle_pos(Vector2(float(u["x"]), float(u["z"])) + away * 1.25 * dt, role_max_x)
					u["x"] = kpos.x
					u["z"] = kpos.y
					u["is_walking"] = true
					u["walk_phase"] = float(u.get("walk_phase", 0.0)) + dt * 8.2
			else:
				var eff_max_x := role_max_x
				if (not is_ranged) and (str(nearest_e.get("skill", "")) == "ranged" or nearest_e == boss or (not bool(nearest_e.get("is_walking", true)))):
					eff_max_x = 8.45
				var desired := Vector2(minf(float(nearest_e["x"]), eff_max_x), float(nearest_e["z"]))
				var delta_v := desired - Vector2(float(u["x"]), float(u["z"]))
				if delta_v.length() > 0.12:
					var dir := delta_v.normalized()
					if fam == "cavalry" and nearest_d > 2.4:
						var flank_sign := -1.0 if float(u["z"]) < 0.0 else 1.0
						dir = (dir + Vector2(0.0, flank_sign * 0.42)).normalized()
					var walk_spd := 2.25 if fam == "cavalry" else (2.10 if fam == "duelist" else (1.58 if not is_ranged else 1.32))
					var step_pos := clamp_battle_pos(Vector2(float(u["x"]), float(u["z"])) + dir * walk_spd * dt, eff_max_x)
					u["x"] = step_pos.x
					u["z"] = step_pos.y
					u["is_walking"] = true
					u["walk_phase"] = float(u.get("walk_phase", 0.0)) + dt * (11.5 if is_flanker else 8.8)
		else:
			var home_v := Vector2(float(u.get("home_x", 3.0)), float(u.get("home_z", 0.0)))
			var to_home := home_v - Vector2(float(u["x"]), float(u["z"]))
			if to_home.length() > 0.18:
				var step_h := clamp_battle_pos(Vector2(float(u["x"]), float(u["z"])) + to_home.normalized() * 1.65 * dt, role_max_x)
				u["x"] = step_h.x
				u["z"] = step_h.y
				u["is_walking"] = true
				u["walk_phase"] = float(u.get("walk_phase", 0.0)) + dt * 8.0

		var terrain_aspd := 1.0
		for tf: Dictionary in terrain_features:
			if str(tf["kind"]) == "magnet":
				if Vector2(float(u["x"]) - float(tf["x"]), float(u["z"]) - float(tf["z"])).length() <= float(tf["r"]) + 0.25:
					terrain_aspd = 1.25
					break

		u["atk_t"] -= dt * float(u["atk_spd"]) * atk_syn * terrain_aspd * _meta_aspd_mult * (1.25 if float(u["buff_t"]) > 0.0 else 1.0)
		if not tgt.is_empty() and float(u["atk_t"]) <= 0.0:
			u["atk_t"] = 0.85
			var crit_ch := float(u.get("crit_chance", 0.10)) + crit_syn + core_crit_add + (0.08 if int(u["star"]) >= 2 else 0.0)
			var is_crit := randf() < crit_ch
			var eff_dps := float(u["dps"]) + float(u.get("wave_bonus_dps", 0))
			var raw_mul := core_dmg_mult * _meta_dps_mult * float(u.get("_bond_mult", 1.0))
			var soft_mul := raw_mul if raw_mul <= 3.2 else (3.2 + 1.4 * ((raw_mul - 3.2) / ((raw_mul - 3.2) + 1.4)))
			var base_dmg := eff_dps * soft_mul
			var crit_m := float(u.get("crit_mult", 1.55)) + core_crit_dmg_add
			var dmg := int(round(base_dmg * (crit_m if is_crit else 1.0)))
			if float(u["range"]) <= 2.35:
				if is_instance_valid(u.get("node")):
					u["node"].get_node("Hinge").rotation.z = 0.26
				u["sq_scale"] = Vector3(0.86, 1.14, 1.0)
				u["lunge_x"] = -0.14
				_pending_strikes.append({
					"t": 0.085, "u": u, "tgt": tgt, "dmg": dmg, "crit": is_crit
				})
			else:
				if is_instance_valid(u.get("node")):
					u["node"].get_node("Hinge").rotation.z = -0.22
				_trigger_attack_anim(u, Vector3(1.24, 0.80, 1.0))
				_trigger_attack_lunge(u, float(tgt["x"]), float(tgt["z"]), 0.14)
				var ux := float(u["x"]) + 0.22
				var uz := float(u["z"])
				if u["skill"] == "pierce":
					spawn_particle_burst(Vector3(ux + 0.15, 0.72, uz), 4, Color("#ffe66d"), Color.WHITE, 0.8, 1.8, 0.4, 1.2, 0.18)
				_spawn_projectile(ux, 0.75, uz, float(tgt["x"]), float(tgt["z"]), dmg, 1 if u["skill"] == "pierce" else 0, 1.55 if u["skill"] == "aoe" else 0.0, is_crit, u)

		u["skill_t"] -= dt
		if float(u["skill_t"]) <= 0.0:
			var cdr_m := float(m["light_cdr"]) * (1.0 - float(u.get("cdr", 0.0))) * (0.82 if _has_imprint(u, "swift_cast") else 1.0)
			u["skill_t"] = maxf(0.9, float(u["cd"]) * cdr_m)
			var arcane_m := float(m["arcane_skill"])
			var upos := Vector3(float(u["x"]), 0.34, float(u["z"]))
			_trigger_skill_anim(u)
			match u["skill"]:
				"shield":
					var sh_amt := int(round(90.0 * float(int(u["star"])) * arcane_m))
					u["shield"] = int(u["shield"]) + sh_amt
					u["sq_scale"] = Vector3(1.18, 0.86, 1.0)
					spawn_ring_fx(upos, Color(0.30, 0.80, 0.95, 0.90), 0.35, 1.75, 0.38, 0.6)
					spawn_paper_vfx("vfx_aura", upos + Vector3(0.0, 0.35, 0.08), 1.35, 0.45, 1.25, 0.42, 1.8, 0.28)
					spawn_damage_popup(upos, "+%d 실드" % sh_amt, Color("#4cc9f0"), false)
					feedback_requested.emit("small", upos, "skill_shield")
				"taunt":
					u["taunt_t"] = 2.5
					u["sq_scale"] = Vector3(1.25, 0.78, 1.0)
					spawn_ring_fx(upos, Color(0.95, 0.30, 0.35, 0.90), 0.4, 2.3, 0.36, 0.1)
					spawn_damage_popup(upos, "도발!", Color("#ff6b6b"), false)
					feedback_requested.emit("small", upos, "skill_taunt")
				"buff":
					for a in alive:
						a["buff_t"] = 3.5
						var apos := Vector3(float(a["x"]), 0.32, float(a["z"]))
						spawn_ring_fx(apos, Color(1.0, 0.90, 0.42, 0.85), 0.3, 1.35, 0.35, 0.9)
					spawn_paper_vfx("vfx_aura", upos + Vector3(0.0, 0.35, 0.08), 1.45, 0.50, 1.35, 0.45, 2.2, 0.30, Color("#fff3b0"))
					spawn_damage_popup(upos, "가속!", Color("#ffe66d"), false)
					feedback_requested.emit("small", upos, "skill_buff")
				"reflect":
					if not tgt.is_empty():
						_trigger_attack_anim(u, Vector3(1.30, 0.76, 1.0))
						var rdmg := int(round(float(u["dps"]) * 1.45 * arcane_m))
						_apply_damage_to_enemy(tgt, rdmg, false, true, u, targets)
						spawn_ring_fx(Vector3(float(tgt["x"]), 0.42, float(tgt["z"])), Color(0.30, 0.88, 0.82, 0.90), 0.3, 1.6, 0.28, 0.0)
						feedback_requested.emit("medium", upos, "skill_reflect")
				"triple":
					if not tgt.is_empty():
						_trigger_attack_anim(u, Vector3(1.18, 0.85, 1.0))
						var ux := float(u["x"]) + 0.22
						var uz := float(u["z"])
						var tdmg := int(round(float(u["dps"]) * 0.82 * arcane_m))
						var slow_dur := float(GameData.get_unit(str(u.get("id", ""))).get("frost_slow_t", 0.0))
						for dz: float in [-0.42, 0.0, 0.42]:
							_spawn_projectile(ux, 0.75, uz, float(tgt["x"]), float(tgt["z"]) + dz, tdmg, 0, 0.0, false, u, slow_dur)
						spawn_damage_popup(upos, "3연사!", Color("#a5d6a7"), false)
						feedback_requested.emit("small", upos, "skill_triple")
				"knockback":
					if not tgt.is_empty():
						_trigger_attack_anim(u, Vector3(1.32, 0.75, 1.0))
						var kdmg := int(round(float(u["dps"]) * 1.65 * arcane_m))
						_apply_damage_to_enemy(tgt, kdmg, true, true, u, targets)
						if tgt != boss:
							tgt["x"] = minf(10.2, float(tgt["x"]) + 1.15)
						spawn_particle_burst(Vector3(float(tgt["x"]), 0.55, float(tgt["z"])), 10, Color("#4ecdc4"), Color.WHITE, 1.4, 3.0, 1.2, 2.8, 0.36)
						feedback_requested.emit("medium", Vector3(float(tgt["x"]), 0.5, float(tgt["z"])), "skill_knockback")

func _step_pending_strikes(dt: float, targets: Array[Dictionary]) -> void:
	for i in range(_pending_strikes.size() - 1, -1, -1):
		var st: Dictionary = _pending_strikes[i]
		st["t"] = float(st["t"]) - dt
		if float(st["t"]) > 0.0:
			continue
		_pending_strikes.remove_at(i)
		var u: Dictionary = st["u"]
		if int(u.get("hp", 0)) <= 0:
			continue
		var tgt: Dictionary = st["tgt"]
		if int(tgt.get("hp", 0)) <= 0:
			var best_d := float(u.get("range", 2.0)) + 0.9
			tgt = {}
			for cand: Dictionary in targets:
				if int(cand.get("hp", 0)) <= 0:
					continue
				var dd := Vector2(float(cand["x"]) - float(u["x"]), float(cand["z"]) - float(u["z"])).length()
				if dd < best_d:
					best_d = dd
					tgt = cand
		if tgt.is_empty():
			continue
		if is_instance_valid(u.get("node")):
			u["node"].get_node("Hinge").rotation.z = -0.28
		_trigger_attack_anim(u, Vector3(1.32, 0.75, 1.0))
		_trigger_attack_lunge(u, float(tgt["x"]), float(tgt["z"]), 0.38)
		var is_crit := bool(st["crit"])
		var slash_pos := Vector3((float(u["x"]) + float(tgt["x"])) * 0.5, 0.68, (float(u["z"]) + float(tgt["z"])) * 0.5 + 0.08)
		spawn_paper_vfx("vfx_slash", slash_pos, 1.08 if is_crit else 0.88, 0.55, 1.24, 0.22, -4.5, 0.08, Color.WHITE, is_crit)
		_apply_damage_to_enemy(tgt, int(st["dmg"]), is_crit, false, u, targets)

func _step_status_overlays(dt: float, alive: Array[Dictionary], targets: Array[Dictionary]) -> void:
	_status_vfx_t -= dt
	if _status_vfx_t > 0.0:
		return
	_status_vfx_t = 0.42
	for u: Dictionary in alive:
		var upos := Vector3(float(u["x"]), 0.31, float(u["z"]))
		if int(u.get("shield", 0)) > 0:
			spawn_ring_fx(upos, Color(0.32, 0.82, 0.98, 0.55), 0.32, 0.78, 0.34, 0.32)
		if float(u.get("taunt_t", 0.0)) > 0.0:
			spawn_ring_fx(upos, Color(0.98, 0.28, 0.34, 0.68), 0.35, 1.15, 0.30, 0.06)
		if float(u.get("buff_t", 0.0)) > 0.0:
			spawn_particle_burst(upos + Vector3(0.0, 0.22, 0.0), 2, Color("#ffe66d"), Color("#fff3b0"), 0.3, 0.8, 1.0, 1.8, 0.34)
	for e: Dictionary in targets:
		var epos := Vector3(float(e["x"]), 0.31, float(e["z"]))
		if float(e.get("slow_t", 0.0)) > 0.0:
			spawn_ring_fx(epos, Color(0.35, 0.78, 1.0, 0.62), 0.30, 0.92, 0.32, 0.08)
		if float(e.get("stun_t", 0.0)) > 0.0:
			spawn_particle_burst(epos + Vector3(0.0, 0.48, 0.0), 3, Color("#ffe66d"), Color("#9bf6ff"), 0.5, 1.3, 0.6, 1.4, 0.26)

func _step_enemies(dt: float, alive: Array[Dictionary], targets: Array[Dictionary], m: Dictionary) -> void:
	var arm_syn: float = m["arm_syn"]
	var frost_slow: float = m["frost_slow"]
	var rush := (2.0 if alive.is_empty() else 1.0) * (1.5 if sudden_death else 1.0)
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if int(e["hp"]) <= 0:
			var dpos := Vector3(float(e["x"]), 0.45, float(e["z"]))
			var ecol := Color(GameData.ENEMY_DEFS.get(e["type"], {}).get("color", "#8d82a3"))
			spawn_particle_burst(dpos, 16, ecol, Color("#ffd93d"), 1.6, 3.5, 2.0, 4.0, 0.52)
			spawn_paper_confetti(dpos, 10, [ecol, Color("#f6efe2"), Color("#ffd93d")], 2.2, 2.0, 3.8, 1.35)
			spawn_scorch_decal(Vector2(dpos.x, dpos.z), 0.95, Color(0.18, 0.13, 0.11, 0.38))
			spawn_ring_fx(Vector3(dpos.x, 0.30, dpos.z), Color(1.0, 0.86, 0.32, 0.8), 0.3, 1.4, 0.28, 0.1)
			spawn_star_sparks(dpos, 3 if reduce_flash else 5, Color("#ffd93d"), ecol, 0.60)
			feedback_requested.emit("small", dpos, "enemy_die")
			if is_instance_valid(e.get("node")):
				if PapercraftActor.has_rig(e):
					_queue_dying_rig(e, true)
				else:
					var ef: Array = e.get("idle_frames", [])
					if not ef.is_empty():
						spawn_death_collapse_fx(Vector2(float(e["x"]), float(e["z"])), ef[0] as Texture2D, float(e["node"].scale.x))
					e["node"].queue_free()
			enemies.remove_at(i)
			coins_earned.emit(2)
			continue

		if float(e.get("slow_t", 0.0)) > 0.0:
			e["slow_t"] = maxf(0.0, float(e["slow_t"]) - dt)
		if float(e.get("stun_t", 0.0)) > 0.0:
			e["stun_t"] = maxf(0.0, float(e["stun_t"]) - dt)
			e["is_walking"] = false
			continue
		var tgt_u: Dictionary = {}
		var min_d := 999.0
		var chase_u: Dictionary = {}
		var chase_d := 999.0
		for u in alive:
			var d := Vector2(float(u["x"]) - float(e["x"]), float(u["z"]) - float(e["z"])).length()
			if d < chase_d or (float(u["taunt_t"]) > 0.0 and d < 3.2):
				chase_d = d
				chase_u = u
			if d <= float(e["range"]) + 0.35 and d < min_d:
				min_d = d
				tgt_u = u
		if str(e.get("skill", "")) == "ranged" and float(e["x"]) > 7.55:
			tgt_u = {}
		e["is_walking"] = false
		if not tgt_u.is_empty():
			e["atk_t"] -= dt * rush
			if float(e["atk_t"]) <= 0.0:
				e["atk_t"] = 1.25
				_trigger_attack_anim(e, Vector3(1.28, 0.78, 1.0))
				_trigger_attack_lunge(e, float(tgt_u["x"]), float(tgt_u["z"]), 0.30)
				var mdmg := maxi(2, int(round(float(e["dmg"]) * (1.0 - arm_syn) - float(tgt_u["armor"]))))
				if e["skill"] == "ranged":
					_spawn_enemy_projectile(float(e["x"]) - 0.22, 0.72, float(e["z"]), float(tgt_u["x"]), float(tgt_u["z"]), mdmg, tgt_u)
				else:
					_damage_unit(tgt_u, mdmg)
					if _has_imprint(tgt_u, "thorns"):
						_apply_damage_to_enemy(e, maxi(2, int(round(float(mdmg) * 0.25))), false, false, tgt_u, targets)
					if e["skill"] == "grab":
						tgt_u["sealed_t"] = 1.85
						spawn_damage_popup(Vector3(float(tgt_u["x"]), 0.55, float(tgt_u["z"])), "클립 포획!", Color("#ff6b6b"), false)
					elif e["skill"] == "knockback":
						tgt_u["x"] = maxf(0.55, float(tgt_u["x"]) - 0.45)
						spawn_damage_popup(Vector3(float(tgt_u["x"]), 0.58, float(tgt_u["z"])), "밀림!", Color("#ff9f43"), false)
		else:
			var glue_slow := 1.0
			var steer_z := 0.0
			for tf: Dictionary in terrain_features:
				var tfk: String = str(tf["kind"])
				if tfk == "glue":
					if Vector2(float(e["x"]) - float(tf["x"]), float(e["z"]) - float(tf["z"])).length() <= float(tf["r"]):
						glue_slow = 0.58
				elif tfk == "barricade":
					var dx_b: float = float(e["x"]) - float(tf["x"])
					var dz_b: float = float(e["z"]) - float(tf["z"])
					if dx_b > -0.15 and dx_b < float(tf["hx"]) + 0.95 and absf(dz_b) < float(tf["hz"]) + 0.35:
						steer_z = (-1.0 if dz_b < 0.0 else 1.0) * 1.45
			var slow_debuff := 0.55 if float(e.get("slow_t", 0.0)) > 0.0 else 1.0
			var move_spd := float(e["spd"]) * rush * frost_slow * glue_slow * slow_debuff * dt
			if absf(steer_z) > 0.1:
				e["x"] = float(e["x"]) - move_spd * 0.28
				e["z"] = clampf(float(e["z"]) + steer_z * move_spd, ARENA_MIN_Z, ARENA_MAX_Z)
			elif not chase_u.is_empty() and chase_d < 3.0:
				var dir := Vector2(float(chase_u["x"]) - float(e["x"]), float(chase_u["z"]) - float(e["z"])).normalized()
				e["x"] = float(e["x"]) + dir.x * move_spd
				e["z"] = clampf(float(e["z"]) + dir.y * move_spd * 0.72, ARENA_MIN_Z, ARENA_MAX_Z)
			else:
				e["x"] = float(e["x"]) - move_spd
			e["is_walking"] = true
			e["walk_phase"] = float(e.get("walk_phase", 0.0)) + dt * (7.8 * maxf(0.7, float(e["spd"])))
			if float(e["x"]) < -0.45:
				if is_instance_valid(e.get("node")):
					e["node"].queue_free()
				enemies.remove_at(i)
				feedback_requested.emit("large", Vector3(-0.45, 0.5, 0.0), "shop_hit")
				breaches_this_wave += 1
				shop_damaged.emit(1)

func _step_boss(dt: float, alive: Array[Dictionary]) -> bool:
	if boss.is_empty() or int(boss["hp"]) <= 0:
		return false
	var b_id := str(boss.get("boss_id", "red_stamp"))
	var bdef: Dictionary = GameData.BOSSES.get(b_id, GameData.BOSSES["red_stamp"])
	var enrage_at: float = float(bdef.get("enrage_at", 0.60))
	var enraged := float(boss["hp"]) / float(boss["max_hp"]) <= enrage_at
	if enraged and not bool(boss["ec_done"]):
		boss["ec_done"] = true
		_tell_marker.visible = false
		_lane_tell_strip.visible = false
		boss["tell_t"] = 0.0
		boss_emergency_claw.emit()
		return true
	var stop_x := float(bdef["stop_x"])
	boss["is_walking"] = false
	if float(boss["x"]) > stop_x:
		boss["x"] = float(boss["x"]) - float(boss["spd"]) * dt
		boss["is_walking"] = true
		boss["walk_phase"] = float(boss.get("walk_phase", 0.0)) + dt * 5.2

	var adds_cfg: Dictionary = bdef.get("adds", {})
	if not adds_cfg.is_empty():
		boss["adds_t"] = float(boss.get("adds_t", float(adds_cfg["every"]))) - dt
		if float(boss["adds_t"]) <= 0.0:
			boss["adds_t"] = float(boss["adds_t"]) + float(adds_cfg["every"])
			var atype := str(adds_cfg["type"])
			var aed: Dictionary = GameData.ENEMY_DEFS[atype]
			var awdef: Dictionary = GameData.get_wave(current_wave)
			var alane := int(boss.get("adds_lane", 0))
			for _ai in range(int(adds_cfg["n"])):
				_spawn_enemy_unit(atype, aed, awdef, 9.3, LANE_ZS[alane % 3], false)
				alane = (alane + 1) % 3
			boss["adds_lane"] = alane

	var is_roller := (b_id == "shred_roller")
	var eff_cd := float(bdef["skill_cd"]) * (float(bdef.get("enrage_cd_mult", 0.75)) if enraged else 1.0)
	if float(boss.get("tell_t", 0.0)) > 0.0:
		boss["tell_t"] = float(boss["tell_t"]) - dt
		boss["sq_scale"] = Vector3(1.16, 0.88, 1.0)
		if float(boss["tell_t"]) <= 0.0:
			_tell_marker.visible = false
			_lane_tell_strip.visible = false
			_trigger_attack_anim(boss, Vector3(1.32, 0.72, 1.0))
			if is_roller:
				var lz: float = float(boss.get("tell_lane_z", 0.0))
				var hit_any := false
				for u: Dictionary in alive:
					if absf(float(u["z"]) - lz) <= 1.25:
						_damage_unit(u, int(bdef["dmg"]))
						hit_any = true
				var bpos := Vector3(4.5, 0.45, lz)
				spawn_ring_fx(bpos, Color(0.95, 0.22, 0.28, 0.95), 0.6, 3.4, 0.45, 0.1)
				spawn_particle_burst(bpos, 20, Color("#ff4757"), Color("#ffd93d"), 1.6, 3.6, 1.8, 3.6, 0.52)
				spawn_damage_popup(bpos, "파쇄 롤러 강타!", Color("#ff4757"), true)
				feedback_requested.emit("large", bpos, "skill_aoe")
				if hit_any:
					caption_requested.emit("[!] 대형 파쇄 롤러 레인 강타!")
				boss["skill_t"] = eff_cd
			else:
				var victim: Dictionary = {}
				var target_uid := int(boss.get("tell_uid", -1))
				for u in alive:
					if int(u["uid"]) == target_uid:
						victim = u
						break
				if victim.is_empty() and not alive.is_empty():
					victim = alive[0]
				if not victim.is_empty():
					victim["sealed_t"] = float(bdef.get("seal", 3.5))
					_damage_unit(victim, int(bdef["dmg"]))
					var vpos := Vector3(float(victim["x"]), 0.42, float(victim["z"]))
					spawn_ring_fx(vpos, Color(0.95, 0.22, 0.28, 0.95), 0.35, 2.2, 0.42, 0.1)
					spawn_particle_burst(vpos, 14, Color("#ff4757"), Color("#ffd93d"), 1.4, 3.0, 1.8, 3.4, 0.48)
					spawn_damage_popup(vpos, "후열 불합격 도장!", Color("#ff4757"), true)
					feedback_requested.emit("large", vpos, "skill_aoe")
					caption_requested.emit("[!] 보스 후열 불합격 도장 봉인!")
				boss["skill_t"] = eff_cd
	else:
		boss["skill_t"] = float(boss["skill_t"]) - dt
		if float(boss["skill_t"]) <= 0.0 and not alive.is_empty():
			if is_roller:
				var best_lz := 0.0
				var best_cnt := -1
				for lz: float in LANE_ZS:
					var cnt := 0
					for u: Dictionary in alive:
						if absf(float(u["z"]) - lz) <= 1.25:
							cnt += 1
					if cnt > best_cnt:
						best_cnt = cnt
						best_lz = lz
				boss["tell_lane_z"] = best_lz
				boss["tell_t"] = float(bdef["tell"])
				_lane_tell_strip.position = Vector3(5.30, 0.275, best_lz)
				_lane_tell_strip.visible = true
				spawn_damage_popup(Vector3(5.30, 0.55, best_lz), "[!] 레인 파쇄 예고!", Color("#ffd93d"), true)
				feedback_requested.emit("small", Vector3(5.30, 0.4, best_lz), "tell")
			else:
				var chosen: Dictionary = alive[0]
				for u: Dictionary in alive:
					if float(u["x"]) < float(chosen["x"]):
						chosen = u
				boss["tell_uid"] = int(chosen["uid"])
				boss["tell_t"] = float(bdef["tell"])
				_tell_t = 0.0
				var tpos := Vector3(float(chosen["x"]), 0.30, float(chosen["z"]))
				_tell_marker.position = tpos
				_tell_marker.visible = true
				spawn_damage_popup(tpos, "[!] 후열 도장 예고!", Color("#ffd93d"), false)
				feedback_requested.emit("small", tpos, "tell")
	return false

func _step_projectiles(dt: float, alive: Array[Dictionary], targets: Array[Dictionary]) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["x"] = float(p["x"]) + float(p["vx"]) * dt
		p["z"] = float(p["z"]) + float(p["vz"]) * dt
		var draw_y := float(p["y"])
		if not bool(p.get("is_enemy", false)):
			var sx := float(p.get("sx", p["x"]))
			var sz := float(p.get("sz", p["z"]))
			var d_tot := maxf(0.6, float(p.get("d_tot", 2.5)))
			var prog := clampf(Vector2(float(p["x"]) - sx, float(p["z"]) - sz).length() / d_tot, 0.0, 1.0)
			var arc_h := float(p.get("arc_h", 0.16))
			draw_y = float(p["y"]) + sin(prog * PI) * arc_h
			p["trail_t"] = float(p.get("trail_t", 0.0)) - dt
			if float(p["trail_t"]) <= 0.0:
				p["trail_t"] = 0.075
				var is_aoe := float(p["aoe"]) > 0.0
				var is_prc := int(p["pierce"]) > 0
				var ca := Color("#ff7b3a") if is_aoe else (Color("#ffe66d") if is_prc else Color("#f6efe2"))
				var cb := Color("#ffd93d") if is_aoe else Color.WHITE
				spawn_particle_burst(Vector3(float(p["x"]), draw_y, float(p["z"])), 1, ca, cb, 0.15, 0.45, 0.1, 0.4, 0.22)
		if is_instance_valid(p.get("mesh")):
			p["mesh"].position = Vector3(float(p["x"]), draw_y, float(p["z"]))
		var rm := float(p["x"]) > 12.0 or float(p["x"]) < -1.0 or absf(float(p["z"])) > 4.2
		if bool(p.get("is_enemy", false)):
			for u: Dictionary in alive:
				if int(u["hp"]) <= 0:
					continue
				if Vector2(float(u["x"]) - float(p["x"]), float(u["z"]) - float(p["z"])).length() < 0.45:
					_damage_unit(u, int(p["dmg"]))
					rm = true
					break
		else:
			for e in targets:
				if int(e["hp"]) <= 0:
					continue
				if Vector2(float(e["x"]) - float(p["x"]), float(e["z"]) - float(p["z"])).length() < 0.52:
					var ppos := Vector3(float(p["x"]), 0.45, float(p["z"]))
					var pslow := float(p.get("slow_t", 0.0))
					if float(p["aoe"]) > 0.0:
						spawn_paper_vfx("vfx_explosion", Vector3(ppos.x, 0.72, ppos.z + 0.10), 1.85, 0.42, 1.42, 0.40, 1.4, 0.26, Color.WHITE, true)
						spawn_scorch_decal(Vector2(ppos.x, ppos.z), 1.65, Color(0.14, 0.09, 0.07, 0.54))
						spawn_ring_fx(Vector3(ppos.x, 0.32, ppos.z), Color(1.0, 0.52, 0.12, 0.92), 0.35, 3.0, 0.36, 0.15)
						spawn_particle_burst(ppos, 14, Color("#ff595e"), Color("#ffd93d"), 1.4, 3.2, 1.5, 3.4, 0.45)
						feedback_requested.emit("medium", ppos, "skill_aoe")
						for o in targets:
							if int(o["hp"]) > 0 and Vector2(float(o["x"]) - float(p["x"]), float(o["z"]) - float(p["z"])).length() <= float(p["aoe"]):
								_apply_damage_to_enemy(o, int(p["dmg"]), bool(p.get("crit", false)), true, p.get("attacker", {}), targets)
								if pslow > 0.0 and o != boss:
									o["slow_t"] = maxf(float(o.get("slow_t", 0.0)), pslow)
						rm = true
					else:
						_apply_damage_to_enemy(e, int(p["dmg"]), bool(p.get("crit", false)), false, p.get("attacker", {}), targets)
						if pslow > 0.0 and e != boss:
							e["slow_t"] = maxf(float(e.get("slow_t", 0.0)), pslow)
						if int(p["pierce"]) > 0:
							p["pierce"] = int(p["pierce"]) - 1
						else:
							rm = true
					break
		if rm:
			if is_instance_valid(p.get("mesh")):
				p["mesh"].queue_free()
			projectiles.remove_at(i)

func _spawn_projectile(x: float, y: float, z: float, tx: float, tz: float, dmg: int, pierce: int, aoe: float, is_crit: bool = false, attacker: Dictionary = {}, slow_t: float = 0.0) -> void:
	var ang := atan2(tz - z, tx - x)
	var p_key := "proj_fireball" if aoe > 0.0 else ("proj_pierce_dart" if pierce > 0 else "proj_paper_plane")
	var p_tex := PixelHeroArt.get_vfx_asset(p_key)
	var p_node: Node3D
	if p_tex != null:
		var sp := Sprite3D.new()
		sp.texture = p_tex
		var h_m := 0.58 if aoe > 0.0 else (0.46 if pierce > 0 else 0.52)
		sp.pixel_size = h_m / maxf(64.0, float(p_tex.get_height()))
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.shaded = false
		sp.double_sided = true
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sp.rotation = Vector3(-0.38, -ang, 0.0)
		p_node = sp
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = _shared_proj_mesh
		mi.scale = Vector3.ONE * (1.25 if aoe > 0.0 else 0.95)
		mi.material_override = _proj_mat_aoe if aoe > 0.0 else (_proj_mat_pierce if pierce > 0 else _proj_mat_normal)
		p_node = mi
	p_node.position = Vector3(x, y, z)
	fx_root.add_child(p_node)
	var spd := 7.6 if aoe > 0.0 else (10.5 if pierce > 0 else 8.8)
	var dist_tot := maxf(0.8, Vector2(tx - x, tz - z).length())
	var arc_h := 0.42 if aoe > 0.0 else (0.08 if pierce > 0 else 0.18)
	projectiles.append({
		"x": x, "y": y, "z": z, "sx": x, "sz": z, "d_tot": dist_tot, "arc_h": arc_h, "trail_t": 0.04,
		"is_enemy": false,
		"vx": cos(ang) * spd, "vz": sin(ang) * spd,
		"dmg": dmg, "pierce": pierce, "aoe": aoe, "crit": is_crit, "attacker": attacker, "slow_t": slow_t, "mesh": p_node
	})

func _spawn_enemy_projectile(x: float, y: float, z: float, tx: float, tz: float, dmg: int, _tgt: Dictionary) -> void:
	var ang := atan2(tz - z, tx - x)
	var p_tex := PixelHeroArt.get_vfx_asset("proj_staple")
	var p_node: Node3D
	if p_tex != null:
		var sp := Sprite3D.new()
		sp.texture = p_tex
		sp.pixel_size = 0.36 / maxf(64.0, float(p_tex.get_height()))
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.shaded = false
		sp.double_sided = true
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.rotation = Vector3(-0.38, PI - ang, 0.0)
		p_node = sp
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = _shared_proj_mesh
		mi.scale = Vector3.ONE * 0.85
		mi.material_override = _proj_mat_enemy
		p_node = mi
	p_node.position = Vector3(x, y, z)
	fx_root.add_child(p_node)
	projectiles.append({
		"x": x, "y": y, "z": z, "is_enemy": true,
		"vx": cos(ang) * 6.8, "vz": sin(ang) * 6.8,
		"dmg": dmg, "pierce": 0, "aoe": 0.0, "crit": false, "attacker": {}, "mesh": p_node
	})

func _damage_unit(u: Dictionary, dmg: int) -> void:
	if float(u.get("redeploy_invuln_t", 0.0)) > 0.0:
		return
	u["wave_tank"] = int(u.get("wave_tank", 0)) + dmg
	var rem := dmg
	var pos := Vector3(float(u["x"]), 0.46, float(u["z"]))
	if int(u["shield"]) > 0:
		var ab := mini(int(u["shield"]), rem)
		u["shield"] = int(u["shield"]) - ab
		rem -= ab
		if ab > 0:
			spawn_damage_popup(pos, "-%d 실드" % ab, Color("#4cc9f0"), false)
	if rem > 0:
		u["hp"] = maxi(0, int(u["hp"]) - rem)
		_trigger_hit_react(u, -1.0)
		spawn_damage_popup(pos, "-%d" % rem, Color("#ff6b6b"), rem >= 30)
		feedback_requested.emit("small", pos, "hit")
	if int(u["hp"]) <= 0 and is_instance_valid(u.get("node")):
		spawn_particle_burst(pos, 10, Color("#f6efe2"), Color("#ff6b6b"), 1.0, 2.2, 1.4, 2.8, 0.45)
		if PapercraftActor.has_rig(u):
			if not bool(u.get("_dying_queued", false)):
				u["_dying_queued"] = true
				_queue_dying_rig(u, false)
		else:
			var h_frames: Array = u.get("idle_frames", [])
			if not h_frames.is_empty():
				spawn_death_collapse_fx(Vector2(float(u["x"]), float(u["z"])), h_frames[0] as Texture2D, float(u["node"].scale.x))
			u["node"].visible = false

func trigger_pusher_skill(kind: String) -> String:
	var live_enemies: Array[Dictionary] = []
	for e in enemies:
		if float(e.get("hp", 0.0)) > 0.0:
			live_enemies.append(e)
	if not boss.is_empty() and float(boss.get("hp", 0.0)) > 0.0:
		live_enemies.append(boss)

	match kind:
		"fire":
			if live_enemies.is_empty():
				return "[화염] 화염 구슬 발사! (대상 없음)"
			var target: Dictionary = live_enemies[0]
			var cx: float = float(target.get("x", 5.5))
			var cz: float = float(target.get("z", 0.0))
			var dmg := 42.0 + float(current_wave) * 14.0
			var hits := 0
			for e in live_enemies:
				var d := Vector2(float(e.get("x", 0.0)) - cx, float(e.get("z", 0.0)) - cz).length()
				if d <= 3.05:
					e["hp"] = maxf(0.0, float(e.get("hp", 0.0)) - dmg)
					e["hit_flash"] = 0.24
					if e != boss:
						e["x"] = minf(9.6, float(e.get("x", cx)) + 1.15)
					hits += 1
					if vfx_pool != null:
						vfx_pool.spawn_damage_popup(Vector3(float(e.get("x", cx)), 1.05, float(e.get("z", cz))), "-%d [밀침]" % int(round(dmg)), Color("#ff6b2b"), true)
			_spawn_elemental_impact(Vector3(cx, 0.25, cz), "fire", [])
			return "[화염] 화염 역전 폭격! 적 %d체 넉백!" % hits
		"lightning":
			if live_enemies.is_empty():
				return "[번개] 번개 구슬 발사! (대상 없음)"
			live_enemies.shuffle()
			var count := mini(5, live_enemies.size())
			var dmg := 34.0 + float(current_wave) * 11.0
			var bolt_targets: Array[Vector3] = []
			for i in range(count):
				var e: Dictionary = live_enemies[i]
				e["hp"] = maxf(0.0, float(e.get("hp", 0.0)) - dmg)
				e["stun_t"] = maxf(float(e.get("stun_t", 0.0)), 1.10)
				e["hit_flash"] = 0.24
				var ep := Vector3(float(e.get("x", 5.0)), 0.72, float(e.get("z", 0.0)))
				bolt_targets.append(ep)
				if vfx_pool != null:
					vfx_pool.spawn_damage_popup(ep + Vector3(0.0, 0.45, 0.0), "-%d [기절]" % int(round(dmg)), Color("#7ec4ff"), true)
			var origin_p: Vector3 = bolt_targets[0] + Vector3(-0.4, 2.8, 0.0)
			_spawn_elemental_impact(bolt_targets[0], "lightning", bolt_targets)
			_spawn_lightning_bolt_tree(origin_p, bolt_targets[0], Color("#2e5bff"), 1.0)
			for j in range(1, bolt_targets.size()):
				_spawn_lightning_bolt_tree(bolt_targets[j - 1], bolt_targets[j], Color("#4585ff"), 0.85)
			return "[번개] 연쇄 감전! 적 %d체 1.1초 기절!" % count
		"frost":
			var dmg := 18.0 + float(current_wave) * 6.0
			var avg_x := 5.8
			var avg_z := 0.0
			if not live_enemies.is_empty():
				avg_x = 0.0; avg_z = 0.0
				for e in live_enemies:
					e["slow_t"] = maxf(float(e.get("slow_t", 0.0)), 4.0)
					e["hp"] = maxf(0.0, float(e.get("hp", 0.0)) - dmg)
					e["hit_flash"] = 0.18
					avg_x += float(e.get("x", 5.8))
					avg_z += float(e.get("z", 0.0))
					if vfx_pool != null:
						vfx_pool.spawn_damage_popup(Vector3(float(e.get("x", 5.8)), 1.0, float(e.get("z", 0.0))), "[빙결] 둔화", Color("#8beeff"), false)
				avg_x /= float(live_enemies.size())
				avg_z /= float(live_enemies.size())
			for u in board_units:
				if int(u.get("hp", 0)) > 0:
					u["shield"] = int(u.get("shield", 0)) + 45
			_spawn_elemental_impact(Vector3(avg_x, 0.25, avg_z), "frost", [])
			return "[빙결] 빙결 방벽! 적 둔화 + 아군 실드 +45!"
		"heal":
			var healed := 0
			var center_p := Vector3(2.4, 0.4, 0.0)
			for u in board_units:
				if float(u.get("hp", 0.0)) > 0.0:
					var mhp := float(u.get("max_hp", 100.0))
					var gain := mhp * 0.22
					u["hp"] = minf(mhp, float(u.get("hp", 0.0)) + gain)
					u["buff_t"] = maxf(float(u.get("buff_t", 0.0)), 3.5)
					u["sealed_t"] = 0.0
					healed += 1
					var up := Vector3(float(u.get("x", 2.0)), 0.55, float(u.get("z", 0.0)))
					center_p = up
					if vfx_pool != null:
						vfx_pool.spawn_paper_vfx("vfx_aura", up + Vector3(0.0, 0.12, 0.06), 1.15, 0.45, 1.25, 0.42, 1.6, 0.35, Color("#6ef5a4"), true)
						vfx_pool.spawn_particle_burst(up + Vector3(0.0, 0.2, 0.0), 8, Color("#3ce882"), Color("#fff7c2"), 0.8, 1.8, 1.8, 3.2, 0.52)
						vfx_pool.spawn_damage_popup(up + Vector3(0.0, 0.55, 0.0), "+%d [치유]" % int(round(gain)), Color("#58f093"), false)
			_spawn_elemental_impact(center_p, "heal", [])
			return "[치유] 성광 역전! 아군 %d체 회복·가속·봉인해제!" % healed
	return ""


var _balcony_bench_root: Node3D = null
var _balcony_bench_sig: String = ""

func sync_bench_balcony_units(bench_arr: Array) -> void:
	var sig := ""
	for u in bench_arr:
		sig += "%s:%d:%d|" % [String(u.get("id", "")), int(u.get("uid", 0)), int(u.get("star", 1))]
	if sig == _balcony_bench_sig:
		return
	_balcony_bench_sig = sig
	if _balcony_bench_root == null:
		_balcony_bench_root = Node3D.new()
		_balcony_bench_root.name = "BalconyBenchStandees"
		add_child(_balcony_bench_root)
	for c in _balcony_bench_root.get_children():
		c.queue_free()
	var n := mini(bench_arr.size(), 7)
	for i in range(n):
		var u: Dictionary = bench_arr[i]
		var uid_str := String(u.get("id", "knight"))
		var star := int(u.get("star", 1))
		var idle_f := PixelHeroArt.get_unit_anim_frames(uid_str, star, "idle")
		var tex: Texture2D = idle_f[0] if not idle_f.is_empty() else null
		if tex == null:
			continue
		var node := create_standee_node(tex, 0.80, star, uid_str, String(u.get("tier3_id", "")), 0.0, [], true)
		var tz := -2.05 + float(i) * 0.82
		node.position = Vector3(0.16, 0.91, tz)
		_balcony_bench_root.add_child(node)

var _pusher_arcs: Array[Dictionary] = []
var _lightning_bolts: Array[Dictionary] = []
var _staggered_rings: Array[Dictionary] = []

func _get_element_palette(kind: String) -> Dictionary:
	match kind:
		"fire":
			return {"core": Color("#fff3d6"), "glow": Color("#ff4a1c"), "accent": Color("#ffd260"), "decal": Color(0.16, 0.08, 0.05, 0.52)}
		"lightning":
			return {"core": Color("#f4fbff"), "glow": Color("#2b56ff"), "accent": Color("#8ce0ff"), "decal": Color(0.08, 0.14, 0.28, 0.44)}
		"frost":
			return {"core": Color("#f2fdff"), "glow": Color("#38cfff"), "accent": Color("#b8f5ff"), "decal": Color(0.62, 0.88, 0.98, 0.42)}
		"heal":
			return {"core": Color("#f5fff6"), "glow": Color("#2ad97a"), "accent": Color("#fff2a6"), "decal": Color(0.16, 0.42, 0.24, 0.28)}
		_:
			return {"core": Color("#fffbe0"), "glow": Color("#ffbe2e"), "accent": Color("#ffe985"), "decal": Color(0.32, 0.24, 0.08, 0.34)}

func _pick_arc_target(kind: String) -> Vector3:
	if kind == "heal":
		for u in board_units:
			if float(u.get("hp", 0.0)) > 0.0:
				return Vector3(float(u.get("x", 2.4)), 0.70, float(u.get("z", 0.0)))
		return Vector3(2.4, 0.70, 0.0)
	if kind == "jackpot_gear":
		return Vector3(2.2, 0.85, 0.0)
	for e in enemies:
		if float(e.get("hp", 0.0)) > 0.0:
			return Vector3(float(e.get("x", 5.8)), 0.65, float(e.get("z", 0.0)))
	if not boss.is_empty() and float(boss.get("hp", 0.0)) > 0.0:
		return Vector3(float(boss.get("x", 6.2)), 0.85, float(boss.get("z", 0.0)))
	return Vector3(5.6, 0.65, 0.0)

# Skill-driven multi-layered origami energy projectile (no plain glowing bulb!)
# Arrival callback executes actual gameplay impact + hit-stop on the exact landing beat.
func spawn_pusher_skill_arc(from_world: Vector3, kind: String, on_arrive: Callable = Callable()) -> void:
	var pal := _get_element_palette(kind)
	var col_core: Color = pal["core"]
	var col_glow: Color = pal["glow"]
	var col_acc: Color = pal["accent"]
	var to_world := _pick_arc_target(kind)

	var root := Node3D.new()
	# 1. Faceted origami diamond core (low-poly crystal silhouette, not a plastic sphere)
	var core_mi := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.20
	cm.height = 0.44
	cm.radial_segments = 6
	cm.rings = 2
	core_mi.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = col_core
	cmat.emission_enabled = true
	cmat.emission = col_core
	cmat.emission_energy_multiplier = 2.1
	core_mi.material_override = cmat
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core_mi)

	# 2. Crossed spinning cardstock-cutout halo rings (papercraft visual language)
	var halo_a := MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.24
	hm.outer_radius = 0.34
	hm.rings = 10
	hm.ring_segments = 6
	halo_a.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = col_glow
	hmat.emission_enabled = true
	hmat.emission = col_glow
	hmat.emission_energy_multiplier = 2.4
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color.a = 0.88
	halo_a.material_override = hmat
	halo_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo_a)

	var halo_b := MeshInstance3D.new()
	halo_b.mesh = hm
	halo_b.material_override = hmat
	halo_b.rotation = Vector3(PI * 0.5, 0.4, 0.0)
	halo_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo_b)

	# 3. Light positioned slightly above the orb so it illuminates the papercraft battlefield
	var glow := OmniLight3D.new()
	glow.position = Vector3(0.0, 0.38, 0.0)
	glow.light_color = col_glow.lerp(col_acc, 0.35)
	glow.light_energy = 2.4
	glow.omni_range = 4.2
	root.add_child(glow)

	# 4. Ground target telegraph ring pulsing at landing spot during flight
	var tele_mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.65
	tm.outer_radius = 0.80
	tm.rings = 18
	tm.ring_segments = 6
	tele_mi.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.albedo_color = Color(col_glow.r, col_glow.g, col_glow.b, 0.55)
	tele_mi.material_override = tmat
	tele_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tele_mi)
	tele_mi.global_position = Vector3(to_world.x, 0.08, to_world.z)

	add_child(root)
	root.global_position = from_world
	# Launch burst at pusher drop lip
	if vfx_pool != null:
		vfx_pool.spawn_particle_burst(from_world, 6, col_glow, col_acc, 0.7, 1.8, 1.4, 2.8, 0.32)
		vfx_pool.spawn_ring_fx(from_world, col_acc, 0.25, 0.95, 0.24, 0.1)

	_pusher_arcs.append({
		"node": root,
		"halo_a": halo_a,
		"halo_b": halo_b,
		"tele": tele_mi,
		"from": from_world,
		"to": to_world,
		"t": 0.0,
		"dur": 0.48,
		"trail_acc": 0.0,
		"kind": kind,
		"col_glow": col_glow,
		"col_acc": col_acc,
		"on_arrive": on_arrive,
	})

# Multi-layered elemental impact: papercraft cutout + 3 staggered shockwave rings (55ms) + ground decal + directional sparks
func _spawn_elemental_impact(pos: Vector3, kind: String, _extra_pts: Array[Vector3]) -> void:
	if vfx_pool == null:
		return
	var pal := _get_element_palette(kind)
	var col_glow: Color = pal["glow"]
	var col_acc: Color = pal["accent"]
	var col_decal: Color = pal["decal"]
	match kind:
		"fire":
			vfx_pool.spawn_paper_vfx("vfx_explosion", pos + Vector3(0.0, 0.45, 0.08), 2.15, 0.38, 1.50, 0.44, 1.8, 0.25, Color("#ff8a4c"))
			vfx_pool.spawn_scorch_decal(Vector2(pos.x, pos.z), 1.65, col_decal)
			vfx_pool.spawn_particle_burst(pos + Vector3(0.0, 0.25, 0.0), 22, col_glow, col_acc, 1.8, 4.2, 2.2, 4.8, 0.56)
			_queue_staggered_rings(pos + Vector3(0.0, 0.10, 0.0), col_glow, col_acc, 2.6)
		"lightning":
			vfx_pool.spawn_paper_vfx("vfx_impact", pos + Vector3(0.0, 0.35, 0.08), 1.65, 0.45, 1.40, 0.32, 3.2, 0.15, Color("#a3d8ff"))
			vfx_pool.spawn_scorch_decal(Vector2(pos.x, pos.z), 1.15, col_decal)
			vfx_pool.spawn_particle_burst(pos + Vector3(0.0, 0.30, 0.0), 18, Color("#3a70ff"), Color("#eef8ff"), 2.0, 4.4, 1.8, 4.2, 0.42)
			_queue_staggered_rings(pos + Vector3(0.0, 0.10, 0.0), Color("#3a70ff"), Color("#c8eeff"), 2.1)
		"frost":
			vfx_pool.spawn_paper_vfx("vfx_aura", pos + Vector3(0.0, 0.28, 0.08), 2.10, 0.40, 1.55, 0.48, -1.5, 0.12, Color("#9cf2ff"))
			vfx_pool.spawn_scorch_decal(Vector2(pos.x, pos.z), 1.85, col_decal)
			vfx_pool.spawn_particle_burst(pos + Vector3(0.0, 0.25, 0.0), 20, col_glow, col_acc, 1.6, 3.6, 1.5, 3.4, 0.58)
			_queue_staggered_rings(pos + Vector3(0.0, 0.10, 0.0), col_glow, col_acc, 2.9)
		"heal":
			vfx_pool.spawn_ring_fx(pos + Vector3(0.0, 0.10, 0.0), col_glow, 0.45, 2.4, 0.44, 0.35)
			vfx_pool.spawn_ring_fx(pos + Vector3(0.0, 0.15, 0.0), col_acc, 0.30, 1.8, 0.38, 0.55)
		_:
			vfx_pool.spawn_paper_vfx("vfx_aura", pos + Vector3(0.0, 0.35, 0.08), 1.85, 0.45, 1.45, 0.45, 2.2, 0.30, Color("#ffe985"))
			vfx_pool.spawn_particle_burst(pos + Vector3(0.0, 0.3, 0.0), 22, col_glow, col_acc, 1.5, 3.4, 2.2, 4.6, 0.58)
			_queue_staggered_rings(pos + Vector3(0.0, 0.10, 0.0), col_glow, col_acc, 2.2)

func _queue_staggered_rings(pos: Vector3, col_a: Color, col_b: Color, base_r: float) -> void:
	# 3 staggered pressure rings 55ms apart (lightning-energy-skill-vfx standard)
	var scales := [base_r * 0.65, base_r * 0.95, base_r * 1.25]
	var durs := [0.24, 0.34, 0.44]
	for i in range(3):
		_staggered_rings.append({
			"delay": float(i) * 0.055,
			"pos": pos,
			"col": col_b if i == 0 else col_a,
			"end_sc": scales[i],
			"dur": durs[i],
		})

# Procedural forked lightning tree (midpoint displacement with 0.58 falloff, held then stepped afterglow)
func _build_jagged_polyline(a: Vector3, b: Vector3, steps: int, jag: float) -> PackedVector3Array:
	var pts: Array[Vector3] = [a, b]
	var cur_jag := jag
	for _lv in range(steps):
		var next_pts: Array[Vector3] = [pts[0]]
		for i in range(pts.size() - 1):
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[i + 1]
			var mid := p0.lerp(p1, randf_range(0.36, 0.64))
			var off := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.8), randf_range(-1.0, 1.0)) * cur_jag
			next_pts.append(mid + off)
			next_pts.append(p1)
		pts = next_pts
		cur_jag *= 0.58
	return PackedVector3Array(pts)

func _spawn_lightning_bolt_tree(a: Vector3, b: Vector3, glow_col: Color, weight: float = 1.0) -> void:
	var dist := a.distance_to(b)
	var trunk := _build_jagged_polyline(a, b, 4, maxf(0.18, dist * 0.20))
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	# Trunk
	for i in range(trunk.size() - 1):
		mesh.surface_add_vertex(trunk[i])
		mesh.surface_add_vertex(trunk[i + 1])
	# 3 forked branches leaving 20%-75% along trunk
	var fork_cnt := 3
	for fi in range(fork_cnt):
		var idx := clampi(int(float(trunk.size() - 1) * randf_range(0.20, 0.75)), 1, trunk.size() - 2)
		var f_start: Vector3 = trunk[idx]
		var dir := (b - a).normalized()
		var side := Vector3(randf_range(-1.0, 1.0), randf_range(-0.45, 0.35), randf_range(-1.0, 1.0)).normalized()
		var f_end := f_start + (dir * 0.45 + side * 0.85).normalized() * (dist * randf_range(0.24, 0.46))
		var fork_pts := _build_jagged_polyline(f_start, f_end, 3, maxf(0.10, dist * 0.11))
		for k in range(fork_pts.size() - 1):
			mesh.surface_add_vertex(fork_pts[k])
			mesh.surface_add_vertex(fork_pts[k + 1])
	mesh.surface_end()

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.92, 0.97, 1.0, 1.0)
	mat.emission_enabled = true
	mat.emission = glow_col.lerp(Color.WHITE, 0.45)
	mat.emission_energy_multiplier = 3.2 * weight
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_lightning_bolts.append({
		"node": mi,
		"mat": mat,
		"age": 0.0,
		"hold": 0.11,
		"life": 0.28,
	})

# Public helper for Golden Fever / Overcharge lightning crackle around any 3D point (e.g. claw!)
func spawn_overcharge_burst(world_pos: Vector3, accent_col: Color = Color("#ffe066")) -> void:
	for i in range(4):
		var ang := float(i) * TAU * 0.25 + randf_range(-0.3, 0.3)
		var tip := world_pos + Vector3(cos(ang) * 1.15, randf_range(-0.55, 0.55), sin(ang) * 1.15)
		_spawn_lightning_bolt_tree(world_pos, tip, accent_col, 1.1)
	if vfx_pool != null:
		vfx_pool.spawn_particle_burst(world_pos, 18, accent_col, Color("#fff8d6"), 1.4, 3.2, 1.2, 3.2, 0.46)
		_queue_staggered_rings(world_pos, accent_col, Color("#fff9dc"), 1.6)

func _process(delta: float) -> void:
	var rdt := delta / maxf(Engine.time_scale, 0.0001)
	# 1. Step staggered shockwave rings (real time so they feel crisp across hit-stop)
	if not _staggered_rings.is_empty():
		for i in range(_staggered_rings.size() - 1, -1, -1):
			var sr: Dictionary = _staggered_rings[i]
			sr["delay"] = float(sr["delay"]) - rdt
			if float(sr["delay"]) <= 0.0:
				if vfx_pool != null:
					vfx_pool.spawn_ring_fx(sr["pos"] as Vector3, sr["col"] as Color, 0.35, float(sr["end_sc"]), float(sr["dur"]), 0.05)
				_staggered_rings.remove_at(i)

	# 2. Step held-then-afterglow lightning bolts (1.0 -> 0.55 -> 0.25 -> 0.08)
	if not _lightning_bolts.is_empty():
		for i in range(_lightning_bolts.size() - 1, -1, -1):
			var lb: Dictionary = _lightning_bolts[i]
			lb["age"] = float(lb["age"]) + rdt
			var age := float(lb["age"])
			var hold := float(lb["hold"])
			var life := float(lb["life"])
			var mat: StandardMaterial3D = lb["mat"]
			var nd: Node3D = lb["node"]
			if age >= life:
				if is_instance_valid(nd):
					nd.queue_free()
				_lightning_bolts.remove_at(i)
			elif mat != null:
				if age < hold:
					mat.albedo_color.a = 1.0
				else:
					var frac := (age - hold) / maxf(0.01, life - hold)
					mat.albedo_color.a = 0.55 if frac < 0.35 else (0.25 if frac < 0.70 else 0.08)

	# 2.5. Step rigged death clips before hiding/freeing
	if not _dying_rigs.is_empty():
		for i in range(_dying_rigs.size() - 1, -1, -1):
			var dr: Dictionary = _dying_rigs[i]
			dr["t"] = float(dr["t"]) - rdt
			if float(dr["t"]) <= 0.0:
				var dnd: Node3D = dr.get("node")
				if is_instance_valid(dnd):
					if bool(dr.get("free_on_done", true)):
						dnd.queue_free()
					else:
						dnd.visible = false
				_dying_rigs.remove_at(i)

	# 3. Step parabolic origami-energy projectiles & trigger arrival-synced impact!
	if _pusher_arcs.is_empty():
		return
	for i in range(_pusher_arcs.size() - 1, -1, -1):
		var a: Dictionary = _pusher_arcs[i]
		var nd: Node3D = a["node"]
		var tele: Node3D = a["tele"]
		a["t"] = float(a["t"]) + delta / maxf(0.05, float(a["dur"]))
		var u := clampf(float(a["t"]), 0.0, 1.0)
		var p: Vector3 = (a["from"] as Vector3).lerp(a["to"] as Vector3, u)
		p.y += sin(u * PI) * 2.85
		if is_instance_valid(nd):
			nd.global_position = p
			var sc := lerpf(0.72, 1.32, sin(u * PI))
			nd.scale = Vector3(sc, sc, sc)
			var ha: Node3D = a["halo_a"]
			var hb: Node3D = a["halo_b"]
			if is_instance_valid(ha):
				ha.rotate_y(delta * 7.5); ha.rotate_x(delta * 4.2)
			if is_instance_valid(hb):
				hb.rotate_z(-delta * 6.8); hb.rotate_x(-delta * 3.5)
		if is_instance_valid(tele):
			var tsc := lerpf(1.35, 0.55, u)
			tele.scale = Vector3(tsc, 1.0, tsc)
			tele.rotate_y(delta * 3.2)
		# Sampled trail wisps along the actual parabolic path
		a["trail_acc"] = float(a["trail_acc"]) + delta
		if float(a["trail_acc"]) >= 0.032 and vfx_pool != null:
			a["trail_acc"] = 0.0
			vfx_pool.spawn_particle_burst(p, 2, a["col_glow"] as Color, a["col_acc"] as Color, 0.2, 0.65, 0.1, 0.6, 0.24)
		if u >= 1.0:
			var cb: Callable = a["on_arrive"]
			if cb.is_valid():
				cb.call()
			else:
				_spawn_elemental_impact(a["to"] as Vector3, str(a["kind"]), [])
			if is_instance_valid(nd):
				nd.queue_free()
			if is_instance_valid(tele):
				tele.queue_free()
			_pusher_arcs.remove_at(i)
