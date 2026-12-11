class_name BattleBoard
extends Node2D

signal shop_damaged(amount: int)
signal coins_earned(amount: int)
signal boss_emergency_claw()
signal wave_cleared(is_final_boss: bool)
signal caption_requested(msg: String)
signal feedback_requested(tier: String, pos: Vector3, sfx_tag: String)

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

var _active_collapses: Array[Dictionary] = []
var _overlay_node: Node2D
var _drop_preview_active := false
var _drop_preview_xz := Vector2.ZERO
var _merge_preview_active := false
var _merge_preview_xz := Vector2.ZERO
var _tiles_highlighted := false
var _tell_active := false
var _tell_pos := Vector2.ZERO
var _tell_t := 0.0
var _lane_tell_active := false
var _lane_tell_z := 0.0

var units_root: Node2D
var enemies_root: Node2D
var fx_root: Node2D
var terrain_root: Node2D
var telegraph_root: Node2D

var terrain_features: Array[Dictionary] = []
var _telegraph_arrows: Array[Dictionary] = []
var _telegraph_t := 0.0
var _wave_spd_mult := 1.0
var _wave_dmg_mult := 1.0
var _meta_dps_mult := 1.0
var _meta_aspd_mult := 1.0
var current_subphase := 1
var breaches_this_wave := 0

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

func _ready() -> void:
	if ResourceLoader.exists("res://fonts/Galmuri11.ttf"):
		_pixel_font = load("res://fonts/Galmuri11.ttf")

	_overlay_node = Node2D.new()
	_overlay_node.z_index = 20
	_overlay_node.draw.connect(_draw_board_overlay)
	add_child(_overlay_node)

	terrain_root = Node2D.new()
	terrain_root.z_index = 22
	add_child(terrain_root)

	telegraph_root = Node2D.new()
	telegraph_root.z_index = 26
	add_child(telegraph_root)

	units_root = Node2D.new()
	units_root.z_index = 35
	units_root.y_sort_enabled = true
	add_child(units_root)

	enemies_root = Node2D.new()
	enemies_root.z_index = 36
	enemies_root.y_sort_enabled = true
	add_child(enemies_root)

	fx_root = Node2D.new()
	fx_root.z_index = 48
	add_child(fx_root)

	vfx_pool = BattleVfxPool.new()
	add_child(vfx_pool)

func set_drop_preview(active: bool, world_xz: Vector2 = Vector2.ZERO) -> void:
	_drop_preview_active = active
	_drop_preview_xz = world_xz
	if _overlay_node:
		_overlay_node.queue_redraw()

func set_merge_preview(vis: bool, pos_xz: Vector2 = Vector2.ZERO) -> void:
	_merge_preview_active = vis
	_merge_preview_xz = pos_xz
	if _overlay_node:
		_overlay_node.queue_redraw()

func highlight_tiles(active: bool) -> void:
	_tiles_highlighted = active
	if _overlay_node:
		_overlay_node.queue_redraw()

func apply_mood(_preset: Dictionary) -> void:
	pass

func clamp_arena_pos(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x, ARENA_MIN_X, ARENA_MAX_X), clampf(pos.y, ARENA_MIN_Z, ARENA_MAX_Z))

func clamp_battle_pos(pos: Vector2) -> Vector2:
	return Vector2(clampf(pos.x, MAT_MIN_X + 0.35, MAT_MAX_X - 0.35), clampf(pos.y, MAT_MIN_Z + 0.35, MAT_MAX_Z - 0.35))

