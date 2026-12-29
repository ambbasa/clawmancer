class_name BattlePrepPreview
extends RefCounted

## Pooled zero-alloc Prep-phase tactical preview overlay:
## - Single MultiMeshInstance3D (_beam_mm) for adjacency aura tethers, sniper sightlines, and dust-flanker leap arcs.
## - Single MultiMeshInstance3D (_marker_mm) for lone-blade isolation halos and predicted landing/sniper target rings.

const MAX_BEAMS := 64
const MAX_MARKERS := 24
const ARC_SEGMENTS := 8
var _hidden_xform: Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

var _beam_mm: MultiMeshInstance3D = null
var _marker_mm: MultiMeshInstance3D = null
var _aura_status_lbl: Label3D = null
var _active_beams: int = 0
var _active_markers: int = 0
var _highlight_synergy: String = ""


func attach(parent: Node3D) -> void:
	var bm := PlaneMesh.new()
	bm.size = Vector2(0.036, 1.0)
	var bmat: Material = null
	if ResourceLoader.exists("res://scripts/shaders/prep_tactical_beam.gdshader"):
		var bsm := ShaderMaterial.new()
		bsm.shader = load("res://scripts/shaders/prep_tactical_beam.gdshader")
		bmat = bsm
	else:
		var fb := StandardMaterial3D.new()
		fb.vertex_color_use_as_albedo = true
		fb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat = fb
	bm.material = bmat
	_beam_mm = MultiMeshInstance3D.new()
	_beam_mm.name = "PrepTacticalBeamsMM"
	_beam_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var bmm := MultiMesh.new()
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	bmm.use_colors = true
	bmm.mesh = bm
	bmm.instance_count = MAX_BEAMS
	for i in range(MAX_BEAMS):
		bmm.set_instance_transform(i, _hidden_xform)
		bmm.set_instance_color(i, Color.WHITE)
	_beam_mm.multimesh = bmm
	_beam_mm.visible = false
	parent.add_child(_beam_mm)

	var tm := PlaneMesh.new()
	tm.size = Vector2(0.68, 0.68)
	var mmat: Material = null
	if ResourceLoader.exists("res://scripts/shaders/prep_tactical_ring.gdshader"):
		var msm := ShaderMaterial.new()
		msm.shader = load("res://scripts/shaders/prep_tactical_ring.gdshader")
		mmat = msm
	else:
		var fm := StandardMaterial3D.new()
		fm.vertex_color_use_as_albedo = true
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mmat = fm
	tm.material = mmat
	_marker_mm = MultiMeshInstance3D.new()
	_marker_mm.name = "PrepTacticalMarkersMM"
	_marker_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mmm := MultiMesh.new()
	mmm.transform_format = MultiMesh.TRANSFORM_3D
	mmm.use_colors = true
	mmm.mesh = tm
	mmm.instance_count = MAX_MARKERS
	for j in range(MAX_MARKERS):
		mmm.set_instance_transform(j, _hidden_xform)
		mmm.set_instance_color(j, Color.WHITE)
	_marker_mm.multimesh = mmm
	_marker_mm.visible = false
	parent.add_child(_marker_mm)

	_aura_status_lbl = Label3D.new()
	_aura_status_lbl.name = "PrepAuraStatusLabel"
	_aura_status_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_aura_status_lbl.no_depth_test = true
	_aura_status_lbl.render_priority = 12
	_aura_status_lbl.font_size = 28
	_aura_status_lbl.pixel_size = 0.0058
	_aura_status_lbl.outline_size = 8
	_aura_status_lbl.outline_modulate = Color(0.06, 0.04, 0.03, 0.96)
	_aura_status_lbl.visible = false
	parent.add_child(_aura_status_lbl)


func hide_all() -> void:
	_active_beams = 0
	_active_markers = 0
	if _beam_mm != null and is_instance_valid(_beam_mm):
		_beam_mm.visible = false
	if _marker_mm != null and is_instance_valid(_marker_mm):
		_marker_mm.visible = false
	if _aura_status_lbl != null and is_instance_valid(_aura_status_lbl):
		_aura_status_lbl.visible = false


func get_active_beam_count() -> int:
	return _active_beams


func get_active_marker_count() -> int:
	return _active_markers


func set_synergy_highlight(syn_key: String) -> void:
	_highlight_synergy = syn_key


