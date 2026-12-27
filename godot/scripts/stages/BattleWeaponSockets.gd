class_name BattleWeaponSockets
extends RefCounted

## Restores tuned 3D weapon & offhand GLB attachments onto battle_rigged/*.glb skeletons
## and drives their baked AnimationPlayer clips (idle, walk, attack, hit, death).
## Preserves the exact user-tuned 6-hero transforms from commit 5eabaa22 (YXZ Euler)
## plus calibrated sockets for armed enemies and bosses.

const WEAPON_DIR := "res://assets/battle_weapons/"

const UNIT_LOADOUTS: Dictionary = {
	"hero_warrior": {"weapon": "weapon_sword", "offhand": "weapon_shield"},
	"hero_archer": {"weapon": "weapon_bow", "offhand": "weapon_quiver"},
	"hero_spearman": {"weapon": "weapon_spear", "offhand": ""},
	"hero_mage": {"weapon": "weapon_staff", "offhand": ""},
	"hero_cavalry": {"weapon": "weapon_mace", "offhand": "weapon_cavalry_shield"},
	"hero_duelist": {"weapon": "weapon_rapier", "offhand": ""},
	"enemy_dust": {"weapon": "weapon_enemy_dust_dagger", "offhand": ""},
	"enemy_mold": {"weapon": "weapon_enemy_mold_staff", "offhand": ""},
	"enemy_screw": {"weapon": "weapon_enemy_screw_mace", "offhand": ""},
	"enemy_vac": {"weapon": "weapon_enemy_vac_sword", "offhand": ""},
	"enemy_collector": {"weapon": "weapon_enemy_collector_cleaver", "offhand": "weapon_enemy_collector_shield"},
	"boss_red_stamp": {"weapon": "weapon_boss_red_sword", "offhand": "weapon_boss_red_shield"},
	"boss_shred_roller": {"weapon": "weapon_boss_shred_hammer", "offhand": ""},
}

# Bespoke ★2 / ★3 branch loadouts (34 clean-UV weapon_t2_* / weapon_t3_* GLBs).
const BRANCH_LOADOUTS: Dictionary = {
	"paladin": {
		2: {"weapon": "weapon_t2_paladin_sword", "offhand": "weapon_t2_paladin_shield"},
		3: {"weapon": "weapon_t3_immortal_sword", "offhand": "weapon_t3_immortal_shield"},
	},
	"berserker": {
		2: {"weapon": "weapon_t2_berserker_axe", "offhand": ""},
		3: {"weapon": "weapon_t3_blood_axe", "offhand": ""},
	},
	"dragoon": {
		2: {"weapon": "weapon_t2_dragoon_spear", "offhand": ""},
		3: {"weapon": "weapon_t3_piercing_spear", "offhand": ""},
	},
	"sentinel": {
		2: {"weapon": "weapon_t2_sentinel_spear", "offhand": "weapon_t2_sentinel_shield"},
		3: {"weapon": "weapon_t3_bulwark_spear", "offhand": "weapon_t3_bulwark_shield"},
	},
	"lancer_knight": {
		2: {"weapon": "weapon_t2_lancer_mace", "offhand": ""},
		3: {"weapon": "weapon_t3_executioner_mace", "offhand": ""},
	},
	"clockwork_rider": {
		2: {"weapon": "weapon_t2_commander_mace", "offhand": "weapon_t2_commander_shield"},
		3: {"weapon": "weapon_t3_monarch_scepter", "offhand": "weapon_t3_monarch_shield"},
	},
	"assassin": {
		2: {"weapon": "weapon_t2_assassin_dagger", "offhand": ""},
		3: {"weapon": "weapon_t3_shadow_dirk", "offhand": ""},
	},
	"blademaster": {
		2: {"weapon": "weapon_t2_blademaster_rapier", "offhand": ""},
		3: {"weapon": "weapon_t3_peerless_rapier", "offhand": ""},
	},
	"marksman": {
		2: {"weapon": "weapon_t2_marksman_bow", "offhand": "weapon_t2_marksman_quiver"},
		3: {"weapon": "weapon_t3_divine_bow", "offhand": "weapon_t3_divine_quiver"},
	},
	"storm_ranger": {
		2: {"weapon": "weapon_t2_storm_bow", "offhand": "weapon_t2_storm_quiver"},
		3: {"weapon": "weapon_t3_meteor_bow", "offhand": "weapon_t3_meteor_quiver"},
	},
	"pyromancer": {
		2: {"weapon": "weapon_t2_pyromancer_staff", "offhand": ""},
		3: {"weapon": "weapon_t3_sage_staff", "offhand": ""},
	},
	"tesla_archmage": {
		2: {"weapon": "weapon_t2_arcane_staff", "offhand": ""},
		3: {"weapon": "weapon_t3_archmage_staff", "offhand": ""},
	},
}


