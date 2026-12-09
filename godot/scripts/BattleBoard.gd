class_name BattleBoard
extends Node3D

signal shop_damaged(amount: int)
signal coins_earned(amount: int)
signal boss_emergency_claw()
signal wave_cleared(is_final_boss: bool)
signal caption_requested(msg: String)
signal feedback_requested(tier: String, pos: Vector3, sfx_tag: String)

# Expanded 11.0m x 6.8m Tactical Cutting Mat Arena (Free-form 3-lane placement!)
const MAT_MIN_X := -0.20
const MAT_MAX_X := 10.80
const MAT_MIN_Z := -3.40
const MAT_MAX_Z := 3.40
const ARENA_MIN_X := 0.15
const ARENA_MAX_X := 5.65
const ARENA_MIN_Z := -3.05
const ARENA_MAX_Z := 3.05
const UNIT_SEP_DIST := 0.62
const LANE_ZS: Array[float] = [-2.05, 0.0, 2.05]

const DMG_POOL_SIZE := 28
const PARTICLE_POOL_SIZE := 56
const RING_POOL_SIZE := 16
const VFX_POOL_SIZE := 24
const SCORCH_POOL_SIZE := 16

var mat_mesh: MeshInstance3D
var mat_material: ShaderMaterial
var _current_leak: Color = Color("#8f5034")
var _arena_paper_mats: Array[ShaderMaterial] = []
var _gate_flames: Array[Node3D] = []
var _active_collapses: Array[Dictionary] = []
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
var _proj_mat_normal: StandardMaterial3D
var _proj_mat_pierce: StandardMaterial3D
var _proj_mat_aoe: StandardMaterial3D
var _proj_mat_enemy: StandardMaterial3D
var _lane_tell_strip: MeshInstance3D

var board_units: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var boss: Dictionary = {}
var projectiles: Array[Dictionary] = []

var spawn_queue: Array[Dictionary] = []
var spawn_timer := 0.0
var battle_timer := 0.0
var sudden_death := false
var wave_active := false
var current_wave := 1
var next_uid := 1

var reduce_flash := false
var active_cores: Array[String] = []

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

func _build_cutting_mat_arena() -> void:
	# Warm Craft Table Base under 11.0m x 6.8m Cutting Mat
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(11.8, 0.22, 7.4)
	base.mesh = bm
	base.material_override = PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color("#a87b4f")), Vector2(4.0, 3.0), _current_leak)
	base.position = Vector3(5.30, 0.11, 0.0)
	add_child(base)

	# Giant Green Papercraft Cutting Mat (11.0m x 6.8m)
	var sb := StaticBody3D.new()
	sb.collision_layer = 8
	sb.collision_mask = 0
	sb.position = Vector3(5.30, 0.24, 0.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(11.0, 0.06, 6.8)
	cs.shape = sh
	sb.add_child(cs)

	mat_mesh = MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(11.0, 0.04, 6.8)
	mat_mesh.mesh = mm
	mat_material = PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_cutting_mat_texture(), Vector2(1.0, 1.0), _current_leak, Color(0.97, 0.97, 0.95, 1.0))
	mat_mesh.material_override = mat_material
	sb.add_child(mat_mesh)
	add_child(sb)

	# Dashed Cream Deployment Zone Boundary Tape at X = 5.82 (Ally Deploy | Center Skirmish)
	var tape_mat := StandardMaterial3D.new()
	tape_mat.albedo_color = Color(0.98, 0.93, 0.72, 0.75)
	tape_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tape_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for dz_i: int in range(-6, 7):
		var dash := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.06, 0.008, 0.34)
		dash.mesh = dm
		dash.material_override = tape_mat
		dash.position = Vector3(5.82, 0.266, float(dz_i) * 0.50)
		dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dash)

	# Left Workshop Defense Barrier (spans full 6.8m mat edge)
	var barrier := MeshInstance3D.new()
	var bar_m := BoxMesh.new()
	bar_m.size = Vector3(0.14, 0.58, 6.8)
	barrier.mesh = bar_m
	var bar_mat := StandardMaterial3D.new()
	bar_mat.albedo_color = Color(0.32, 0.82, 0.76, 0.55)
	bar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar_mat.emission_enabled = true
	bar_mat.emission = Color("#185452")
	barrier.material_override = bar_mat
	barrier.position = Vector3(-0.35, 0.36, 0.0)
	add_child(barrier)

	# Right 3D Folded Cardboard Enemy Gate Archway (at X = 10.68)
	var post_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color("#9e3a32")), Vector2(1.0, 1.5), _current_leak)
	var beam_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_tape_texture(Color("#b84035"), Color("#f2e5ce")), Vector2(6.0, 1.0), _current_leak)
	for pz: float in [-3.1, -1.05, 1.05, 3.1]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, 1.15, 0.24)
		post.mesh = pm
		post.material_override = post_mat
		post.position = Vector3(10.68, 0.78, pz)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(post)
	var header := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.28, 0.26, 6.55)
	header.mesh = hm
	header.material_override = beam_mat
	header.position = Vector3(10.68, 1.44, 0.0)
	header.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(header)
	_gate_flames.clear()
	for fz: float in [-2.6, 2.6]:
		var fl := PapercraftBuilder.build_paper_flame(0.85)
		fl.position = Vector3(10.62, 1.58, fz)
		fl.visible = false
		add_child(fl)
		_gate_flames.append(fl)
	PapercraftBuilder.collect_paper_mats(self, _arena_paper_mats)

	# Boss Wave 10 Lane-Sweep Warning Strip (hidden until tell_t active)
	_lane_tell_strip = MeshInstance3D.new()
	var lsm := BoxMesh.new()
	lsm.size = Vector3(10.6, 0.014, 2.2)
	_lane_tell_strip.mesh = lsm
	var ls_mat := StandardMaterial3D.new()
	ls_mat.albedo_color = Color(0.98, 0.22, 0.24, 0.42)
	ls_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ls_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lane_tell_strip.material_override = ls_mat
	_lane_tell_strip.position = Vector3(5.30, 0.275, 0.0)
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
	pmat.albedo_color = Color(1.0, 0.88, 0.32, 0.72)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_preview_ring.material_override = pmat
	drop_preview_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop_preview_ring.visible = false
	add_child(drop_preview_ring)

	merge_preview = MeshInstance3D.new()
	var mpm := TorusMesh.new()
	mpm.inner_radius = 0.42
	mpm.outer_radius = 0.54
	merge_preview.mesh = mpm
	var mp_mat := StandardMaterial3D.new()
	mp_mat.albedo_color = Color("#ffd93d")
	mp_mat.emission_enabled = true
	mp_mat.emission = Color("#ffb703")
	mp_mat.emission_energy_multiplier = 1.45
	merge_preview.material_override = mp_mat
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
		mat_material.set_shader_parameter("tint_color", Color(1.08, 1.10, 1.04, 1.0) if active else Color(0.97, 0.97, 0.95, 1.0))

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
	for fl in _gate_flames:
		if is_instance_valid(fl):
			fl.visible = (current_wave >= 7)

func clamp_arena_pos(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x, ARENA_MIN_X, ARENA_MAX_X), clampf(pos.y, ARENA_MIN_Z, ARENA_MAX_Z))

