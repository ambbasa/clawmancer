class_name MetaState
extends RefCounted

const SAVE_PATH := "user://clawmancer_meta.json"

const RUNE_DEFS: Array[Dictionary] = [
	{"id": "atk", "name": "황동 칼날 룬", "desc": "모든 영웅 공격력 +8% / Lv", "base_cost": 18, "step_cost": 14},
	{"id": "hp", "name": "골판지 방벽 룬", "desc": "모든 영웅 최대 HP +10% / Lv", "base_cost": 18, "step_cost": 14},
	{"id": "aspd", "name": "태엽 가속 룬", "desc": "모든 영웅 공격속도 +6% / Lv", "base_cost": 22, "step_cost": 16},
	{"id": "gold", "name": "황금 도장 룬", "desc": "스테이지 코인·종이 가루 +10% / Lv", "base_cost": 24, "step_cost": 18},
]

const SPECIAL_POOL: Array[Dictionary] = [
	{"id": "skin_gold_knight", "name": "금박 종이 기사 도면", "family": "warrior", "bonus": "전사 유대 XP +40"},
	{"id": "skin_jet_archer", "name": "제트 비행기 사수 도면", "family": "archer", "bonus": "사수 유대 XP +40"},
	{"id": "skin_ink_mage", "name": "만년필 대마법사 도면", "family": "mage", "bonus": "마법사 유대 XP +40"},
	{"id": "skin_brass_cav", "name": "태엽 황동 기병 도면", "family": "cavalry", "bonus": "기병 유대 XP +40"},
	{"id": "skin_prism_duel", "name": "홀로그램 가위 검객 도면", "family": "duelist", "bonus": "결투가 유대 XP +40"},
	{"id": "skin_compass_spear", "name": "은박 컴퍼스 창병 도면", "family": "spearman", "bonus": "창병 유대 XP +40"},
]

var player_lv := 1
var player_xp := 0
var paper_dust := 25
var sugar_stars := 10
var star_gems := 30
var paper_essence := 0
var fusion_tier := 0

var runes: Dictionary = {"atk": 0, "hp": 0, "aspd": 0, "gold": 0}
var unit_bonds: Dictionary = {}
var stage_stars: Dictionary = {}
var unlocked_blueprints: Array[String] = []
var daily_quests: Array[Dictionary] = []
var settings: Dictionary = {"muted": false, "bgm_vol": 0.85, "sfx_vol": 0.85, "reduce_motion": false, "speed_mult": 1.0}
var _save_dirty := false
var _save_debounce_t := 0.0

func _init() -> void:
	_ensure_defaults()
	load_state()

func _ensure_defaults() -> void:
	for fam: String in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]:
		if not unit_bonds.has(fam):
			unit_bonds[fam] = {"lv": 1, "xp": 0}
	if daily_quests.is_empty():
		daily_quests = [
			{"id": "grab_6", "title": "경품 상자 6회 인양", "cur": 0, "goal": 6, "reward": 15, "claimed": false},
			{"id": "clear_2", "title": "스테이지 2회 클리어", "cur": 0, "goal": 2, "reward": 20, "claimed": false},
			{"id": "rune_1", "title": "공방 룬 1회 강화", "cur": 0, "goal": 1, "reward": 15, "claimed": false},
		]

func xp_for_next_player_lv() -> int:
	return 50 + (player_lv - 1) * 35

func xp_for_next_bond_lv(lv: int) -> int:
	return 35 + (lv - 1) * 25

func rune_cost(rune_id: String) -> int:
	var lv: int = int(runes.get(rune_id, 0))
	for rd: Dictionary in RUNE_DEFS:
		if str(rd["id"]) == rune_id:
			return int(rd["base_cost"]) + lv * int(rd["step_cost"])
	return 25

func get_rune_bonuses() -> Dictionary:
	var fusion_bonus := 0.06 * float(fusion_tier)
	return {
		"dps_mult": 1.0 + 0.08 * float(int(runes.get("atk", 0))) + fusion_bonus,
		"hp_mult": 1.0 + 0.10 * float(int(runes.get("hp", 0))) + fusion_bonus,
		"aspd_mult": 1.0 + 0.06 * float(int(runes.get("aspd", 0))),
		"reward_mult": 1.0 + 0.10 * float(int(runes.get("gold", 0))),
	}

func get_bond_mult(family: String) -> float:
	var b: Dictionary = unit_bonds.get(family, {"lv": 1, "xp": 0})
	return 1.0 + 0.05 * float(maxi(0, int(b.get("lv", 1)) - 1))