func get_synergy_highlight() -> String:
	return _highlight_synergy


func is_preview_visible() -> bool:
	return (_beam_mm != null and _beam_mm.visible) or (_marker_mm != null and _marker_mm.visible)


func _push_beam(p0: Vector3, p1: Vector3, col: Color, width_mult: float) -> void:
	if _beam_mm == null or _active_beams >= MAX_BEAMS:
		return
	var diff := p1 - p0
	var seg_len := diff.length()
	if seg_len < 0.04:
		return
	var dir := diff / seg_len
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.94 else Vector3.FORWARD
	var basis := Basis.looking_at(dir, up_ref)
	basis = basis.scaled(Vector3(width_mult, 1.0, seg_len))
	var mid := (p0 + p1) * 0.5
	var bmm := _beam_mm.multimesh
	bmm.set_instance_transform(_active_beams, Transform3D(basis, mid))
	bmm.set_instance_color(_active_beams, col)
	_active_beams += 1


func _push_marker(pos: Vector3, radius_scale: float, col: Color) -> void:
	if _marker_mm == null or _active_markers >= MAX_MARKERS:
		return
	var mmm := _marker_mm.multimesh
	mmm.set_instance_transform(_active_markers, Transform3D(Basis.from_scale(Vector3(radius_scale, 1.0, radius_scale)), Vector3(pos.x, 0.022, pos.z)))
	mmm.set_instance_color(_active_markers, col)
	_active_markers += 1


