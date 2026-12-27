class_name BattlePrepPreview
extends RefCounted

## Pooled zero-alloc Prep-phase tactical preview overlay:
## - Single MultiMeshInstance3D (_beam_mm) for adjacency aura tethers, sniper sightlines, and dust-flanker leap arcs.
## - Single MultiMeshInstance3D (_marker_mm) for lone-blade isolation halos and predicted landing/sniper target rings.

const MAX_BEAMS := 40
const MAX_MARKERS := 8
const ARC_SEGMENTS := 8
var _hidden_xform: Transform3D = Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

var _beam_mm: MultiMeshInstance3D = null
var _marker_mm: MultiMeshInstance3D = null
var _active_beams: int = 0
var _active_markers: int = 0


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


func hide_all() -> void:
	_active_beams = 0
	_active_markers = 0
	if _beam_mm != null and is_instance_valid(_beam_mm):
		_beam_mm.visible = false
	if _marker_mm != null and is_instance_valid(_marker_mm):
		_marker_mm.visible = false


func get_active_beam_count() -> int:
	return _active_beams


func get_active_marker_count() -> int:
	return _active_markers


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
		if not bool(a.get("alive", true)) or bool(a.get("bench_preview", false)):
			continue
		var n: Node3D = a.get("node") as Node3D
		if not is_instance_valid(n):
			continue
		if bool(a.get("ally", false)):
			allies.append(a)
		else:
			enemies.append(a)

	var adj_rad := BattleCombatSkills.ADJ_DIST * board_scale
	for a in allies:
		var aid := String(a.get("id", ""))
		var udef: Dictionary = GameCatalog.UNITS.get(aid, {})
		var aura_id := String(udef.get("aura_id", ""))
		var pa := (a["node"] as Node3D).position
		var is_sel_a := (selected_uid >= 0 and int(a.get("roster_uid", -1)) == selected_uid)
		var neighbor_cnt := 0
		for b in allies:
			if b == a:
				continue
			var pb := (b["node"] as Node3D).position
			if pa.distance_to(pb) <= adj_rad:
				neighbor_cnt += 1
				var is_sel_b := (selected_uid >= 0 and int(b.get("roster_uid", -1)) == selected_uid)
				var w_mult := 1.45 if (is_sel_a or is_sel_b) else 0.85
				var alpha := 0.76 if (is_sel_a or is_sel_b) else 0.38
				match aura_id:
					"back_guard":
						if pb.x < pa.x - 0.15:
							_push_beam(pa + Vector3(0.0, 0.08, 0.0), pb + Vector3(0.0, 0.08, 0.0), Color(0.22, 0.74, 0.97, alpha), w_mult)
					"flank_armor":
						_push_beam(pa + Vector3(0.0, 0.07, 0.0), pb + Vector3(0.0, 0.07, 0.0), Color(0.38, 0.65, 0.98, alpha), w_mult)
					"vanguard_haste":
						_push_beam(pa + Vector3(0.0, 0.09, 0.0), pb + Vector3(0.0, 0.09, 0.0), Color(0.98, 0.80, 0.08, alpha), w_mult)
					"mana_spark":
						_push_beam(pa + Vector3(0.0, 0.10, 0.0), pb + Vector3(0.0, 0.10, 0.0), Color(0.75, 0.52, 0.99, alpha), w_mult)
		if aura_id == "lone_blade" and neighbor_cnt == 0:
			_push_marker(pa, 1.18, Color(0.98, 0.44, 0.52, 0.82))

	if not allies.is_empty():
		for e in enemies:
			var eid := String(e.get("id", ""))
			var edef: Dictionary = GameCatalog.ENEMIES.get(eid, {})
			var trule := String(edef.get("target_rule", ""))
			if trule != "backline_jump" and trule != "farthest":
				continue
			var pe := (e["node"] as Node3D).position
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
			elif trule == "farthest":
				_push_beam(pe + Vector3(0.0, 0.34, 0.0), pt + Vector3(0.0, 0.34, 0.0), Color(0.94, 0.58, 0.24, 0.46), 0.85)
				_push_marker(pt, 0.95, Color(0.98, 0.57, 0.24, 0.64))

	var bmm := _beam_mm.multimesh
	for i in range(_active_beams, MAX_BEAMS):
		bmm.set_instance_transform(i, _hidden_xform)
	var mmm := _marker_mm.multimesh
	for j in range(_active_markers, MAX_MARKERS):
		mmm.set_instance_transform(j, _hidden_xform)
	_beam_mm.visible = (_active_beams > 0)
	_marker_mm.visible = (_active_markers > 0)
