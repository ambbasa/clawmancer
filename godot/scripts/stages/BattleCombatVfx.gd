class_name BattleCombatVfx
extends RefCounted

## Stepped-clock deterministic combat VFX engine for Clawmancer (Sprint B R5).
## 6 unmistakable weapon-specific combat signatures with zero asset cloning:
## - Warrior: wide horizontal dark-crimson/gold broadsword cleave + scorch + steel sparks
## - Archer: emerald bowstring charge + dark-framed arrow wake + radial piercing exit burst
## - Spearman: razor-slender dark-navy/cyan piercing spear lance + thin speed rings + ice shards
## - Mage: wand-tip crackling charge + spinning arcane star-bolt + tight branching lightning + rune scorch
## - Cavalry: blunt overhead mace smite pillar + concussive ground shock-ring + molten cracks + rock chunks
## - Duelist: razor-slender dark-teal dual X-cross rapier blades visible right on contact + steel sparks
## Zero additive washout blobs, zero full-body windup washes, zero f01 spawn flashes, zero engine tweens.

const SLASH_SHADER_PATH := "res://scripts/shaders/weapon_slash_ribbon.gdshader"
const CRATER_SHADER_PATH := "res://scripts/shaders/impact_decal_cool.gdshader"
const SHOCKWAVE_SHADER_PATH := "res://scripts/shaders/skill_shockwave_disc.gdshader"

# Measured from real Skeleton3D bone apexes across all 13 battle_rigged/*.glb clips.
const ATTACK_SCHEDULE: Dictionary = {
	"hero_warrior":      {"clip_len": 0.733, "hit_norm_t": 0.44, "ranged": false, "proj_speed": 0.0, "style": "warrior_slash"},
	"hero_archer":       {"clip_len": 0.800, "hit_norm_t": 0.36, "ranged": true,  "proj_speed": 8.6, "style": "archer_arrow"},
	"hero_spearman":     {"clip_len": 0.800, "hit_norm_t": 0.46, "ranged": false, "proj_speed": 0.0, "style": "spear_thrust"},
	"hero_mage":         {"clip_len": 0.800, "hit_norm_t": 0.38, "ranged": true,  "proj_speed": 7.6, "style": "mage_arcane"},
	"hero_cavalry":      {"clip_len": 0.733, "hit_norm_t": 0.46, "ranged": false, "proj_speed": 0.0, "style": "cavalry_slam"},
	"hero_duelist":      {"clip_len": 0.733, "hit_norm_t": 0.42, "ranged": false, "proj_speed": 0.0, "style": "duelist_xcross"},
	"enemy_dust":        {"clip_len": 0.667, "hit_norm_t": 0.46, "ranged": false, "proj_speed": 0.0, "style": "enemy_slash"},
	"enemy_mold":        {"clip_len": 0.667, "hit_norm_t": 0.46, "ranged": true,  "proj_speed": 6.4, "style": "enemy_bolt"},
	"enemy_screw":       {"clip_len": 0.733, "hit_norm_t": 0.46, "ranged": false, "proj_speed": 0.0, "style": "enemy_smash"},
	"enemy_vac":         {"clip_len": 0.733, "hit_norm_t": 0.46, "ranged": false, "proj_speed": 0.0, "style": "enemy_slash"},
	"enemy_collector":   {"clip_len": 0.667, "hit_norm_t": 0.46, "ranged": true,  "proj_speed": 6.2, "style": "mortar_shell"},
	"boss_red_stamp":    {"clip_len": 0.867, "hit_norm_t": 0.40, "ranged": false, "proj_speed": 0.0, "style": "boss_cleave"},
	"boss_shred_roller": {"clip_len": 0.833, "hit_norm_t": 0.40, "ranged": false, "proj_speed": 0.0, "style": "boss_crush"},
}

static var _slash_shader: Shader = null
static var _crater_shader: Shader = null
static var _shockwave_shader: Shader = null
static var _tex_brush: ImageTexture = null
static var _tex_crater: ImageTexture = null
static var _tex_glow: ImageTexture = null
static var _mesh_arc_wide: ArrayMesh = null
static var _mesh_arc_rapier: ArrayMesh = null
static var _mesh_smite_pillar: ArrayMesh = null
static var _mesh_lance_needle: ArrayMesh = null
static var _mesh_trail_strip: ArrayMesh = null
static var _mesh_glint_star: ArrayMesh = null
static var _mesh_quad: QuadMesh = null
static var _mesh_spark_needle: ArrayMesh = null
static var _mesh_rock_shard: ArrayMesh = null
static var _mesh_thin_ring: TorusMesh = null
static var _mesh_sphere: SphereMesh = null
static var _mesh_arrow_shaft: CylinderMesh = null
static var _mesh_arrow_tip: CylinderMesh = null
static var _mesh_arrow_fin: QuadMesh = null
static var _mesh_lightning_out: Array[ArrayMesh] = []
static var _mesh_lightning_core: Array[ArrayMesh] = []

const MAX_FX_WEB_PHONE := 32
const MAX_FX_STEAM := 84
const MAX_ACTIVE_CRATER_DECALS := 6
const CRATER_MAX_ALPHA := 0.45

var _vfx_root: Node3D = null
var _light_pool: ImpactLightPool = null
var _particle_pool: ImpactParticlePool = null
var _fx_list: Array[Dictionary] = []
var _projectiles: Array[Dictionary] = []
var _delayed_fx: Array[Dictionary] = []
var _proj_pools: Dictionary = {
	"archer_arrow": [],
	"mage_arcane": [],
	"enemy_orb": [],
	"meteor": [],
}
var _pools: Dictionary = {
	"spark_unshaded": [],
	"rock_chunk": [],
	"dust_wisp": [],
	"ring": [],
	"core_flash": [],
	"ground_glow": [],
	"slash": [],
	"crater": [],
	"shockwave": [],
	"lightning_out": [],
	"lightning_core": [],
	"windup_rim": [],
	"windup_star": [],
	"essence": [],
	"ascend_ring": [],
}
var _shaders_prewarmed: bool = false


func _is_lightweight() -> bool:
	return ProfileManager != null and ProfileManager.is_lightweight()


func _max_fx_budget() -> int:
	return MAX_FX_WEB_PHONE if _is_lightweight() else MAX_FX_STEAM


func _make_pool_material(pool_key: String) -> Material:
	match pool_key:
		"slash":
			var sm := ShaderMaterial.new()
			sm.shader = _slash_shader
			sm.set_shader_parameter("u_noise_tex", _tex_brush)
			return sm
		"crater":
			var sm_c := ShaderMaterial.new()
			sm_c.shader = _crater_shader
			sm_c.set_shader_parameter("u_crater_tex", _tex_crater)
			return sm_c
		"shockwave":
			var sm_sw := ShaderMaterial.new()
			sm_sw.shader = _shockwave_shader
			sm_sw.set_shader_parameter("u_noise_tex", _tex_brush)
			return sm_sw
		"rock_chunk":
			var m_rc := StandardMaterial3D.new()
			m_rc.albedo_color = Color("#3b2f28")
			m_rc.emission_enabled = false
			m_rc.roughness = 0.88
			m_rc.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			m_rc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_rc.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			m_rc.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			return m_rc
		"spark_unshaded":
			var m_sp := StandardMaterial3D.new()
			m_sp.albedo_texture = null
			m_sp.emission_enabled = true
			m_sp.emission_energy_multiplier = 2.2
			m_sp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_sp.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_sp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_sp.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			m_sp.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			return m_sp
		"dust_wisp":
			var m_dw := StandardMaterial3D.new()
			m_dw.albedo_texture = _tex_glow
			m_dw.emission_enabled = false
			m_dw.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_dw.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_dw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_dw.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m_dw.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			return m_dw
		"lightning_out":
			var m_lo := StandardMaterial3D.new()
			m_lo.emission_enabled = true
			m_lo.emission_energy_multiplier = 1.25
			m_lo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_lo.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_lo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_lo.cull_mode = BaseMaterial3D.CULL_DISABLED
			m_lo.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m_lo.render_priority = 1
			return m_lo
		"lightning_core":
			var m_lc := StandardMaterial3D.new()
			m_lc.emission_enabled = true
			m_lc.emission_energy_multiplier = 2.5
			m_lc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_lc.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_lc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_lc.cull_mode = BaseMaterial3D.CULL_DISABLED
			m_lc.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m_lc.render_priority = 3
			return m_lc
		"windup_rim":
			var m_wr := StandardMaterial3D.new()
			m_wr.emission_enabled = false
			m_wr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_wr.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_wr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_wr.cull_mode = BaseMaterial3D.CULL_DISABLED
			m_wr.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m_wr.render_priority = 1
			return m_wr
		"windup_star":
			var m_ws := StandardMaterial3D.new()
			m_ws.emission_enabled = true
			m_ws.emission_energy_multiplier = 2.0
			m_ws.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_ws.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_ws.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_ws.cull_mode = BaseMaterial3D.CULL_DISABLED
			m_ws.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m_ws.render_priority = 2
			return m_ws
		"essence", "ascend_ring":
			var m_ea := StandardMaterial3D.new()
			m_ea.emission_enabled = true
			m_ea.emission_energy_multiplier = 2.6
			m_ea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_ea.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_ea.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			return m_ea
		_:
			var m_def := StandardMaterial3D.new()
			m_def.emission_enabled = true
			m_def.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_def.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m_def.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			return m_def


func _acquire_pooled_mesh(pool_key: String, mesh: Mesh) -> Dictionary:
	var bucket: Array = _pools.get(pool_key, [])
	while not bucket.is_empty():
		var entry: Dictionary = bucket.pop_back()
		var raw_n: Variant = entry.get("node")
		if is_instance_valid(raw_n) and raw_n is MeshInstance3D:
			var mi := raw_n as MeshInstance3D
			mi.mesh = mesh
			mi.rotation = Vector3.ZERO
			mi.scale = Vector3.ONE
			if mi.get_parent() == null and _vfx_root != null:
				_vfx_root.add_child(mi)
			mi.visible = true
			return entry
	var mi_new := MeshInstance3D.new()
	mi_new.mesh = mesh
	mi_new.set_meta("pooled_vfx", true)
	mi_new.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_new.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat_new := _make_pool_material(pool_key)
	mi_new.material_override = mat_new
	if _vfx_root != null:
		_vfx_root.add_child(mi_new)
	return {"node": mi_new, "mat": mat_new, "pool_key": pool_key}


func _release_fx_entry(fx: Dictionary) -> void:
	var raw_n: Variant = fx.get("node")
	if not is_instance_valid(raw_n):
		return
	var rig_kind: String = String(fx.get("rig_kind", ""))
	if rig_kind != "" and _proj_pools.has(rig_kind):
		var rig_data: Dictionary = fx.get("rig", {})
		_release_projectile_rig(rig_kind, rig_data)
		return
	var n := raw_n as Node
	var pk: String = String(fx.get("pool_key", ""))
	if pk != "" and _pools.has(pk):
		var bucket: Array = _pools[pk]
		var max_keep := 24 if pk == "spark_unshaded" else 12
		if bucket.size() < max_keep:
			(n as Node3D).visible = false
			bucket.append({"node": n, "mat": fx.get("mat"), "pool_key": pk})
			return
	n.queue_free()


