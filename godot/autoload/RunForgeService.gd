class_name RunForgeService
extends RefCounted

## Golden Forge & Golden Toymaker Anvil gold-sink purchase handlers for RunState.


static func pick_forge_target(rs: Node, target_uid: int) -> Dictionary:
	if target_uid >= 0:
		var exact: Dictionary = rs.get_roster_unit(target_uid)
		if not exact.is_empty():
			return exact
	var best: Dictionary = {}
	var best_score := -1
	for u in rs.get_deployed_units():
		var sc := int(u.get("star", 1)) * 100 + int(u.get("xp", 0))
		if int(u.get("star", 1)) >= 3:
			sc -= 250
		if sc > best_score:
			best_score = sc
			best = u
	if best.is_empty() and not rs.roster.is_empty():
		best = rs.roster[0]
	return best


static func buy_forge_amp(rs: Node, target_uid: int = -1) -> Dictionary:
	var cost := GameCatalog.FORGE_AMP_COST
	if int(rs.gold) < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var target := pick_forge_target(rs, target_uid)
	if target.is_empty():
		return {"ok": false}
	rs.add_gold(-cost)
	var xp_gain := 2
	if rs.has_relic("glutton_spoon"):
		xp_gain = int(roundf(float(xp_gain) * 1.5))
	target["xp"] = int(target.get("xp", 0)) + xp_gain
	target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 20
	target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 4
	var promoted: bool = rs._promote_if_xp_ready(target)
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	AudioManager.play_sfx("merge_chime" if promoted else "coin_clink", 1.15)
	EventBus.toast_requested.emit("★ 특훈 앰플! %s +%d강 · ATK+4 · HP+20" % [uname, xp_gain], Color("#4ade80"))
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "promoted": promoted, "star": int(target["star"])}


static func buy_forge_imprint(rs: Node, target_uid: int = -1) -> Dictionary:
	var cost := GameCatalog.FORGE_IMPRINT_COST
	if int(rs.gold) < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var target := pick_forge_target(rs, target_uid)
	if target.is_empty():
		return {"ok": false}
	var owned: Array = target.get("imprints", [])
	var pool: Array[String] = []
	for iid in GameCatalog.get_imprint_ids():
		if not owned.has(iid):
			pool.append(iid)
	if pool.is_empty():
		EventBus.toast_requested.emit("이미 모든 각인을 보유했습니다", Color("#f87171"))
		return {"ok": false}
	rs.add_gold(-cost)
	var chosen := pool[rs.rng.randi() % pool.size()]
	owned.append(chosen)
	target["imprints"] = owned
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	var iname := String(GameCatalog.IMPRINTS.get(chosen, {}).get("name", chosen))
	AudioManager.play_sfx("merge_chime", 1.12)
	EventBus.toast_requested.emit("★ 각인 재련! %s ← [%s]" % [uname, iname], Color("#c084fc"))
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "imprint": chosen}


static func buy_forge_emblem(rs: Node, trait_id: String = "") -> Dictionary:
	var cost := GameCatalog.FORGE_EMBLEM_COST
	if (rs.forge_emblems as Array).size() >= 1:
		EventBus.toast_requested.emit("시너지 엠블럼은 런당 1회만 구매 가능합니다", Color("#f87171"))
		return {"ok": false}
	if int(rs.gold) < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var chosen := trait_id
	if chosen == "" or not GameCatalog.SYNERGIES.has(chosen):
		var syn: Dictionary = rs.compute_active_synergies()
		var best_sc := -1
		chosen = "fire"
		for tk in ["clockwork", "jackpot", "fire", "volt", "iron", "frost"]:
			var v := int(syn.get(tk, 0))
			var sc := 0
			if tk in ["clockwork", "jackpot"] and v == 1:
				sc = 100
			elif v == 3:
				sc = 90
			elif v == 1:
				sc = 60
			else:
				sc = v * 10
			if sc > best_sc:
				best_sc = sc
				chosen = tk
	rs.add_gold(-cost)
	rs.forge_emblems.append(chosen)
	var sname := String(GameCatalog.SYNERGIES.get(chosen, {}).get("name", chosen))
	var new_syn: Dictionary = rs.compute_active_synergies()
	for sv in new_syn.values():
		if int(sv) >= 4:
			SaveManager.unlock_achievement("ach_synergy4")
	AudioManager.play_sfx("fever_fanfare", 1.12)
	EventBus.toast_requested.emit("★ 시너지 엠블럼 획득! [%s +1]" % sname, Color("#fde047"))
	EventBus.roster_changed.emit()
	return {"ok": true, "trait": chosen}