func _draw_board_overlay() -> void:
	if _tiles_highlighted:
		# Soft warm highlight over left player deployment half (cols 0..4)
		var p0 := Stage2D.board_to_screen(Vector2(ARENA_MIN_X - 0.15, ARENA_MIN_Z - 0.15))
		var p1 := Stage2D.board_to_screen(Vector2(ARENA_MAX_X + 0.15, ARENA_MIN_Z - 0.15))
		var p2 := Stage2D.board_to_screen(Vector2(ARENA_MAX_X + 0.15, ARENA_MAX_Z + 0.15))
		var p3 := Stage2D.board_to_screen(Vector2(ARENA_MIN_X - 0.15, ARENA_MAX_Z + 0.15))
		var poly := PackedVector2Array([p0, p1, p2, p3])
		_overlay_node.draw_colored_polygon(poly, Color(0.98, 0.86, 0.42, 0.14))
		_overlay_node.draw_polyline(PackedVector2Array([p0, p1, p2, p3, p0]), Color(0.95, 0.72, 0.20, 0.55), 2.5, true)

	if _drop_preview_active:
		var scr := Stage2D.board_to_screen(_drop_preview_xz)
		var dsc := Stage2D.depth_scale(_drop_preview_xz)
		_overlay_node.draw_arc(scr, 28.0 * dsc, 0.0, TAU, 28, Color("#4ade80"), 3.0, true)
		_overlay_node.draw_circle(scr, 6.0 * dsc, Color(0.29, 0.87, 0.50, 0.45))

	if _merge_preview_active:
		var scr := Stage2D.board_to_screen(_merge_preview_xz)
		var dsc := Stage2D.depth_scale(_merge_preview_xz)
		_overlay_node.draw_arc(scr, 34.0 * dsc, 0.0, TAU, 28, Color("#fbbf24"), 4.0, true)
		_overlay_node.draw_arc(scr, 24.0 * dsc, 0.0, TAU, 24, Color("#fef08a"), 2.0, true)

	if _lane_tell_active:
		var a := Stage2D.board_to_screen(Vector2(MAT_MIN_X + 0.2, _lane_tell_z - 0.7))
		var b := Stage2D.board_to_screen(Vector2(MAT_MAX_X - 0.2, _lane_tell_z - 0.7))
		var c := Stage2D.board_to_screen(Vector2(MAT_MAX_X - 0.2, _lane_tell_z + 0.7))
		var d := Stage2D.board_to_screen(Vector2(MAT_MIN_X + 0.2, _lane_tell_z + 0.7))
		_overlay_node.draw_colored_polygon(PackedVector2Array([a, b, c, d]), Color(0.95, 0.22, 0.18, 0.22))

	if _tell_active:
		var scr := Stage2D.board_to_screen(_tell_pos)
		var pulse := 1.0 + sin(_tell_t * 14.0) * 0.14
		_overlay_node.draw_arc(scr, 44.0 * pulse, 0.0, TAU, 28, Color(0.96, 0.25, 0.20, 0.85), 3.5, true)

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

	var col := Color(0.95, 0.28, 0.25, 0.92) if bool(wdef.get("judgement", false)) or bool(wdef.get("boss", false)) else Color(0.96, 0.58, 0.18, 0.92)
	for lane_idx in lanes:
		var li: int = clampi(int(lane_idx), 0, 2)
		var lz: float = LANE_ZS[li]
		var base_scr := Stage2D.board_to_screen(Vector2(9.85, lz))
		var marker := Node2D.new()
		marker.position = base_scr

		var arrow := Polygon2D.new()
		arrow.polygon = PackedVector2Array([
			Vector2(-24, 0), Vector2(-4, -12), Vector2(-4, -5), Vector2(18, -5),
			Vector2(18, 5), Vector2(-4, 5), Vector2(-4, 12)
		])
		arrow.color = col
		marker.add_child(arrow)

		var lbl := Label.new()
		lbl.text = "◀ %s 진입\n%s" % [lane_names[li], summary]
		if _pixel_font:
			lbl.add_theme_font_override("font", _pixel_font)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#fff6dc"))
		lbl.add_theme_color_override("font_outline_color", Color("#241913"))
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.position = Vector2(-58, -36)
		marker.add_child(lbl)

		telegraph_root.add_child(marker)
		_telegraph_arrows.append({"node": marker, "base_pos": base_scr})

