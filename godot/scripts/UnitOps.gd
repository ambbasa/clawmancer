class_name UnitOps
extends RefCounted

static func create_unit(uid: int, unit_id: String, star: int = 1) -> Dictionary:
	var d := GameData.get_unit(unit_id)
	var rarity := str(d.get("rarity", "common"))
	var rstats := GameData.roll_random_stats(rarity)
	var imp := GameData.roll_imprint(rarity)
	var mult := 4.0 if star == 3 else (2.2 if star == 2 else 1.0)
	var hp_f := float(d["hp"]) * mult
	var dps_f := float(d["dps"]) * mult
	var armor := 0
	var atk_spd := 1.0
	var crit_ch := 0.10
	var crit_m := 1.55
	var lifesteal := 0.0
	var cdr := 0.0
	var start_sh := 0
	for rs: Dictionary in rstats:
		var v := float(rs["val"])
		match str(rs["id"]):
			"atk_pct": dps_f *= (1.0 + v * 0.01)
			"aspd_pct": atk_spd += v * 0.01
			"hp_pct": hp_f *= (1.0 + v * 0.01)
			"armor_flat": armor += int(v)
			"crit_pct": crit_ch += v * 0.01
			"crit_dmg": crit_m += v * 0.01
			"lifesteal": lifesteal += v * 0.01
			"cdr_pct": cdr = minf(0.45, cdr + v * 0.01)
			"start_shield": start_sh += int(v)
	if str(imp["id"]) == "prism_aura":
		hp_f *= 1.15
		dps_f *= 1.15
		atk_spd *= 1.15
	var hp := int(round(hp_f))
	return {
		"uid": uid, "id": d["id"], "family": str(d.get("family", d["id"])),
		"name": d["name"], "star": star, "rarity": rarity,
		"max_hp": hp, "hp": hp, "dps": int(round(dps_f)),
		"range": float(d["range"]), "cd": float(d["cd"]), "skill": d["skill"],
		"tags": d["tags"], "armor": armor, "atk_spd": atk_spd,
		"crit_chance": crit_ch, "crit_mult": crit_m, "lifesteal": lifesteal,
		"cdr": cdr, "start_shield": start_sh,
		"random_stats": rstats, "imprints": [imp], "items": [],
		"xp": 0, "xp_next": 26 if star == 2 else 10, "fold_total": 0, "same_folds": 0, "fold_patches": [], "locked": false,
		"col": -1, "row": -1, "x": 2.2, "z": 0.0, "home_x": 2.2, "home_z": 0.0,
		"atk_t": 0.0, "skill_t": float(d["cd"]) * 0.5,
		"shield": 0, "taunt_t": 0.0, "sealed_t": 0.0, "buff_t": 0.0,
		"pop_angle": -PI * 0.5, "node": null
	}

static func apply_item_stats(target: Dictionary, iid: String) -> Dictionary:
	var eqs: Array = target.get("items", [])
	eqs.append(iid)
	target["items"] = eqs
	var idf := GameData.get_item(iid)
	target["max_hp"] = int(target["max_hp"]) + int(idf.get("hp", 0))
	target["hp"] = int(target["max_hp"])
	target["dps"] = int(target["dps"]) + int(idf.get("dps", 0))
	target["armor"] = int(target.get("armor", 0)) + int(idf.get("armor", 0))
	target["atk_spd"] = float(target.get("atk_spd", 1.0)) + float(idf.get("aspd", 0.0))
	target["crit_chance"] = float(target.get("crit_chance", 0.10)) + float(idf.get("crit", 0.0))
	target["crit_mult"] = float(target.get("crit_mult", 1.55)) + float(idf.get("crit_dmg", 0.0))
	target["lifesteal"] = float(target.get("lifesteal", 0.0)) + float(idf.get("lifesteal", 0.0))
	target["cdr"] = minf(0.55, float(target.get("cdr", 0.0)) + float(idf.get("cdr", 0.0)))
	target["start_shield"] = int(target.get("start_shield", 0)) + int(idf.get("shield", 0))
	return idf

