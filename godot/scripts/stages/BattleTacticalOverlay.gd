class_name BattleTacticalOverlay
extends RefCounted

## Stateless visual & targeting builders for Atelier Tactical Board Tiles
## and Live Prep Enemy Telegraphs used by BattleStage.


static func rebuild_board_tile_visuals(
	board_tiles_root: Node3D,
	active_board_tiles: Array[Dictionary],
	tile_size: float,
	tile_size_z: float,
	grid_to_local_cb: Callable
) -> void:
	for ch in board_tiles_root.get_children():
		ch.queue_free()
	for entry in active_board_tiles:
		var gp: Vector2i = entry["grid_pos"]
		var tid: String = String(entry["tile_id"])
		var def: Dictionary = GameCatalog.BOARD_TILES.get(tid, {})
		var col: Color = def.get("color", Color("#f5d482"))
		var holder := Node3D.new()
		holder.position = (grid_to_local_cb.call(gp) as Vector3) + Vector3(0.0, 0.015, 0.0)
		holder.set_meta("grid_pos", gp)
		holder.set_meta("tile_id", tid)
		var qm := QuadMesh.new()
		qm.size = Vector2(tile_size * 0.84, tile_size_z * 0.84)
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.rotation.x = -PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(col.r, col.g, col.b, 0.30)
		mi.material_override = mat
		holder.add_child(mi)
		var lbl := Label3D.new()
		lbl.text = String(def.get("short", tid))
		lbl.font_size = 24
		lbl.pixel_size = 0.0055
		lbl.modulate = Color(col.r, col.g, col.b, 0.92)
		lbl.outline_modulate = Color(0.08, 0.05, 0.03, 0.95)
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 0.03, tile_size_z * 0.30)
		lbl.rotation.x = -PI * 0.5
		holder.add_child(lbl)
		board_tiles_root.add_child(holder)


static func refresh_board_tile_occupancy(
	board_tiles_root: Node3D,
	actors: Array[Dictionary],
	tile_size: float,
	grid_to_local_cb: Callable,
	local_to_grid_cb: Callable
) -> void:
	if not is_instance_valid(board_tiles_root):
		return
	for ch in board_tiles_root.get_children():
		var gp: Vector2i = ch.get_meta("grid_pos", Vector2i(-1, -1))
		var occupied := false
		var tpos: Vector3 = grid_to_local_cb.call(gp) as Vector3
		for a in actors:
			if bool(a.get("ally", false)) and not bool(a.get("bench_preview", false)) and bool(a.get("alive", true)):
				var an: Node3D = a.get("node", null)
				if is_instance_valid(an):
					var d := Vector2(an.position.x - tpos.x, an.position.z - tpos.z).length()
					if d <= tile_size * 0.54 or (local_to_grid_cb.call(an.position) as Vector2i) == gp:
						occupied = true
						break
		var s := 1.08 if occupied else 1.0
		ch.scale = Vector3(s, 1.0, s)


static func build_prep_telegraphs(
	telegraph_root: Node3D,
	actors: Array[Dictionary],
	find_board_tile_cb: Callable
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var allies: Array[Dictionary] = []
	var enemies: Array[Dictionary] = []
	for a in actors:
		if bool(a.get("bench_preview", false)):
			continue
		if bool(a.get("ally", false)):
			allies.append(a)
		else:
			enemies.append(a)
	if allies.is_empty() or enemies.is_empty():
		return out
	# Score enemy threats (Boss > Ranged/Sniper/Medic > Charger/Flanker; skip basic melee enemy_dust)
	var scored: Array[Dictionary] = []
	for e in enemies:
		var eid := String(e.get("id", ""))
		var is_boss := bool(e.get("is_boss", false))
		var rng_val := float(e.get("range", 1.0))
		var prio := 0
		var kind := "lane"
		var col := Color("#ef4444")
		if is_boss:
			prio = 100
			kind = "boss_aoe"
			col = Color("#f59e0b")
		elif rng_val >= 2.0 or eid in ["enemy_mold", "enemy_collector"]:
			prio = 70
			kind = "sniper"
			col = Color("#fb923c")
		elif eid in ["enemy_vac", "enemy_screw"]:
			prio = 50
			kind = "charger"
			col = Color("#ef4444")
		if prio > 0:
			scored.append({"enemy": e, "prio": prio, "kind": kind, "color": col})
	scored.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["prio"]) > int(y["prio"]))
	var count := mini(3, scored.size())
	for idx in range(count):
		var item: Dictionary = scored[idx]
		var e: Dictionary = item["enemy"]
		var en: Node3D = e.get("node", null)
		if not is_instance_valid(en):
			continue
		var tgt := _predict_enemy_opening_target(e, allies, String(item["kind"]), find_board_tile_cb)
		if tgt.is_empty():
			continue
		var tn: Node3D = tgt.get("node", null)
		if not is_instance_valid(tn):
			continue
		var from_p := Vector3(en.position.x, 0.045, en.position.z)
		var to_p := Vector3(tn.position.x, 0.045, tn.position.z)
		_spawn_telegraph_arrow(telegraph_root, from_p, to_p, item["color"] as Color)
		out.append({
			"enemy_id": String(e.get("id", "")),
			"kind": String(item["kind"]),
			"target_uid": int(tgt.get("roster_uid", -1)),
			"from": from_p,
			"to": to_p,
		})
	return out