func _setup_wave_terrain(wave_num: int) -> void:
	for c in terrain_root.get_children():
		c.queue_free()
	terrain_features.clear()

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
		var scr := Stage2D.board_to_screen(Vector2(fx, fz))
		var dsc := Stage2D.depth_scale(Vector2(fx, fz))

		var root := Node2D.new()
		root.position = scr

		if kind == "glue":
			var rx := float(feat["r"]) * 44.0 * dsc
			var ry := rx * 0.58
			var p := Polygon2D.new()
			p.polygon = _ellipse_poly(rx, ry, 22)
			p.color = Color(0.96, 0.82, 0.22, 0.36)
			root.add_child(p)
			var ring := Line2D.new()
			ring.points = _ellipse_poly(rx, ry, 22)
			ring.closed = true
			ring.width = 2.5
			ring.default_color = Color("#b45309")
			root.add_child(ring)
			_add_terrain_label(root, "딱풀 -42%", Color("#451a03"), Color("#fef3c7"))
		elif kind == "magnet":
			var rx := float(feat["r"]) * 44.0 * dsc
			var ry := rx * 0.58
			var p := Polygon2D.new()
			p.polygon = _ellipse_poly(rx, ry, 22)
			p.color = Color(0.35, 0.78, 0.96, 0.34)
			root.add_child(p)
			var ring := Line2D.new()
			ring.points = _ellipse_poly(rx, ry, 22)
			ring.closed = true
			ring.width = 2.5
			ring.default_color = Color("#0369a1")
			root.add_child(ring)
			_add_terrain_label(root, "자석 공속+25%", Color("#0c4a6e"), Color("#e0f2fe"))
		elif kind == "barricade":
			var bw := 28.0 * dsc
			var bh := 44.0 * dsc
			var box := Polygon2D.new()
			box.polygon = PackedVector2Array([
				Vector2(-bw * 0.5, -bh * 0.5), Vector2(bw * 0.5, -bh * 0.5),
				Vector2(bw * 0.5, bh * 0.5), Vector2(-bw * 0.5, bh * 0.5)
			])
			box.color = Color("#b46a3c")
			root.add_child(box)
			_add_terrain_label(root, "바리케이드", Color("#fff7ed"), Color("#29160a"))

		terrain_root.add_child(root)
		terrain_features.append(feat)

func _add_terrain_label(parent: Node2D, txt: String, col: Color, out_col: Color) -> void:
	var lbl := Label.new()
	lbl.text = txt
	if _pixel_font:
		lbl.add_theme_font_override("font", _pixel_font)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", out_col)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(-42, -10)
	parent.add_child(lbl)

func get_dps_report() -> Array[Dictionary]:
	var rep: Array[Dictionary] = []
	var elapsed := maxf(1.0, battle_timer)
	for u in board_units:
		var ud: Dictionary = GameData.get_unit(str(u["id"]))
		var dealt := int(u.get("dmg_dealt", 0))
		rep.append({
			"uid": int(u["uid"]),
			"name": str(ud.get("name", u["id"])),
			"star": int(u["star"]),
			"dmg": dealt,
			"dps": float(dealt) / elapsed,
		})
	rep.sort_custom(func(a, b): return int(a["dmg"]) > int(b["dmg"]))
	return rep

func find_unit_near(pos_xz: Vector2, radius: float = 0.65, exclude_uid: int = -1) -> Dictionary:
	var best: Dictionary = {}
	var best_d := radius
	for u in board_units:
		if int(u["uid"]) == exclude_uid:
			continue
		var ux := float(u.get("x", u.get("home_x", 0.0)))
		var uz := float(u.get("z", u.get("home_z", 0.0)))
		var d := Vector2(ux, uz).distance_to(pos_xz)
		if d < best_d:
			best_d = d
			best = u
	return best

func resolve_unit_separation(moved_u: Dictionary) -> void:
	var mx := float(moved_u.get("home_x", moved_u.get("x", 2.0)))
	var mz := float(moved_u.get("home_z", moved_u.get("z", 0.0)))
	for _iter in range(5):
		for other in board_units:
			if int(other["uid"]) == int(moved_u["uid"]):
				continue
			var ox := float(other.get("home_x", other.get("x", 2.0)))
			var oz := float(other.get("home_z", other.get("z", 0.0)))
			var diff := Vector2(mx - ox, mz - oz)
			var dist := diff.length()
			if dist < UNIT_SEP_DIST:
				var dir := diff.normalized() if dist > 0.001 else Vector2(0.0, 1.0)
				mx += dir.x * (UNIT_SEP_DIST - dist) * 0.6
				mz += dir.y * (UNIT_SEP_DIST - dist) * 0.6
		var cl := clamp_arena_pos(Vector2(mx, mz))
		mx = cl.x; mz = cl.y
	moved_u["x"] = mx; moved_u["z"] = mz
	moved_u["home_x"] = mx; moved_u["home_z"] = mz