# Calibrated socket transforms for 1.0m grip-origin / center-origin battle_weapons/*.glb on 5-head rigs.
const SOCKET_CFG: Dictionary = {
	"hero_warrior": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.004, 0.022, -0.006), "rot": Vector3(-0.7, -147.1, -5.7), "scale": 0.58},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.042, 0.012, -0.014), "rot": Vector3(38.8, 78.0, -122.4), "scale": 0.44},
	},
	"hero_archer": {
		"weapon": {"bone": "weapon_grip.L", "pos": Vector3(-0.004, 0.010, -0.010), "rot": Vector3(-40.6, -148.9, -39.6), "scale": 0.64},
		"offhand": {"bone": "chest", "pos": Vector3(-0.030, 0.052, -0.118), "rot": Vector3(-35.5, 71.7, -7.6), "scale": 0.38},
	},
	"hero_spearman": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.004, 0.010, 0.000), "rot": Vector3(-15.1, 125.8, -6.4), "scale": 0.88},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.042, 0.012, -0.014), "rot": Vector3(24.3, 127.9, -130.9), "scale": 0.44},
	},
	"hero_mage": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.006, 0.012, -0.004), "rot": Vector3(-68.1, -71.7, -113.5), "scale": 0.80},
	},
	"hero_cavalry": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.006, 0.012, 0.000), "rot": Vector3(-5.2, -150.1, -9.4), "scale": 0.56},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.042, 0.010, -0.014), "rot": Vector3(42.2, 74.1, -125.1), "scale": 0.44},
	},
	"hero_duelist": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.010, 0.024, -0.008), "rot": Vector3(40.1, -173.0, 15.0), "scale": 0.60},
	},
	"enemy_dust": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.012, 0.016, 0.006), "rot": Vector3(-28.6, -174.3, 4.2), "scale": 0.46},
	},
	"enemy_mold": {
		"weapon": {"bone": "weapon_grip.L", "pos": Vector3(0.008, 0.016, -0.010), "rot": Vector3(-7.1, -161.2, 14.4), "scale": 0.72},
	},
	"enemy_screw": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.016, 0.006, 0.000), "rot": Vector3(-5.1, 146.4, 22.2), "scale": 0.56},
	},
	"enemy_vac": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.014, 0.006, 0.004), "rot": Vector3(-2.4, -126.1, -12.8), "scale": 0.58},
	},
	"enemy_collector": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.008, -0.010, 0.004), "rot": Vector3(6.3, -115.9, 35.4), "scale": 0.58},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.044, 0.016, 0.016), "rot": Vector3(-26.1, 51.6, -143.8), "scale": 0.42},
	},
	"boss_red_stamp": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.016, 0.006, -0.008), "rot": Vector3(-37.9, 126.1, 22.9), "scale": 0.72},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.044, 0.008, -0.012), "rot": Vector3(14.8, 136.3, -140.2), "scale": 0.46},
	},
	"boss_shred_roller": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.022, -0.012, 0.004), "rot": Vector3(-38.8, 115.1, 27.6), "scale": 0.80},
	},
}

# T2/T3 spears & staves are exported with center-origin Y=[-0.50, +0.50], whereas T1 sockets expect grip-origin Y=[-0.18, +0.82].
const CENTER_ORIGIN_POLE_WEAPONS: Array[String] = [
	"weapon_t2_dragoon_spear", "weapon_t3_piercing_spear",
	"weapon_t2_sentinel_spear", "weapon_t3_bulwark_spear",
	"weapon_t2_pyromancer_staff", "weapon_t3_sage_staff",
	"weapon_t2_arcane_staff", "weapon_t3_archmage_staff",
]

static var _scene_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func has_loadout(def_id: String) -> bool:
	return UNIT_LOADOUTS.has(def_id)


static func resolve_hero_glb(_def_id: String, star: int, branch: String, fallback_path: String) -> String:
	if star >= 2 and branch != "":
		var tier := clampi(star, 2, 3)
		var cand := "res://assets/battle_rigged/hero_%s_%dstar.glb" % [branch, tier]
		if ResourceLoader.exists(cand):
			return cand
	return fallback_path