static func buy_anvil_relic(rs: Node, auto_pick: bool = false) -> Dictionary:
	var cost: int = int(rs.ANVIL_RELIC_COST)
	if int(rs.gold) < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	rs.add_gold(-cost)
	rs.anvil_relic_forges = int(rs.anvil_relic_forges) + 1
	var unowned: Array[String] = []
	for rid in GameCatalog.RELICS.keys():
		if not rs.has_relic(String(rid)):
			unowned.append(String(rid))
	if not unowned.is_empty():
		if auto_pick:
			var rid: String = rs.grant_random_relic("golden_anvil")
			return {"ok": true, "mode": "relic", "relic_id": rid}
		rs.request_relic_pick("golden_anvil")
		AudioManager.play_sfx("merge_chime", 1.12)
		EventBus.toast_requested.emit("★ 황금 모루 유물 단조! 유물 3지선다 개방!", Color("#ffd859"))
		return {"ok": true, "mode": "relic_pick"}
	for u in rs.get_deployed_units():
		u["bonus_atk"] = int(u.get("bonus_atk", 0)) + 5
		u["bonus_hp"] = int(u.get("bonus_hp", 0)) + 25
	AudioManager.play_sfx("merge_chime", 1.18)
	EventBus.toast_requested.emit("★ 황금 모루 축복! 배치 영웅 전원 ATK+5 · HP+25", Color("#ffd859"))
	EventBus.roster_changed.emit()
	return {"ok": true, "mode": "blessing"}


static func buy_anvil_graft(rs: Node, target_uid: int = -1) -> Dictionary:
	var cost: int = int(rs.ANVIL_GRAFT_COST)
	if int(rs.gold) < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var target := pick_forge_target(rs, target_uid)
	if target.is_empty():
		return {"ok": false}
	rs.add_gold(-cost)
	var owned: Array = target.get("imprints", [])
	var pool: Array[String] = []
	for iid in GameCatalog.get_imprint_ids():
		if not owned.has(iid):
			pool.append(iid)
	var chosen := ""
	if not pool.is_empty():
		chosen = pool[rs.rng.randi() % pool.size()]
		owned.append(chosen)
		target["imprints"] = owned
	target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 6
	target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 30
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	AudioManager.play_sfx("merge_chime", 1.16)
	if chosen != "":
		var iname := String(GameCatalog.IMPRINTS.get(chosen, {}).get("name", chosen))
		EventBus.toast_requested.emit("★ 황금 모루 각인 이식! %s <- [%s] · ATK+6 · HP+30" % [uname, iname], Color("#c084fc"))
	else:
		EventBus.toast_requested.emit("★ 황금 모루 정밀 단조! %s ATK+6 · HP+30" % uname, Color("#c084fc"))
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "imprint": chosen}


static func buy_anvil_crown(rs: Node, target_uid: int = -1) -> Dictionary:
	var cost: int = int(rs.ANVIL_CROWN_COST)
	if bool(rs.anvil_crown_used):
		EventBus.toast_requested.emit("마스터 크라운은 런당 1회만 사용 가능합니다", Color("#f87171"))
		return {"ok": false}
	if int(rs.gold) < cost:
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return {"ok": false}
	var target := pick_forge_target(rs, target_uid)
	if target.is_empty():
		return {"ok": false}
	rs.add_gold(-cost)
	rs.anvil_crown_used = true
	var cur_star := int(target.get("star", 1))
	var uname := String(GameCatalog.UNITS.get(String(target["unit_id"]), {}).get("name", "영웅"))
	var promoted := false
	if cur_star < 3:
		target["star"] = cur_star + 1
		promoted = true
		if cur_star + 1 == 2 and String(target.get("branch", "")) == "":
			target["pending_branch_choice"] = true
			EventBus.unit_evolution_ready.emit(int(target["uid"]), String(target["unit_id"]))
		target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 4
		target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 25
		EventBus.toast_requested.emit("★ 마스터 크라운! %s 즉시 %d★ 승급!" % [uname, cur_star + 1], Color("#ffd859"))
	else:
		target["bonus_atk"] = int(target.get("bonus_atk", 0)) + 12
		target["bonus_hp"] = int(target.get("bonus_hp", 0)) + 65
		EventBus.toast_requested.emit("★ 마스터 크라운 초월! %s ATK+12 · HP+65!" % uname, Color("#ffd859"))
	AudioManager.play_sfx("jackpot", 1.10)
	EventBus.roster_changed.emit()
	return {"ok": true, "uid": int(target["uid"]), "promoted": promoted, "star": int(target["star"])}