func _reset_pools() -> void:
	if vfx_pool:
		vfx_pool.reset()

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
	var p3 := Vector3(pos_xz.x, 0.55, pos_xz.y)
	spawn_ring_fx(p3, Color("#fbbf24"), 0.3, 1.5, 0.32)
	spawn_particle_burst(p3, 12, Color("#fef08a"), Color("#f97316"), 1.2, 2.5, 1.4, 2.8, 0.42)

func spawn_unfold_sacrifice_fx(from_xz: Vector2, to_xz: Vector2, _unit_id: String, _star: int, paper_hex: String) -> void:
	var col := Color(paper_hex) if paper_hex.begins_with("#") else Color("#f59e0b")
	spawn_particle_burst(Vector3(from_xz.x, 0.45, from_xz.y), 10, col, Color("#fffbeb"), 1.0, 2.2, 1.2, 2.4, 0.38)
	spawn_ring_fx(Vector3(to_xz.x, 0.45, to_xz.y), col, 0.35, 1.8, 0.35)

func pick_random_open_spot() -> Vector2:
	for _try in range(24):
		var cand := Vector2(randf_range(ARENA_MIN_X + 0.3, ARENA_MAX_X - 0.5), randf_range(ARENA_MIN_Z + 0.4, ARENA_MAX_Z - 0.4))
		if find_unit_near(cand, 0.75).is_empty():
			return cand
	return Vector2(2.4, 0.0)

func spawn_chute_unbox_origami_fx(_unit_id: String, _rarity: String, _chute_world_xz: Vector2, target_xz: Vector2 = Vector2(-99.0, 0.0), on_land: Callable = Callable()) -> void:
	if target_xz.x > -50.0:
		spawn_unbox_burst_at(target_xz)
	if on_land.is_valid():
		on_land.call()

func spawn_merge_effect_at(pos_xz: Vector2, star: int, unit_name: String) -> void:
	var p3 := Vector3(pos_xz.x, 0.6, pos_xz.y)
	var col := Color("#f59e0b") if star >= 3 else Color("#38bdf8")
	spawn_ring_fx(p3, col, 0.35, 2.2, 0.42)
	spawn_particle_burst(p3, 18, col, Color("#fef9c3"), 1.6, 3.2, 1.8, 3.4, 0.52)
	spawn_damage_popup(p3, "%s ★%d 덧접기!" % [unit_name, star], col, true)

func create_standee_node(tex: Texture2D, scale_val: float = 1.0, star_tier: int = 1, _unit_id: String = "", _tier3_id: String = "", _fold_ratio: float = 0.0, _fold_patches: Array = []) -> Node2D:
	var root := Node2D.new()

	# Soft elliptical cardstock contact shadow
	var sh := Polygon2D.new()
	sh.name = "Shadow"
	sh.polygon = _ellipse_poly(22.0 * scale_val, 10.0 * scale_val, 16)
	sh.color = Color(0.14, 0.09, 0.05, 0.36)
	sh.position = Vector2(0.0, 4.0)
	root.add_child(sh)

	# Visual pivot (feet at y=0)
	var body := Node2D.new()
	body.name = "Body"
	root.add_child(body)

	var target_h := 66.0 * scale_val
	var sc := target_h / maxf(16.0, float(tex.get_height()) if tex else 64.0)

	# Warm cardstock sticker backing (papercraft cut edge!)
	var back := Sprite2D.new()
	back.name = "PaperBack"
	back.texture = tex
	back.centered = true
	back.offset = Vector2(0.0, -float(tex.get_height()) * 0.46 if tex else -32.0)
	back.scale = Vector2(sc * 1.08, sc * 1.08)
	back.modulate = Color(0.98, 0.95, 0.88, 0.92)
	body.add_child(back)

	# Main crisp sprite
	var spr := Sprite2D.new()
	spr.name = "Sprite"
	spr.texture = tex
	spr.centered = true
	spr.offset = Vector2(0.0, -float(tex.get_height()) * 0.46 if tex else -32.0)
	spr.scale = Vector2(sc, sc)
	body.add_child(spr)

	# Compact HP bar & star badge above head
	var hp_bg := ColorRect.new()
	hp_bg.name = "HpBg"
	hp_bg.color = Color(0.14, 0.10, 0.07, 0.85)
	hp_bg.size = Vector2(40.0, 5.0)
	hp_bg.position = Vector2(-20.0, -target_h - 10.0)
	body.add_child(hp_bg)

	var hp_fill := ColorRect.new()
	hp_fill.name = "HpFill"
	hp_fill.color = Color("#4ade80")
	hp_fill.size = Vector2(38.0, 3.0)
	hp_fill.position = Vector2(1.0, 1.0)
	hp_bg.add_child(hp_fill)

	if star_tier >= 2:
		var st := Label.new()
		st.name = "StarLbl"
		st.text = "★★★" if star_tier >= 3 else "★★"
		if _pixel_font:
			st.add_theme_font_override("font", _pixel_font)
		st.add_theme_font_size_override("font_size", 10)
		st.add_theme_color_override("font_color", Color("#fbbf24") if star_tier >= 3 else Color("#fde047"))
		st.add_theme_color_override("font_outline_color", Color("#241913"))
		st.add_theme_constant_override("outline_size", 3)
		st.position = Vector2(-16.0, -target_h - 24.0)
		body.add_child(st)

	return root