func _make_unshaded_opaque_mat(energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _make_pbr_opaque_emissive_mat(roughness: float, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = roughness
	m.emission_enabled = true
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _acquire_projectile_rig(kind: String) -> Dictionary:
	var bucket: Array = _proj_pools.get(kind, [])
	while not bucket.is_empty():
		var cached: Dictionary = bucket.pop_back()
		var raw_h: Variant = cached.get("node")
		if is_instance_valid(raw_h) and raw_h is Node3D:
			var h := raw_h as Node3D
			h.rotation = Vector3.ZERO
			h.scale = Vector3.ONE
			if h.get_parent() == null and _vfx_root != null:
				_vfx_root.add_child(h)
			h.visible = true
			return cached
	var holder := Node3D.new()
	holder.set_meta("pooled_vfx", true)
	holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rig: Dictionary = {"node": holder, "kind": kind}
	match kind:
		"archer_arrow":
			var shaft := MeshInstance3D.new()
			shaft.mesh = _mesh_arrow_shaft
			shaft.rotation.x = PI * 0.5
			var s_mat := _make_pbr_opaque_emissive_mat(0.52, 0.04)
			s_mat.albedo_color = Color("#5c3a1e")
			s_mat.emission = Color("#5c3a1e")
			shaft.material_override = s_mat
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(shaft)

			var tip := MeshInstance3D.new()
			tip.mesh = _mesh_arrow_tip
			tip.rotation.x = -PI * 0.5
			tip.position.z = -0.24
			var t_mat := _make_unshaded_opaque_mat(1.5)
			t_mat.albedo_color = Color("#f8fafc")
			tip.material_override = t_mat
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(tip)

			var f_mat := _make_pbr_opaque_emissive_mat(0.52, 1.4)
			for rot_z: float in [0.0, PI * 0.5]:
				var fin := MeshInstance3D.new()
				fin.mesh = _mesh_arrow_fin
				fin.position.z = 0.17
				fin.rotation = Vector3(PI * 0.5, 0.0, rot_z)
				fin.material_override = f_mat
				fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(fin)

			var collar := MeshInstance3D.new()
			collar.mesh = _mesh_thin_ring
			collar.rotation.x = PI * 0.5
			collar.position.z = -0.08
			var cm := _make_unshaded_opaque_mat(2.4)
			collar.material_override = cm
			collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			collar.visible = false
			holder.add_child(collar)

			var tr := _attach_trail_ribbon(holder, Color("#052e16"), Color("#ecfccb"), Color("#15803d"), 0.14, 0.19, 2.15)
			rig["tip_mat"] = t_mat
			rig["fin_mat"] = f_mat
			rig["collar"] = collar
			rig["collar_mat"] = cm
			rig["ribbon_mat"] = tr["mat"]
			rig["trail_node"] = tr["node"]
		"mage_arcane":
			var star_outer := MeshInstance3D.new()
			star_outer.mesh = _mesh_glint_star
			star_outer.scale = Vector3.ONE * 0.22
			var so_mat := StandardMaterial3D.new()
			so_mat.emission_enabled = true
			so_mat.emission_energy_multiplier = 1.45
			so_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			so_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			so_mat.render_priority = 1
			star_outer.material_override = so_mat
			star_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(star_outer)

			var star_core := MeshInstance3D.new()
			star_core.mesh = _mesh_glint_star
			star_core.scale = Vector3.ONE * 0.13
			var c_mat := _make_unshaded_opaque_mat(2.8)
			c_mat.render_priority = 2
			star_core.material_override = c_mat
			star_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(star_core)

			var halo := MeshInstance3D.new()
			halo.mesh = _mesh_thin_ring
			halo.scale = Vector3.ONE * 0.42
			halo.rotation = Vector3(deg_to_rad(52.0), 0.0, deg_to_rad(25.0))
			var hm := _make_unshaded_opaque_mat(2.6)
			halo.material_override = hm
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halo.visible = false
			star_outer.add_child(halo)

			var tr_m := _attach_trail_ribbon(holder, Color("#240b4c"), Color("#fef3c7"), Color("#9333ea"), 0.14, 0.22, 2.2)
			rig["star_outer"] = star_outer
			rig["outer_mat"] = so_mat
			rig["core_mat"] = c_mat
			rig["halo"] = halo
			rig["halo_mat"] = hm
			rig["ribbon_mat"] = tr_m["mat"]
			rig["trail_node"] = tr_m["node"]
		"enemy_orb":
			var orb := MeshInstance3D.new()
			orb.mesh = _mesh_sphere
			var om := _make_unshaded_opaque_mat(1.9)
			orb.material_override = om
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(orb)
			var tr_e := _attach_trail_ribbon(holder, Color("#451a03"), Color("#fef08a"), Color("#d97706"), 0.12, 0.14, 1.7)
			rig["orb"] = orb
			rig["orb_mat"] = om
			rig["ribbon_mat"] = tr_e["mat"]
			rig["trail_node"] = tr_e["node"]
		"meteor":
			var core := MeshInstance3D.new()
			core.mesh = _mesh_sphere
			var mat_m := _make_unshaded_opaque_mat(2.8)
			mat_m.albedo_color = Color("#ff5a1f")
			mat_m.emission = Color("#ff7b29")
			core.material_override = mat_m
			core.scale = Vector3.ONE * 0.55
			core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(core)
			var tr_met := _attach_trail_ribbon(holder, Color("#450a0a"), Color("#fff7d6"), Color("#ff5a1f"), 1.35, 0.34, 2.3)
			var tn_met: Node3D = tr_met["node"] as Node3D
			if tn_met != null:
				tn_met.rotation = Vector3(deg_to_rad(-65.0), 0.0, 0.0)
			rig["ribbon_mat"] = tr_met["mat"]
			rig["trail_node"] = tn_met
	if _vfx_root != null:
		_vfx_root.add_child(holder)
	return rig


func _release_projectile_rig(kind: String, rig: Dictionary) -> void:
	var raw_h: Variant = rig.get("node")
	if not is_instance_valid(raw_h):
		return
	var h := raw_h as Node3D
	if _proj_pools.has(kind):
		var bucket: Array = _proj_pools[kind]
		if bucket.size() < 10:
			h.visible = false
			bucket.append(rig)
			return
	h.queue_free()


func _evict_if_over_budget(reserve: int = 1) -> void:
	var cap := _max_fx_budget()
	while _fx_list.size() + reserve > cap and not _fx_list.is_empty():
		# Prefer evicting oldest decorative FX (spark/dust/glow/ring/core_flash/crater) first
		var evict_idx := 0
		for i in range(_fx_list.size()):
			var k: String = String(_fx_list[i].get("kind", ""))
			if k in ["spark", "dust_wisp", "ground_glow", "ring", "core_flash", "crater"]:
				evict_idx = i
				break
		var old_fx: Dictionary = _fx_list[evict_idx]
		_fx_list.remove_at(evict_idx)
		_release_fx_entry(old_fx)


func dispose_pools() -> void:
	clear()
	for pk in _pools.keys():
		var bucket: Array = _pools[pk]
		for entry in bucket:
			var raw_n: Variant = entry.get("node")
			if is_instance_valid(raw_n):
				(raw_n as Node).free()
		bucket.clear()
	for rk in _proj_pools.keys():
		var pbucket: Array = _proj_pools[rk]
		for entry in pbucket:
			var raw_h: Variant = entry.get("node")
			if is_instance_valid(raw_h):
				(raw_h as Node).free()
		pbucket.clear()


func _prewarm_shaders() -> void:
	# Handled inside the camera frustum at boot by ShaderWarmup.gd (zero culled wasted nodes).
	_shaders_prewarmed = true


func bind_root(root_node: Node3D) -> void:
	_vfx_root = root_node
	_ensure_assets()
	_prewarm_shaders()
	if _vfx_root != null:
		if _light_pool == null or not is_instance_valid(_light_pool):
			_light_pool = ImpactLightPool.new()
			_vfx_root.add_child(_light_pool)
		if _particle_pool == null or not is_instance_valid(_particle_pool):
			_particle_pool = ImpactParticlePool.new()
			_vfx_root.add_child(_particle_pool)


static func get_schedule(def_id: String) -> Dictionary:
	return ATTACK_SCHEDULE.get(def_id, {"clip_len": 0.733, "hit_norm_t": 0.45, "ranged": false, "proj_speed": 0.0, "style": "enemy_slash"})


static func get_contact_delay(def_id: String, anim_speed: float) -> float:
	var sc := get_schedule(def_id)
	var spd := maxf(0.5, anim_speed)
	return clampf(float(sc["clip_len"]) * float(sc["hit_norm_t"]) / spd, 0.08, 0.55)


func clear() -> void:
	for fx in _fx_list:
		_release_fx_entry(fx)
	_fx_list.clear()
	for pr in _projectiles:
		if not bool(pr.get("headless", false)):
			_release_projectile_rig(String(pr.get("rig_kind", "enemy_orb")), pr.get("rig", {}))
	_projectiles.clear()
	_delayed_fx.clear()
	if _light_pool != null and is_instance_valid(_light_pool):
		_light_pool.clear_all()
	if _particle_pool != null and is_instance_valid(_particle_pool):
		_particle_pool.clear_all()


func get_active_vfx_count() -> int:
	return _fx_list.size() + _projectiles.size() + _delayed_fx.size()


func _resolve_weapon_pos(weapon_ba: Node3D, owner_node: Node3D, tip_off: Vector3, fallback_off: Vector3) -> Vector3:
	if _vfx_root != null and is_instance_valid(weapon_ba) and weapon_ba.is_inside_tree():
		var w_local := _vfx_root.to_local(weapon_ba.global_position)
		if is_instance_valid(owner_node):
			w_local += tip_off.rotated(Vector3.UP, owner_node.rotation.y)
		return w_local
	if is_instance_valid(owner_node):
		return owner_node.position + fallback_off.rotated(Vector3.UP, owner_node.rotation.y)
	return Vector3.ZERO


func update(dt: float) -> void:
	if dt <= 0.0:
		return
	if _light_pool != null and is_instance_valid(_light_pool):
		_light_pool.update_lights(dt)
	if _particle_pool != null and is_instance_valid(_particle_pool):
		_particle_pool.update_particles(dt)
	# 1. Delayed accents (Duelist 2nd X blade, Mage pre-launch wand crackle)
	var di := _delayed_fx.size() - 1
	while di >= 0:
		var item := _delayed_fx[di]
		item["delay"] = float(item["delay"]) - dt
		if float(item["delay"]) <= 0.0:
			var cb: Callable = item["cb"]
			_delayed_fx.remove_at(di)
			if cb.is_valid():
				cb.call()
		di -= 1

	# 2. Advance projectiles with dynamically extending dark-framed trails
	var pi := _projectiles.size() - 1
	while pi >= 0:
		var pr := _projectiles[pi]
		if bool(pr.get("headless", false)):
			var th: float = float(pr["t"]) + dt / maxf(0.05, float(pr["dur"]))
			pr["t"] = th
			var target_h: Dictionary = pr["target"]
			var start_h: Vector3 = pr["start_pos"]
			var end_h: Vector3 = pr["end_pos"]
			if not target_h.is_empty() and bool(target_h.get("alive", false)):
				var tnh: Node3D = target_h.get("node") as Node3D
				if is_instance_valid(tnh):
					var to_th := tnh.position - start_h
					to_th.y = 0.0
					var dir_th := to_th.normalized() if to_th.length_squared() > 0.0001 else Vector3.RIGHT
					end_h = tnh.position - dir_th * float(pr.get("surface_off", 0.32)) + Vector3(0.0, float(pr["end_y"]), 0.0)
					pr["end_pos"] = end_h
			if th >= 1.0:
				var arrive_h := (end_h - start_h)
				arrive_h.y = 0.0
				if arrive_h.length_squared() < 0.001:
					arrive_h = Vector3.RIGHT
				else:
					arrive_h = arrive_h.normalized()
				var cb_h: Callable = pr["on_arrive"]
				_projectiles.remove_at(pi)
				if cb_h.is_valid():
					cb_h.call(end_h, arrive_h)
			pi -= 1
			continue
		var node: Node3D = pr["node"]
		if not is_instance_valid(node):
			_projectiles.remove_at(pi)
			pi -= 1
			continue
		var t: float = float(pr["t"]) + dt / maxf(0.05, float(pr["dur"]))
		pr["t"] = t
		var target_actor: Dictionary = pr["target"]
		var start_pos: Vector3 = pr["start_pos"]
		var end_pos: Vector3 = pr["end_pos"]
		if not target_actor.is_empty() and bool(target_actor.get("alive", false)):
			var tn: Node3D = target_actor.get("node") as Node3D
			if is_instance_valid(tn):
				var to_t := tn.position - start_pos
				to_t.y = 0.0
				var dir_t := to_t.normalized() if to_t.length_squared() > 0.0001 else Vector3.RIGHT
				end_pos = tn.position - dir_t * float(pr.get("surface_off", 0.32)) + Vector3(0.0, float(pr["end_y"]), 0.0)
				pr["end_pos"] = end_pos
		var tc := clampf(t, 0.0, 1.0)
		var pos := start_pos.lerp(end_pos, tc)
		pos.y += sin(tc * PI) * float(pr["arc_h"])
		var prev_pos: Vector3 = pr["prev_pos"]
		node.position = pos
		var vel := pos - prev_pos
		if vel.length_squared() > 0.00001 and _vfx_root != null:
			var up_v := Vector3.UP if absf(vel.normalized().dot(Vector3.UP)) < 0.96 else Vector3.FORWARD
			node.look_at(_vfx_root.to_global(pos + vel), up_v)
		pr["prev_pos"] = pos
		var trail_node: Node3D = pr.get("trail_node") as Node3D
		if is_instance_valid(trail_node):
			var traveled := pos.distance_to(start_pos)
			var full_len := float(pr.get("trail_len", 0.80))
			var tw := float(pr.get("trail_w", 0.18))
			var cur_len := clampf(minf(traveled + 0.04, full_len), 0.12, full_len)
			trail_node.scale = Vector3(tw, tw, cur_len)
		var ribbon_mat: ShaderMaterial = pr.get("ribbon_mat") as ShaderMaterial
		if ribbon_mat != null:
			ribbon_mat.set_shader_parameter("u_progress", clampf(0.42 + tc * 0.30, 0.0, 0.86))
		var spin_node: Node3D = pr.get("spin_node") as Node3D
		if is_instance_valid(spin_node):
			spin_node.rotation.z += dt * 18.0
			spin_node.rotation.x += dt * 11.0
		if t >= 1.0:
			var arrive_dir := (end_pos - start_pos)
			arrive_dir.y = 0.0
			if arrive_dir.length_squared() < 0.001:
				arrive_dir = Vector3.RIGHT
			else:
				arrive_dir = arrive_dir.normalized()
			var style: String = String(pr["style"])
			var dark_c: Color = pr["dark_col"]
			var core_c: Color = pr["core_col"]
			var edge_c: Color = pr["edge_col"]
			var cb_arr: Callable = pr["on_arrive"]
			_release_projectile_rig(String(pr.get("rig_kind", "enemy_orb")), pr.get("rig", {}))
			_projectiles.remove_at(pi)
			_spawn_projectile_arrival_vfx(end_pos, arrive_dir, style, dark_c, core_c, edge_c, String(pr.get("branch", "")))
			if cb_arr.is_valid():
				cb_arr.call(end_pos, arrive_dir)
		pi -= 1

	# 3. Advance transient VFX meshes
	var fi := _fx_list.size() - 1
	while fi >= 0:
		var fx := _fx_list[fi]
		var node: Node3D = fx["node"]
		if not is_instance_valid(node):
			_fx_list.remove_at(fi)
			fi -= 1
			continue
		var age: float = float(fx["age"]) + dt
		var dur: float = maxf(0.02, float(fx["dur"]))
		fx["age"] = age
		var u := clampf(age / dur, 0.0, 1.0)
		var kind: String = String(fx["kind"])
		match kind:
			"slash":
				var sm: ShaderMaterial = fx["mat"]
				var p0: float = float(fx.get("p0", 0.62))
				sm.set_shader_parameter("u_progress", lerpf(p0, 1.0, u))
				var a := 1.0 - smoothstep(0.42, 1.0, u)
				sm.set_shader_parameter("u_alpha", a * float(fx.get("base_alpha", 1.0)))
				node.rotate_object_local(Vector3.UP, dt * float(fx.get("spin_y", 0.0)))
				var s_cur: float = lerpf(float(fx.get("s0", 0.96)), float(fx.get("s1", 1.08)), u)
				node.scale = Vector3.ONE * s_cur
			"thrust":
				var sm_t: ShaderMaterial = fx["mat"]
				var tp0: float = float(fx.get("p0", 0.54))
				sm_t.set_shader_parameter("u_progress", lerpf(tp0, 1.0, u))
				sm_t.set_shader_parameter("u_alpha", (1.0 - smoothstep(0.36, 1.0, u)) * float(fx.get("base_alpha", 1.0)))
				var sc_m: float = float(fx.get("scale_mult", 1.0))
				var stretch := lerpf(0.96, 1.22, 1.0 - pow(1.0 - u, 2.0)) * sc_m
				var width := lerpf(1.00, 0.36, u) * sc_m
				node.scale = Vector3(width, width, stretch)
			"smite":
				# Cavalry overhead blunt shockwave dome/pillar slamming straight down onto target
				var sm_s: ShaderMaterial = fx["mat"]
				sm_s.set_shader_parameter("u_progress", lerpf(0.50, 1.0, u))
				sm_s.set_shader_parameter("u_alpha", (1.0 - smoothstep(0.34, 1.0, u)) * float(fx.get("base_alpha", 0.96)))
				var w_s := lerpf(float(fx["w0"]), float(fx["w1"]), 1.0 - pow(1.0 - u, 2.0))
				var h_s := lerpf(float(fx["h0"]), float(fx["h1"]), u)
				node.scale = Vector3(w_s, h_s, w_s)
			"evo_spiral_orb":
				var e_ctr: Vector3 = fx["center"]
				var r_cur := lerpf(float(fx["r0"]), 0.04, u * u)
				var ang_cur := float(fx["ang0"]) + u * TAU * 1.35
				node.position = e_ctr + Vector3(cos(ang_cur) * r_cur, sin(u * PI) * 0.28, sin(ang_cur) * r_cur)
				node.scale = Vector3.ONE * (float(fx["base_s"]) * (1.0 - 0.55 * u))
			"crater":
				var sm_c: ShaderMaterial = fx["mat"]
				sm_c.set_shader_parameter("u_cool", clampf(u * 1.25, 0.0, 1.0))
				sm_c.set_shader_parameter("u_alpha", (1.0 - smoothstep(0.62, 1.0, u)) * CRATER_MAX_ALPHA)
			"shockwave":
				var sm_sw: ShaderMaterial = fx["mat"]
				sm_sw.set_shader_parameter("u_progress", u)
				sm_sw.set_shader_parameter("u_alpha", (1.0 - smoothstep(0.52, 1.0, u)) * float(fx.get("base_alpha", 0.94)))
				var sc_sw := lerpf(float(fx["s0"]), float(fx["s1"]), 1.0 - pow(1.0 - u, 2.1))
				node.scale = Vector3.ONE * sc_sw
				node.rotate_y(dt * float(fx.get("spin_y", 0.8)))
			"meteor":
				var from_m: Vector3 = fx["from_pos"]
				var to_m: Vector3 = fx["to_pos"]
				var ease_u := u * u
				node.position = from_m.lerp(to_m, ease_u)
				node.rotation.z += dt * 14.0
				node.rotation.x += dt * 9.0
				var sc_m2 := lerpf(float(fx.get("s0", 0.36)), float(fx.get("s1", 0.56)), u)
				node.scale = Vector3.ONE * sc_m2
			"ground_glow":
				var mat_g: StandardMaterial3D = fx["mat"]
				var sc_g := lerpf(float(fx["s0"]), float(fx["s1"]), 1.0 - pow(1.0 - u, 2.0))
				node.scale = Vector3.ONE * sc_g
				mat_g.albedo_color.a = float(fx.get("base_alpha", 0.56)) * (1.0 - smoothstep(0.18, 1.0, u))
			"ring":
				var mat_r: StandardMaterial3D = fx["mat"]
				var sc_r := lerpf(float(fx["s0"]), float(fx["s1"]), 1.0 - pow(1.0 - u, 2.2))
				node.scale = Vector3(sc_r, 1.0, sc_r) if not bool(fx.get("uniform_scale", false)) else Vector3.ONE * sc_r
				mat_r.albedo_color.a = float(fx.get("base_alpha", 0.92)) * (1.0 - smoothstep(0.28, 1.0, u))
			"dust_wisp":
				var vel_d: Vector3 = fx["vel"]
				vel_d *= clampf(1.0 - float(fx.get("drag", 3.6)) * dt, 0.15, 1.0)
				vel_d.y += float(fx.get("lift", 0.45)) * dt
				fx["vel"] = vel_d
				node.position += vel_d * dt
				var s_d := lerpf(float(fx["s0"]), float(fx["s1"]), 1.0 - pow(1.0 - u, 1.8))
				node.scale = Vector3.ONE * s_d
				var mat_d: StandardMaterial3D = fx["mat"]
				mat_d.albedo_color.a = float(fx.get("base_alpha", 0.34)) * (1.0 - smoothstep(0.12, 1.0, u))
			"spark":
				var vel_s: Vector3 = fx["vel"]
				vel_s.y -= float(fx.get("grav", 7.8)) * dt
				vel_s *= clampf(1.0 - float(fx.get("drag", 2.6)) * dt, 0.2, 1.0)
				fx["vel"] = vel_s
				node.position += vel_s * dt
				if bool(fx.get("floor_bounce", false)) and node.position.y < 0.04:
					node.position.y = 0.04
					vel_s.y = absf(vel_s.y) * 0.35
					vel_s.x *= 0.65
					vel_s.z *= 0.65
					fx["vel"] = vel_s
				if bool(fx.get("tumble", false)):
					node.rotation += Vector3(7.5, 9.0, 6.0) * dt
				elif vel_s.length_squared() > 0.01 and _vfx_root != null:
					var up_s := Vector3.UP if absf(vel_s.normalized().dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
					node.look_at(_vfx_root.to_global(node.position + vel_s), up_s)
				var base_sc: Vector3 = fx["base_scale"]
				node.scale = base_sc * (1.0 - smoothstep(0.36, 1.0, u))
				var mat_sp: StandardMaterial3D = fx["mat"]
				mat_sp.albedo_color.a = float(fx.get("base_alpha", 1.0)) * (1.0 - smoothstep(0.48, 1.0, u))
			"core_flash":
				# Dark-contrast-backed crisp impact flash peaking strictly on [HIT] (u=0.0) — ZERO blown-out white sphere!
				var mat_f: StandardMaterial3D = fx["mat"]
				var sc_f := lerpf(float(fx["s0"]), float(fx["s1"]), pow(u, 0.55))
				node.scale = Vector3.ONE * maxf(0.02, sc_f)
				node.rotation.z += dt * float(fx.get("spin_z", 5.0))
				mat_f.albedo_color.a = float(fx.get("base_alpha", 0.92)) * (1.0 - smoothstep(0.10, 1.0, u))
			"windup_star":
				# Jewel-sharp weapon-tip glint crystal ONLY (ZERO full-body wash, ZERO f01 giant star, bridges smoothly right into [HIT]!)
				var owner_node: Node3D = fx.get("owner_node") as Node3D
				var weapon_ba: Node3D = fx.get("weapon_ba") as Node3D
				node.position = _resolve_weapon_pos(weapon_ba, owner_node, fx["tip_off"], fx["local_off"])
				var ramp := smoothstep(0.06, 0.45, u) * (1.0 - smoothstep(0.88, 1.0, u))
				var charge_sc := lerpf(0.15, 1.08, pow(u, 0.85)) * (1.0 - smoothstep(0.90, 1.0, u) * 0.5)
				node.scale = Vector3.ONE * float(fx["base_s"]) * charge_sc
				node.rotation.z += dt * 12.0
				node.rotation.y += dt * 8.0
				var mat_w: StandardMaterial3D = fx["mat"]
				mat_w.albedo_color.a = float(fx.get("base_alpha", 0.92)) * ramp
			"lightning":
				var mat_l: StandardMaterial3D = fx["mat"]
				var flicker := 1.0 if int(age * 45.0) % 2 == 0 else 0.78
				mat_l.albedo_color.a = float(fx.get("base_alpha", 0.95)) * (1.0 - smoothstep(0.28, 1.0, u)) * flicker
			"essence":
				var p0_e: Vector3 = fx["start_pos"]
				var p1_e: Vector3 = fx["end_pos"]
				var eu := pow(u, 1.35)
				var base_e := p0_e.lerp(p1_e, eu)
				var rad_e := float(fx["radius"]) * (1.0 - eu) * sin(u * PI)
				var ang_e := float(fx["angle0"]) + u * TAU * 1.45
				base_e.x += cos(ang_e) * rad_e
				base_e.z += sin(ang_e) * rad_e
				base_e.y += sin(u * PI) * float(fx["lift"])
				node.position = base_e
				var sc_e := float(fx["s0"]) * (1.0 - 0.55 * eu)
				node.scale = Vector3.ONE * maxf(0.03, sc_e)
				var mat_e: StandardMaterial3D = fx["mat"]
				mat_e.albedo_color.a = float(fx.get("base_alpha", 0.96)) * (1.0 - smoothstep(0.76, 1.0, u))
			"ascend_ring":
				var ease_a := 1.0 - pow(1.0 - u, 2.0)
				node.position.y = lerpf(float(fx["y0"]), float(fx["y1"]), ease_a)
				var sc_a := lerpf(float(fx["s0"]), float(fx["s1"]), ease_a)
				node.scale = Vector3(sc_a, 1.0, sc_a)
				node.rotation.y += dt * float(fx.get("spin_y", 5.5))
				var mat_a: StandardMaterial3D = fx["mat"]
				mat_a.albedo_color.a = float(fx.get("base_alpha", 0.92)) * (1.0 - smoothstep(0.52, 1.0, u))
		if age >= dur:
			_release_fx_entry(fx)
			_fx_list.remove_at(fi)
		fi -= 1


func spawn_windup_cue(actor: Dictionary, def_id: String, dur: float, elem: String = "") -> void:
	if _vfx_root == null or dur < 0.08:
		return
	var owner_node: Node3D = actor.get("node") as Node3D
	if not is_instance_valid(owner_node):
		return
	var weapon_ba: Node3D = null
	var weapons_arr: Array = actor.get("weapons", [])
	if not weapons_arr.is_empty() and is_instance_valid(weapons_arr[0]):
		weapon_ba = weapons_arr[0] as Node3D
	var col := _accent_color_for(def_id, elem)
	var dark_c := _dark_color_for(def_id, elem)
	var tip_off := Vector3(0.0, 0.08, 0.08)
	var off := Vector3(0.20, 0.36, 0.22)
	var sz := 0.09
	match def_id:
		"hero_mage":
			tip_off = Vector3(0.0, 0.16, 0.04)
			off = Vector3(0.18, 0.42, 0.24)
			sz = 0.10
			col = Color("#a855f7") if elem == "" else col
		"hero_archer":
			tip_off = Vector3(0.0, 0.02, 0.10)
			off = Vector3(0.08, 0.42, 0.28)
			sz = 0.09
			col = Color("#16a34a")
		"hero_cavalry":
			tip_off = Vector3(0.0, 0.15, 0.04)
			off = Vector3(0.20, 0.46, 0.18)
			sz = 0.10
			col = Color("#f59e0b")
		"hero_spearman":
			tip_off = Vector3(0.0, 0.03, 0.18)
			off = Vector3(0.18, 0.32, 0.32)
			sz = 0.10
			col = Color("#0ea5e9")
		"hero_duelist":
			tip_off = Vector3(0.0, 0.05, 0.14)
			off = Vector3(0.20, 0.34, 0.24)
			sz = 0.09
			col = Color("#06b6d4")
		"hero_warrior":
			tip_off = Vector3(0.0, 0.10, 0.08)
			off = Vector3(0.20, 0.36, 0.22)
			sz = 0.09
			col = Color("#f59e0b")
		"boss_red_stamp", "boss_shred_roller":
			tip_off = Vector3(0.0, 0.22, 0.10)
			off = Vector3(0.24, 0.78, 0.26)
			sz = 0.18
			col = Color("#ff5a36")
		_:
			return

	# Hold smoothly all the way to contact (dur - 0.015s): ZERO f06-f07 dead gap AND ZERO lingering onto [HIT]!
	var hold_dur := maxf(0.06, dur - 0.015)
	var init_pos := _resolve_weapon_pos(weapon_ba, owner_node, tip_off, off)

	# Dark-backed compact weapon-tip specular crystal (ZERO full-body additive wash, scale=0.001 & alpha=0 on spawn!)
	var rim_slot := _acquire_pooled_mesh("windup_rim", _mesh_glint_star)
	var rim: MeshInstance3D = rim_slot["node"]
	var rmat: StandardMaterial3D = rim_slot["mat"]
	rmat.albedo_color = Color(dark_c.r, dark_c.g, dark_c.b, 0.0)
	rim.position = init_pos
	rim.scale = Vector3.ONE * 0.001
	_fx_list.append({
		"kind": "windup_star", "node": rim, "mat": rmat, "pool_key": "windup_rim", "age": 0.0, "dur": hold_dur,
		"owner_node": owner_node, "weapon_ba": weapon_ba, "tip_off": tip_off, "local_off": off,
		"base_s": sz * 1.12, "base_alpha": 0.55
	})

	var star_slot := _acquire_pooled_mesh("windup_star", _mesh_glint_star)
	var star: MeshInstance3D = star_slot["node"]
	var smat: StandardMaterial3D = star_slot["mat"]
	var col_w := col.lerp(Color.WHITE, 0.52)
	smat.albedo_color = Color(col_w.r, col_w.g, col_w.b, 0.0)
	smat.emission = col
	star.position = init_pos
	star.scale = Vector3.ONE * 0.001
	_fx_list.append({
		"kind": "windup_star", "node": star, "mat": smat, "pool_key": "windup_star", "age": 0.0, "dur": hold_dur,
		"owner_node": owner_node, "weapon_ba": weapon_ba, "tip_off": tip_off, "local_off": off,
		"base_s": sz * 0.84, "base_alpha": 0.72
	})


func spawn_melee_leadin(_attacker_pos: Vector3, _target_pos: Vector3, _def_id: String, _elem: String = "") -> void:
	# Disabled for routine hero swings to avoid duplicate pre-hit ribbon/ring clutter.
	return


func spawn_melee_cast(attacker_pos: Vector3, target_pos: Vector3, def_id: String, is_heavy: bool, elem: String = "") -> void:
	if _vfx_root == null:
		return
	var diff := target_pos - attacker_pos
	diff.y = 0.0
	var yaw := atan2(diff.x, diff.z) if diff.length_squared() > 0.0001 else 0.0
	var dir := diff.normalized() if diff.length_squared() > 0.0001 else Vector3.RIGHT
	var sc := get_schedule(def_id)
	var style: String = String(sc["style"])
	var mid := attacker_pos.lerp(target_pos, 0.54)
	var hit_p := target_pos + Vector3(0.0, 0.43, 0.0) - dir * 0.14

	match style:
		"warrior_slash":
			var dark_c := Color("#450a0a") if elem != "frost" else Color("#09223d")
			var edge_c := Color("#ea580c") if elem == "fire" else (Color("#0284c7") if elem == "frost" else (Color("#ca8a04") if elem == "volt" else Color("#d97706")))
			var core_c := Color("#fffbeb")
			var arc_origin := attacker_pos + Vector3(0.0, 0.45, 0.0) + dir * 0.08
			_spawn_slash_ribbon(arc_origin, yaw, Vector3(deg_to_rad(14.0), 0.0, deg_to_rad(12.0)), _mesh_arc_wide, Color("#2c0704"), core_c, edge_c, 0.13, 0.68, 0.78, 1.55, 1.0, 0.64, 0.82)
			_spawn_core_burst(hit_p, dark_c, core_c, edge_c, 0.20, 0.07, 0.10)
			_spawn_directional_sparks(hit_p, dir, Color("#f59e0b"), 4 if is_heavy else 3, 3.6, 0.20, false)

		"spear_thrust":
			var dark_s := Color("#071e3d") if elem != "fire" else Color("#4a1006")
			var edge_s := Color("#0284c7") if elem != "fire" else Color("#ea580c")
			var core_s := Color("#e0f2fe")
			var thrust_origin := attacker_pos + Vector3(0.0, 0.28, 0.0) + dir * 0.18
			_spawn_lance_thrust(thrust_origin, yaw, dark_s, core_s, edge_s, 0.14, 0.52, 0.76, 0.86)
			_spawn_thin_shock_ring(mid + Vector3(0.0, 0.29, 0.0), yaw, dark_s.lerp(edge_s, 0.65), 0.14, 0.36, 0.11, true)
			_spawn_core_burst(target_pos + Vector3(0.0, 0.36, 0.0) - dir * 0.14, dark_s, core_s, edge_s, 0.18, 0.06, 0.10)
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.36, 0.0) - dir * 0.12, dir, Color("#38bdf8"), 3, 4.0, 0.20, false)

		"cavalry_slam":
			var dark_m := Color("#3d0e04") if elem != "frost" else Color("#0a203d")
			var edge_m := Color("#d97706") if elem != "frost" else Color("#0284c7")
			var core_m := Color("#fffbeb")
			var impact_pt := target_pos + Vector3(0.0, 0.06, 0.0) - dir * 0.08
			_spawn_smite_pillar(impact_pt, Color("#2b0903"), core_m, edge_m, 0.26, 0.52, 0.34, 0.16, 0.14)
			_spawn_thin_shock_ring(impact_pt + Vector3(0.0, 0.10, 0.0), yaw, dark_m.lerp(edge_m, 0.65), 0.22, 0.68, 0.16, false)
			_spawn_core_burst(target_pos + Vector3(0.0, 0.34, 0.0) - dir * 0.10, dark_m, core_m, edge_m, 0.22, 0.07, 0.10)
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.24, 0.0), dir, Color("#f59e0b"), 4, 3.2, 0.24, true)

		"duelist_xcross":
			var dark_d := Color("#042f2e") if elem != "fire" else Color("#4a0620")
			var edge_d := Color("#0891b2") if elem != "fire" else Color("#e11d48")
			var core_d := Color("#ecfeff")
			var pos1 := attacker_pos + Vector3(0.0, 0.44, 0.0) + dir * 0.08
			_spawn_slash_ribbon(pos1, yaw, Vector3(deg_to_rad(12.0), 0.0, deg_to_rad(38.0)), _mesh_arc_rapier, dark_d, core_d, edge_d, 0.13, 0.68, 0.76, 1.55, 0.8, 0.60, 0.84)
			var pos2 := attacker_pos + Vector3(0.0, 0.46, 0.0) + dir * 0.10
			_delayed_fx.append({
				"delay": 0.018,
				"cb": func():
					if _vfx_root == null:
						return
					_spawn_slash_ribbon(pos2, yaw, Vector3(deg_to_rad(-12.0), 0.0, deg_to_rad(-38.0)), _mesh_arc_rapier, dark_d, core_d, edge_d, 0.13, 0.68, 0.76, 1.55, -0.8, 0.60, 0.84)
					_spawn_directional_sparks(hit_p + Vector3(0.0, 0.04, 0.0), dir, Color("#67e8f9"), 2, 3.8, 0.18, false)
			})
			_spawn_core_burst(hit_p, dark_d, core_d, edge_d, 0.18, 0.06, 0.09)
			_spawn_directional_sparks(hit_p, dir, Color("#22d3ee"), 3, 3.8, 0.18, false)

		"boss_cleave":
			var dark_b := Color("#450a0a")
			var core_b := Color("#ffe4b5")
			var edge_b := Color("#ef4444")
			_spawn_slash_ribbon(attacker_pos + Vector3(0.0, 0.60, 0.0) + dir * 0.12, yaw, Vector3(deg_to_rad(14.0), 0.0, deg_to_rad(14.0)), _mesh_arc_wide, dark_b, core_b, edge_b, 0.22, 0.90, 1.04, 1.80, 0.8, 0.60)
			_spawn_ground_crater(target_pos + Vector3(0.0, 0.054, 0.0), 0.85, Color("#ef4444"), 0.72)
			_spawn_ground_glow(target_pos + Vector3(0.0, 0.057, 0.0), edge_b, 0.72, 1.05, 0.24, 0.42)
			_spawn_directional_sparks(hit_p, dir, Color("#ef4444"), 5, 3.6, 0.26, true)
			_spawn_core_burst(hit_p, dark_b, core_b, edge_b, 0.30, 0.10, 0.14)

		"boss_crush":
			var dark_r := Color("#431407")
			var core_r := Color("#ffedd5")
			var edge_r := Color("#ea580c")
			_spawn_smite_pillar(target_pos + Vector3(0.0, 0.06, 0.0), dark_r, core_r, edge_r, 0.34, 0.68, 0.95, 0.32, 0.20)
			_spawn_thin_shock_ring(target_pos + Vector3(0.0, 0.12, 0.0), yaw, edge_r, 0.34, 1.25, 0.22, false)
			_spawn_ground_crater(target_pos + Vector3(0.0, 0.054, 0.0), 0.85, Color("#f97316"), 0.72)
			_spawn_ground_glow(target_pos + Vector3(0.0, 0.057, 0.0), edge_r, 0.72, 1.05, 0.26, 0.42)
			_spawn_low_dust(target_pos + Vector3(0.0, 0.14, 0.0), 3, 0.30, Color(0.82, 0.68, 0.54, 0.30))
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.24, 0.0), dir, Color("#f97316"), 5, 3.4, 0.28, true)

		"enemy_smash":
			_spawn_smite_pillar(target_pos + Vector3(0.0, 0.06, 0.0), Color("#450a0a"), Color("#fed7aa"), Color("#dc2626"), 0.26, 0.52, 0.72, 0.26, 0.17)
			_spawn_directional_sparks(hit_p, dir, Color("#ef4444"), 4, 2.8, 0.20, false)

		_:
			_spawn_slash_ribbon(attacker_pos + Vector3(0.0, 0.44, 0.0) + dir * 0.06, yaw, Vector3(deg_to_rad(14.0), 0.0, deg_to_rad(18.0)), _mesh_arc_rapier, Color("#450a0a"), Color("#fee2e2"), Color("#ef4444"), 0.18, 0.80, 0.92, 1.65, 0.7, 0.60)
			_spawn_directional_sparks(hit_p, dir, Color("#ef4444"), 4, 2.6, 0.20, false)