func clamp_battle_pos(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x, 0.15, 9.85), clampf(pos.y, ARENA_MIN_Z, ARENA_MAX_Z))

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
		var ed: Dictionary = GameData.ENEMY_DEFS.get(str(t_id), {})
		tnames.append(str(ed.get("name", t_id)).substr(0, 4))
	var summary := "·".join(tnames.slice(0, 3))

	var arr_mat := StandardMaterial3D.new()
	arr_mat.albedo_color = Color(0.95, 0.28, 0.25, 0.88) if bool(wdef.get("judgement", false)) or bool(wdef.get("boss", false)) else Color(0.98, 0.62, 0.22, 0.86)
	arr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for lane_idx in lanes:
		var li: int = clampi(int(lane_idx), 0, 2)
		var lz: float = LANE_ZS[li]
		var marker := Node3D.new()
		marker.position = Vector3(9.85, 0.29, lz)
		# Paper chevron arrow pointing left (-X)
		var shaft := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.85, 0.02, 0.24)
		shaft.mesh = sm
		shaft.material_override = arr_mat
		shaft.position = Vector3(0.18, 0.0, 0.0)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(shaft)

		var head := MeshInstance3D.new()
		var hm := PrismMesh.new()
		hm.size = Vector3(0.62, 0.56, 0.03)
		head.mesh = hm
		head.material_override = arr_mat
		head.rotation = Vector3(PI * 0.5, 0.0, PI * 0.5)
		head.position = Vector3(-0.38, 0.0, 0.0)
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(head)

		var lbl := Label3D.new()
		lbl.text = "◀ %s 진입\n%s" % [lane_names[li], summary]
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.shaded = false
		lbl.font_size = 26
		lbl.outline_size = 7
		lbl.outline_modulate = Color("#241913")
		lbl.modulate = Color("#fff6dc")
		lbl.pixel_size = 0.009
		if _pixel_font != null:
			lbl.font = _pixel_font
		lbl.position = Vector3(0.0, 0.58, 0.0)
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
			{"kind": "glue", "x": 6.4, "z": 0.0, "r": 1.15},
			{"kind": "magnet", "x": 4.2, "z": -1.35, "r": 1.10},
		],
		[
			{"kind": "barricade", "x": 6.1, "z": -1.95, "hx": 0.28, "hz": 0.72},
			{"kind": "glue", "x": 6.6, "z": 1.95, "r": 1.18},
			{"kind": "magnet", "x": 3.9, "z": 0.0, "r": 1.10},
		],
		[
			{"kind": "barricade", "x": 6.3, "z": 0.0, "hx": 0.28, "hz": 0.85},
			{"kind": "glue", "x": 7.0, "z": -2.0, "r": 1.12},
			{"kind": "magnet", "x": 4.5, "z": 1.75, "r": 1.10},
		],
	]
	var chosen: Array = layouts[(wave_num - 1) % layouts.size()]
	for f_raw in chosen:
		var feat: Dictionary = (f_raw as Dictionary).duplicate()
		var kind: String = str(feat["kind"])
		var fx: float = float(feat["x"])
		var fz: float = float(feat["z"])
		var root := Node3D.new()
		root.position = Vector3(fx, 0.268, fz)

		if kind == "glue":
			var r: float = float(feat["r"])
			var disc := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = r; cm.bottom_radius = r * 1.04; cm.height = 0.014; cm.radial_segments = 24
			disc.mesh = cm
			var gmat := StandardMaterial3D.new()
			gmat.albedo_color = Color(0.95, 0.76, 0.24, 0.56)
			gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gmat.roughness = 0.45
			disc.material_override = gmat
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(disc)

			var lbl := Label3D.new()
			lbl.text = "딱풀 -42%"
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.shaded = false; lbl.font_size = 20; lbl.outline_size = 5
			lbl.outline_modulate = Color("#241913"); lbl.modulate = Color("#fff3b0")
			lbl.pixel_size = 0.008
			if _pixel_font != null: lbl.font = _pixel_font
			lbl.position = Vector3(0.0, 0.26, 0.0)
			root.add_child(lbl)
		elif kind == "magnet":
			var r: float = float(feat["r"])
			var disc := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = r; cm.bottom_radius = r; cm.height = 0.014; cm.radial_segments = 24
			disc.mesh = cm
			var mmat := StandardMaterial3D.new()
			mmat.albedo_color = Color(0.24, 0.76, 0.82, 0.48)
			mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			disc.material_override = mmat
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(disc)

			var lbl := Label3D.new()
			lbl.text = "자석 공속+25%"
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.shaded = false; lbl.font_size = 20; lbl.outline_size = 5
			lbl.outline_modulate = Color("#13262e"); lbl.modulate = Color("#caf0f8")
			lbl.pixel_size = 0.008
			if _pixel_font != null: lbl.font = _pixel_font
			lbl.position = Vector3(0.0, 0.26, 0.0)
			root.add_child(lbl)
		elif kind == "barricade":
			var hx: float = float(feat["hx"])
			var hz: float = float(feat["hz"])
			var wall := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(hx * 2.0, 0.54, hz * 2.0)
			wall.mesh = bm
			var wmat := StandardMaterial3D.new()
			wmat.albedo_texture = PixelHeroArt.get_kraft_cardboard_texture(Color("#c4935e"))
			wmat.roughness = 0.95
			wall.material_override = wmat
			wall.position = Vector3(0.0, 0.27, 0.0)
			root.add_child(wall)

			var lbl := Label3D.new()
			lbl.text = "바리케이드"
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.shaded = false; lbl.font_size = 20; lbl.outline_size = 5
			lbl.outline_modulate = Color("#241913"); lbl.modulate = Color("#f6efe2")
			lbl.pixel_size = 0.008
			if _pixel_font != null: lbl.font = _pixel_font
			lbl.position = Vector3(0.0, 0.72, 0.0)
			root.add_child(lbl)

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
	_shared_proj_mesh.radius = 0.12
	_shared_proj_mesh.height = 0.24
	_shared_proj_mesh.radial_segments = 10
	_shared_proj_mesh.rings = 6
	_proj_mat_normal = StandardMaterial3D.new()
	_proj_mat_normal.albedo_color = Color("#ffe66d")
	_proj_mat_normal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_proj_mat_pierce = StandardMaterial3D.new()
	_proj_mat_pierce.albedo_color = Color("#4ecdc4")
	_proj_mat_pierce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_proj_mat_aoe = StandardMaterial3D.new()
	_proj_mat_aoe.albedo_color = Color("#ff595e")
	_proj_mat_aoe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_proj_mat_enemy = StandardMaterial3D.new()
	_proj_mat_enemy.albedo_color = Color("#ff4757")
	_proj_mat_enemy.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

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

func spawn_paper_vfx(vfx_name: String, pos: Vector3, world_size: float = 0.95, start_sc: float = 0.45, end_sc: float = 1.25, duration: float = 0.28, spin_z: float = 0.0, rise: float = 0.22, tint: Color = Color.WHITE) -> void:
	vfx_pool.spawn_paper_vfx(vfx_name, pos, world_size, start_sc, end_sc, duration, spin_z, rise, tint)

func spawn_scorch_decal(pos_xz: Vector2, scale_r: float = 1.15, col: Color = Color(0.18, 0.12, 0.09, 0.48)) -> void:
	vfx_pool.spawn_scorch_decal(pos_xz, scale_r, col)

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
	var sm := BoxMesh.new()
	sm.size = Vector3(0.74, 0.018, 0.74)
	sheet.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(paper_hex)
	smat.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color(paper_hex))
	smat.roughness = 0.82
	sheet.material_override = smat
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