static func _predict_enemy_opening_target(
	enemy: Dictionary,
	allies: Array[Dictionary],
	kind: String,
	find_board_tile_cb: Callable
) -> Dictionary:
	var en: Node3D = enemy.get("node", null)
	if not is_instance_valid(en) or allies.is_empty():
		return {}
	# If any ally sits on brass_aegis tile, opening 3s taunt pulls enemy targeting to them!
	for a in allies:
		var an: Node3D = a.get("node", null)
		if is_instance_valid(an) and String(find_board_tile_cb.call(an.position)) == "brass_aegis":
			return a
	var best: Dictionary = allies[0]
	var best_score := 1e9
	for a in allies:
		var an: Node3D = a.get("node", null)
		if not is_instance_valid(an):
			continue
		var score: float
		if kind == "sniper":
			score = float(a.get("max_hp", 100)) + an.position.x * 20.0
		else:
			score = en.position.distance_to(an.position) + absf(en.position.z - an.position.z) * 0.35
		if score < best_score:
			best_score = score
			best = a
	return best


static func _spawn_telegraph_arrow(telegraph_root: Node3D, from_p: Vector3, to_p: Vector3, col: Color) -> void:
	var diff := to_p - from_p
	var dist := Vector2(diff.x, diff.z).length()
	if dist < 0.15:
		return
	var mid := (from_p + to_p) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var line_q := QuadMesh.new()
	line_q.size = Vector2(0.065, maxf(0.15, dist - 0.36))
	var line_mi := MeshInstance3D.new()
	line_mi.mesh = line_q
	line_mi.position = mid
	line_mi.rotation = Vector3(-PI * 0.5, yaw, 0.0)
	line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(col.r, col.g, col.b, 0.62)
	line_mi.material_override = mat
	telegraph_root.add_child(line_mi)
	# Target ring under targeted ally
	var ring_q := QuadMesh.new()
	ring_q.size = Vector2(0.42, 0.42)
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring_q
	ring_mi.position = to_p + Vector3(0.0, 0.005, 0.0)
	ring_mi.rotation.x = -PI * 0.5
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rmat := mat.duplicate() as StandardMaterial3D
	rmat.albedo_color = Color(col.r, col.g, col.b, 0.38)
	ring_mi.material_override = rmat
	telegraph_root.add_child(ring_mi)


static func get_prep_counter_tip(wave: int, act_id: int) -> String:
	var enemies := GameCatalog.get_wave_enemies(wave, act_id)
	var has_boss := false
	var has_healer := false
	var has_flanker := false
	var has_mortar := false
	var has_sniper := false
	for eid_v in enemies:
		var eid := String(eid_v)
		var edef: Dictionary = GameCatalog.ENEMIES.get(eid, {})
		if bool(edef.get("is_boss", false)):
			has_boss = true
		elif eid == "enemy_mold":
			has_healer = true
		elif eid == "enemy_dust":
			has_flanker = true
		elif eid == "enemy_collector":
			has_mortar = true
		elif eid == "enemy_screw":
			has_sniper = true
	if has_boss:
		return "◆ 팁: 보스 강타 예고 시 SMASH로 저지하세요"
	if has_healer:
		return "◆ 팁: 적 수리병(후열)이 치유 → 궁수·성전사로 먼저 자르세요"
	if has_flanker:
		return "◆ 팁: 암살자가 후열 도약 → 방벽 타일·탱커로 시선을 끄세요"
	if has_mortar:
		return "◆ 팁: 적 박격포 광역 포격 → 유닛을 흩어 배치하세요"
	if has_sniper:
		return "◆ 팁: 적 저격수가 후열 노림 → 방벽·복제 타일로 어그로를 분산하세요"
	return ""