func spawn_ranged_projectile(attacker_pos: Vector3, target_actor: Dictionary, def_id: String, elem: String, on_arrive: Callable, branch: String = "", star_level: int = 1) -> void:
	var sc := get_schedule(def_id)
	var style: String = String(sc["style"])
	var tn: Node3D = target_actor.get("node") as Node3D
	var end_y := 0.44
	var raw_end: Vector3 = tn.position if is_instance_valid(tn) else attacker_pos + Vector3(1.5, 0.0, 0.0)
	var diff := raw_end - attacker_pos
	diff.y = 0.0
	var dir := diff.normalized() if diff.length_squared() > 0.0001 else Vector3.RIGHT
	var launch_y := 0.40 if def_id == "hero_mage" else 0.43
	var start_pos := attacker_pos + Vector3(0.0, launch_y, 0.0) + dir * 0.34
	var surface_off := 0.36 if style == "archer_arrow" else 0.34
	var end_pos := raw_end - dir * surface_off + Vector3(0.0, end_y, 0.0)
	var dist := start_pos.distance_to(end_pos)
	var spd := maxf(5.5, float(sc.get("proj_speed", 7.6)))
	var dur := clampf(dist / spd, 0.12, 0.28)
	if _vfx_root == null:
		_projectiles.append({
			"headless": true,
			"t": 0.0,
			"dur": dur,
			"target": target_actor,
			"start_pos": start_pos,
			"end_pos": end_pos,
			"surface_off": surface_off,
			"end_y": end_y,
			"on_arrive": on_arrive,
		})
		return

	if style == "mage_orb":
		_spawn_core_burst(start_pos - dir * 0.10, Color("#1e0738"), Color("#faf5ff"), Color("#a855f7"), 0.24, 0.08, 0.11)
		_spawn_directional_sparks(start_pos - dir * 0.06, dir, Color("#c084fc"), 4, 2.8, 0.14, false)

	var dark_col := Color("#052e16")
	var core_col := Color("#f7fee7")
	var edge_col := Color("#16a34a")
	var arc_h := 0.12
	var trail_len := 0.80
	var trail_w := 0.18
	var ribbon_mat: ShaderMaterial = null
	var trail_node: Node3D = null
	var spin_node: Node3D = null
	var rig_kind := "archer_arrow" if style == "archer_arrow" else ("mage_arcane" if style == "mage_arcane" else "enemy_orb")
	var rig := _acquire_projectile_rig(rig_kind)
	var holder: Node3D = rig["node"]
	holder.position = start_pos

	var star_sc := clampf(1.0 + float(maxi(0, star_level - 1)) * 0.14, 1.0, 1.32)
	holder.scale = Vector3.ONE * star_sc
	var is_mortar := (String(GameCatalog.ENEMIES.get(def_id, {}).get("enemy_role", "")) == "mortar")
	if style == "archer_arrow":
		if branch == "frost_sniper":
			dark_col = Color("#082f49")
			core_col = Color("#f0f9ff")
			edge_col = Color("#38bdf8")
		elif branch == "wind_ranger":
			dark_col = Color("#064e3b")
			core_col = Color("#d9f99d")
			edge_col = Color("#10b981")
		else:
			dark_col = Color("#052e16") if elem != "fire" else Color("#5c1408")
			core_col = Color("#ecfccb")
			edge_col = Color("#15803d") if elem != "fire" else Color("#ea580c")
		arc_h = clampf(dist * 0.068, 0.09, 0.20)
		trail_len = 0.50
		trail_w = 0.12
		var t_mat: StandardMaterial3D = rig["tip_mat"]
		t_mat.emission = core_col
		var f_mat: StandardMaterial3D = rig["fin_mat"]
		f_mat.albedo_color = edge_col
		f_mat.emission = edge_col
		var collar: MeshInstance3D = rig["collar"]
		if branch == "frost_sniper" or branch == "wind_ranger":
			collar.visible = true
			collar.scale = Vector3.ONE * (0.26 if branch == "wind_ranger" else 0.22)
			collar.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			var cm: StandardMaterial3D = rig["collar_mat"]
			cm.albedo_color = edge_col
			cm.emission = core_col if branch == "frost_sniper" else edge_col
			spin_node = collar
		else:
			collar.visible = false
		ribbon_mat = rig["ribbon_mat"]
		trail_node = rig["trail_node"]
		_configure_trail_ribbon(ribbon_mat, trail_node, dark_col, core_col, edge_col, 0.14, trail_w * (1.15 if branch != "" else 1.0), 1.55)

	elif style == "mage_arcane":
		if branch == "pyromancer":
			dark_col = Color("#450a0a")
			core_col = Color("#fef08a")
			edge_col = Color("#ff5a1f")
		elif branch == "tesla_archmage":
			dark_col = Color("#1e1b4b")
			core_col = Color("#ffffff")
			edge_col = Color("#a855f7")
		else:
			dark_col = Color("#240b4c") if elem == "" else (Color("#5c1408") if elem == "fire" else (Color("#0a2342") if elem == "frost" else Color("#422006")))
			core_col = Color("#fef3c7")
			edge_col = Color("#9333ea") if elem == "" else (Color("#f97316") if elem == "fire" else (Color("#0ea5e9") if elem == "frost" else Color("#eab308")))
		arc_h = clampf(dist * 0.048, 0.06, 0.16)
		trail_len = 0.55
		trail_w = 0.13
		var star_outer: MeshInstance3D = rig["star_outer"]
		star_outer.rotation = Vector3.ZERO
		var so_mat: StandardMaterial3D = rig["outer_mat"]
		var mix_c := dark_col.lerp(edge_col, 0.45)
		so_mat.albedo_color = Color(mix_c.r, mix_c.g, mix_c.b, 0.90)
		so_mat.emission = edge_col
		var c_mat: StandardMaterial3D = rig["core_mat"]
		c_mat.albedo_color = core_col
		c_mat.emission = core_col
		var halo: MeshInstance3D = rig["halo"]
		if branch == "pyromancer" or branch == "tesla_archmage":
			halo.visible = true
			var hm: StandardMaterial3D = rig["halo_mat"]
			hm.albedo_color = edge_col
			hm.emission = core_col if branch == "tesla_archmage" else edge_col
		else:
			halo.visible = false
		spin_node = star_outer
		ribbon_mat = rig["ribbon_mat"]
		trail_node = rig["trail_node"]
		_configure_trail_ribbon(ribbon_mat, trail_node, dark_col, core_col, edge_col, 0.14, trail_w * (1.18 if branch != "" else 1.0), 1.55)

	else:
		if is_mortar:
			style = "mortar_shell"
			dark_col = Color("#450a0a")
			core_col = Color("#fef08a")
			edge_col = Color("#f97316")
			arc_h = clampf(dist * 0.28, 0.45, 0.78)
			trail_len = 0.78
			trail_w = 0.24
		else:
			dark_col = Color("#1a2e05") if def_id == "enemy_mold" else Color("#451a03")
			core_col = Color("#ecfccb") if def_id == "enemy_mold" else Color("#fef08a")
			edge_col = Color("#65a30d") if def_id == "enemy_mold" else Color("#d97706")
			arc_h = 0.12
			trail_len = 0.52
			trail_w = 0.14
		var orb: MeshInstance3D = rig["orb"]
		orb.scale = Vector3(0.14, 0.14, 0.22) if is_mortar else Vector3(0.085, 0.085, 0.15)
		var om: StandardMaterial3D = rig["orb_mat"]
		om.albedo_color = edge_col
		om.emission = edge_col
		ribbon_mat = rig["ribbon_mat"]
		trail_node = rig["trail_node"]
		_configure_trail_ribbon(ribbon_mat, trail_node, dark_col, core_col, edge_col, 0.12, trail_w, 1.7)

	var aim_init := start_pos + dir + Vector3(0.0, arc_h * 0.5, 0.0)
	holder.look_at(_vfx_root.to_global(aim_init), Vector3.UP)

	_projectiles.append({
		"node": holder, "rig": rig, "rig_kind": rig_kind, "target": target_actor, "start_pos": start_pos, "end_pos": end_pos,
		"end_y": end_y, "surface_off": surface_off, "prev_pos": start_pos, "t": 0.0, "dur": dur, "arc_h": arc_h,
		"style": style, "branch": branch, "dark_col": dark_col, "core_col": core_col, "edge_col": edge_col,
		"ribbon_mat": ribbon_mat, "trail_node": trail_node, "trail_len": trail_len, "trail_w": trail_w,
		"spin_node": spin_node, "on_arrive": on_arrive
	})