func _init_anim_fields(ent: Dictionary, idle_frames: Array[Texture2D], atk_frames: Array[Texture2D]) -> void:
	ent["idle_frames"] = idle_frames
	ent["atk_frames"] = atk_frames
	ent["anim_t"] = randf() * 3.0
	ent["atk_anim_t"] = 0.0
	ent["hit_flash_t"] = 0.0
	ent["lunge_off"] = Vector2.ZERO
	ent["squash"] = Vector2.ONE
	ent["hop_y"] = 0.0

func _trigger_attack_anim(ent: Dictionary, _lunge_scale: Vector3 = Vector3(1.22, 0.82, 1.0)) -> void:
	ent["atk_anim_t"] = 0.24
	ent["squash"] = Vector2(1.20, 0.84)

func _trigger_attack_lunge(ent: Dictionary, tx: float, tz: float, amt: float = 0.36) -> void:
	var dir := Vector2(tx - float(ent.get("x", 0.0)), tz - float(ent.get("z", 0.0)))
	if dir.length() > 0.01:
		ent["lunge_off"] = dir.normalized() * (amt * 32.0)

func _trigger_skill_anim(ent: Dictionary) -> void:
	ent["atk_anim_t"] = 0.36
	ent["squash"] = Vector2(1.32, 0.76)

func _trigger_hit_react(ent: Dictionary, kb_dir: float) -> void:
	ent["hit_flash_t"] = 0.14
	ent["squash"] = Vector2(0.84, 1.18)
	ent["lunge_off"] = Vector2(kb_dir * 10.0, 0.0)

func spawn_death_collapse_fx(pos_xz: Vector2, tex: Texture2D, scale_val: float = 0.95) -> void:
	var node := create_standee_node(tex, scale_val, 1)
	node.position = Stage2D.board_to_screen(pos_xz)
	fx_root.add_child(node)
	_active_collapses.append({"root": node, "life": 0.32, "max_life": 0.32})