static func inherit_imprints(target: Dictionary, sac: Dictionary) -> String:
	var max_slots := 4 if int(target["star"]) >= 3 else 3
	var t_imps: Array = target.get("imprints", [])
	var msg := ""
	for s_imp: Dictionary in sac.get("imprints", []):
		var sid := str(s_imp["id"])
		var merged_imp := false
		for ti: Dictionary in t_imps:
			if str(ti["id"]) == sid:
				if int(ti.get("lv", 1)) < 3:
					ti["lv"] = int(ti.get("lv", 1)) + 1
					msg = "각인 강화 [%s Lv.%d]" % [str(ti["name"]), int(ti["lv"])]
				merged_imp = true
				break
		if not merged_imp and t_imps.size() < max_slots:
			t_imps.append(s_imp.duplicate())
			msg = "각인 계승 [%s]" % str(s_imp["name"])
	target["imprints"] = t_imps
	return msg

static func calc_xp_gain(target: Dictionary, raw_xp: int, cores: Array[String]) -> int:
	var xp_bonus := 1.40 if cores.has("double_fold") else 1.0
	for rs: Dictionary in target.get("random_stats", []):
		if str(rs["id"]) == "xp_gain":
			xp_bonus += float(rs["val"]) * 0.01
	for iid: String in target.get("items", []):
		xp_bonus += float(GameData.get_item(iid).get("xp_gain", 0)) * 0.01
	return maxi(1, int(round(float(raw_xp) * xp_bonus)))

static func build_evo_choices(target: Dictionary, next_star: int) -> Array[Dictionary]:
	var d := GameData.get_unit(str(target["id"]))
	var choices: Array[Dictionary] = []
	if next_star == 2:
		for cid: String in d.get("branches_2", []):
			var cd := GameData.get_unit(cid)
			choices.append({
				"id": cid, "name": str(cd["name"]),
				"tags_str": "/".join(cd["tags"]),
				"desc": "%s (HP×%.1f · DPS×%.1f)" % [str(cd["desc"]), float(cd["hp_mult"]), float(cd["dps_mult"])]
			})
	else:
		for t3_id: String in d.get("branches_3", []):
			var td := GameData.get_tier3_def(t3_id)
			choices.append({
				"id": t3_id, "name": str(td["name"]),
				"tags_str": "/".join(target["tags"]),
				"desc": "%s (HP×%.1f · DPS×%.1f)" % [str(td["desc"]), float(td["hp_mult"]), float(td["dps_mult"])]
			})
	return choices

static func apply_evolution(target: Dictionary, choice_id: String) -> void:
	if int(target["star"]) == 1:
		var cd := GameData.get_unit(choice_id)
		target["id"] = choice_id
		target["name"] = str(cd["name"])
		target["tags"] = cd["tags"]
		target["skill"] = str(cd["skill"])
		target["star"] = 2
		target["xp_next"] = 26
		target["max_hp"] = int(round(float(target["max_hp"]) * float(cd.get("hp_mult", 2.2))))
		target["hp"] = target["max_hp"]
		target["dps"] = int(round(float(target["dps"]) * float(cd.get("dps_mult", 2.2))))
		target["pop_angle"] = -PI * 0.5
	else:
		var td := GameData.get_tier3_def(choice_id)
		target["tier3_id"] = choice_id
		target["name"] = str(td["name"])
		target["star"] = 3
		target["xp_next"] = 10
		target["max_hp"] = int(round(float(target["max_hp"]) * float(td.get("hp_mult", 2.3)) * 0.80))
		target["hp"] = target["max_hp"]
		target["dps"] = int(round(float(target["dps"]) * float(td.get("dps_mult", 2.3)) * 0.80))
		target["crit_chance"] = float(target.get("crit_chance", 0.10)) + float(td.get("crit_bonus", 0.0))
		target["lifesteal"] = float(target.get("lifesteal", 0.0)) + float(td.get("ls_bonus", 0.0))
		target["atk_spd"] = float(target.get("atk_spd", 1.0)) + float(td.get("aspd_bonus", 0.0))
		target["armor"] = int(target.get("armor", 0)) + int(td.get("armor_bonus", 0))
		target["pop_angle"] = -PI * 0.5


const FAMILY_FOLD_TRAITS: Dictionary = {
	"warrior":  {"color": "#c89f72", "label": "방어+%d HP+%d", "armor": 2, "hp": 25},
	"archer":   {"color": "#3a9d78", "label": "공속+%d%%",      "aspd": 0.03},
	"spearman": {"color": "#4a78a8", "label": "치명+%d%%",      "crit": 0.02},
	"mage":     {"color": "#6b4c9a", "label": "쿨감+%d%%",      "cdr": 0.02},
	"cavalry":  {"color": "#f4b942", "label": "실드+%d",        "shield": 35},
	"duelist":  {"color": "#2ec4b6", "label": "치피+%d%% 흡혈+%d%%", "crit_dmg": 0.06, "lifesteal": 0.01},
}