func _spawn_projectile_arrival_vfx(pos: Vector3, dir: Vector3, style: String, dark_c: Color, core_c: Color, edge_c: Color, branch: String = "") -> void:
	var yaw := atan2(dir.x, dir.z)
	if style == "archer_arrow":
		if branch == "wind_ranger":
			_spawn_thin_shock_ring(pos + dir * 0.08, yaw, core_c, 0.16, 0.44, 0.14, true)
		elif branch == "frost_sniper":
			spawn_shockwave_disc(Vector3(pos.x, 0.07, pos.z), dark_c, edge_c, core_c, 0.20, 0.72, 0.20, 0.18, 0.52, 1.8)
		_spawn_core_burst(pos, dark_c, core_c, edge_c, 0.20, 0.06, 0.10)
		_spawn_directional_sparks(pos, dir, edge_c, 3, 3.8, 0.18, false)
	elif style == "mage_arcane":
		_spawn_core_burst(pos, dark_c, core_c, edge_c, 0.24, 0.08, 0.12)
		_spawn_thin_shock_ring(pos, yaw, edge_c, 0.18, 0.56, 0.14, false)
		if branch == "pyromancer":
			spawn_shockwave_disc(Vector3(pos.x, 0.07, pos.z), dark_c, edge_c, core_c, 0.22, 0.92, 0.22, 0.20, 0.50, 1.9)
		elif branch == "tesla_archmage":
			var b_end := pos + Vector3(0.32, 0.20, randf_range(-0.26, 0.26))
			spawn_jagged_lightning(pos, b_end, core_c, edge_c, 0.16, dark_c)
		_spawn_directional_sparks(pos, dir, edge_c, 4, 3.4, 0.20, false)
	elif style == "mortar_shell":
		spawn_shockwave_disc(Vector3(pos.x, 0.07, pos.z), dark_c, edge_c, core_c, 0.22, 1.05, 0.26, 0.20, 0.52, 1.9)
		_spawn_core_burst(pos, dark_c, core_c, edge_c, 0.28, 0.09, 0.14)
		_spawn_ground_crater(Vector3(pos.x, 0.053, pos.z), 0.65, edge_c, 0.55)
		_spawn_directional_sparks(pos, Vector3.UP, edge_c, 4, 3.4, 0.24, true)
	else:
		_spawn_core_burst(pos, dark_c, core_c, edge_c, 0.22, 0.07, 0.11)
		_spawn_directional_sparks(pos, dir, edge_c, 3, 2.4, 0.18, false)