func _update_entity_visual(ent: Dictionary, real_dt: float, base_x: float, base_z: float) -> void:
	var node: Node2D = ent.get("node")
	if node == null or not is_instance_valid(node):
		return
	var scr := Stage2D.board_to_screen(Vector2(base_x, base_z))
	var dsc := Stage2D.depth_scale(Vector2(base_x, base_z))
	var lunge: Vector2 = ent.get("lunge_off", Vector2.ZERO)
	lunge = lunge.lerp(Vector2.ZERO, minf(1.0, real_dt * 12.0))
	ent["lunge_off"] = lunge

	var hop := float(ent.get("hop_y", 0.0)) * 32.0
	node.position = scr + lunge + Vector2(0.0, -hop)
	node.scale = Vector2(dsc, dsc)

	var body: Node2D = node.get_node_or_null("Body")
	if body:
		var sq: Vector2 = ent.get("squash", Vector2.ONE)
		sq = sq.lerp(Vector2.ONE, minf(1.0, real_dt * 11.0))
		ent["squash"] = sq
		var bob := sin(float(ent.get("anim_t", 0.0)) * 4.5) * 2.2
		body.position.y = bob
		body.scale = sq

		# Frame swap (attack vs idle)
		ent["anim_t"] = float(ent.get("anim_t", 0.0)) + real_dt
		var atk_t := maxf(0.0, float(ent.get("atk_anim_t", 0.0)) - real_dt)
		ent["atk_anim_t"] = atk_t
		var frames: Array = ent.get("atk_frames", []) if atk_t > 0.0 else ent.get("idle_frames", [])
		if frames.size() > 0:
			var fi := int(floor(float(ent["anim_t"]) * 6.0)) % frames.size()
			var spr: Sprite2D = body.get_node_or_null("Sprite")
			var back: Sprite2D = body.get_node_or_null("PaperBack")
			if spr:
				spr.texture = frames[fi]
				var hf := maxf(0.0, float(ent.get("hit_flash_t", 0.0)) - real_dt)
				ent["hit_flash_t"] = hf
				spr.modulate = Color(1.6, 0.75, 0.75, 1.0) if hf > 0.0 else Color.WHITE
			if back:
				back.texture = frames[fi]

		# Update HP bar
		var hp_bg: ColorRect = body.get_node_or_null("HpBg")
		if hp_bg:
			var hp := float(ent.get("hp", 100))
			var mhp := maxf(1.0, float(ent.get("max_hp", 100)))
			var ratio := clampf(hp / mhp, 0.0, 1.0)
			hp_bg.visible = wave_active or ratio < 0.99
			var fill: ColorRect = hp_bg.get_node_or_null("HpFill")
			if fill:
				fill.size.x = 38.0 * ratio
				fill.color = Color("#ef4444") if ent.get("is_enemy", false) else (Color("#4ade80") if ratio > 0.45 else Color("#fbbf24"))

func rebuild_unit_meshes() -> void:
	var alive_nodes: Dictionary = {}
	for u: Dictionary in board_units:
		var nd: Node2D = u.get("node")
		var t3_id := str(u.get("tier3_id", ""))
		var key := "%s_%d_%s" % [str(u["id"]), int(u["star"]), t3_id]
		if is_instance_valid(nd) and str(u.get("_mesh_key", "")) == key:
			alive_nodes[nd.get_instance_id()] = true
			continue
		if is_instance_valid(nd):
			nd.queue_free()
		var sc := 1.18 if int(u["star"]) == 3 else (1.04 if int(u["star"]) == 2 else 0.92)
		var idle_f := PixelHeroArt.get_unit_anim_frames(str(u["id"]), int(u["star"]), "idle")
		var atk_f := PixelHeroArt.get_unit_anim_frames(str(u["id"]), int(u["star"]), "attack")
		var node := create_standee_node(idle_f[0], sc, int(u["star"]), str(u["id"]), t3_id)
		var hx := float(u.get("home_x", u.get("x", 2.0)))
		var hz := float(u.get("home_z", u.get("z", 0.0)))
		u["x"] = hx; u["z"] = hz
		u["home_x"] = hx; u["home_z"] = hz
		node.position = Stage2D.board_to_screen(Vector2(hx, hz))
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