func record_quest_progress(q_id: String, delta: int = 1) -> void:
	for q: Dictionary in daily_quests:
		if str(q["id"]) == q_id and not bool(q.get("claimed", false)):
			q["cur"] = mini(int(q["goal"]), int(q["cur"]) + delta)
	save_state()

func claim_quest(q_id: String) -> Dictionary:
	for q: Dictionary in daily_quests:
		if str(q["id"]) == q_id:
			if bool(q.get("claimed", false)):
				return {"ok": false, "msg": "이미 수령한 퀘스트입니다."}
			if int(q["cur"]) < int(q["goal"]):
				return {"ok": false, "msg": "아직 목표를 달성하지 못했습니다."}
			q["claimed"] = true
			var rwd := int(q["reward"])
			sugar_stars += rwd
			save_state()
			return {"ok": true, "msg": "일일 퀘스트 완료! 별사탕 +%d 획득!" % rwd}
	return {"ok": false, "msg": "퀘스트를 찾을 수 없습니다."}

func buy_glory_shop(offer_id: String) -> Dictionary:
	match offer_id:
		"dust_pack":
			if sugar_stars < 15:
				return {"ok": false, "msg": "별사탕이 부족합니다 (15 필요)."}
			sugar_stars -= 15
			paper_dust += 45
			save_state()
			return {"ok": true, "msg": "종이 가루 +45 교환 완료!"}
		"gem_pack":
			if sugar_stars < 20:
				return {"ok": false, "msg": "별사탕이 부족합니다 (20 필요)."}
			sugar_stars -= 20
			star_gems += 20
			save_state()
			return {"ok": true, "msg": "별 보석 +20 교환 완료!"}
		"essence_pack":
			if sugar_stars < 15:
				return {"ok": false, "msg": "별사탕이 부족합니다 (15 필요)."}
			sugar_stars -= 15
			paper_essence += 25
			save_state()
			return {"ok": true, "msg": "종이 정수 +25 교환 완료!"}
	return {"ok": false, "msg": "상품 없음"}

func upgrade_rune(rune_id: String) -> Dictionary:
	var cost := rune_cost(rune_id)
	if paper_dust < cost:
		return {"ok": false, "msg": "종이 가루가 부족합니다 (%d 필요)." % cost}
	paper_dust -= cost
	runes[rune_id] = int(runes.get(rune_id, 0)) + 1
	record_quest_progress("rune_1", 1)
	save_state()
	return {"ok": true, "msg": "룬 강화 성공! Lv.%d 달성!" % int(runes[rune_id])}

func pull_special_box() -> Dictionary:
	if star_gems < 15:
		return {"ok": false, "msg": "별 보석이 부족합니다 (15 필요)."}
	star_gems -= 15
	var pick: Dictionary = SPECIAL_POOL[randi() % SPECIAL_POOL.size()]
	var sid: String = str(pick["id"])
	var fam: String = str(pick["family"])
	if unlocked_blueprints.has(sid):
		paper_essence += 15
		save_state()
		return {"ok": true, "duplicate": true, "msg": "중복 도면 [%s] → 종이 정수 +15 변환!" % str(pick["name"])}
	unlocked_blueprints.append(sid)
	var b: Dictionary = unit_bonds.get(fam, {"lv": 1, "xp": 0})
	b["xp"] = int(b["xp"]) + 40
	while int(b["xp"]) >= xp_for_next_bond_lv(int(b["lv"])):
		b["xp"] = int(b["xp"]) - xp_for_next_bond_lv(int(b["lv"]))
		b["lv"] = int(b["lv"]) + 1
	unit_bonds[fam] = b
	save_state()
	return {"ok": true, "duplicate": false, "msg": "신규 획득: [%s]! (%s)" % [str(pick["name"]), str(pick["bonus"])]}

func fuse_essence() -> Dictionary:
	if paper_essence < 30:
		return {"ok": false, "msg": "종이 정수가 부족합니다 (30 필요)."}
	paper_essence -= 30
	fusion_tier += 1
	save_state()
	return {"ok": true, "msg": "정수 합성 완료! 공방 공명 +%d단계 (전 영웅 HP/공격 +6%%)!" % fusion_tier}