func spawn_jagged_lightning(from_pos: Vector3, to_pos: Vector3, core_col: Color = Color("#ffffff"), glow_col: Color = Color("#a855f7"), dur: float = 0.22, dark_col: Color = Color("#240b4c")) -> void:
	if _light_pool != null and is_instance_valid(_light_pool):
		_light_pool.pulse(to_pos, glow_col, 4.4, 4.6, maxf(dur, 0.24), 3)
	if _particle_pool != null and is_instance_valid(_particle_pool):
		_particle_pool.burst_sparks(to_pos, Vector3.UP, glow_col, 14, 4.6, 0.32)
	if _vfx_root == null:
		return
	_ensure_assets()
	var span := to_pos - from_pos
	var seg_len := span.length()
	if seg_len < 0.08 or _mesh_lightning_out.is_empty():
		return
	_evict_if_over_budget(2)
	var variant_i := randi() % _mesh_lightning_out.size()
	var dir := span / seg_len
	var up_ref := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
	var basis_z := Basis.looking_at(dir, up_ref)
	var scl := Vector3(clampf(seg_len * 0.72, 0.35, 1.35), clampf(seg_len * 0.72, 0.35, 1.35), seg_len)

	var oslot := _acquire_pooled_mesh("lightning_out", _mesh_lightning_out[variant_i])
	var mi_out: MeshInstance3D = oslot["node"]
	var mat_out: StandardMaterial3D = oslot["mat"]
	var blended := dark_col.lerp(glow_col, 0.48)
	mat_out.albedo_color = Color(blended.r, blended.g, blended.b, 0.92)
	mat_out.emission = glow_col
	mi_out.position = from_pos
	mi_out.basis = basis_z.scaled(scl)
	_fx_list.append({"kind": "lightning", "node": mi_out, "mat": mat_out, "pool_key": "lightning_out", "age": 0.0, "dur": dur, "base_alpha": 0.92})

	var cslot := _acquire_pooled_mesh("lightning_core", _mesh_lightning_core[variant_i])
	var mi_core: MeshInstance3D = cslot["node"]
	var mat_core: StandardMaterial3D = cslot["mat"]
	mat_core.albedo_color = core_col
	mat_core.emission = core_col
	mi_core.position = from_pos
	mi_core.basis = basis_z.scaled(scl)
	_fx_list.append({"kind": "lightning", "node": mi_core, "mat": mat_core, "pool_key": "lightning_core", "age": 0.0, "dur": dur * 0.92, "base_alpha": 0.98})


func spawn_cooling_crater(pos: Vector3, radius: float, hot_col: Color, _cool_col: Color, dur: float) -> void:
	_spawn_ground_crater(pos, radius, hot_col, dur)


func spawn_ring_burst(pos: Vector3, col: Color, start_s: float, end_s: float, dur: float) -> void:
	_spawn_thin_shock_ring(pos, 0.0, col, start_s, end_s, dur, false)


func spawn_shockwave_disc(pos: Vector3, dark_c: Color, edge_c: Color, core_c: Color, s0: float, s1: float, dur: float, ring_w: float = 0.20, rune_mix: float = 0.38, energy: float = 2.15) -> void:
	_evict_if_over_budget(1)
	if _vfx_root == null:
		return
	_ensure_assets()
	if _shockwave_shader == null:
		_spawn_thin_shock_ring(pos, 0.0, edge_c, s0 * 0.5, s1 * 0.5, dur, false)
		return
	var sw_slot := _acquire_pooled_mesh("shockwave", _mesh_quad)
	var mi: MeshInstance3D = sw_slot["node"]
	var sm: ShaderMaterial = sw_slot["mat"]
	sm.set_shader_parameter("u_dark_color", dark_c)
	sm.set_shader_parameter("u_edge_color", edge_c)
	sm.set_shader_parameter("u_core_color", core_c)
	sm.set_shader_parameter("u_noise_tex", _tex_brush)
	sm.set_shader_parameter("u_progress", 0.0)
	sm.set_shader_parameter("u_alpha", 0.95)
	sm.set_shader_parameter("u_energy", energy)
	sm.set_shader_parameter("u_ring_width", ring_w)
	sm.set_shader_parameter("u_rune_mix", rune_mix)
	mi.position = Vector3(pos.x, maxf(0.06, pos.y), pos.z)
	mi.rotation = Vector3(-PI * 0.5, randf_range(0.0, TAU), 0.0)
	mi.scale = Vector3.ONE * s0
	_fx_list.append({
		"kind": "shockwave", "node": mi, "mat": sm, "pool_key": "shockwave", "age": 0.0, "dur": dur,
		"s0": s0, "s1": s1, "base_alpha": 0.95, "spin_y": randf_range(-1.1, 1.1)
	})


func _spawn_falling_meteor(from_pos: Vector3, to_pos: Vector3, dur: float) -> void:
	if _vfx_root == null:
		return
	var rig := _acquire_projectile_rig("meteor")
	var root_m: Node3D = rig["node"]
	root_m.position = from_pos
	_fx_list.append({
		"kind": "meteor", "node": root_m, "rig": rig, "rig_kind": "meteor", "from_pos": from_pos, "to_pos": to_pos,
		"age": 0.0, "dur": dur, "s0": 0.36, "s1": 0.58
	})


func spawn_hero_skill_vfx(skill_id: String, branch: String, caster_pos: Vector3, target_pos: Vector3, board_scale: float) -> void:
	var sk_col := Color("#4ce0ff") if (branch in ["tesla_archmage", "frost_sniper", "storm_ranger"]) else (Color("#ff7b3b") if (branch in ["pyromancer", "berserker"]) else Color("#ffd66b"))
	if _light_pool != null and is_instance_valid(_light_pool):
		_light_pool.pulse(target_pos, sk_col, 4.8, 5.0 * maxf(0.8, board_scale), 0.34, 3)
	if _particle_pool != null and is_instance_valid(_particle_pool):
		_particle_pool.burst_embers(caster_pos, sk_col, 14, 0.60, 0.58)
		_particle_pool.burst_ring_sparks(target_pos, sk_col, 16, 3.8 * maxf(0.8, board_scale), 0.36)
	if _vfx_root == null:
		return
	_ensure_assets()
	var diff := target_pos - caster_pos
	diff.y = 0.0
	var dir := diff.normalized() if diff.length_squared() > 0.001 else Vector3.RIGHT
	var yaw := atan2(dir.x, dir.z)
	var bsc := clampf(board_scale, 0.75, 1.35)

	match skill_id:
		"taunt_slam":
			var is_pal := (branch == "paladin")
			var dark_c := Color("#422006") if is_pal else Color("#4c0519")
			var edge_c := Color("#fbbf24") if is_pal else Color("#ff5a2a")
			var core_c := Color("#fffbeb") if is_pal else Color("#fde68a")
			_spawn_thin_shock_ring(caster_pos + Vector3(0.0, 0.55, 0.0), yaw, core_c, 0.30 * bsc, 1.15 * bsc, 0.28, false)
			_spawn_core_burst(caster_pos + Vector3(0.0, 0.52, 0.0), dark_c, core_c, edge_c, 0.38, 0.10, 0.20)
			_spawn_slash_ribbon(caster_pos + Vector3(0.0, 0.45, 0.0), yaw, Vector3(0.0, 0.0, deg_to_rad(8.0)), _mesh_arc_wide, dark_c, core_c, edge_c, 0.26, 0.85 * bsc, 1.15 * bsc, 1.9, 5.2, 0.32, 0.92)
			spawn_shockwave_disc(caster_pos + Vector3(0.0, 0.07, 0.0), dark_c, edge_c, core_c, 0.38 * bsc, 1.85 * bsc, 0.34, 0.20, 0.54, 2.0)
			_spawn_ground_crater(caster_pos + Vector3(0.0, 0.04, 0.0), 1.15 * bsc, edge_c, 0.65)
			_spawn_directional_sparks(caster_pos + Vector3(0.0, 0.35, 0.0), dir, edge_c, 5, 3.8, 0.28, true)
		"frost_volley":
			var dark_c := Color("#082f49")
			var edge_c := Color("#38bdf8")
			var core_c := Color("#f0f9ff")
			for deg_off in [-15.0, 0.0, 15.0]:
				var r_yaw := yaw + deg_to_rad(deg_off)
				var v_dir := Vector3(sin(r_yaw), 0.0, cos(r_yaw))
				var mid_p := caster_pos.lerp(target_pos, 0.58) + Vector3(0.0, 0.56, 0.0) + v_dir * 0.14
				_spawn_lance_thrust(mid_p, r_yaw, dark_c, core_c, edge_c, 0.24, 0.36, 0.78 * bsc, 0.90)
			spawn_shockwave_disc(target_pos + Vector3(0.0, 0.08, 0.0), dark_c, edge_c, core_c, 0.30 * bsc, 1.45 * bsc, 0.30, 0.19, 0.50, 1.95)
			_spawn_core_burst(target_pos + Vector3(0.0, 0.52, 0.0), dark_c, core_c, edge_c, 0.32, 0.09, 0.18)
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.48, 0.0), dir, Color("#7dd3fc"), 5, 3.8, 0.26, false)
		"glacial_thrust":
			var dark_c := Color("#071e3d")
			var edge_c := Color("#06b6d4")
			var core_c := Color("#ecfeff")
			var lance_p := caster_pos + dir * (0.55 * bsc) + Vector3(0.0, 0.48, 0.0)
			_spawn_lance_thrust(lance_p, yaw, dark_c, core_c, edge_c, 0.28, 0.30, 1.15 * bsc, 0.92)
			_spawn_thin_shock_ring(target_pos + Vector3(0.0, 0.48, 0.0), yaw, core_c, 0.24, 0.85, 0.24, true)
			spawn_shockwave_disc(target_pos + Vector3(0.0, 0.08, 0.0), dark_c, edge_c, core_c, 0.35 * bsc, 1.65 * bsc, 0.32, 0.20, 0.46, 2.0)
			_spawn_ground_crater(target_pos + Vector3(0.0, 0.04, 0.0), 1.05 * bsc, Color("#38bdf8"), 2.5, Color("#0c2438"))
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.45, 0.0), dir, Color("#67e8f9"), 5, 4.0, 0.28, true)
		"meteor_ignition":
			var dark_c := Color("#450a0a")
			var edge_c := Color("#ff5a1f")
			var core_c := Color("#fef08a")
			var sky_p := target_pos + Vector3(-0.65, 2.35, -0.45)
			_spawn_falling_meteor(sky_p, target_pos + Vector3(0.0, 0.28, 0.0), 0.22)
			_spawn_thin_shock_ring(target_pos + Vector3(0.0, 0.42, 0.0), yaw, Color("#fde047"), 0.30 * bsc, 1.25 * bsc, 0.30, false)
			spawn_shockwave_disc(target_pos + Vector3(0.0, 0.08, 0.0), dark_c, edge_c, core_c, 0.40 * bsc, 2.05 * bsc, 0.38, 0.22, 0.44, 2.05)
			_spawn_ground_crater(target_pos + Vector3(0.0, 0.04, 0.0), 1.35 * bsc, Color("#ff4500"), 2.5, Color("#1b1310"))
			_spawn_core_burst(target_pos + Vector3(0.0, 0.52, 0.0), dark_c, core_c, edge_c, 0.42, 0.12, 0.22)
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.42, 0.0), Vector3.UP, Color("#fb923c"), 6, 4.2, 0.32, true)
			if branch == "tesla_archmage":
				spawn_jagged_lightning(target_pos + Vector3(0.0, 1.9, 0.0), target_pos + Vector3(0.0, 0.2, 0.0), Color("#ffffff"), Color("#a855f7"), 0.24, Color("#240b4c"))
		"volt_charge":
			var dark_c := Color("#3b1d04")
			var edge_c := Color("#facc15")
			var core_c := Color("#ffffff")
			spawn_jagged_lightning(caster_pos + Vector3(0.0, 0.55, 0.0), target_pos + Vector3(0.0, 0.55, 0.0), core_c, Color("#60a5fa"), 0.24, Color("#1e1b4b"))
			spawn_jagged_lightning(target_pos + Vector3(0.0, 1.85, 0.0), target_pos + Vector3(0.0, 0.12, 0.0), core_c, Color("#facc15"), 0.22, dark_c)
			spawn_shockwave_disc(target_pos + Vector3(0.0, 0.08, 0.0), Color("#1e1b4b"), edge_c, core_c, 0.34 * bsc, 1.75 * bsc, 0.32, 0.20, 0.58, 2.05)
			_spawn_ground_crater(target_pos + Vector3(0.0, 0.04, 0.0), 1.10 * bsc, Color("#facc15"), 2.5, Color("#1b1630"))
			_spawn_core_burst(target_pos + Vector3(0.0, 0.48, 0.0), dark_c, core_c, edge_c, 0.36, 0.09, 0.18)
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.44, 0.0), dir, edge_c, 5, 4.0, 0.28, false)
		"flash_execute":
			var dark_c := Color("#4c0519")
			var edge_c := Color("#f43f5e")
			var core_c := Color("#fff1f2")
			if caster_pos.distance_to(target_pos) > 0.35:
				var dash_mid := caster_pos.lerp(target_pos, 0.5) + Vector3(0.0, 0.48, 0.0)
				_spawn_lance_thrust(dash_mid, yaw, Color("#1f0514"), Color("#fda4af"), edge_c, 0.20, 0.32, 0.96 * bsc, 0.86)
			_spawn_slash_ribbon(target_pos + Vector3(0.0, 0.58, 0.0), yaw, Vector3(0.0, 0.0, deg_to_rad(40.0)), _mesh_arc_rapier, dark_c, core_c, edge_c, 0.24, 0.92 * bsc, 1.15 * bsc, 2.0, 3.8, 0.34, 0.94)
			_spawn_slash_ribbon(target_pos + Vector3(0.0, 0.58, 0.0), yaw, Vector3(0.0, 0.0, deg_to_rad(-40.0)), _mesh_arc_rapier, dark_c, Color("#fde047"), edge_c, 0.24, 0.92 * bsc, 1.15 * bsc, 2.0, -3.8, 0.30, 0.94)
			spawn_shockwave_disc(target_pos + Vector3(0.0, 0.08, 0.0), dark_c, edge_c, core_c, 0.30 * bsc, 1.50 * bsc, 0.28, 0.18, 0.40, 2.0)
			_spawn_core_burst(target_pos + Vector3(0.0, 0.56, 0.0), dark_c, core_c, edge_c, 0.36, 0.09, 0.20)
			_spawn_directional_sparks(target_pos + Vector3(0.0, 0.52, 0.0), dir, Color("#fb7185"), 5, 4.0, 0.26, false)
		_:
			spawn_shockwave_disc(target_pos + Vector3(0.0, 0.08, 0.0), Color("#2e1065"), Color("#e879f9"), Color("#ffffff"), 0.32 * bsc, 1.55 * bsc, 0.30)