static func _ellipse_poly(rx: float, ry: float, segs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func start_wave(wave_num: int, syn_counts: Dictionary, meta_bonuses: Dictionary = {}) -> void:
	current_wave = wave_num
	enemies.clear()
	boss = {}
	projectiles.clear()
	sudden_death = false
	wave_active = true
	_drop_preview_active = false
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
	_lane_tell_active = false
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
		var bnode := create_standee_node(b_idle[0], 1.75 if is_roller else 1.55, 1, "boss:" + b_id)
		bnode.position = Stage2D.board_to_screen(Vector2(9.85, 0.0))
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
		var node: Node2D = u.get("node")
		if is_instance_valid(node):
			u["pop_angle"] = lerpf(float(u["pop_angle"]), 0.0, clampf(11.0 * real_dt, 0.0, 1.0))
			_update_entity_visual(u, real_dt, float(u["x"]), float(u["z"]))

	for e in enemies:
		_update_entity_visual(e, real_dt, float(e["x"]), float(e["z"]))

	if not boss.is_empty() and int(boss["hp"]) > 0:
		_update_entity_visual(boss, real_dt, float(boss["x"]), float(boss["z"]))

	vfx_pool.step(real_dt)

	for ci in range(_active_collapses.size() - 1, -1, -1):
		var cd: Dictionary = _active_collapses[ci]
		cd["life"] = float(cd["life"]) - real_dt
		var cr: Node2D = cd["root"]
		if is_instance_valid(cr):
			var p := clampf(1.0 - float(cd["life"]) / float(cd["max_life"]), 0.0, 1.0)
			cr.scale.y = lerpf(1.0, 0.15, p)
			cr.modulate.a = 1.0 - p
		if float(cd["life"]) <= 0.0:
			if is_instance_valid(cr):
				cr.queue_free()
			_active_collapses.remove_at(ci)

	if not _telegraph_arrows.is_empty():
		_telegraph_t += real_dt
		var bob := sin(_telegraph_t * 4.5) * 8.0
		for item in _telegraph_arrows:
			var m: Node2D = item["node"]
			if is_instance_valid(m):
				m.visible = not wave_active
				m.position = (item["base_pos"] as Vector2) + Vector2(bob, 0.0)

	if _tell_active:
		_tell_t += real_dt
	_overlay_node.queue_redraw()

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
		_tell_active = false
		var bpos := Vector3(float(boss["x"]), 0.65, float(boss["z"]))
		spawn_particle_burst(bpos, 32, Color("#ffd93d"), Color("#ff4757"), 1.8, 4.5, 2.4, 5.0, 0.90)
		spawn_ring_fx(Vector3(bpos.x, 0.34, bpos.z), Color(1.0, 0.85, 0.25, 0.95), 0.5, 3.8, 0.60, 0.2)
		feedback_requested.emit("large", bpos, "merge3")
		if is_instance_valid(boss.get("node")):
			boss["node"].visible = false

	if spawn_queue.is_empty() and enemies.is_empty() and boss_dead:
		wave_active = false
		_tell_active = false
		_lane_tell_active = false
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
	var enode := create_standee_node(e_idle[0], 1.32 if is_elite else 0.90, 1, "enemy:" + str(nxt["type"]))
	enode.position = Stage2D.board_to_screen(Vector2(spawn_x, ez))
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
				u["node"].scale.y = 0.72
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
				u["node"].rotation = -0.18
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
		_tell_active = false
		_lane_tell_active = false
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
			_tell_active = false
			_lane_tell_active = false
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
				_lane_tell_z = best_lz
				_lane_tell_active = true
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
				_tell_pos = Vector2(tpos.x, tpos.z)
				_tell_active = true
				spawn_damage_popup(tpos, "[!] 후열 도장 예고!", Color("#ffd93d"), false)
				feedback_requested.emit("small", tpos, "tell")
	return false

func _step_projectiles(dt: float, alive: Array[Dictionary], targets: Array[Dictionary]) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["x"] = float(p["x"]) + float(p["vx"]) * dt
		p["z"] = float(p["z"]) + float(p["vz"]) * dt
		if is_instance_valid(p.get("mesh")):
			p["mesh"].position = Stage2D.board_to_screen(Vector2(float(p["x"]), float(p["z"])), float(p["y"]))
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
	var p_node: Node2D
	if p_tex != null:
		var sp := Sprite2D.new()
		sp.texture = p_tex
		var target_px := 34.0 if aoe > 0.0 else (26.0 if pierce > 0 else 28.0)
		var sc := target_px / maxf(16.0, float(p_tex.get_height()))
		sp.scale = Vector2(sc, sc)
		sp.rotation = ang
		p_node = sp
	else:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(10, 0), Vector2(-7, -5), Vector2(-4, 0), Vector2(-7, 5)])
		poly.color = Color("#ff6b35") if aoe > 0.0 else (Color("#60a5fa") if pierce > 0 else Color("#fff4dc"))
		poly.rotation = ang
		p_node = poly
	p_node.position = Stage2D.board_to_screen(Vector2(x, z), y)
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
	var p_node: Node2D
	if p_tex != null:
		var sp := Sprite2D.new()
		sp.texture = p_tex
		var sc := 22.0 / maxf(16.0, float(p_tex.get_height()))
		sp.scale = Vector2(sc, sc)
		sp.rotation = ang
		p_node = sp
	else:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(7, 0), Vector2(-6, -4), Vector2(-6, 4)])
		poly.color = Color("#ef4444")
		poly.rotation = ang
		p_node = poly
	p_node.position = Stage2D.board_to_screen(Vector2(x, z), y)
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