func award_stage_outcome(wdef: Dictionary, stars: int, active_families: Array[String]) -> Dictionary:
	var rb := get_rune_bonuses()
	var r_mult := float(rb["reward_mult"])
	var stag: String = str(wdef.get("stage_tag", "1-1"))
	var prev_stars := int(stage_stars.get(stag, 0))
	var first_3star := (stars >= 3 and prev_stars < 3)
	stage_stars[stag] = maxi(prev_stars, stars)

	var dust_gain := int(round(float(wdef.get("dust", 20)) * r_mult * (1.0 + 0.12 * float(stars - 1))))
	var xp_gain := int(wdef.get("xp", 25))
	var bond_gain := int(wdef.get("bond_xp", 20))
	var gem_gain := (15 if first_3star else 0) + (10 if bool(wdef.get("boss", false)) else 3)

	paper_dust += dust_gain
	star_gems += gem_gain
	player_xp += xp_gain
	var leveled_up := false
	while player_xp >= xp_for_next_player_lv():
		player_xp -= xp_for_next_player_lv()
		player_lv += 1
		paper_dust += 20
		star_gems += 5
		leveled_up = true

	var bond_ups: Array[String] = []
	var seen_fams: Dictionary = {}
	for fam: String in active_families:
		if seen_fams.has(fam):
			continue
		seen_fams[fam] = true
		var b: Dictionary = unit_bonds.get(fam, {"lv": 1, "xp": 0})
		b["xp"] = int(b["xp"]) + bond_gain
		while int(b["xp"]) >= xp_for_next_bond_lv(int(b["lv"])):
			b["xp"] = int(b["xp"]) - xp_for_next_bond_lv(int(b["lv"]))
			b["lv"] = int(b["lv"]) + 1
			bond_ups.append("%s 유대 Lv.%d" % [fam, int(b["lv"])])
		unit_bonds[fam] = b

	record_quest_progress("clear_2", 1)
	save_state()
	return {
		"stage_tag": stag,
		"stage_name": str(wdef.get("name", stag)),
		"stars": stars,
		"dust": dust_gain,
		"xp": xp_gain,
		"bond_xp": bond_gain,
		"gems": gem_gain,
		"first_3star": first_3star,
		"leveled_up": leveled_up,
		"player_lv": player_lv,
		"bond_ups": bond_ups,
	}

func set_setting(key: String, val: Variant) -> void:
	settings[key] = val
	save_state()

func save_state() -> void:
	_save_dirty = true
	_save_debounce_t = 0.75

func tick_save(delta: float) -> void:
	if not _save_dirty:
		return
	_save_debounce_t -= delta
	if _save_debounce_t <= 0.0:
		flush_save()

func flush_save() -> void:
	if not _save_dirty:
		return
	_save_dirty = false
	_save_debounce_t = 0.0
	var data := {
		"player_lv": player_lv, "player_xp": player_xp,
		"paper_dust": paper_dust, "sugar_stars": sugar_stars, "star_gems": star_gems,
		"paper_essence": paper_essence, "fusion_tier": fusion_tier,
		"runes": runes, "unit_bonds": unit_bonds, "stage_stars": stage_stars,
		"unlocked_blueprints": unlocked_blueprints, "daily_quests": daily_quests,
		"settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

func load_state() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	player_lv = int(d.get("player_lv", player_lv))
	player_xp = int(d.get("player_xp", player_xp))
	paper_dust = int(d.get("paper_dust", paper_dust))
	sugar_stars = int(d.get("sugar_stars", sugar_stars))
	star_gems = int(d.get("star_gems", star_gems))
	paper_essence = int(d.get("paper_essence", paper_essence))
	fusion_tier = int(d.get("fusion_tier", fusion_tier))
	if typeof(d.get("runes")) == TYPE_DICTIONARY:
		runes = d["runes"]
	if typeof(d.get("unit_bonds")) == TYPE_DICTIONARY:
		unit_bonds = d["unit_bonds"]
	if typeof(d.get("stage_stars")) == TYPE_DICTIONARY:
		stage_stars = d["stage_stars"]
	if typeof(d.get("unlocked_blueprints")) == TYPE_ARRAY:
		unlocked_blueprints.clear()
		for s in d["unlocked_blueprints"]:
			unlocked_blueprints.append(str(s))
	if typeof(d.get("daily_quests")) == TYPE_ARRAY and not (d["daily_quests"] as Array).is_empty():
		daily_quests.clear()
		for q in d["daily_quests"]:
			if typeof(q) == TYPE_DICTIONARY:
				daily_quests.append(q)
	if typeof(d.get("settings")) == TYPE_DICTIONARY:
		var sd: Dictionary = d["settings"]
		for sk in ["muted", "bgm_vol", "sfx_vol", "reduce_motion", "speed_mult"]:
			if sd.has(sk):
				settings[sk] = sd[sk]
	_ensure_defaults()
