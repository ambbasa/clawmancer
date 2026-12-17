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
	"hero_cavalry": {"weapon": "weapon_mace", "offhand": "weapon_shield"},
	"hero_duelist": {"weapon": "weapon_rapier", "offhand": ""},
	"enemy_screw": {"weapon": "weapon_mace", "offhand": ""},
	"enemy_vac": {"weapon": "weapon_sword", "offhand": ""},
	"enemy_collector": {"weapon": "weapon_sword", "offhand": "weapon_shield"},
	"boss_red_stamp": {"weapon": "weapon_sword", "offhand": "weapon_shield"},
	"boss_shred_roller": {"weapon": "weapon_mace", "offhand": ""},
}

# Exact user-tuned socket transforms (bone, pos, rot_deg in EULER_ORDER_YXZ, scale).
# Hero 6-unit values are verbatim from commit 5eabaa22 (RIGGED_SOCKET_CFG).
const SOCKET_CFG: Dictionary = {
	"hero_warrior": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.031, -0.086, 0.047), "rot": Vector3(5.0, 77.0, -14.0), "scale": 0.48},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.0, -0.165, -0.141), "rot": Vector3(-6.0, 176.0, -1.0), "scale": 0.36},
	},
	"hero_archer": {
		"weapon": {"bone": "hand.L", "pos": Vector3(-0.078, 0.025, -0.255), "rot": Vector3(66.0, 97.0, 83.0), "scale": 0.56},
		"offhand": {"bone": "chest", "pos": Vector3(0.061, -0.138, -0.302), "rot": Vector3(0.0, 0.0, 41.0), "scale": 0.40},
	},
	"hero_spearman": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.0, -0.120, 0.094), "rot": Vector3(15.0, -109.0, 22.0), "scale": 0.64},
	},
	"hero_mage": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(0.031, -0.092, 0.051), "rot": Vector3(-5.0, 84.0, -8.0), "scale": 0.56},
	},
	"hero_cavalry": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.026, -0.082, -0.022), "rot": Vector3(5.0, -1.0, 4.0), "scale": 0.44},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.009, -0.138, -0.127), "rot": Vector3(-6.0, 156.0, 1.0), "scale": 0.34},
	},
	"hero_duelist": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.016, -0.091, -0.007), "rot": Vector3(2.0, -97.0, -3.0), "scale": 0.52},
	},
	"enemy_screw": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.020, -0.082, 0.020), "rot": Vector3(5.0, 0.0, 4.0), "scale": 0.40},
	},
	"enemy_vac": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.026, -0.086, 0.040), "rot": Vector3(5.0, 77.0, -12.0), "scale": 0.44},
	},
	"enemy_collector": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.026, -0.086, 0.040), "rot": Vector3(5.0, 77.0, -12.0), "scale": 0.44},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.004, -0.150, -0.130), "rot": Vector3(-6.0, 170.0, -1.0), "scale": 0.33},
	},
	"boss_red_stamp": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.030, -0.090, 0.045), "rot": Vector3(5.0, 77.0, -14.0), "scale": 0.52},
		"offhand": {"bone": "hand.L", "pos": Vector3(0.0, -0.165, -0.141), "rot": Vector3(-6.0, 176.0, -1.0), "scale": 0.40},
	},
	"boss_shred_roller": {
		"weapon": {"bone": "weapon_grip.R", "pos": Vector3(-0.026, -0.085, -0.015), "rot": Vector3(5.0, 0.0, 4.0), "scale": 0.54},
	},
}

static var _scene_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func has_loadout(def_id: String) -> bool:
	return UNIT_LOADOUTS.has(def_id)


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


static func _style_weapon_node(node: Node, strip_shadows: bool, tint: Color = Color.WHITE) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if strip_shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var key := "%d_%s" % [mat.get_instance_id(), tint.to_html(false)]
					if not _mat_cache.has(key):
						var dup := mat.duplicate() as StandardMaterial3D
						dup.albedo_color = dup.albedo_color * tint
						dup.metallic = maxf(dup.metallic, 0.22)
						dup.roughness = clampf(dup.roughness, 0.24, 0.40)
						dup.clearcoat_enabled = true
						dup.clearcoat = 0.38
						dup.clearcoat_roughness = 0.18
						_mat_cache[key] = dup
					mi.set_surface_override_material(s, _mat_cache[key])
	for c in node.get_children():
		_style_weapon_node(c, strip_shadows, tint)


static func attach_weapons(model: Node3D, def_id: String, initially_visible: bool, strip_shadows: bool) -> Array[Node3D]:
	var attached: Array[Node3D] = []
	if model == null or not UNIT_LOADOUTS.has(def_id):
		return attached
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return attached
	var skel := skels[0] as Skeleton3D
	var loadout: Dictionary = UNIT_LOADOUTS[def_id]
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
		var is_foe := def_id.begins_with("enemy_") or def_id.begins_with("boss_")
		var w_tint := Color(0.95, 0.56, 0.48) if (is_foe and asset_name == "weapon_shield") else (Color(0.86, 0.80, 0.80) if is_foe else Color.WHITE)
		_style_weapon_node(inst, strip_shadows, w_tint)
		inst.scale = Vector3.ONE * float(scfg.get("scale", slot["default_scale"]))
		inst.position = scfg.get("pos", Vector3.ZERO) as Vector3
		var rot_deg: Vector3 = scfg.get("rot", Vector3.ZERO) as Vector3
		inst.rotation_order = EULER_ORDER_YXZ
		inst.rotation = Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))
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
	for clip_name in ["attack", "hit", "death"]:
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
	if ap == null or not is_instance_valid(ap) or not ap.has_animation(clip):
		return
	var cur := String(ap.current_animation)
	if not force:
		if cur == "death":
			return
		if (cur == "attack" or cur == "hit") and ap.is_playing():
			return
		if cur == clip and ap.is_playing():
			ap.speed_scale = speed_scale
			return
	ap.speed_scale = speed_scale
	ap.play(clip, 0.10 if clip != "death" else 0.06)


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