static func resolve_loadout(def_id: String, star: int = 1, branch: String = "") -> Dictionary:
	var base: Dictionary = UNIT_LOADOUTS.get(def_id, {})
	if star >= 2 and branch != "" and BRANCH_LOADOUTS.has(branch):
		var tier := clampi(star, 2, 3)
		var tier_map: Dictionary = BRANCH_LOADOUTS[branch]
		if tier_map.has(tier):
			var br_lo: Dictionary = tier_map[tier]
			var w_name := String(br_lo.get("weapon", ""))
			var o_name := String(br_lo.get("offhand", ""))
			var resolved := {
				"weapon": w_name if (w_name != "" and ResourceLoader.exists(WEAPON_DIR + w_name + ".glb")) else String(base.get("weapon", "")),
				"offhand": o_name if (o_name != "" and ResourceLoader.exists(WEAPON_DIR + o_name + ".glb")) else ("" if br_lo.has("offhand") and o_name == "" else String(base.get("offhand", ""))),
			}
			return resolved
	return base


static func get_expected_slots(def_id: String) -> Array[String]:
	var slots: Array[String] = []
	if not UNIT_LOADOUTS.has(def_id):
		return slots
	var lo: Dictionary = UNIT_LOADOUTS[def_id]
	if String(lo.get("weapon", "")) != "":
		slots.append("weapon")
	if String(lo.get("offhand", "")) != "":
		slots.append("offhand")
	return slots


static func _pick_bone(skel: Skeleton3D, preferred: String, fallbacks: Array[String]) -> String:
	if preferred != "" and skel.find_bone(preferred) >= 0:
		return preferred
	for fb: String in fallbacks:
		if skel.find_bone(fb) >= 0:
			return fb
	return ""


static func _load_weapon_scene(weapon_name: String) -> PackedScene:
	var path := WEAPON_DIR + weapon_name + ".glb"
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _scene_cache[path] as PackedScene


const BRANCH_ENCHANT_COLORS: Dictionary = {
	"paladin": Color("#fbbf24"),
	"berserker": Color("#ef4444"),
	"marksman": Color("#34d399"),
	"storm_ranger": Color("#38bdf8"),
	"sentinel": Color("#60a5fa"),
	"dragoon": Color("#f97316"),
	"pyromancer": Color("#fb923c"),
	"tesla_archmage": Color("#a855f7"),
	"lancer_knight": Color("#facc15"),
	"clockwork_rider": Color("#f59e0b"),
	"assassin": Color("#e879f9"),
	"blademaster": Color("#22d3ee"),
}


static func _style_weapon_node(node: Node, _strip_shadows: bool, tint: Color = Color.WHITE, allow_cc: bool = false, star: int = 1, enchant_col: Color = Color("#f5c84c")) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var key := "%d_%s_%d_s%d_%s" % [mat.get_instance_id(), tint.to_html(false), 1 if allow_cc else 0, clampi(star, 1, 3), enchant_col.to_html(false)]
					if not _mat_cache.has(key):
						var dup := mat.duplicate() as StandardMaterial3D
						dup.albedo_color = dup.albedo_color * tint
						dup.clearcoat_enabled = allow_cc
						dup.clearcoat = 0.42 if allow_cc else 0.0
						dup.clearcoat_roughness = 0.16
						if star >= 3:
							dup.metallic = maxf(dup.metallic, 0.62)
							dup.roughness = clampf(dup.roughness, 0.14, 0.24)
							dup.rim_enabled = true
							dup.rim = 0.56
							dup.rim_tint = 0.72
							dup.emission_enabled = true
							dup.emission = enchant_col
							dup.emission_energy_multiplier = 0.52
						elif star == 2:
							dup.metallic = maxf(dup.metallic, 0.48)
							dup.roughness = clampf(dup.roughness, 0.16, 0.28)
							dup.rim_enabled = true
							dup.rim = 0.36
							dup.rim_tint = 0.55
						else:
							dup.metallic = maxf(dup.metallic, 0.26)
							dup.roughness = clampf(dup.roughness, 0.22, 0.38)
						_mat_cache[key] = dup
					mi.set_surface_override_material(s, _mat_cache[key])
	for c in node.get_children():
		_style_weapon_node(c, _strip_shadows, tint, allow_cc, star, enchant_col)