static func calc_base_fold_value(target: Dictionary, sac: Dictionary) -> int:
	var same_fam := str(target.get("family", "")) == str(sac.get("family", ""))
	if int(sac.get("star", 1)) >= 2:
		return 8 if same_fam else 6
	return 2 if same_fam else 1

static func apply_fold_growth(target: Dictionary, sac: Dictionary, fold_gain: int) -> String:
	var same_fam := str(target.get("family", "")) == str(sac.get("family", ""))
	var sac_fam := str(sac.get("family", "warrior"))
	# 1) Common per-fold stat growth: +4% HP & +4% DPS per fold gained
	var mult := 1.0 + 0.04 * float(fold_gain)
	target["max_hp"] = int(round(float(target["max_hp"]) * mult))
	target["hp"] = int(target["max_hp"])
	target["dps"] = maxi(int(target["dps"]) + fold_gain, int(round(float(target["dps"]) * mult)))
	target["fold_total"] = int(target.get("fold_total", 0)) + fold_gain

	# 2) Record visual paper patch color (keep up to 4 recent sacrifice colors)
	var patches: Array = target.get("fold_patches", [])
	var tr: Dictionary = FAMILY_FOLD_TRAITS.get(sac_fam, FAMILY_FOLD_TRAITS["warrior"])
	patches.append(str(tr.get("color", "#f4b942")))
	if patches.size() > 4:
		patches = patches.slice(patches.size() - 4)
	target["fold_patches"] = patches

	# 3) Family-specific paper trait absorption (1.5x when same family!)
	var tmult := 1.5 if same_fam else 1.0
	var trait_msg := ""
	match sac_fam:
		"warrior":
			var a_add := maxi(1, int(round(float(tr["armor"]) * tmult)))
			var h_add := int(round(float(tr["hp"]) * tmult))
			target["armor"] = int(target.get("armor", 0)) + a_add
			target["max_hp"] = int(target["max_hp"]) + h_add
			target["hp"] = int(target["max_hp"])
			trait_msg = "방어+%d HP+%d" % [a_add, h_add]
		"archer":
			var s_add := float(tr["aspd"]) * tmult
			target["atk_spd"] = float(target.get("atk_spd", 1.0)) + s_add
			trait_msg = "공속+%d%%" % int(round(s_add * 100.0))
		"spearman":
			var c_add := float(tr["crit"]) * tmult
			target["crit_chance"] = minf(0.85, float(target.get("crit_chance", 0.10)) + c_add)
			trait_msg = "치명+%d%%" % int(round(c_add * 100.0))
		"mage":
			var cd_add := float(tr["cdr"]) * tmult
			target["cdr"] = minf(0.55, float(target.get("cdr", 0.0)) + cd_add)
			trait_msg = "쿨감+%d%%" % int(round(cd_add * 100.0))
		"cavalry":
			var sh_add := int(round(float(tr["shield"]) * tmult))
			target["start_shield"] = int(target.get("start_shield", 0)) + sh_add
			trait_msg = "실드+%d" % sh_add
		"duelist":
			var cdm := float(tr["crit_dmg"]) * tmult
			var ls := float(tr["lifesteal"]) * tmult
			target["crit_mult"] = float(target.get("crit_mult", 1.55)) + cdm
			target["lifesteal"] = minf(0.45, float(target.get("lifesteal", 0.0)) + ls)
			trait_msg = "치피+%d%% 흡혈+%d%%" % [int(round(cdm * 100.0)), int(round(ls * 100.0))]

	# 4) Same-family resonance milestone every 3 same-family folds
	if same_fam:
		var sf := int(target.get("same_folds", 0)) + 1
		target["same_folds"] = sf
		if sf % 3 == 0:
			target["atk_spd"] = float(target.get("atk_spd", 1.0)) + 0.05
			target["crit_chance"] = minf(0.85, float(target.get("crit_chance", 0.10)) + 0.03)
			trait_msg += " · 동종공명!"
	return trait_msg