func spawn_chute_unbox_origami_fx(unit_id: String, rarity: String, chute_world_xz: Vector2, target_xz: Vector2 = Vector2(-99.0, 0.0), on_land: Callable = Callable()) -> void:
	var u_def := GameData.get_unit(unit_id)
	var armor_hex := str((u_def.get("pal", {}) as Dictionary).get("armor", "#c89f72"))
	var root := Node3D.new()
	root.position = Vector3(chute_world_xz.x, 0.44, chute_world_xz.y)
	add_child(root)

	# 1) Rolled-out wrapped unit box
	var box_node := Node3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.46, 0.46, 0.46)
	var b_mesh := MeshInstance3D.new()
	b_mesh.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_texture = PixelHeroArt.get_box_front_texture(unit_id, false)
	bmat.roughness = 0.78
	b_mesh.material_override = bmat
	box_node.add_child(b_mesh)
	root.add_child(box_node)

	# 2) Flat origami sheet (hidden until box peels open)
	var sheet := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.68, 0.02, 0.68)
	sheet.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color(armor_hex))
	smat.roughness = 0.80
	sheet.material_override = smat
	sheet.visible = false
	sheet.position.y = -0.14
	root.add_child(sheet)

	# 3) Living Origami 1★ Hero Standee folding up from the flat sheet!
	var frames := PixelHeroArt.get_unit_anim_frames(unit_id, 1, "idle")
	var hero_hinge := Node3D.new()
	var h_sp := Sprite3D.new()
	h_sp.texture = frames[0]
	h_sp.pixel_size = 0.96 / maxf(64.0, float(frames[0].get_height()))
	h_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	h_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	h_sp.shaded = false
	h_sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	h_sp.position.y = 0.44
	hero_hinge.add_child(h_sp)
	hero_hinge.position.y = -0.14
	hero_hinge.rotation.x = -PI * 0.5
	hero_hinge.scale = Vector3(1.2, 0.15, 1.2)
	hero_hinge.visible = false
	root.add_child(hero_hinge)

	var land_xz := Vector2(clampf(chute_world_xz.x + 0.95, 0.35, 1.35), chute_world_xz.y)
	var tw := create_tween()
	# Step 1 (0~0.30s): Box rolls out of chute onto cutting mat
	tw.tween_property(root, "position", Vector3(land_xz.x, 0.42, land_xz.y), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(box_node, "rotation:z", -TAU, 0.30)
	# Step 2 (0.30~0.48s): Box peels open & disappears -> flat colored origami sheet reveals!
	tw.tween_callback(func():
		spawn_unbox_burst_at(land_xz)
		var rim_c := Color("#b388ff") if rarity == "epic" else (Color("#4cc9f0") if rarity == "rare" else Color("#ffd93d"))
		spawn_ring_fx(Vector3(land_xz.x, 0.30, land_xz.y), rim_c, 0.2, 1.4, 0.25, 0.38)
		sheet.visible = true
		hero_hinge.visible = true)
	tw.tween_property(box_node, "scale", Vector3(1.55, 0.06, 1.55), 0.16)
	tw.parallel().tween_callback(func(): box_node.visible = false).set_delay(0.16)
	# Step 3 (0.48~0.76s): Flat sheet folds upward into crisp Living Origami hero!
	tw.parallel().tween_property(sheet, "scale", Vector3(0.20, 1.0, 0.20), 0.26)
	tw.parallel().tween_property(hero_hinge, "rotation:x", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hero_hinge, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Step 4 (0.76~1.12s): Hero hops directly to random open battlefield spot (or bench if full)
	tw.tween_interval(0.10)
	if target_xz.x > -50.0:
		var mid_xz := (land_xz + target_xz) * 0.5
		tw.tween_property(root, "position", Vector3(mid_xz.x, 1.25, mid_xz.y), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(root, "position", Vector3(target_xz.x, 0.41, target_xz.y), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			spawn_unbox_burst_at(target_xz)
			if on_land.is_valid():
				on_land.call()
			root.queue_free())
	else:
		tw.tween_property(root, "position", Vector3(land_xz.x + 0.35, 0.85, land_xz.y + 1.45), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(root, "scale", Vector3(0.15, 0.15, 0.15), 0.26)
		tw.tween_callback(func():
			if on_land.is_valid():
				on_land.call()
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
		spawn_damage_popup(Vector3(cx, 0.65, cz), "★★★ %s 금박 각성!" % unit_name, Color("#ffd93d"), true)
		feedback_requested.emit("large", pos, "merge3")
	else:
		spawn_ring_fx(Vector3(cx, 0.30, cz), Color(1.0, 0.85, 0.30, 0.85), 0.35, 2.1, 0.38, 0.4)
		spawn_particle_burst(pos, 14, Color("#ffd93d"), Color("#ffe8a3"), 1.3, 2.8, 2.0, 3.8, 0.60)
		spawn_damage_popup(Vector3(cx, 0.55, cz), "★★ %s 전개도 완성!" % unit_name, Color("#ffe66d"), true)
		feedback_requested.emit("medium", pos, "merge2")

func create_standee_node(tex: Texture2D, scale_val: float = 1.0, star_tier: int = 1, unit_id: String = "", tier3_id: String = "", fold_ratio: float = 0.0, fold_patches: Array = [], enemy_type: String = "", is_boss: bool = false) -> Node3D:
	var root := Node3D.new()

	# Soft ambient contact shadow
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.32 if star_tier >= 3 else 0.30
	cm.bottom_radius = 0.32 if star_tier >= 3 else 0.30
	cm.height = 0.008
	sh.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.05, 0.08, 0.06, 0.38)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.position.y = 0.008
	root.add_child(sh)

	# 2-Star Silver / 3-Star Gold Foil Base Ring for unmistakable board readability
	if star_tier >= 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.27
		tm.outer_radius = 0.34 if star_tier >= 3 else 0.32
		ring.mesh = tm
		var rmat := StandardMaterial3D.new()
		if star_tier >= 3:
			rmat.albedo_color = Color("#ffd93d")
			rmat.emission_enabled = true
			rmat.emission = Color("#ffb703")
			rmat.emission_energy_multiplier = 0.95
			rmat.metallic = 0.72
			rmat.roughness = 0.22
		else:
			rmat.albedo_color = Color("#72efdd")
			rmat.emission_enabled = true
			rmat.emission = Color("#38b2ac")
			rmat.emission_energy_multiplier = 0.55
			rmat.metallic = 0.45
			rmat.roughness = 0.32
		ring.material_override = rmat
		ring.position.y = 0.025
		root.add_child(ring)


	# True 3D Articulated Folded Origami Puppet (for heroes) or Thick Shaded Cutout (for enemies)
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	var front_mat: ShaderMaterial = null
	var sync_mats: Array[ShaderMaterial] = []
	var puppet_mats: Array[ShaderMaterial] = []

	var use_puppet := false
	var puppet_visual_tier := 0
	if unit_id != "":
		var base_fam := str(GameData.get_unit(unit_id).get("family", unit_id))
		var puppet := PapercraftBuilder.build_hero_card_puppet(base_fam, _current_leak, unit_id, star_tier, tier3_id)
		hinge.add_child(puppet)
		puppet_visual_tier = int(puppet.get_meta("visual_tier", 1))
		if puppet.has_meta("puppet_mats"):
			for pm: ShaderMaterial in puppet.get_meta("puppet_mats"):
				puppet_mats.append(pm)
		use_puppet = true
	elif enemy_type != "" or is_boss:
		var epuppet := PapercraftBuilder.build_enemy_card_puppet(enemy_type, is_boss, _current_leak)
		hinge.add_child(epuppet)
		if epuppet.has_meta("puppet_mats"):
			for pm: ShaderMaterial in epuppet.get_meta("puppet_mats"):
				puppet_mats.append(pm)
		use_puppet = true
	else:
		var cutout := PapercraftBuilder.build_thick_cutout(tex, 1.12, _current_leak, 0.028)
		cutout.name = "Cutout"
		hinge.add_child(cutout)
		front_mat = cutout.get_meta("front_mat") as ShaderMaterial
		if cutout.has_meta("sync_mats"):
			for sm: ShaderMaterial in cutout.get_meta("sync_mats"):
				sync_mats.append(sm)
	hinge.set_meta("puppet_mats", puppet_mats)

	# Modular 2★ Fold-Merge (덧접기) Origami Attachment Layer
	if star_tier >= 2 and unit_id != "" and puppet_visual_tier < 2 and not PixelHeroArt.is_evo2_morph(unit_id):
		var e2_tex := PixelHeroArt.get_evo2_part_texture(unit_id)
		var e2_cfg := PixelHeroArt.get_evo2_layer_config(unit_id)
		if e2_tex != null and not e2_cfg.is_empty():
			var e2_mi := MeshInstance3D.new()
			e2_mi.name = "Evo2Part"
			var e2_sc := float(e2_cfg.get("sc", 0.85))
			var e2_h := 1.08 * e2_sc
			var e2_asp := float(maxi(1, e2_tex.get_width())) / float(maxi(1, e2_tex.get_height()))
			var e2_qm := QuadMesh.new()
			e2_qm.size = Vector2(e2_h * e2_asp, e2_h)
			e2_mi.mesh = e2_qm
			e2_mi.material_override = PapercraftBuilder.make_card_shader_mat(e2_tex, _current_leak)
			e2_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			e2_mi.position = Vector3(float(e2_cfg.get("ox", 0.0)), float(e2_cfg.get("oy", 0.52)), float(e2_cfg.get("z", -0.028)))
			hinge.add_child(e2_mi)
			hinge.set_meta("evo2_spin", float(e2_cfg.get("spin", 0.0)))

	# Modular 3★ Master Foil Fold-Merge Back-Halo Layer
	if star_tier >= 3 and puppet_visual_tier < 3:
		var h_info := PixelHeroArt.get_evo3_halo_info(tier3_id, unit_id)
		var h_tex: Texture2D = h_info.get("tex") as Texture2D
		if h_tex != null:
			var h_mi := MeshInstance3D.new()
			h_mi.name = "Evo3Halo"
			var h_sc := float(h_info.get("sc", 1.30))
			var h_h := 1.08 * h_sc
			var h_asp := float(maxi(1, h_tex.get_width())) / float(maxi(1, h_tex.get_height()))
			var h_qm := QuadMesh.new()
			h_qm.size = Vector2(h_h * h_asp, h_h)
			h_mi.mesh = h_qm
			var h_mat := PapercraftBuilder.make_card_shader_mat(h_tex, _current_leak)
			h_mat.set_shader_parameter("back_glow", Vector3(1.0, 0.84, 0.36))
			h_mi.material_override = h_mat
			h_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			h_mi.position = Vector3(0.0, float(h_info.get("oy", 0.56)), -0.048)
			hinge.add_child(h_mi)
			hinge.set_meta("evo3_spin", float(h_info.get("spin", 0.0)))

	# Visual Per-Fold Paper Thickness Layers & Sacrifice Paper Patches (덧접기 누적 시각화!)
	var stack_layers := clampi(int(floor(fold_ratio * 3.99)), 0, 3) if (tex != null and not use_puppet) else 0
	var base_asp := (float(maxi(1, tex.get_width())) / float(maxi(1, tex.get_height()))) if tex != null else 1.0
	for li in range(stack_layers):
		var l_mi := MeshInstance3D.new()
		var l_h := 1.08 * (1.03 + float(li) * 0.015)
		var l_qm := QuadMesh.new()
		l_qm.size = Vector2(l_h * base_asp, l_h)
		l_mi.mesh = l_qm
		var l_mat := PapercraftBuilder.make_card_shader_mat(tex, _current_leak, Color("#dfd0b8").darkened(float(li) * 0.08))
		l_mi.material_override = l_mat
		l_mi.position = Vector3(0.0, l_h * 0.5, -0.032 - float(li) * 0.009)
		l_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(l_mi)
		sync_mats.append(l_mat)

	# Small origami diamond paper patches representing recent folded sacrifices
	var p_offsets: Array[Vector3] = [
		Vector3(-0.24, 0.72, 0.028),
		Vector3(0.24, 0.70, 0.028),
		Vector3(-0.22, 0.34, 0.028),
		Vector3(0.22, 0.34, 0.028),
	]
	var p_count := mini(fold_patches.size(), p_offsets.size())
	for pi in range(p_count):
		var patch := MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(0.095, 0.095, 0.012)
		patch.mesh = qm
		patch.material_override = PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color(str(fold_patches[pi]))), Vector2.ONE, _current_leak)
		patch.position = p_offsets[pi]
		patch.rotation_degrees = Vector3(0.0, 0.0, 45.0 + float(pi) * 12.0)
		hinge.add_child(patch)

	# Pre-Evolution Ready Ring (80%+ fold progress -> glowing dashed gold preview!)
	if fold_ratio >= 0.80 and star_tier < 3:
		var ready_ring := MeshInstance3D.new()
		var rtm := TorusMesh.new()
		rtm.inner_radius = 0.36
		rtm.outer_radius = 0.42
		ready_ring.mesh = rtm
		var rrmat := StandardMaterial3D.new()
		rrmat.albedo_color = Color("#ffd93d")
		rrmat.emission_enabled = true
		rrmat.emission = Color("#ffb703")
		rrmat.emission_energy_multiplier = 1.15
		ready_ring.material_override = rrmat
		ready_ring.position.y = 0.035
		root.add_child(ready_ring)

	var all_cutout_mats: Array[ShaderMaterial] = []
	PapercraftBuilder.collect_paper_mats(hinge, all_cutout_mats)
	hinge.set_meta("front_mat", front_mat)
	hinge.set_meta("sync_mats", sync_mats)
	hinge.set_meta("cutout_mats", all_cutout_mats)
	hinge.set_meta("cur_tex", tex)
	root.add_child(hinge)
	root.scale = Vector3.ONE * (scale_val * (1.0 + clampf(fold_ratio, 0.0, 1.0) * 0.08))
	return root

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
	ent["anim_state"] = "attack"
	ent["anim_t"] = 0.0
	ent["anim_idx"] = -1
	ent["flash_t"] = 0.18
	ent["sq_scale"] = Vector3(0.82, 1.30, 1.0)

func _trigger_hit_react(ent: Dictionary, kb_dir: float) -> void:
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
	var front_mat: ShaderMaterial = (hinge.get_meta("front_mat") as ShaderMaterial) if hinge.has_meta("front_mat") else null

	var state: String = str(ent.get("anim_state", "idle"))
	var idle_frames: Array = ent.get("idle_frames", [])
	var atk_frames: Array = ent.get("attack_frames", [])
	var want_tex: Texture2D = null
	var atk_pitch := 0.0
	var atk_swing := 0.0
	if state == "attack" and not atk_frames.is_empty():
		ent["anim_t"] = float(ent.get("anim_t", 0.0)) + real_dt
		var at := float(ent["anim_t"])
		if at < 0.095:
			want_tex = atk_frames[0] as Texture2D
			atk_pitch = 0.20
			atk_swing = lerpf(0.0, 0.95, at / 0.095)
		elif at < 0.28:
			want_tex = atk_frames[mini(1, atk_frames.size() - 1)] as Texture2D
			atk_pitch = -0.24
			atk_swing = lerpf(0.95, -1.25, (at - 0.095) / 0.185)
		else:
			ent["anim_state"] = "idle"
			ent["anim_t"] = 0.0
			if not idle_frames.is_empty():
				want_tex = idle_frames[0] as Texture2D
	elif not idle_frames.is_empty():
		want_tex = idle_frames[0] as Texture2D
	if want_tex != null and (not hinge.has_meta("cur_tex") or hinge.get_meta("cur_tex") != want_tex):
		hinge.set_meta("cur_tex", want_tex)
		if hinge.has_meta("sync_mats"):
			for sm: ShaderMaterial in hinge.get_meta("sync_mats"):
				if is_instance_valid(sm):
					sm.set_shader_parameter("albedo_tex", want_tex)

	var ft := float(ent.get("flash_t", 0.0))
	if ft > 0.0:
		ft = maxf(0.0, ft - real_dt)
		ent["flash_t"] = ft
	var tint_c := Color.WHITE
	if ft > 0.0:
		tint_c = Color(1.45, 0.92, 0.88, 1.0) if reduce_flash else Color(1.85, 1.68, 1.55, 1.0)
	elif float(ent.get("buff_t", 0.0)) > 0.0:
		tint_c = Color(1.08, 1.05, 0.88, 1.0)
	elif float(ent.get("sealed_t", 0.0)) > 0.0:
		tint_c = Color(0.62, 0.58, 0.72, 1.0)
	if is_instance_valid(front_mat):
		front_mat.set_shader_parameter("flash_amount", clampf(ft / 0.13, 0.0, 1.0) * (0.55 if reduce_flash else 1.0))
		front_mat.set_shader_parameter("tint_color", tint_c)
	if hinge.has_meta("puppet_mats"):
		var f_amt := clampf(ft / 0.13, 0.0, 1.0) * (0.55 if reduce_flash else 1.0)
		for pm: ShaderMaterial in hinge.get_meta("puppet_mats"):
			if is_instance_valid(pm):
				pm.set_shader_parameter("flash_amount", f_amt)
				pm.set_shader_parameter("tint_color", tint_c)

	# Continuous 60fps distance-driven papercraft gait & FlapSpring crease physics (rotation only, zero squash!)
	var bt := float(ent.get("breath_t", 0.0)) + real_dt * 2.0
	ent["breath_t"] = bt
	var fam_s := str(ent.get("family", ""))
	var is_hover := (fam_s == "archer" or fam_s == "mage")

	var px := float(ent.get("prev_x", base_x))
	var pz := float(ent.get("prev_z", base_z))
	var moved := Vector2(base_x - px, base_z - pz).length()
	ent["prev_x"] = base_x
	ent["prev_z"] = base_z
	var wp := float(ent.get("walk_phase", 0.0))
	if moved > 0.0005:
		wp += moved / 0.58 * PI
		ent["walk_phase"] = wp

	var kbx := float(ent.get("kb_x", 0.0))
	if absf(kbx) > 0.001:
		kbx = lerpf(kbx, 0.0, clampf(14.0 * real_dt, 0.0, 1.0))
		if absf(kbx) < 0.004:
			kbx = 0.0
		ent["kb_x"] = kbx

	var hpitch := float(ent.get("hit_pitch", 0.0))
	if absf(hpitch) > 0.002:
		hpitch = lerpf(hpitch, 0.0, clampf(13.0 * real_dt, 0.0, 1.0))
		ent["hit_pitch"] = hpitch

	# Skill Cast 360-degree origami leap-twirl & Victory Cheer hop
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

	var w_bob := (0.045 + sin(bt * 1.15) * 0.022) if is_hover else 0.0
	var breath_fold := sin(bt) * 0.016 + sin(bt * 0.63) * 0.010
	if walking:
		w_bob += absf(sin(wp)) * 0.046
		var target_roll := sin(wp) * 0.042
		var target_yaw := sin(wp) * 0.055 + skill_yaw + cheer_yaw + flap_twist
		hinge.rotation.z = lerpf(hinge.rotation.z, target_roll, clampf(18.0 * real_dt, 0.0, 1.0))
		hinge.rotation.y = target_yaw if (sk_t > 0.0 or ch_t > 0.0) else lerpf(hinge.rotation.y, target_yaw, clampf(16.0 * real_dt, 0.0, 1.0))
		hinge.rotation.x = flap_fold + lean_res.x + hpitch + atk_pitch
	else:
		var sealed := float(ent.get("sealed_t", 0.0)) > 0.0
		var sway_z := (sin(bt * 11.0) * 0.07) if sealed else (sin(bt * 0.7) * 0.022)
		hinge.rotation.z = lerpf(hinge.rotation.z, sway_z, clampf(14.0 * real_dt, 0.0, 1.0))
		hinge.rotation.y = (skill_yaw + cheer_yaw + flap_twist) if (sk_t > 0.0 or ch_t > 0.0) else lerpf(hinge.rotation.y, flap_twist, clampf(12.0 * real_dt, 0.0, 1.0))
		hinge.rotation.x = flap_fold + lean_res.x + hpitch + atk_pitch + breath_fold
	hinge.scale = Vector3.ONE
	w_bob += skill_y + cheer_y

	# 60FPS Smooth True 3D Articulated Limb Animation for Living Origami Puppets!
	if hinge.has_node("OrigamiPuppet"):
		var pup: Node3D = hinge.get_node("OrigamiPuppet")
		var p_fam := str(pup.get_meta("family", "warrior"))
		var p_body: Node3D = pup.get_node("Body")
		var p_head: Node3D = p_body.get_node("Head")
		var p_arml: Node3D = p_body.get_node("ArmL")
		var p_armr: Node3D = p_body.get_node("ArmR")
		var p_legl: Node3D = pup.get_node("LegL")
		var p_legr: Node3D = pup.get_node("LegR")
		var p_back: Node3D = p_body.get_node("BackMount")
		var dt_k := clampf(18.0 * real_dt, 0.0, 1.0)

		if p_fam == "archer":
			# Origami Paper Airplane banks & flexes wings smoothly!
			var flap := (sin(wp * 2.0) * 0.24) if walking else (sin(bt * 1.4) * 0.10)
			if state == "attack":
				flap = -0.35 if atk_swing > 0.0 else 0.28
			p_arml.rotation.z = lerpf(p_arml.rotation.z, flap, dt_k)
			p_armr.rotation.z = lerpf(p_armr.rotation.z, -flap, dt_k)
			p_body.rotation.x = lerpf(p_body.rotation.x, -0.14 if walking else sin(bt) * 0.06, dt_k)
		else:
			# Articulated Legs (Walk / 4-Leg Horse Gallop / Idle)
			var leg_amp := 0.62 if walking else 0.0
			var leg_l_t := sin(wp) * leg_amp
			var leg_r_t := -sin(wp) * leg_amp
			p_legl.rotation.x = lerpf(p_legl.rotation.x, leg_l_t, dt_k)
			p_legr.rotation.x = lerpf(p_legr.rotation.x, leg_r_t, dt_k)

			# Articulated Arms (Idle sway / Counter-walk / 3-Phase Slash / Skill Raise / Hit Fling)
			var arm_l_x := -leg_l_t * 0.72 + sin(bt) * 0.08
			var arm_r_x := -leg_r_t * 0.72 - sin(bt) * 0.08
			var body_yaw := 0.0
			if p_fam == "cavalry":
				# Front horse legs gallop opposite to hind legs!
				arm_l_x = -leg_l_t * 0.95
				arm_r_x = -leg_r_t * 0.95
				if state == "attack":
					arm_l_x = -0.85
					arm_r_x = -0.75
			elif sk_t > 0.0:
				arm_l_x = -2.1
				arm_r_x = -2.1
			elif state == "attack":
				arm_r_x = -atk_swing * 1.18
				arm_l_x = 0.45 if atk_swing < 0.0 else -0.35
				body_yaw = -atk_swing * 0.34
			elif hpitch > 0.08:
				arm_l_x = -0.85
				arm_r_x = -0.85

			p_arml.rotation.x = lerpf(p_arml.rotation.x, arm_l_x, dt_k)
			p_armr.rotation.x = lerpf(p_armr.rotation.x, arm_r_x, dt_k)
			p_body.rotation.y = lerpf(p_body.rotation.y, body_yaw, dt_k)
			p_head.rotation.y = lerpf(p_head.rotation.y, sin(bt * 0.75) * 0.14, clampf(8.0 * real_dt, 0.0, 1.0))
			p_head.rotation.x = lerpf(p_head.rotation.x, -hpitch * 0.55, dt_k)
			if p_fam == "duelist":
				p_back.rotation.z += real_dt * (12.0 if (state == "attack" or sk_t > 0.0) else 1.4)
			elif p_fam == "shred_roller":
				p_back.rotation.x += real_dt * (10.0 if state == "attack" else 4.2)
			elif p_fam == "collector":
				p_back.rotation.x = sin(bt * 4.5) * 0.22

	var lx := float(ent.get("lunge_x", 0.0))
	var lz := float(ent.get("lunge_z", 0.0))
	if absf(lx) > 0.002 or absf(lz) > 0.002:
		lx = lerpf(lx, 0.0, clampf(15.0 * real_dt, 0.0, 1.0))
		lz = lerpf(lz, 0.0, clampf(15.0 * real_dt, 0.0, 1.0))
		ent["lunge_x"] = lx
		ent["lunge_z"] = lz
	if hinge.has_node("Evo2Part"):
		var e2_node: Node3D = hinge.get_node("Evo2Part")
		var e2_spin := float(hinge.get_meta("evo2_spin", 0.0))
		if e2_spin != 0.0:
			e2_node.rotation.z -= e2_spin * real_dt
	if hinge.has_node("Evo3Halo"):
		var h_node: Node3D = hinge.get_node("Evo3Halo")
		var h_spin := float(hinge.get_meta("evo3_spin", 0.0))
		if h_spin != 0.0:
			h_node.rotation.z -= h_spin * real_dt
		var h_pulse := 1.0 + sin(float(ent.get("anim_t", 0.0)) * 0.9) * 0.045
		h_node.scale = Vector3.ONE * h_pulse
	node.position.x = base_x + kbx + lx
	node.position.z = base_z + lz
	node.position.y = 0.27 + w_bob

func rebuild_unit_meshes() -> void:
	# Keep existing unit nodes if id & star unchanged (prevents Web/WASM freeze on deploy!)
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
		node.position = Vector3(hx, 0.27, hz)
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

func return_units_home() -> void:
	for u: Dictionary in board_units:
		u["is_walking"] = false
		u["x"] = float(u.get("home_x", u["x"]))
		u["z"] = float(u.get("home_z", u["z"]))
		u["hop_y"] = 0.0
		if is_instance_valid(u.get("node")):
			u["node"].visible = true

func start_wave(wave_num: int, syn_counts: Dictionary, meta_bonuses: Dictionary = {}) -> void:
	current_wave = wave_num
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

	var wdef: Dictionary = GameData.WAVES[clampi(wave_num - 1, 0, GameData.WAVES.size() - 1)]
	_wave_spd_mult = float(wdef.get("spd_mult", 1.0))
	_wave_dmg_mult = float(wdef.get("dmg_mult", 1.0))
	_meta_dps_mult = float(meta_bonuses.get("dps_mult", 1.0))
	_meta_aspd_mult = float(meta_bonuses.get("aspd_mult", 1.0))
	var meta_hp_mult := float(meta_bonuses.get("hp_mult", 1.0))
	var bond_map: Dictionary = meta_bonuses.get("bond_mults", {})
	current_subphase = 1
	breaches_this_wave = 0
	battle_timer = float(wdef["time"])
	_lane_tell_strip.visible = false
	if terrain_features.is_empty():
		_setup_wave_terrain(wave_num)
	var hp_mult := 1.46 if syn_counts.get("철벽", 0) >= 4 else (1.30 if syn_counts.get("철벽", 0) >= 3 else (1.16 if syn_counts.get("철벽", 0) >= 2 else 1.0))
	var light_shield := 120 if syn_counts.get("성광", 0) >= 4 else 0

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
		u["shield"] = init_sh
		u["wave_bonus_dps"] = 0
		u["wave_dmg"] = 0
		u["wave_tank"] = 0
		u["taunt_t"] = 0.0
		u["sealed_t"] = 0.0
		u["buff_t"] = 5.0 if syn_counts.get("성광", 0) >= 4 else 0.0
		u["atk_t"] = 0.2
		u["flash_t"] = 0.0
		u["kb_x"] = 0.0
		u["hop_y"] = 0.0
		u["hop_phase"] = randf() * TAU
		u["sq_scale"] = Vector3.ONE
		if is_instance_valid(u.get("node")):
			u["node"].visible = true

	spawn_queue.clear()
	var types: Array = wdef["types"]
	var lanes: Array = wdef.get("lanes", [1])
	var total_cnt: int = int(wdef["count"])
	var p1_end: int = int(total_cnt * 0.34)
	var p2_end: int = int(total_cnt * 0.72)
	for i: int in range(total_cnt):
		var li: int = clampi(int(lanes[i % lanes.size()]), 0, 2)
		var sp_phase := 1 if i < p1_end else (2 if i < p2_end else 3)
		var is_vanguard := (i < 2)
		var dly := 0.15 if is_vanguard else (2.4 if i == p1_end or i == p2_end else (2.15 if sp_phase == 1 else (1.85 if sp_phase == 2 else 1.55)))
		spawn_queue.append({
			"type": types[i % types.size()], "lane": li, "delay": dly,
			"subphase": sp_phase, "vanguard": is_vanguard, "elite": false
		})
	# Phase 3 Climax Mini-Boss Captain on non-boss stages!
	if bool(wdef.get("mini_boss", false)):
		spawn_queue.append({
			"type": types[types.size() - 1], "lane": 1, "delay": 1.2,
			"subphase": 3, "vanguard": false, "elite": true
		})
	spawn_timer = 0.15

	if bool(wdef.get("judgement", false)):
		caption_requested.emit(str(wdef.get("rule", "[심판] 심판 웨이브! 파쇄단 정예의 맹공을 버텨내세요!")))
	if bool(wdef["boss"]):
		var b_id: String = str(wdef.get("boss_id", "red_stamp"))
		var is_roller := (b_id == "shred_roller")
		var b_idle := PixelHeroArt.get_enemy_anim_frames(b_id, true, "idle")
		var b_atk := PixelHeroArt.get_enemy_anim_frames(b_id, true, "attack")
		var bnode := create_standee_node(b_idle[0], 1.75 if is_roller else 1.55, 1, "", "", 0.0, [], b_id, true)
		bnode.position = Vector3(9.85, 0.27, 0.0)
		enemies_root.add_child(bnode)
		var b_hp := 11500 if is_roller else 3800
		boss = {
			"boss_id": b_id,
			"name": "대형 파쇄 롤러" if is_roller else "붉은 검수 도장",
			"max_hp": b_hp, "hp": b_hp,
			"x": 9.85, "z": 0.0, "spd": 0.48 if is_roller else 0.42,
			"ec_done": false, "skill_t": 4.2, "tell_t": 0.0, "tell_uid": -1, "tell_lane_z": 0.0,
			"node": bnode
		}
		_init_anim_fields(boss, b_idle, b_atk)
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
		var ls := float(attacker.get("lifesteal", 0.0)) + (0.05 + 0.05 * float(vamp_lv) if vamp_lv > 0 else 0.0) + (0.12 if lone_on else 0.0)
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
	if is_crit:
		spawn_paper_vfx("vfx_impact", pos + Vector3(0.0, 0.16, 0.08), 1.15, 0.45, 1.30, 0.30, 2.2, 0.25)
	elif is_skill:
		spawn_paper_vfx("vfx_impact", pos + Vector3(0.0, 0.12, 0.08), 0.92, 0.42, 1.12, 0.26, 1.5, 0.18)
	else:
		spawn_paper_vfx("vfx_impact", pos + Vector3(0.0, 0.08, 0.06), 0.65, 0.40, 0.95, 0.20, 0.8, 0.12)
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

func step_battle(delta: float, syn: Dictionary, speed_mult: float) -> void:
	if not wave_active:
		return
	var dt := delta * speed_mult
	battle_timer = maxf(0.0, battle_timer - dt)
	if battle_timer <= 0.0 and not sudden_death:
		sudden_death = true
		caption_requested.emit("[경고] 서든데스! 파쇄단 가속!")

	_step_spawn_queue(dt)

	var mods_ctx := _compute_synergy_mods(syn)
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
	_step_enemies(dt, alive, targets, mods_ctx)
	if _step_boss(dt, alive):
		return
	_step_projectiles(dt, alive, targets)

	var boss_dead := boss.is_empty() or int(boss["hp"]) <= 0
	if not boss.is_empty() and int(boss["hp"]) <= 0 and not bool(boss.get("death_fx_done", false)):
		boss["death_fx_done"] = true
		_tell_marker.visible = false
		var bpos := Vector3(float(boss["x"]), 0.65, float(boss["z"]))
		spawn_particle_burst(bpos, 32, Color("#ffd93d"), Color("#ff4757"), 1.8, 4.5, 2.4, 5.0, 0.90)
		spawn_ring_fx(Vector3(bpos.x, 0.34, bpos.z), Color(1.0, 0.85, 0.25, 0.95), 0.5, 3.8, 0.60, 0.2)
		feedback_requested.emit("large", bpos, "merge3")
		if is_instance_valid(boss.get("node")):
			boss["node"].visible = false

	if spawn_queue.is_empty() and enemies.is_empty() and boss_dead:
		wave_active = false
		_tell_marker.visible = false
		_lane_tell_strip.visible = false
		return_units_home()
		for vu: Dictionary in board_units:
			if int(vu["hp"]) > 0:
				vu["cheer_t"] = 0.55
		wave_cleared.emit(not boss.is_empty())

func _compute_synergy_mods(syn: Dictionary) -> Dictionary:
	var atk_syn := 1.40 if syn.get("질풍", 0) >= 4 else (1.26 if syn.get("질풍", 0) >= 3 else (1.14 if syn.get("질풍", 0) >= 2 else 1.0))
	var arm_syn := 0.40 if syn.get("기계", 0) >= 4 else (0.26 if syn.get("기계", 0) >= 3 else (0.14 if syn.get("기계", 0) >= 2 else 0.0))
	var mag_syn := 1.45 if syn.get("화염", 0) >= 4 else (1.28 if syn.get("화염", 0) >= 3 else (1.14 if syn.get("화염", 0) >= 2 else 1.0))
	var crit_syn := 0.20 if syn.get("암흑", 0) >= 3 else (0.10 if syn.get("암흑", 0) >= 2 else 0.0)
	var frost_slow := 0.72 if syn.get("빙결", 0) >= 3 else (0.85 if syn.get("빙결", 0) >= 2 else 1.0)
	var core_dmg_mult := 1.75 if (active_cores.has("lone_crown") and board_units.size() <= 3) else 1.0
	var core_crit_add := 0.15 if active_cores.has("wax_master") else 0.0
	var core_crit_dmg_add := 0.35 if active_cores.has("wax_master") else 0.0
	if active_cores.has("prism_resonance"):
		var active_syn_n := 0
		for k in syn.keys():
			if int(syn[k]) >= 2:
				active_syn_n += 1
		atk_syn *= (1.0 + 0.14 * float(active_syn_n))
		core_dmg_mult *= (1.0 + 0.12 * float(active_syn_n))
	return {
		"atk_syn": atk_syn, "arm_syn": arm_syn, "mag_syn": mag_syn, "crit_syn": crit_syn,
		"frost_slow": frost_slow, "core_dmg_mult": core_dmg_mult,
		"core_crit_add": core_crit_add, "core_crit_dmg_add": core_crit_dmg_add,
	}

func _step_spawn_queue(dt: float) -> void:
	if spawn_queue.is_empty():
		return
	spawn_timer -= dt
	if spawn_timer > 0.0:
		return
	var nxt: Dictionary = spawn_queue.pop_front()
	var ed: Dictionary = GameData.ENEMY_DEFS[nxt["type"]]
	var wdef: Dictionary = GameData.get_wave(current_wave)
	var sp_ph: int = int(nxt.get("subphase", 1))
	if sp_ph != current_subphase:
		current_subphase = sp_ph
		if sp_ph == 2:
			caption_requested.emit("[Phase 2/3] 파쇄단 본대 압박 시작!")
		elif sp_ph == 3:
			caption_requested.emit("[Phase 3/3] 최종 결전! 정예 대장 출현!")
	var is_elite := bool(nxt.get("elite", false))
	var lane_i: int = clampi(int(nxt.get("lane", 1)), 0, 2)
	var ez := clampf(LANE_ZS[lane_i] + randf_range(-0.48, 0.48), ARENA_MIN_Z, ARENA_MAX_Z)
	var spawn_x := 7.6 if bool(nxt.get("vanguard", false)) else 10.05
	var e_idle := PixelHeroArt.get_enemy_anim_frames(nxt["type"], false, "idle")
	var e_atk := PixelHeroArt.get_enemy_anim_frames(nxt["type"], false, "attack")
	var enode := create_standee_node(e_idle[0], 1.38 if is_elite else 0.96, 1, "", "", 0.0, [], str(nxt["type"]), false)
	enode.position = Vector3(spawn_x, 0.27, ez)
	enemies_root.add_child(enode)
	var ehp := int(round(float(wdef["hp"]) * float(ed["hp_mult"]) * (4.2 if is_elite else 1.0)))
	var edmg := int(round(float(ed["dmg"]) * _wave_dmg_mult * (1.45 if is_elite else 1.0)))
	var enemy_dict := {
		"type": nxt["type"], "max_hp": ehp, "hp": ehp, "elite": is_elite,
		"spd": float(ed["spd"]) * _wave_spd_mult * (0.88 if is_elite else 1.0), "dmg": edmg, "range": float(ed["range"]),
		"skill": ed["skill"], "x": spawn_x, "z": ez,
		"atk_t": 0.6, "wobble": randf() * TAU, "node": enode
	}
	_init_anim_fields(enemy_dict, e_idle, e_atk)
	enemies.append(enemy_dict)
	spawn_timer = float(nxt["delay"])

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
		for e in targets:
			if int(e["hp"]) <= 0:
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
				if is_ranged and nearest_d < 1.35 and float(u["x"]) > 0.45:
					var away := Vector2(float(u["x"]) - float(nearest_e["x"]), float(u["z"]) - float(nearest_e["z"])).normalized()
					var kpos := clamp_battle_pos(Vector2(float(u["x"]), float(u["z"])) + away * 1.15 * dt)
					u["x"] = kpos.x
					u["z"] = kpos.y
					u["is_walking"] = true
					u["walk_phase"] = float(u.get("walk_phase", 0.0)) + dt * 8.2
			else:
				var dir := Vector2(float(nearest_e["x"]) - float(u["x"]), float(nearest_e["z"]) - float(u["z"])).normalized()
				if fam == "cavalry" and nearest_d > 2.4:
					var flank_sign := -1.0 if float(u["z"]) < 0.0 else 1.0
					dir = (dir + Vector2(0.0, flank_sign * 0.42)).normalized()
				var walk_spd := 2.25 if fam == "cavalry" else (2.10 if fam == "duelist" else (1.42 if not is_ranged else 1.32))
				var step_pos := clamp_battle_pos(Vector2(float(u["x"]), float(u["z"])) + dir * walk_spd * dt)
				u["x"] = step_pos.x
				u["z"] = step_pos.y
				u["is_walking"] = true
				u["walk_phase"] = float(u.get("walk_phase", 0.0)) + dt * (11.5 if is_flanker else 8.8)

		var terrain_aspd := 1.0
		for tf: Dictionary in terrain_features:
			if str(tf["kind"]) == "magnet":
				if Vector2(float(u["x"]) - float(tf["x"]), float(u["z"]) - float(tf["z"])).length() <= float(tf["r"]) + 0.25:
					terrain_aspd = 1.25
					break

		u["atk_t"] -= dt * float(u["atk_spd"]) * atk_syn * terrain_aspd * _meta_aspd_mult * (1.25 if float(u["buff_t"]) > 0.0 else 1.0)
		if not tgt.is_empty() and float(u["atk_t"]) <= 0.0:
			u["atk_t"] = 0.85
			if is_instance_valid(u.get("node")):
				u["node"].get_node("Hinge").rotation.z = -0.24
			_trigger_attack_anim(u, Vector3(1.30, 0.76, 1.0))
			_trigger_attack_lunge(u, float(tgt["x"]), float(tgt["z"]), 0.36 if float(u["range"]) <= 2.35 else 0.14)
			var crit_ch := float(u.get("crit_chance", 0.10)) + crit_syn + core_crit_add + (0.08 if int(u["star"]) >= 2 else 0.0)
			var is_crit := randf() < crit_ch
			var eff_dps := float(u["dps"]) + float(u.get("wave_bonus_dps", 0))
			var base_dmg := eff_dps * mag_syn * core_dmg_mult * _meta_dps_mult * float(u.get("_bond_mult", 1.0))
			var crit_m := float(u.get("crit_mult", 1.55)) + core_crit_dmg_add
			var dmg := int(round(base_dmg * (crit_m if is_crit else 1.0)))
			if float(u["range"]) <= 2.35:
				var slash_pos := Vector3((float(u["x"]) + float(tgt["x"])) * 0.5, 0.68, (float(u["z"]) + float(tgt["z"])) * 0.5 + 0.08)
				spawn_paper_vfx("vfx_slash", slash_pos, 1.05 if is_crit else 0.85, 0.55, 1.22, 0.22, -4.5, 0.08)
				_apply_damage_to_enemy(tgt, dmg, is_crit, false, u, targets)
			else:
				var ux := float(u["x"]) + 0.22
				var uz := float(u["z"])
				if u["skill"] == "pierce":
					spawn_particle_burst(Vector3(ux + 0.15, 0.72, uz), 4, Color("#ffe66d"), Color.WHITE, 0.8, 1.8, 0.4, 1.2, 0.18)
				_spawn_projectile(ux, 0.75, uz, float(tgt["x"]), float(tgt["z"]), dmg, 1 if u["skill"] == "pierce" else 0, 1.55 if u["skill"] == "aoe" else 0.0, is_crit, u)

		u["skill_t"] -= dt
		if float(u["skill_t"]) <= 0.0:
			var cdr_m := (0.75 if syn.get("성광", 0) >= 3 else (0.86 if syn.get("성광", 0) >= 2 else 1.0)) * (1.0 - float(u.get("cdr", 0.0))) * (0.82 if _has_imprint(u, "swift_cast") else 1.0)
			u["skill_t"] = maxf(0.9, float(u["cd"]) * cdr_m)
			var upos := Vector3(float(u["x"]), 0.34, float(u["z"]))
			_trigger_skill_anim(u)
			match u["skill"]:
				"shield":
					var sh_amt := 90 * int(u["star"])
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
						var rdmg := int(round(float(u["dps"]) * 1.45))
						_apply_damage_to_enemy(tgt, rdmg, false, true, u, targets)
						spawn_ring_fx(Vector3(float(tgt["x"]), 0.42, float(tgt["z"])), Color(0.30, 0.88, 0.82, 0.90), 0.3, 1.6, 0.28, 0.0)
						feedback_requested.emit("medium", upos, "skill_reflect")
				"triple":
					if not tgt.is_empty():
						_trigger_attack_anim(u, Vector3(1.18, 0.85, 1.0))
						var ux := float(u["x"]) + 0.22
						var uz := float(u["z"])
						var tdmg := int(round(float(u["dps"]) * 0.82))
						for dz: float in [-0.42, 0.0, 0.42]:
							_spawn_projectile(ux, 0.75, uz, float(tgt["x"]), float(tgt["z"]) + dz, tdmg, 0, 0.0, false, u)
						spawn_damage_popup(upos, "3연사!", Color("#a5d6a7"), false)
						feedback_requested.emit("small", upos, "skill_triple")
				"knockback":
					if not tgt.is_empty():
						_trigger_attack_anim(u, Vector3(1.32, 0.75, 1.0))
						var kdmg := int(round(float(u["dps"]) * 1.65))
						_apply_damage_to_enemy(tgt, kdmg, true, true, u, targets)
						if tgt != boss:
							tgt["x"] = minf(10.2, float(tgt["x"]) + 1.15)
						spawn_particle_burst(Vector3(float(tgt["x"]), 0.55, float(tgt["z"])), 10, Color("#4ecdc4"), Color.WHITE, 1.4, 3.0, 1.2, 2.8, 0.36)
						feedback_requested.emit("medium", Vector3(float(tgt["x"]), 0.5, float(tgt["z"])), "skill_knockback")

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
			spawn_scorch_decal(Vector2(dpos.x, dpos.z), 0.95, Color(0.18, 0.13, 0.11, 0.38))
			spawn_ring_fx(Vector3(dpos.x, 0.30, dpos.z), Color(1.0, 0.86, 0.32, 0.8), 0.3, 1.4, 0.28, 0.1)
			feedback_requested.emit("small", dpos, "enemy_die")
			if is_instance_valid(e.get("node")):
				var ef: Array = e.get("idle_frames", [])
				if not ef.is_empty():
					spawn_death_collapse_fx(Vector2(float(e["x"]), float(e["z"])), ef[0] as Texture2D, float(e["node"].scale.x))
				e["node"].queue_free()
			enemies.remove_at(i)
			coins_earned.emit(2)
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
						tgt_u["sealed_t"] = 2.0
						spawn_damage_popup(Vector3(float(tgt_u["x"]), 0.55, float(tgt_u["z"])), "클립 포획!", Color("#ff6b6b"), false)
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
			var move_spd := float(e["spd"]) * rush * frost_slow * glue_slow * dt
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
	if float(boss["hp"]) / float(boss["max_hp"]) <= 0.60 and not bool(boss["ec_done"]):
		boss["ec_done"] = true
		_tell_marker.visible = false
		_lane_tell_strip.visible = false
		boss["tell_t"] = 0.0
		boss_emergency_claw.emit()
		return true
	var stop_x := 7.4 if str(boss.get("boss_id", "")) == "shred_roller" else 7.8
	boss["is_walking"] = false
	if float(boss["x"]) > stop_x:
		boss["x"] = float(boss["x"]) - float(boss["spd"]) * dt
		boss["is_walking"] = true
		boss["walk_phase"] = float(boss.get("walk_phase", 0.0)) + dt * 5.2

	var is_roller := str(boss.get("boss_id", "")) == "shred_roller"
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
						_damage_unit(u, 65)
						hit_any = true
				var bpos := Vector3(4.5, 0.45, lz)
				spawn_ring_fx(bpos, Color(0.95, 0.22, 0.28, 0.95), 0.6, 3.4, 0.45, 0.1)
				spawn_particle_burst(bpos, 20, Color("#ff4757"), Color("#ffd93d"), 1.6, 3.6, 1.8, 3.6, 0.52)
				spawn_damage_popup(bpos, "파쇄 롤러 강타!", Color("#ff4757"), true)
				feedback_requested.emit("large", bpos, "skill_aoe")
				if hit_any:
					caption_requested.emit("[!] 대형 파쇄 롤러 레인 강타!")
				boss["skill_t"] = 5.0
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
					victim["sealed_t"] = 3.5
					_damage_unit(victim, 40)
					var vpos := Vector3(float(victim["x"]), 0.42, float(victim["z"]))
					spawn_ring_fx(vpos, Color(0.95, 0.22, 0.28, 0.95), 0.35, 2.2, 0.42, 0.1)
					spawn_particle_burst(vpos, 14, Color("#ff4757"), Color("#ffd93d"), 1.4, 3.0, 1.8, 3.4, 0.48)
					spawn_damage_popup(vpos, "후열 불합격 도장!", Color("#ff4757"), true)
					feedback_requested.emit("large", vpos, "skill_aoe")
					caption_requested.emit("[!] 보스 후열 불합격 도장 봉인!")
				boss["skill_t"] = 5.2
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
				boss["tell_t"] = 0.95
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
				boss["tell_t"] = 0.85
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
		if is_instance_valid(p.get("mesh")):
			p["mesh"].position = Vector3(float(p["x"]), float(p["y"]), float(p["z"]))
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
					if float(p["aoe"]) > 0.0:
						spawn_paper_vfx("vfx_explosion", Vector3(ppos.x, 0.72, ppos.z + 0.10), 1.85, 0.42, 1.42, 0.40, 1.4, 0.26)
						spawn_scorch_decal(Vector2(ppos.x, ppos.z), 1.65, Color(0.14, 0.09, 0.07, 0.54))
						spawn_ring_fx(Vector3(ppos.x, 0.32, ppos.z), Color(1.0, 0.52, 0.12, 0.92), 0.35, 3.0, 0.36, 0.15)
						spawn_particle_burst(ppos, 14, Color("#ff595e"), Color("#ffd93d"), 1.4, 3.2, 1.5, 3.4, 0.45)
						feedback_requested.emit("medium", ppos, "skill_aoe")
						for o in targets:
							if int(o["hp"]) > 0 and Vector2(float(o["x"]) - float(p["x"]), float(o["z"]) - float(p["z"])).length() <= float(p["aoe"]):
								_apply_damage_to_enemy(o, int(p["dmg"]), bool(p.get("crit", false)), true, p.get("attacker", {}), targets)
						rm = true
					else:
						_apply_damage_to_enemy(e, int(p["dmg"]), bool(p.get("crit", false)), false, p.get("attacker", {}), targets)
						if int(p["pierce"]) > 0:
							p["pierce"] = int(p["pierce"]) - 1
						else:
							rm = true
					break
		if rm:
			if is_instance_valid(p.get("mesh")):
				p["mesh"].queue_free()
			projectiles.remove_at(i)

func _spawn_projectile(x: float, y: float, z: float, tx: float, tz: float, dmg: int, pierce: int, aoe: float, is_crit: bool = false, attacker: Dictionary = {}) -> void:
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
	projectiles.append({
		"x": x, "y": y, "z": z, "is_enemy": false,
		"vx": cos(ang) * spd, "vz": sin(ang) * spd,
		"dmg": dmg, "pierce": pierce, "aoe": aoe, "crit": is_crit, "attacker": attacker, "mesh": p_node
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
		var h_frames: Array = u.get("idle_frames", [])
		if not h_frames.is_empty():
			spawn_death_collapse_fx(Vector2(float(u["x"]), float(u["z"])), h_frames[0] as Texture2D, float(u["node"].scale.x))
		spawn_particle_burst(pos, 10, Color("#f6efe2"), Color("#ff6b6b"), 1.0, 2.2, 1.4, 2.8, 0.45)
		u["node"].visible = false