func spawn_synergy_proc_vfx(proc_kind: String, pos: Vector3, board_scale: float = 1.0) -> void:
	if _vfx_root == null:
		return
	_ensure_assets()
	var bsc := clampf(board_scale, 0.75, 1.35)
	match proc_kind:
		"fire_detonate":
			spawn_shockwave_disc(pos + Vector3(0.0, 0.08, 0.0), Color("#450a0a"), Color("#ff4500"), Color("#fef08a"), 0.30 * bsc, 1.65 * bsc, 0.32, 0.22, 0.35, 2.05)
			_spawn_ground_crater(pos + Vector3(0.0, 0.04, 0.0), 1.05 * bsc, Color("#ff5a1f"), 0.65)
			_spawn_core_burst(pos + Vector3(0.0, 0.52, 0.0), Color("#450a0a"), Color("#fff7d6"), Color("#ff5a1f"), 0.34, 0.10, 0.18)
			_spawn_directional_sparks(pos + Vector3(0.0, 0.44, 0.0), Vector3.UP, Color("#fb923c"), 5, 3.8, 0.28, true)
		"frost_shatter":
			spawn_shockwave_disc(pos + Vector3(0.0, 0.08, 0.0), Color("#082f49"), Color("#38bdf8"), Color("#f0f9ff"), 0.28 * bsc, 1.60 * bsc, 0.30, 0.19, 0.58, 2.0)
			_spawn_core_burst(pos + Vector3(0.0, 0.54, 0.0), Color("#082f49"), Color("#ffffff"), Color("#38bdf8"), 0.34, 0.09, 0.18)
			_spawn_directional_sparks(pos + Vector3(0.0, 0.48, 0.0), Vector3.UP, Color("#7dd3fc"), 5, 3.8, 0.28, false)
		"overclock_overtime":
			spawn_shockwave_disc(Vector3(0.0, 0.10, 0.0), Color("#450a0a"), Color("#ff3b4a"), Color("#fde047"), 0.50, 3.40, 0.52, 0.22, 0.68, 2.2)
			_spawn_core_burst(Vector3(0.0, 0.65, 0.0), Color("#450a0a"), Color("#fffbeb"), Color("#ff3b4a"), 0.48, 0.14, 0.24)
			for corner in [Vector3(-1.8, 1.4, -1.1), Vector3(1.8, 1.4, -1.1), Vector3(-1.8, 1.4, 1.1), Vector3(1.8, 1.4, 1.1)]:
				spawn_jagged_lightning(corner, Vector3(0.0, 0.45, 0.0), Color("#ffffff"), Color("#ff5e57"), 0.28, Color("#450a0a"))
		"medic_repair":
			spawn_shockwave_disc(pos + Vector3(0.0, 0.08, 0.0), Color("#052e16"), Color("#4ade80"), Color("#ecfdf5"), 0.22 * bsc, 1.05 * bsc, 0.28, 0.18, 0.52, 1.75)
			_spawn_directional_sparks(pos + Vector3(0.0, 0.32, 0.0), Vector3.UP, Color("#86efac"), 3, 2.2, 0.24, false)
		"oil_ignite", "magma_splash":
			spawn_shockwave_disc(pos + Vector3(0.0, 0.07, 0.0), Color("#450a0a"), Color("#f97316"), Color("#fef08a"), 0.24 * bsc, 1.25 * bsc, 0.26, 0.20, 0.30, 1.90)
			_spawn_directional_sparks(pos + Vector3(0.0, 0.36, 0.0), Vector3.UP, Color("#fb923c"), 4, 3.2, 0.24, false)
		_:
			spawn_shockwave_disc(pos + Vector3(0.0, 0.08, 0.0), Color("#1e1b4b"), Color("#e879f9"), Color("#ffffff"), 0.28 * bsc, 1.35 * bsc, 0.28)


func spawn_absorb_vfx(from_pos: Vector3, to_pos: Vector3, will_evolve: bool = false) -> void:
	if _vfx_root == null:
		return
	_ensure_assets()
	var dark_c := Color("#422006") if will_evolve else Color("#2e1065")
	var edge_c := Color("#fbbf24") if will_evolve else Color("#e879f9")
	var core_c := Color("#fffbeb") if will_evolve else Color("#fdf4ff")
	var src_p := from_pos + Vector3(0.0, 0.45, 0.0)
	var dst_p := to_pos + Vector3(0.0, 0.48, 0.0)
	for i in range(4):
		var slot_e := _acquire_pooled_mesh("essence", _mesh_sphere)
		var orb: MeshInstance3D = slot_e["node"]
		var om: StandardMaterial3D = slot_e["mat"]
		orb.position = src_p
		om.albedo_color = core_c if i % 2 == 0 else edge_c
		om.emission = edge_c
		om.emission_energy_multiplier = 2.6
		_fx_list.append({
			"kind": "essence", "node": orb, "mat": om, "pool_key": "essence",
			"start_pos": src_p, "end_pos": dst_p,
			"radius": 0.34 + float(i) * 0.06, "angle0": float(i) * (TAU * 0.25),
			"lift": 0.38 + float(i % 2) * 0.14, "s0": 0.13 if will_evolve else 0.10,
			"base_alpha": 0.96, "age": 0.0, "dur": 0.36 + float(i) * 0.035,
		})
	spawn_shockwave_disc(to_pos + Vector3(0.0, 0.08, 0.0), dark_c, edge_c, core_c, 0.32, 2.35 if will_evolve else 1.80, 0.42, 0.20, 0.56, 2.2)
	_spawn_core_burst(dst_p, dark_c, core_c, edge_c, 0.52 if will_evolve else 0.38, 0.10, 0.24)
	_spawn_directional_sparks(dst_p, Vector3.UP, edge_c, 10 if will_evolve else 7, 3.6, 0.38, false)


func spawn_evolution_vfx(pos: Vector3, branch: String = "", star_level: int = 2) -> void:
	if _vfx_root == null:
		return
	_ensure_assets()
	var dark_c := Color("#422006")
	var edge_c := Color("#fbbf24")
	var core_c := Color("#fffbeb")
	match branch:
		"berserker", "pyromancer":
			dark_c = Color("#450a0a"); edge_c = Color("#ff5a1f"); core_c = Color("#fef08a")
		"frost_sniper":
			dark_c = Color("#082f49"); edge_c = Color("#38bdf8"); core_c = Color("#f0f9ff")
		"wind_ranger":
			dark_c = Color("#064e3b"); edge_c = Color("#10b981"); core_c = Color("#d9f99d")
		"tesla_archmage":
			dark_c = Color("#2e1065"); edge_c = Color("#a855f7"); core_c = Color("#fdf4ff")
		"assassin":
			dark_c = Color("#4c0519"); edge_c = Color("#f43f5e"); core_c = Color("#fff1f2")
		"thunder_knight", "paladin":
			dark_c = Color("#422006"); edge_c = Color("#facc15"); core_c = Color("#ffffff")
	var star_boost := 1.25 if star_level >= 3 else 1.0
	if _light_pool != null and is_instance_valid(_light_pool):
		_light_pool.pulse(pos, edge_c, 5.4 * star_boost, 5.4 * star_boost, 0.52, 4)
	if _particle_pool != null and is_instance_valid(_particle_pool):
		_particle_pool.burst_confetti(pos, 26 if star_level >= 3 else 18, star_boost, 0.92)
		_particle_pool.burst_ring_sparks(pos, edge_c, 18, 4.0 * star_boost, 0.42)
	# 1. Royal ground shockwave disc (silhouette-preserving!)
	spawn_shockwave_disc(pos + Vector3(0.0, 0.08, 0.0), dark_c, edge_c, core_c, 0.42, 3.15 * star_boost, 0.56, 0.22, 0.62, 2.40)
	# 2. Twin rising golden/branch ascension rings spiraling up around the figurine
	for ri in range(2):
		var slot_r := _acquire_pooled_mesh("ascend_ring", _mesh_thin_ring)
		var ring: MeshInstance3D = slot_r["node"]
		var rm: StandardMaterial3D = slot_r["mat"]
		ring.position = pos + Vector3(0.0, 0.14 + float(ri) * 0.18, 0.0)
		rm.albedo_color = core_c if ri == 1 else edge_c
		rm.emission = core_c if ri == 1 else edge_c
		rm.emission_energy_multiplier = 2.8 if ri == 1 else 2.2
		_fx_list.append({
			"kind": "ascend_ring", "node": ring, "mat": rm, "pool_key": "ascend_ring",
			"y0": 0.12 + float(ri) * 0.16, "y1": 1.48 * star_boost + float(ri) * 0.22,
			"s0": (0.72 + float(ri) * 0.16) * star_boost, "s1": (1.28 + float(ri) * 0.22) * star_boost,
			"spin_y": 6.5 if ri == 0 else -7.8, "base_alpha": 0.94, "age": 0.0, "dur": 0.54 + float(ri) * 0.08,
		})
	# 3. Starburst crest + rising sparkles
	_spawn_core_burst(pos + Vector3(0.0, 0.62, 0.0), dark_c, core_c, edge_c, 0.64 * star_boost, 0.12, 0.28)
	_spawn_directional_sparks(pos + Vector3(0.0, 0.42, 0.0), Vector3.UP, core_c, 14 if star_level >= 3 else 10, 4.4, 0.48, false)
	# 4. 2.5s cooling golden forge ground decal + 3-orb spiral convergence ritual
	_spawn_ground_crater(Vector3(pos.x, 0.026, pos.z), 1.95 * star_boost, edge_c, 2.05, dark_c)
	for oi in range(3):
		var ang0 := float(oi) * (TAU / 3.0)
		var orb_slot := _acquire_pooled_mesh("essence", _mesh_sphere)
		var orb_mi: MeshInstance3D = orb_slot["node"]
		var orb_mat: StandardMaterial3D = orb_slot["mat"]
		orb_mat.albedo_color = core_c
		orb_mat.emission = edge_c
		orb_mat.emission_energy_multiplier = 3.2
		orb_mi.position = pos + Vector3(cos(ang0) * 1.15, 0.72, sin(ang0) * 1.15)
		orb_mi.scale = Vector3.ONE * (0.13 * star_boost)
		_fx_list.append({
			"kind": "evo_spiral_orb", "node": orb_mi, "mat": orb_mat, "pool_key": "essence",
			"center": pos + Vector3(0.0, 0.56, 0.0), "ang0": ang0, "r0": 1.15 * star_boost,
			"base_s": 0.13 * star_boost, "age": 0.0, "dur": 0.28,
		})
	if FeedbackBus != null:
		FeedbackBus.trigger("large", pos, {"hit_stop": 0.06, "slow_scale": 0.18, "trauma_scale": 0.65, "ult_dim": 0.28 if star_level >= 3 else 0.18, "flash_color": edge_c, "skip_duck": true})


func _spawn_thin_shock_ring(pos: Vector3, yaw: float, col: Color, start_s: float, end_s: float, dur: float, vertical_axis: bool) -> void:
	if _vfx_root == null:
		return
	_evict_if_over_budget(1)
	var slot := _acquire_pooled_mesh("ring", _mesh_thin_ring)
	var ring: MeshInstance3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	mat.albedo_texture = null
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	ring.position = pos
	if vertical_axis:
		ring.rotation = Vector3(deg_to_rad(72.0), yaw + deg_to_rad(32.0), 0.0)
	ring.scale = Vector3.ONE * start_s if vertical_axis else Vector3(start_s, 1.0, start_s)
	_fx_list.append({
		"kind": "ring", "node": ring, "mat": mat, "pool_key": "ring", "age": 0.0, "dur": dur,
		"s0": start_s, "s1": end_s, "base_alpha": 0.92, "uniform_scale": vertical_axis
	})


func spawn_target_hit_sparks(pos: Vector3, hit_dir: Vector3, dmg_kind: String, is_ally_target: bool) -> void:
	if _vfx_root == null:
		return
	var lw := _is_lightweight()
	if lw and _fx_list.size() >= 22 and dmg_kind == "normal":
		return
	var dir := hit_dir if hit_dir.length_squared() > 0.001 else Vector3.RIGHT
	var dark := Color("#450a0a") if is_ally_target else Color("#4a1804")
	var col := Color("#ef4444") if is_ally_target else (Color("#f59e0b") if dmg_kind == "crit" else (Color("#eab308") if dmg_kind == "volt" else Color("#fb923c")))
	var core := Color("#fffdf0")
	if dmg_kind == "crit" or dmg_kind == "volt":
		_spawn_core_burst(pos, dark, core, col, 0.20, 0.06, 0.10)
		_spawn_directional_sparks(pos, dir, col, 2 if lw else 3, 3.1, 0.18, false)
		if _light_pool != null and is_instance_valid(_light_pool):
			_light_pool.pulse(pos, col, 3.6, 3.8, 0.22, 2)
		if _particle_pool != null and is_instance_valid(_particle_pool):
			_particle_pool.burst_sparks(pos, dir, col, 10 if lw else 16, 4.4, 0.30)
	else:
		_spawn_directional_sparks(pos, dir, col, 1 if lw else 2, 2.4, 0.16, false)
		if _light_pool != null and is_instance_valid(_light_pool):
			_light_pool.pulse(pos, col, 1.85, 2.4, 0.14, 1)
		if _particle_pool != null and is_instance_valid(_particle_pool):
			_particle_pool.burst_sparks(pos, dir, col, 5 if lw else 8, 3.2, 0.22)


func _spawn_slash_ribbon(pos: Vector3, yaw: float, tilt: Vector3, mesh: ArrayMesh, dark_c: Color, core_c: Color, edge_c: Color, dur: float, s0: float, s1: float, energy: float, spin_y: float, p0: float = 0.62, base_alpha: float = 1.0) -> void:
	_evict_if_over_budget(1)
	var sl_slot := _acquire_pooled_mesh("slash", mesh)
	var mi: MeshInstance3D = sl_slot["node"]
	var sm: ShaderMaterial = sl_slot["mat"]
	sm.set_shader_parameter("u_dark_color", dark_c)
	sm.set_shader_parameter("u_core_color", core_c)
	sm.set_shader_parameter("u_edge_color", edge_c)
	sm.set_shader_parameter("u_noise_tex", _tex_brush)
	sm.set_shader_parameter("u_progress", p0)
	sm.set_shader_parameter("u_alpha", base_alpha)
	sm.set_shader_parameter("u_energy", energy)
	sm.set_shader_parameter("u_tail_len", 0.78)
	mi.position = pos
	mi.rotation = Vector3(tilt.x, yaw + tilt.y, tilt.z)
	mi.scale = Vector3.ONE * s0
	_fx_list.append({
		"kind": "slash", "node": mi, "mat": sm, "pool_key": "slash", "age": 0.0, "dur": dur,
		"s0": s0, "s1": s1, "spin_y": spin_y, "base_alpha": base_alpha, "p0": p0
	})


func _spawn_lance_thrust(pos: Vector3, yaw: float, dark_c: Color, core_c: Color, edge_c: Color, dur: float, p0: float = 0.52, scale_mult: float = 1.0, base_alpha: float = 1.0) -> void:
	_evict_if_over_budget(1)
	var sl_slot := _acquire_pooled_mesh("slash", _mesh_lance_needle)
	var mi: MeshInstance3D = sl_slot["node"]
	var sm: ShaderMaterial = sl_slot["mat"]
	sm.set_shader_parameter("u_dark_color", dark_c)
	sm.set_shader_parameter("u_core_color", core_c)
	sm.set_shader_parameter("u_edge_color", edge_c)
	sm.set_shader_parameter("u_noise_tex", _tex_brush)
	sm.set_shader_parameter("u_progress", p0)
	sm.set_shader_parameter("u_alpha", base_alpha)
	sm.set_shader_parameter("u_energy", 1.85)
	sm.set_shader_parameter("u_tail_len", 0.78)
	mi.position = pos
	mi.rotation = Vector3(deg_to_rad(-2.0), yaw, 0.0)
	mi.scale = Vector3.ONE * scale_mult
	_fx_list.append({
		"kind": "thrust", "node": mi, "mat": sm, "pool_key": "slash", "age": 0.0, "dur": dur,
		"p0": p0, "scale_mult": scale_mult, "base_alpha": base_alpha
	})