func update_preview(actors: Array[Dictionary], selected_uid: int, board_scale: float) -> void:
	if _beam_mm == null or _marker_mm == null:
		return
	_active_beams = 0
	_active_markers = 0

	var allies: Array[Dictionary] = []
	var enemies: Array[Dictionary] = []
	for a in actors:
		if not bool(a.get("alive", true)):
			continue
		var n: Node3D = a.get("node") as Node3D
		if not is_instance_valid(n):
			continue
		if bool(a.get("bench_preview", false)):
			if _highlight_synergy != "" and bool(a.get("ally", false)):
				var b_def: Dictionary = GameCatalog.UNITS.get(String(a.get("id", "")), {})
				if b_def.get("synergies", []).has(_highlight_synergy):
					var scol_b: Color = GameCatalog.SYNERGIES.get(_highlight_synergy, {}).get("color", Color("#fde047"))
					_push_marker(n.position, 1.32, Color(scol_b.r, scol_b.g, scol_b.b, 0.95))
			continue
		if bool(a.get("ally", false)):
			allies.append(a)
			if _highlight_synergy != "":
				var a_def: Dictionary = GameCatalog.UNITS.get(String(a.get("id", "")), {})
				if a_def.get("synergies", []).has(_highlight_synergy):
					var scol_a: Color = GameCatalog.SYNERGIES.get(_highlight_synergy, {}).get("color", Color("#fde047"))
					_push_marker(n.position, 1.36, Color(scol_a.r, scol_a.g, scol_a.b, 0.95))
		else:
			enemies.append(a)

	if _aura_status_lbl != null and is_instance_valid(_aura_status_lbl):
		_aura_status_lbl.visible = false

	var adj_rad := BattleCombatSkills.ADJ_DIST * board_scale
	for a in allies:
		var aid := String(a.get("id", ""))
		var udef: Dictionary = GameCatalog.UNITS.get(aid, {})
		var aura_id := String(udef.get("aura_id", ""))
		var pa := (a["node"] as Node3D).position
		var is_sel_a := (selected_uid >= 0 and int(a.get("roster_uid", -1)) == selected_uid)
		var neighbor_cnt := 0
		var linked_cnt := 0
		var front_occupied := false
		for b in allies:
			if b == a:
				continue
			var pb := (b["node"] as Node3D).position
			var d_ab := pa.distance_to(pb)
			if pb.x > pa.x + 0.35 and absf(pb.z - pa.z) < 0.70 * board_scale and d_ab <= adj_rad * 1.15:
				front_occupied = true
			if d_ab <= adj_rad:
				neighbor_cnt += 1
				var is_sel_b := (selected_uid >= 0 and int(b.get("roster_uid", -1)) == selected_uid)
				var hi := is_sel_a or is_sel_b
				var w_mult := 1.80 if hi else 0.90
				var alpha := 0.92 if hi else 0.44
				match aura_id:
					"back_guard":
						if pb.x < pa.x - 0.15:
							linked_cnt += 1
							_push_beam(pa + Vector3(0.0, 0.08, 0.0), pb + Vector3(0.0, 0.08, 0.0), Color(0.22, 0.82, 0.97, alpha), w_mult)
							if is_sel_a:
								_push_marker(pb, 0.92, Color(0.22, 0.82, 0.97, 0.78))
					"flank_armor":
						linked_cnt += 1
						_push_beam(pa + Vector3(0.0, 0.07, 0.0), pb + Vector3(0.0, 0.07, 0.0), Color(0.38, 0.72, 0.98, alpha), w_mult)
						if is_sel_a:
							_push_marker(pb, 0.92, Color(0.38, 0.72, 0.98, 0.78))
					"vanguard_haste":
						linked_cnt += 1
						_push_beam(pa + Vector3(0.0, 0.09, 0.0), pb + Vector3(0.0, 0.09, 0.0), Color(0.98, 0.82, 0.14, alpha), w_mult)
						if is_sel_a:
							_push_marker(pb, 0.92, Color(0.98, 0.82, 0.14, 0.78))
					"mana_spark":
						linked_cnt += 1
						_push_beam(pa + Vector3(0.0, 0.10, 0.0), pb + Vector3(0.0, 0.10, 0.0), Color(0.78, 0.56, 0.99, alpha), w_mult)
						if is_sel_a:
							_push_marker(pb, 0.92, Color(0.78, 0.56, 0.99, 0.78))
		if aura_id == "lone_blade":
			if neighbor_cnt == 0:
				_push_marker(pa, 1.18, Color(0.98, 0.44, 0.52, 0.88 if is_sel_a else 0.72))
			elif is_sel_a:
				_push_marker(pa, 1.10, Color(0.62, 0.64, 0.68, 0.62))
		elif aura_id == "snipe_clear":
			if not front_occupied:
				_push_marker(pa, 1.12, Color(0.20, 0.86, 0.58, 0.88 if is_sel_a else 0.58))
				_push_beam(pa + Vector3(0.0, 0.08, 0.0), pa + Vector3(0.85 * board_scale, 0.08, 0.0), Color(0.20, 0.86, 0.58, 0.84 if is_sel_a else 0.42), 1.45 if is_sel_a else 0.85)
			elif is_sel_a:
				_push_marker(pa, 1.06, Color(0.62, 0.64, 0.68, 0.62))

		if is_sel_a and _aura_status_lbl != null and is_instance_valid(_aura_status_lbl) and aura_id != "":
			var st_txt := ""
			var st_col := Color("#34d399")
			match aura_id:
				"snipe_clear":
					if not front_occupied:
						st_txt = "★ 전방 확보! 공격 +18%"
					else:
						st_txt = "◆ 전방 막힘 (비우면 +18%)"
						st_col = Color("#cbd5e1")
				"lone_blade":
					if neighbor_cnt == 0:
						st_txt = "★ 고립 활성! 치명 +30%"
						st_col = Color("#fda4af")
					else:
						st_txt = "◆ 인접 아군 있음 (고립 시 +30%)"
						st_col = Color("#cbd5e1")
				"back_guard":
					if linked_cnt > 0:
						st_txt = "★ 후방 수호 (%d명 · 피해 35%% 흡수)" % linked_cnt
						st_col = Color("#38bdf8")
					else:
						st_txt = "◆ 후방 1칸 비어있음"
						st_col = Color("#cbd5e1")
				"flank_armor":
					if linked_cnt > 0:
						st_txt = "★ 방진 오라 (%d명 · 피해 -14%%)" % linked_cnt
						st_col = Color("#60a5fa")
					else:
						st_txt = "◆ 인접 아군 없음 (피해 -14%)"
						st_col = Color("#cbd5e1")
				"vanguard_haste":
					if linked_cnt > 0:
						st_txt = "★ 돌격 가속 (%d명 · 공속 +14%%)" % linked_cnt
						st_col = Color("#fde047")
					else:
						st_txt = "◆ 인접 아군 없음 (공속 +14%)"
						st_col = Color("#cbd5e1")
				"mana_spark":
					if linked_cnt > 0:
						st_txt = "★ 마력 공명 (%d명 · 스킬 시 마나+6)" % linked_cnt
						st_col = Color("#c084fc")
					else:
						st_txt = "◆ 인접 아군 없음 (마나 +6)"
						st_col = Color("#cbd5e1")
			if st_txt != "":
				_aura_status_lbl.text = st_txt
				_aura_status_lbl.modulate = st_col
				_aura_status_lbl.position = pa + Vector3(0.0, 1.52, 0.0)
				_aura_status_lbl.visible = true

	if not allies.is_empty():
		for e in enemies:
			var eid := String(e.get("id", ""))
			var edef: Dictionary = GameCatalog.ENEMIES.get(eid, {})
			var trule := String(edef.get("target_rule", "nearest"))
			var pe := (e["node"] as Node3D).position
			if trule == "backline_jump" or trule == "farthest":
				var farthest: Dictionary = {}
				var best_d := -1.0
				for al in allies:
					var pa2 := (al["node"] as Node3D).position
					var d := pe.distance_to(pa2)
					if d > best_d:
						best_d = d
						farthest = al
				if farthest.is_empty():
					continue
				var pt := (farthest["node"] as Node3D).position
				if trule == "backline_jump":
					var prev := pe + Vector3(0.0, 0.22, 0.0)
					var dest := Vector3(clampf(pt.x - 0.58, -1.80, 1.80), 0.10, clampf(pt.z, -1.20, 1.20))
					for si in range(1, ARC_SEGMENTS + 1):
						var u := float(si) / float(ARC_SEGMENTS)
						var cur := prev if si == 0 else pe.lerp(dest, u)
						cur.y = 0.14 + sin(u * PI) * 0.72
						_push_beam(prev, cur, Color(0.92, 0.28, 0.36, 0.56), 0.95)
						prev = cur
					_push_marker(dest, 1.05, Color(0.92, 0.28, 0.36, 0.72))
				else:
					_push_beam(pe + Vector3(0.0, 0.34, 0.0), pt + Vector3(0.0, 0.34, 0.0), Color(0.94, 0.58, 0.24, 0.46), 0.85)
					_push_marker(pt, 0.95, Color(0.98, 0.57, 0.24, 0.64))
			elif trule == "cluster":
				var best_c: Dictionary = {}
				var best_cnt := -1
				for al_c in allies:
					var pc := (al_c["node"] as Node3D).position
					var cnt := 0
					for al_c2 in allies:
						if pc.distance_to((al_c2["node"] as Node3D).position) <= 1.85:
							cnt += 1
					if cnt > best_cnt:
						best_cnt = cnt
						best_c = al_c
				if not best_c.is_empty():
					var ptc := (best_c["node"] as Node3D).position
					_push_beam(pe + Vector3(0.0, 0.40, 0.0), ptc + Vector3(0.0, 0.24, 0.0), Color(0.98, 0.52, 0.14, 0.52), 1.05)
					_push_marker(ptc, 1.38, Color(0.98, 0.45, 0.09, 0.62))
			else:
				var nearest: Dictionary = {}
				var best_nd := 9999.0
				for al_n in allies:
					var pn := (al_n["node"] as Node3D).position
					var dn := pe.distance_to(pn)
					if dn < best_nd:
						best_nd = dn
						nearest = al_n
				if not nearest.is_empty():
					var ptn := (nearest["node"] as Node3D).position
					var targets_sel := (selected_uid >= 0 and int(nearest.get("roster_uid", -1)) == selected_uid)
					_push_beam(pe + Vector3(0.0, 0.28, 0.0), ptn + Vector3(0.0, 0.28, 0.0), Color(0.95, 0.25, 0.25, 0.84 if targets_sel else 0.36), 1.55 if targets_sel else 0.72)
					if targets_sel:
						_push_marker(ptn, 0.96, Color(0.95, 0.25, 0.25, 0.72))

	var bmm := _beam_mm.multimesh
	for i in range(_active_beams, MAX_BEAMS):
		bmm.set_instance_transform(i, _hidden_xform)
	var mmm := _marker_mm.multimesh
	for j in range(_active_markers, MAX_MARKERS):
		mmm.set_instance_transform(j, _hidden_xform)
	_beam_mm.visible = (_active_beams > 0)
	_marker_mm.visible = (_active_markers > 0)