static func attach_weapons(model: Node3D, def_id: String, initially_visible: bool, strip_shadows: bool, allow_clearcoat: bool = false, weapon_tint: Color = Color.WHITE, star: int = 1, branch: String = "") -> Array[Node3D]:
	var attached: Array[Node3D] = []
	if model == null or not UNIT_LOADOUTS.has(def_id):
		return attached
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return attached
	var skel := skels[0] as Skeleton3D
	var loadout: Dictionary = resolve_loadout(def_id, star, branch)
	var unit_socks: Dictionary = SOCKET_CFG.get(def_id, {})

	var slot_defs := [
		{"key": "weapon", "asset": String(loadout.get("weapon", "")), "fallbacks": ["weapon_grip.R", "weapon_grip.L", "hand.R", "hand.L"] as Array[String], "default_scale": 0.48},
		{"key": "offhand", "asset": String(loadout.get("offhand", "")), "fallbacks": ["hand.L", "chest", "hand.R"] as Array[String], "default_scale": 0.36},
	]
	for slot in slot_defs:
		var asset_name: String = String(slot["asset"])
		if asset_name == "":
			continue
		var ps := _load_weapon_scene(asset_name)
		if ps == null:
			continue
		var key: String = String(slot["key"])
		var scfg: Dictionary = unit_socks.get(key, {})
		var pref_bone := String(scfg.get("bone", "chest" if asset_name == "weapon_quiver" else ""))
		var bone_name := _pick_bone(skel, pref_bone, slot["fallbacks"] as Array[String])
		if bone_name == "":
			continue

		var ba := BoneAttachment3D.new()
		ba.name = "Socket_" + key
		ba.bone_name = bone_name
		ba.visible = initially_visible
		skel.add_child(ba)

		var inst := ps.instantiate() as Node3D
		if inst == null:
			ba.queue_free()
			continue
		var ench_col: Color = BRANCH_ENCHANT_COLORS.get(branch, Color("#f5c84c"))
		_style_weapon_node(inst, strip_shadows, weapon_tint, allow_clearcoat, star, ench_col)
		inst.scale = Vector3.ONE * float(scfg.get("scale", slot["default_scale"]))
		inst.position = scfg.get("pos", Vector3.ZERO) as Vector3
		var rot_deg: Vector3 = scfg.get("rot", Vector3.ZERO) as Vector3
		inst.rotation_order = EULER_ORDER_YXZ
		inst.rotation = Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))
		if asset_name in CENTER_ORIGIN_POLE_WEAPONS:
			# Shift center-origin polearm/staff along its scaled local +Y axis by +0.32 to match T1 grip origin [-0.18, +0.82]
			inst.position += inst.basis.y * 0.32
		ba.add_child(inst)
		attached.append(ba)
	return attached


static func init_rig_anim(model: Node3D, active: bool) -> AnimationPlayer:
	if model == null:
		return null
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return null
	var ap := aps[0] as AnimationPlayer
	for clip_name in ["idle", "walk"]:
		if ap.has_animation(clip_name):
			var anim := ap.get_animation(clip_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
	for clip_name in ["attack", "skill", "skill2", "hit", "death"]:
		if ap.has_animation(clip_name):
			var anim := ap.get_animation(clip_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE
	if ap.has_animation("idle"):
		ap.play("idle")
		var anim_len := ap.get_animation("idle").length
		if anim_len > 0.05:
			ap.seek(randf_range(0.0, anim_len), true)
	ap.active = active
	return ap


static func play_rig_anim(actor: Dictionary, clip: String, force: bool = false, speed_scale: float = 1.0) -> void:
	var ap: AnimationPlayer = actor.get("anim_player") as AnimationPlayer
	if ap == null or not is_instance_valid(ap):
		return
	var target_clip := clip
	if target_clip == "skill2" and not ap.has_animation("skill2"):
		target_clip = "skill"
	if target_clip == "skill" and not ap.has_animation("skill"):
		target_clip = "attack"
	if not ap.has_animation(target_clip):
		return
	var cur := String(ap.current_animation)
	if not force:
		if cur == "death":
			return
		if (cur == "attack" or cur == "skill" or cur == "skill2" or cur == "hit") and ap.is_playing():
			return
		if cur == target_clip and ap.is_playing():
			ap.speed_scale = speed_scale
			return
	ap.speed_scale = speed_scale
	ap.play(target_clip, 0.10 if target_clip != "death" else 0.06)


static func set_actor_stage_active(actor: Dictionary, active: bool) -> void:
	var hp_bar: Node3D = actor.get("hp_bar") as Node3D
	if hp_bar != null and is_instance_valid(hp_bar):
		hp_bar.visible = active
	var badge: Node3D = actor.get("badge") as Node3D
	if badge != null and is_instance_valid(badge):
		badge.visible = active
	var weapons: Array = actor.get("weapons", [])
	for w in weapons:
		if w is Node3D and is_instance_valid(w):
			(w as Node3D).visible = active
	var ap: AnimationPlayer = actor.get("anim_player") as AnimationPlayer
	if ap != null and is_instance_valid(ap):
		ap.active = active