func _spawn_smite_pillar(pos: Vector3, dark_c: Color, core_c: Color, edge_c: Color, w0: float, w1: float, h0: float, h1: float, dur: float) -> void:
	_evict_if_over_budget(1)
	# Cavalry overhead concussive smite dome/column — unmistakable blunt mace slam silhouette!
	var sl_slot := _acquire_pooled_mesh("slash", _mesh_smite_pillar)
	var mi: MeshInstance3D = sl_slot["node"]
	var sm: ShaderMaterial = sl_slot["mat"]
	sm.set_shader_parameter("u_dark_color", dark_c)
	sm.set_shader_parameter("u_core_color", core_c)
	sm.set_shader_parameter("u_edge_color", edge_c)
	sm.set_shader_parameter("u_noise_tex", _tex_brush)
	sm.set_shader_parameter("u_progress", 0.50)
	sm.set_shader_parameter("u_alpha", 0.96)
	sm.set_shader_parameter("u_energy", 1.85)
	sm.set_shader_parameter("u_tail_len", 0.85)
	mi.position = pos
	mi.scale = Vector3(w0, h0, w0)
	_fx_list.append({
		"kind": "smite", "node": mi, "mat": sm, "pool_key": "slash", "age": 0.0, "dur": dur,
		"w0": w0, "w1": w1, "h0": h0, "h1": h1, "base_alpha": 0.96
	})


func _spawn_core_burst(pos: Vector3, dark_c: Color, core_c: Color, edge_c: Color, s_peak: float, s_end: float, dur: float) -> void:
	# Dark-contrast-backed crisp 3D impact glint peaking IMMEDIATELY at [HIT] (u=0.0) — pooled for zero stutter!
	var lw := _is_lightweight()
	_evict_if_over_budget(1 if lw else 2)
	if not lw:
		var rslot := _acquire_pooled_mesh("core_flash", _mesh_glint_star)
		var rim: MeshInstance3D = rslot["node"]
		var rmat: StandardMaterial3D = rslot["mat"]
		rmat.albedo_texture = null
		rmat.albedo_color = Color(dark_c.lerp(edge_c, 0.35).r, dark_c.lerp(edge_c, 0.35).g, dark_c.lerp(edge_c, 0.35).b, 0.86)
		rmat.emission_enabled = true
		rmat.emission = edge_c
		rmat.emission_energy_multiplier = 0.85
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.render_priority = 1
		rim.position = pos
		rim.scale = Vector3.ONE * s_peak * 1.12
		_fx_list.append({"kind": "core_flash", "node": rim, "mat": rmat, "pool_key": "core_flash", "age": 0.0, "dur": dur, "s0": s_peak * 1.12, "s1": s_end * 1.12, "base_alpha": 0.86, "spin_z": -4.0})

	var islot := _acquire_pooled_mesh("core_flash", _mesh_glint_star)
	var inner: MeshInstance3D = islot["node"]
	var imat: StandardMaterial3D = islot["mat"]
	imat.albedo_texture = null
	imat.albedo_color = core_c.lerp(edge_c, 0.22)
	imat.emission_enabled = true
	imat.emission = core_c.lerp(edge_c, 0.45)
	imat.emission_energy_multiplier = 2.1
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	imat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	imat.render_priority = 2
	inner.position = pos
	var sc_in := s_peak * (0.94 if lw else 0.78)
	inner.scale = Vector3.ONE * sc_in
	_fx_list.append({"kind": "core_flash", "node": inner, "mat": imat, "pool_key": "core_flash", "age": 0.0, "dur": dur * 0.88, "s0": sc_in, "s1": s_end * 0.78, "base_alpha": 0.96, "spin_z": 5.0})


func _spawn_ground_glow(pos: Vector3, col: Color, s0: float, s1: float, dur: float, alpha: float = 0.56) -> void:
	_evict_if_over_budget(1)
	var slot := _acquire_pooled_mesh("ground_glow", _mesh_quad)
	var mi: MeshInstance3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	mat.albedo_texture = _tex_glow
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.75
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.position = pos
	mi.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	mi.scale = Vector3.ONE * s0
	_fx_list.append({
		"kind": "ground_glow", "node": mi, "mat": mat, "pool_key": "ground_glow", "age": 0.0, "dur": dur,
		"s0": s0, "s1": s1, "base_alpha": alpha
	})


func get_active_crater_count() -> int:
	var cnt := 0
	for fx in _fx_list:
		if String(fx.get("kind", "")) == "crater":
			cnt += 1
	return cnt


func _spawn_ground_crater(pos: Vector3, diameter: float, ember_col: Color, dur: float, scorch_col: Color = Color("#1b1310")) -> void:
	# Pillar 4 cap: keep active ground decals <= 6 by evicting oldest crater first
	var crater_cnt := 0
	var oldest_crater_idx := -1
	for i in range(_fx_list.size()):
		if String(_fx_list[i].get("kind", "")) == "crater":
			crater_cnt += 1
			if oldest_crater_idx < 0:
				oldest_crater_idx = i
	if crater_cnt >= MAX_ACTIVE_CRATER_DECALS and oldest_crater_idx >= 0:
		var old_c: Dictionary = _fx_list[oldest_crater_idx]
		_fx_list.remove_at(oldest_crater_idx)
		_release_fx_entry(old_c)
	_evict_if_over_budget(1)
	var c_slot := _acquire_pooled_mesh("crater", _mesh_quad)
	var mi: MeshInstance3D = c_slot["node"]
	var sm: ShaderMaterial = c_slot["mat"]
	sm.set_shader_parameter("u_crater_tex", _tex_crater)
	sm.set_shader_parameter("u_scorch_color", scorch_col)
	sm.set_shader_parameter("u_ember_color", ember_col)
	sm.set_shader_parameter("u_cool", 0.05)
	sm.set_shader_parameter("u_alpha", CRATER_MAX_ALPHA)
	mi.position = pos
	mi.rotation = Vector3(-PI * 0.5, randf_range(0.0, TAU), 0.0)
	mi.scale = Vector3.ONE * diameter
	_fx_list.append({"kind": "crater", "node": mi, "mat": sm, "pool_key": "crater", "age": 0.0, "dur": dur})


func _spawn_low_dust(pos: Vector3, count: int, dur: float, tint: Color = Color(0.82, 0.72, 0.56, 0.34)) -> void:
	var eff_n := mini(count, 1) if _is_lightweight() else count
	if _is_lightweight() and _fx_list.size() >= 22:
		return
	if eff_n <= 0:
		return
	_evict_if_over_budget(eff_n)
	for i in range(eff_n):
		var ang := (float(i) / float(eff_n)) * TAU + randf_range(-0.35, 0.35)
		var slot := _acquire_pooled_mesh("dust_wisp", _mesh_quad)
		var mi: MeshInstance3D = slot["node"]
		var mat: StandardMaterial3D = slot["mat"]
		mat.albedo_color = tint
		mi.position = pos + Vector3(cos(ang) * 0.14, 0.02, sin(ang) * 0.14)
		var s0 := randf_range(0.18, 0.28)
		mi.scale = Vector3.ONE * s0
		var vel := Vector3(cos(ang) * randf_range(0.8, 1.5), randf_range(0.35, 0.75), sin(ang) * randf_range(0.8, 1.5))
		_fx_list.append({
			"kind": "dust_wisp", "node": mi, "mat": mat, "pool_key": "dust_wisp", "age": 0.0, "dur": dur,
			"vel": vel, "drag": 3.8, "lift": 0.35, "s0": s0, "s1": s0 * 2.1,
			"base_alpha": tint.a
		})


func _spawn_directional_sparks(pos: Vector3, hit_dir: Vector3, col: Color, count: int, speed: float, dur: float, heavy_debris: bool) -> void:
	var eff_n := mini(count, 2) if _is_lightweight() else count
	if _is_lightweight() and _fx_list.size() >= 24:
		return
	if eff_n <= 0:
		return
	_evict_if_over_budget(eff_n)
	var base_dir := hit_dir if hit_dir.length_squared() > 0.001 else Vector3.RIGHT
	var side := base_dir.cross(Vector3.UP).normalized()
	for i in range(eff_n):
		var is_chunk := heavy_debris and (i % 2 == 0)
		var pk := "rock_chunk" if is_chunk else "spark_unshaded"
		var slot := _acquire_pooled_mesh(pk, _mesh_rock_shard if is_chunk else _mesh_spark_needle)
		var mi: MeshInstance3D = slot["node"]
		var mat: StandardMaterial3D = slot["mat"]
		if is_chunk:
			mat.albedo_color = Color("#3b2f28")
		else:
			mat.albedo_color = col.lerp(Color.WHITE, 0.32)
			mat.emission = col
		mi.position = pos + Vector3(randf_range(-0.07, 0.07), randf_range(-0.06, 0.10), randf_range(-0.07, 0.07))
		var bsc := Vector3.ONE * randf_range(0.060, 0.095) if is_chunk else Vector3(0.017, 0.017, randf_range(0.17, 0.28))
		mi.scale = bsc
		var spread := randf_range(-0.74, 0.74)
		var fwd := randf_range(0.55, 1.25)
		var up_v := randf_range(0.75, 1.85) if is_chunk else randf_range(0.35, 1.45)
		var vel := (base_dir * fwd + side * spread).normalized() * speed * randf_range(0.72, 1.22)
		vel.y = up_v * (1.30 if is_chunk else 1.0)
		if not is_chunk and vel.length_squared() > 0.01:
			var up_s := Vector3.UP if absf(vel.normalized().dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
			mi.look_at(_vfx_root.to_global(mi.position + vel), up_s)
		_fx_list.append({
			"kind": "spark", "node": mi, "mat": mat, "pool_key": pk, "age": 0.0, "dur": dur * randf_range(0.82, 1.18),
			"vel": vel, "grav": 9.8 if is_chunk else 6.4, "drag": 1.6 if is_chunk else 2.8,
			"base_scale": bsc, "base_alpha": 0.96, "tumble": is_chunk, "floor_bounce": is_chunk
		})


static func _configure_trail_ribbon(sm: ShaderMaterial, mi: Node3D, dark_c: Color, core_c: Color, edge_c: Color, length: float, width: float, energy: float) -> void:
	if sm != null:
		sm.set_shader_parameter("u_dark_color", dark_c)
		sm.set_shader_parameter("u_core_color", core_c)
		sm.set_shader_parameter("u_edge_color", edge_c)
		sm.set_shader_parameter("u_progress", 0.45)
		sm.set_shader_parameter("u_alpha", 0.94)
		sm.set_shader_parameter("u_energy", energy)
		sm.set_shader_parameter("u_tail_len", 0.88)
	if is_instance_valid(mi):
		mi.scale = Vector3(width, width, length)


func _attach_trail_ribbon(parent: Node3D, dark_c: Color, core_c: Color, edge_c: Color, length: float, width: float, energy: float) -> Dictionary:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_trail_strip
	var sm := ShaderMaterial.new()
	sm.shader = _slash_shader
	sm.set_shader_parameter("u_noise_tex", _tex_brush)
	_configure_trail_ribbon(sm, mi, dark_c, core_c, edge_c, length, width, energy)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return {"mat": sm, "node": mi}


static func _accent_color_for(def_id: String, elem: String) -> Color:
	if elem == "fire": return Color("#ea580c")
	if elem == "frost": return Color("#0284c7")
	if elem == "volt": return Color("#ca8a04")
	match def_id:
		"hero_warrior": return Color("#d97706")
		"hero_archer": return Color("#16a34a")
		"hero_spearman": return Color("#0284c7")
		"hero_mage": return Color("#9333ea")
		"hero_cavalry": return Color("#d97706")
		"hero_duelist": return Color("#0891b2")
		_: return Color("#ef4444")


static func _dark_color_for(def_id: String, elem: String) -> Color:
	if elem == "fire": return Color("#5c1408")
	if elem == "frost": return Color("#0a2342")
	if elem == "volt": return Color("#422006")
	match def_id:
		"hero_warrior": return Color("#450a0a")
		"hero_archer": return Color("#052e16")
		"hero_spearman": return Color("#071e3d")
		"hero_mage": return Color("#240b4c")
		"hero_cavalry": return Color("#3d0e04")
		"hero_duelist": return Color("#042f2e")
		_: return Color("#450a0a")


static func _emit_tapered_polyline(st: SurfaceTool, pts: Array[Vector3], perp: Vector3, w_start: float, w_end: float) -> void:
	var n := pts.size() - 1
	for i in range(n):
		var a := pts[i]
		var b := pts[i + 1]
		var f0 := float(i) / float(n)
		var f1 := float(i + 1) / float(n)
		var w0 := lerpf(w_start, w_end, f0)
		var w1 := lerpf(w_start, w_end, f1)
		var v0 := a - perp * w0
		var v1 := a + perp * w0
		var v2 := b + perp * w1
		var v3 := b - perp * w1
		st.set_uv(Vector2(f0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(f0, 1.0)); st.add_vertex(v1)
		st.set_uv(Vector2(f1, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(f0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(f1, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(f1, 0.0)); st.add_vertex(v3)


static func _ensure_assets() -> void:
	if _tex_brush != null:
		return
	_slash_shader = load(SLASH_SHADER_PATH) as Shader
	_crater_shader = load(CRATER_SHADER_PATH) as Shader
	_shockwave_shader = load(SHOCKWAVE_SHADER_PATH) as Shader
	_tex_brush = _build_brush_noise_tex()
	_tex_crater = _build_crater_tex()
	_tex_glow = _build_glow_tex()
	# Distinct weapon-archetype silhouettes:
	# - Warrior: wide heavy broadsword cleave (0.28..0.98)
	# - Duelist: razor-slender whip-thin fencing slash (0.50..0.72)
	# - Cavalry: blunt overhead smite pillar/dome (NO blade crescent!)
	# - Spearman: razor-slender piercing needle lance (max_w=0.075, NO bulbous diamond!)
	_mesh_arc_wide = _build_arc_ribbon_mesh(0.40, 0.90, deg_to_rad(-76.0), deg_to_rad(70.0), 18)
	_mesh_arc_rapier = _build_arc_ribbon_mesh(0.50, 0.72, deg_to_rad(-58.0), deg_to_rad(58.0), 14)
	_mesh_smite_pillar = _build_smite_pillar_mesh(0.46, 0.95, 16)
	_mesh_lance_needle = _build_lance_needle_mesh(1.12, 0.075)
	_mesh_trail_strip = _build_crossed_trail_mesh()
	_mesh_glint_star = _build_glint_star_mesh()
	_mesh_quad = QuadMesh.new()
	_mesh_quad.size = Vector2(1.0, 1.0)
	_mesh_spark_needle = _build_spark_needle_mesh()
	_mesh_rock_shard = _build_rock_shard_mesh()
	_mesh_thin_ring = TorusMesh.new()
	_mesh_thin_ring.inner_radius = 0.278
	_mesh_thin_ring.outer_radius = 0.305
	_mesh_thin_ring.rings = 20
	_mesh_thin_ring.ring_segments = 6
	_mesh_sphere = SphereMesh.new()
	_mesh_sphere.radius = 0.5
	_mesh_sphere.height = 1.0
	_mesh_sphere.radial_segments = 10
	_mesh_sphere.rings = 6
	_mesh_arrow_shaft = CylinderMesh.new()
	_mesh_arrow_shaft.top_radius = 0.015
	_mesh_arrow_shaft.bottom_radius = 0.018
	_mesh_arrow_shaft.height = 0.44
	_mesh_arrow_shaft.radial_segments = 6
	_mesh_arrow_tip = CylinderMesh.new()
	_mesh_arrow_tip.top_radius = 0.002
	_mesh_arrow_tip.bottom_radius = 0.038
	_mesh_arrow_tip.height = 0.14
	_mesh_arrow_tip.radial_segments = 4
	_mesh_arrow_fin = QuadMesh.new()
	_mesh_arrow_fin.size = Vector2(0.11, 0.15)
	_mesh_lightning_out.clear()
	_mesh_lightning_core.clear()
	for v_seed in [101, 202, 303]:
		var pair := _build_unit_lightning_pair(v_seed)
		_mesh_lightning_out.append(pair[0])
		_mesh_lightning_core.append(pair[1])


static func _build_unit_lightning_pair(seed_val: int) -> Array[ArrayMesh]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var dir := Vector3(0.0, 0.0, -1.0)
	var side := Vector3.RIGHT
	var ortho := Vector3.UP
	var segs := 8
	var pts: Array[Vector3] = []
	for i in range(segs + 1):
		var f := float(i) / float(segs)
		var p := dir * f
		if i > 0 and i < segs:
			var jitter := 0.19 * sin(f * PI)
			p += side * rng.randf_range(-jitter, jitter) + ortho * rng.randf_range(-jitter * 0.65, jitter * 0.65)
		pts.append(p)
	var b1_s := pts[2]
	var b1_e := b1_s + (dir * 0.36 + side * 0.62 + ortho * rng.randf_range(-0.20, 0.26)) * 0.46
	var b1_m := b1_s.lerp(b1_e, 0.44) + ortho * 0.055 + side * 0.03
	var b1_pts: Array[Vector3] = [b1_s, b1_m, b1_e]
	var t1_e := b1_m + (dir * 0.15 + side * 0.72 + ortho * 0.28) * 0.22
	var t1_pts: Array[Vector3] = [b1_m, b1_m.lerp(t1_e, 0.5) - ortho * 0.02, t1_e]
	var b2_s := pts[5]
	var b2_e := b2_s + (dir * 0.40 - side * 0.58 + ortho * rng.randf_range(-0.22, 0.18)) * 0.38
	var b2_m := b2_s.lerp(b2_e, 0.52) - ortho * 0.045 - side * 0.02
	var b2_pts: Array[Vector3] = [b2_s, b2_m, b2_e]
	var t2_e := b2_m + (dir * 0.24 - side * 0.68 - ortho * 0.24) * 0.19
	var t2_pts: Array[Vector3] = [b2_m, b2_m.lerp(t2_e, 0.5) + ortho * 0.02, t2_e]
	var b3_s := pts[3]
	var b3_e := b3_s + (dir * 0.28 - side * 0.44 + ortho * 0.48) * 0.28
	var b3_pts: Array[Vector3] = [b3_s, b3_s.lerp(b3_e, 0.48) + side * 0.03, b3_e]

	var st_out := SurfaceTool.new()
	st_out.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_tapered_polyline(st_out, pts, side, 0.038, 0.004)
	_emit_tapered_polyline(st_out, pts, ortho, 0.038, 0.004)
	_emit_tapered_polyline(st_out, b1_pts, side, 0.019, 0.0018)
	_emit_tapered_polyline(st_out, b2_pts, side, 0.017, 0.0018)
	_emit_tapered_polyline(st_out, b3_pts, ortho, 0.014, 0.0015)
	_emit_tapered_polyline(st_out, t1_pts, side, 0.010, 0.0012)
	_emit_tapered_polyline(st_out, t2_pts, side, 0.010, 0.0012)

	var st_core := SurfaceTool.new()
	st_core.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_tapered_polyline(st_core, pts, side, 0.011, 0.0014)
	_emit_tapered_polyline(st_core, pts, ortho, 0.011, 0.0014)
	_emit_tapered_polyline(st_core, b1_pts, side, 0.006, 0.0010)
	_emit_tapered_polyline(st_core, b2_pts, side, 0.0055, 0.0010)
	_emit_tapered_polyline(st_core, b3_pts, ortho, 0.0045, 0.0008)
	return [st_out.commit(), st_core.commit()]


static func _build_arc_ribbon_mesh(r_in: float, r_out: float, a0: float, a1: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var ang0 := lerpf(a0, a1, u0)
		var ang1 := lerpf(a0, a1, u1)
		var tap0 := 0.45 + 0.55 * sin(u0 * PI)
		var tap1 := 0.45 + 0.55 * sin(u1 * PI)
		var ro0 := lerpf(r_in + 0.03, r_out, tap0)
		var ro1 := lerpf(r_in + 0.03, r_out, tap1)
		var lift0 := 0.045 * sin(u0 * PI)
		var lift1 := 0.045 * sin(u1 * PI)
		var p_in0 := Vector3(sin(ang0) * r_in, -lift0 * 0.35, cos(ang0) * r_in)
		var p_out0 := Vector3(sin(ang0) * ro0, lift0, cos(ang0) * ro0)
		var p_in1 := Vector3(sin(ang1) * r_in, -lift1 * 0.35, cos(ang1) * r_in)
		var p_out1 := Vector3(sin(ang1) * ro1, lift1, cos(ang1) * ro1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p_in0)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p_out0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p_out1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p_in0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p_out1)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p_in1)
	return st.commit()


static func _build_smite_pillar_mesh(base_r: float, height: float, segs: int) -> ArrayMesh:
	# Tapered downward concussive mace-smite dome/column (wide shock base at floor -> focused upper strike neck)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y_stops := [0.0, 0.25, 0.62, 1.0]
	var r_stops := [1.00, 0.68, 0.36, 0.14]
	for si in range(y_stops.size() - 1):
		var v0: float = y_stops[si]
		var v1: float = y_stops[si + 1]
		var y0: float = v0 * height
		var y1: float = v1 * height
		var r0: float = r_stops[si] * base_r
		var r1: float = r_stops[si + 1] * base_r
		for i in range(segs):
			var a0 := (float(i) / float(segs)) * TAU
			var a1 := (float(i + 1) / float(segs)) * TAU
			var u0 := float(i) / float(segs)
			var u1 := float(i + 1) / float(segs)
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			st.set_uv(Vector2(1.0 - v0, 0.90 - v0 * 0.72)); st.add_vertex(p00)
			st.set_uv(Vector2(1.0 - v1, 0.90 - v1 * 0.72)); st.add_vertex(p10)
			st.set_uv(Vector2(1.0 - v1, 0.90 - v1 * 0.72)); st.add_vertex(p11)
			st.set_uv(Vector2(1.0 - v0, 0.90 - v0 * 0.72)); st.add_vertex(p00)
			st.set_uv(Vector2(1.0 - v1, 0.90 - v1 * 0.72)); st.add_vertex(p11)
			st.set_uv(Vector2(1.0 - v0, 0.90 - v0 * 0.72)); st.add_vertex(p01)
	return st.commit()


static func _build_lance_needle_mesh(length: float, max_w: float) -> ArrayMesh:
	# Razor-slender piercing spear needle fins (aerodynamic, narrow, ZERO bulbous diamond or blunt cone!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_stops := [0.0, 0.25, 0.65, 0.88, 1.0]
	var w_stops := [0.04, 0.52, 1.00, 0.65, 0.01]
	for fi in range(3):
		var ang := float(fi) * (PI / 3.0)
		var dir_w := Vector3(cos(ang), sin(ang), 0.0)
		for side_sign: float in [-1.0, 1.0]:
			var svec := dir_w * side_sign
			for si in range(z_stops.size() - 1):
				var u0: float = z_stops[si]
				var u1: float = z_stops[si + 1]
				var z0: float = u0 * length
				var z1: float = u1 * length
				var w0: float = w_stops[si] * max_w
				var w1: float = w_stops[si + 1] * max_w
				var c0 := Vector3(0.0, 0.0, z0)
				var c1 := Vector3(0.0, 0.0, z1)
				var o0 := svec * w0 + Vector3(0.0, 0.0, z0)
				var o1 := svec * w1 + Vector3(0.0, 0.0, z1)
				st.set_uv(Vector2(u0, 0.12)); st.add_vertex(o0)
				st.set_uv(Vector2(u0, 0.92)); st.add_vertex(c0)
				st.set_uv(Vector2(u1, 0.92)); st.add_vertex(c1)
				st.set_uv(Vector2(u0, 0.12)); st.add_vertex(o0)
				st.set_uv(Vector2(u1, 0.92)); st.add_vertex(c1)
				st.set_uv(Vector2(u1, 0.12)); st.add_vertex(o1)
	return st.commit()


static func _build_glint_star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axes := [
		Vector3(1.0, 0.0, 0.0),
		Vector3(0.0, 1.0, 0.0),
		Vector3(0.0, 0.0, 1.0),
	]
	for ax: Vector3 in axes:
		var u_ax := Vector3(ax.y, ax.z, ax.x)
		var v_ax := ax.cross(u_ax)
		var tip_p := ax * 0.72
		var tip_n := -ax * 0.72
		var r := 0.10
		var ring := [u_ax * r, v_ax * r, -u_ax * r, -v_ax * r]
		for i in range(4):
			var a: Vector3 = ring[i]
			var b: Vector3 = ring[(i + 1) % 4]
			st.add_vertex(tip_p); st.add_vertex(a); st.add_vertex(b)
			st.add_vertex(tip_n); st.add_vertex(b); st.add_vertex(a)
	return st.commit()


static func _build_spark_needle_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip_f := Vector3(0.0, 0.0, -0.58)
	var tip_b := Vector3(0.0, 0.0, 0.58)
	var ring := [
		Vector3(0.50, 0.0, -0.08),
		Vector3(0.0, 0.50, -0.08),
		Vector3(-0.50, 0.0, -0.08),
		Vector3(0.0, -0.50, -0.08),
	]
	for i in range(4):
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		st.add_vertex(tip_f); st.add_vertex(a); st.add_vertex(b)
		st.add_vertex(tip_b); st.add_vertex(b); st.add_vertex(a)
	st.generate_normals()
	return st.commit()


static func _build_rock_shard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.08, 0.58, -0.06)
	var bot := Vector3(-0.10, -0.46, 0.08)
	var eq := [
		Vector3(0.54, 0.04, 0.14),
		Vector3(0.06, 0.14, 0.52),
		Vector3(-0.48, -0.06, 0.20),
		Vector3(-0.34, 0.08, -0.44),
		Vector3(0.32, -0.10, -0.38),
	]
	for i in range(eq.size()):
		var a: Vector3 = eq[i]
		var b: Vector3 = eq[(i + 1) % eq.size()]
		st.add_vertex(top); st.add_vertex(b); st.add_vertex(a)
		st.add_vertex(bot); st.add_vertex(a); st.add_vertex(b)
	st.generate_normals()
	return st.commit()


static func _build_crossed_trail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane in range(2):
		var n := Vector3(1.0, 0.0, 0.0) if plane == 0 else Vector3(0.0, 1.0, 0.0)
		var p_tail := Vector3(0.0, 0.0, 1.0)
		var p_head := Vector3(0.0, 0.0, -0.04)
		var v0 := p_tail - n * 0.10
		var v1 := p_tail + n * 0.10
		var v2 := p_head + n * 0.54
		var v3 := p_head - n * 0.54
		st.set_uv(Vector2(0.0, 0.08)); st.add_vertex(v0)
		st.set_uv(Vector2(0.0, 0.92)); st.add_vertex(v1)
		st.set_uv(Vector2(1.0, 0.92)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 0.08)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 0.92)); st.add_vertex(v2)
		st.set_uv(Vector2(1.0, 0.08)); st.add_vertex(v3)
	return st.commit()


static func _build_brush_noise_tex() -> ImageTexture:
	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var vy := float(y) / float(h - 1)
		var fiber := sin(vy * 9.42) * 0.16 + sin(vy * 18.84 + 1.1) * 0.10
		for x in range(w):
			var vx := float(x) / float(w)
			var w1 := sin(vx * TAU * 2.0 + vy * 3.2) * 0.22
			var w2 := sin(vx * TAU * 4.0 - vy * 6.5 + 0.9) * 0.14
			var w3 := cos(vx * TAU * 7.0 + vy * 9.0) * 0.08
			var v := clampf(0.56 + fiber + w1 + w2 + w3, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return ImageTexture.create_from_image(img)


static func _build_crater_tex() -> ImageTexture:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s - 1) * 0.5
	var cracks := [0.18, 1.05, 1.92, 2.86, 3.74, 4.68, 5.52]
	for y in range(s):
		for x in range(s):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			if ang < 0.0:
				ang += TAU
			var edge_warp := 0.84 + 0.12 * sin(ang * 5.0 + 0.7) + 0.06 * cos(ang * 9.0)
			var mask := clampf(1.0 - smoothstep(edge_warp - 0.22, edge_warp, r), 0.0, 1.0)
			var scorch := clampf((1.0 - smoothstep(0.10, 0.86, r)) * (0.72 + 0.28 * sin(dx * 15.0) * cos(dy * 15.0)), 0.0, 1.0)
			var crack_v := clampf(1.0 - smoothstep(0.0, 0.28, r), 0.0, 1.0)
			for ca in cracks:
				var da := absf(wrapf(ang - float(ca) + sin(r * 9.0 + float(ca) * 3.0) * 0.09, -PI, PI))
				var line := (1.0 - smoothstep(0.025, 0.085, da)) * (1.0 - smoothstep(0.45, 0.84, r))
				crack_v = maxf(crack_v, line)
			img.set_pixel(x, y, Color(scorch, crack_v, mask, 1.0))
	return ImageTexture.create_from_image(img)


static func _build_glow_tex() -> ImageTexture:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s - 1) * 0.5
	for y in range(s):
		for x in range(s):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var v := pow(clampf(1.0 - r, 0.0, 1.0), 2.3)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, v))
	return ImageTexture.create_from_image(img)


func spawn_finisher_burst(pos: Vector3) -> void:
	if _vfx_root == null:
		return
	_ensure_assets()
	_spawn_ground_crater(Vector3(pos.x, 0.026, pos.z), 2.45, Color("#ffd86b"), 2.6, Color("#23150d"))
	_ensure_assets()
	spawn_shockwave_disc(pos + Vector3(0.0, 0.10, 0.0), Color("#3b1d06"), Color("#ffd86b"), Color("#ffffff"), 0.45, 4.2, 0.52, 0.24, 0.65, 2.65)
	if _light_pool != null and is_instance_valid(_light_pool):
		_light_pool.pulse(pos, Color("#ffe29a"), 6.0, 6.2, 0.52, 4)
	if _particle_pool != null and is_instance_valid(_particle_pool):
		_particle_pool.burst_shatter(pos, Color("#ffd86b"), 22, 5.2, 0.50)
		_particle_pool.burst_confetti(pos, 28, 1.15, 0.95)


func spawn_poise_break_burst(pos: Vector3) -> void:
	if _vfx_root == null:
		return
	_ensure_assets()
	_spawn_ground_crater(Vector3(pos.x, 0.026, pos.z), 2.15, Color("#fb923c"), 2.5, Color("#1f120b"))
	_ensure_assets()
	spawn_shockwave_disc(pos + Vector3(0.0, 0.12, 0.0), Color("#450a0a"), Color("#ff9d5c"), Color("#ffffff"), 0.35, 3.6, 0.44, 0.22, 0.55, 2.50)
	if _light_pool != null and is_instance_valid(_light_pool):
		_light_pool.pulse(pos, Color("#ff9d5c"), 5.2, 5.4, 0.40, 4)
	if _particle_pool != null and is_instance_valid(_particle_pool):
		_particle_pool.burst_shatter(pos, Color("#ffb86c"), 20, 4.8, 0.45)
