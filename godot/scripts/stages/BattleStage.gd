class_name BattleStage
extends StageBase

const ImprintHooks = preload("res://scripts/stages/BattleImprintHooks.gd")
const RebornHooks = preload("res://scripts/stages/BattleRebornHooks.gd")
const RelicHooks = preload("res://scripts/stages/BattleRelicHooks.gd")

## Independent 5x4 Tactical Auto-Battler stage:
## - Clean checkerboard board batched with MultiMeshInstance3D (1 draw call for all 20 tiles!)
## - Rigged 3D heroes & enemies (using battle_rigged/*.glb) with squash-and-stretch attack lunge + hit-stop
## - 4 core synergies (철벽/화염/빙결/번개) + Pusher Elemental Orb start-of-battle bursts
## - 30-second punchy wave resolution + Boss waves (Red Stamp, Shred Roller)

const COLS := 6
const ROWS := 4
const BOARD_SCALE := 1.30
const TILE_SIZE := 0.550 * BOARD_SCALE
const TILE_SIZE_Z := 0.600 * BOARD_SCALE
const ALLY_MIN_X := -TILE_SIZE * 2.86
const ALLY_MAX_X := -TILE_SIZE * 0.24
const ALLY_MIN_Z := -TILE_SIZE_Z * 1.80
const ALLY_MAX_Z := TILE_SIZE_Z * 1.80
const SWAP_RADIUS := 0.36
const MIN_UNIT_SPACING := 0.48

var _tiles_mm: MultiMeshInstance3D
var _shadow_mm: MultiMeshInstance3D
var _plinth_mm: MultiMeshInstance3D
var _plinth_ring_mm: MultiMeshInstance3D
var _prep_preview: BattlePrepPreview = BattlePrepPreview.new()
var _idle_anim_t: float = 0.0
var _units_root: Node3D
var _vfx_root: Node3D
var _model_cache: Dictionary = {}
var _vinyl_mat_cache: Dictionary = {}

var _actors: Array[Dictionary] = []  # Runtime combat actors
var _field_drops: Array[Dictionary] = []
var _drop_wave_gems: int = 0
var _drop_wave_fragments: int = 0
var _boss_wave_bonus_pending: bool = false
var _drops_root: Node3D
var _in_battle: bool = false
const BATTLE_END_SETTLE_S: float = 1.3
var _battle_settle_pending: bool = false
var _battle_settle_t: float = 0.0
var _battle_settle_victory: bool = false
var _battle_settle_timed_out: bool = false
var _battle_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _clutch_triggered: bool = false
var _thermal_shock_accum: float = 0.0
var _last_bastion_triggered: bool = false
const BRANCH_VISUALS := {
	"paladin": {"tag": "성기사", "color": Color("#facc15"), "weapon_tint": Color("#fff3bf")},
	"berserker": {"tag": "광전사", "color": Color("#ef4444"), "weapon_tint": Color("#ff9b85")},
	"marksman": {"tag": "명사수", "color": Color("#38bdf8"), "weapon_tint": Color("#bae6fd")},
	"storm_ranger": {"tag": "폭풍사수", "color": Color("#fde047"), "weapon_tint": Color("#fef08a")},
	"sentinel": {"tag": "파수꾼", "color": Color("#94a3b8"), "weapon_tint": Color("#e2e8f0")},
	"dragoon": {"tag": "용기사", "color": Color("#22d3ee"), "weapon_tint": Color("#a5f3fc")},
	"pyromancer": {"tag": "화염술사", "color": Color("#f97316"), "weapon_tint": Color("#fdba74")},
	"tesla_archmage": {"tag": "테슬라", "color": Color("#a855f7"), "weapon_tint": Color("#e9d5ff")},
	"lancer_knight": {"tag": "광전기병", "color": Color("#eab308"), "weapon_tint": Color("#fef08a")},
	"clockwork_rider": {"tag": "태엽기수", "color": Color("#d97706"), "weapon_tint": Color("#fcd34d")},
	"assassin": {"tag": "암살자", "color": Color("#f59e0b"), "weapon_tint": Color("#fde68a")},
	"blademaster": {"tag": "검성", "color": Color("#fb7185"), "weapon_tint": Color("#fecdd3")},
}

const GUARD_PARRY_CONTRACTS := {
	"hero_warrior": {
		"guard_arc_deg": 120.0,
		"parry_window_s": 0.45,
		"parry_cd_s": 3.8,
		"guard_chip_mult": 0.90,
		"parry_chip_mult": 0.30,
		"riposte_dmg_mult": 0.80,
		"riposte_poise_dmg": 12.0,
		"chip_kill": true,
	},
	"paladin": {
		"guard_arc_deg": 140.0,
		"parry_window_s": 0.65,
		"parry_cd_s": 3.0,
		"guard_chip_mult": 0.78,
		"parry_chip_mult": 0.25,
		"riposte_dmg_mult": 1.05,
		"riposte_poise_dmg": 16.0,
		"chip_kill": true,
	},
	"sentinel": {
		"guard_arc_deg": 130.0,
		"parry_window_s": 0.55,
		"parry_cd_s": 3.2,
		"guard_chip_mult": 0.82,
		"parry_chip_mult": 0.28,
		"riposte_dmg_mult": 0.95,
		"riposte_poise_dmg": 14.0,
		"chip_kill": true,
	},
}

var _parry_log: Array[Dictionary] = []
var _next_actor_uid: int = 1
var _smash_charge: float = 0.0
var _smash_uses: int = 0
var _smash_last_emit_pct: int = -1
var _smash_last_counter_flag: bool = false
var _smash_log: Array[Dictionary] = []
var _focus_target_uid: int = -1
var _focus_target_t: float = 0.0
var _focus_ring: MeshInstance3D = null
var _reborn_aura_mesh: TorusMesh = null
var _counter_slowmo_t: float = 0.0
var _counter_slowmo_used_this_window: bool = false
var _kill_streak: int = 0
var _kill_streak_t: float = 0.0
var _combo_haste_t: float = 0.0
var _boss_hud_accum_t: float = 0.0
var _boss_hud_was_visible: bool = false
const FOCUS_TARGET_DURATION_S := 8.0
const FOCUS_TARGET_VULN_MULT := 1.15
const KILL_COMBO_WINDOW_S := 2.8
var _hitstop_cd: float = 0.0
var _proc_vfx_cd: Dictionary = {}
var _battle_damage_dealt: int = 0
var _ally_damage_taken: Dictionary = {}
var _last_battle_summary: Dictionary = {}
const BASE_COMBAT_TEMPO := 1.00
var _active_floaters: int = 0
var _floater_pool_sm: Array[Label3D] = []
var _floater_pool_lg: Array[Label3D] = []
var _active_floater_anims: Array[Dictionary] = []
var _drop_marker_pool: Array[MeshInstance3D] = []
var _drop_mesh: SphereMesh = null
var _drop_mat: StandardMaterial3D = null
var _hp_quad_normal: QuadMesh = null
var _hp_quad_boss: QuadMesh = null
var _hp_shader: Shader = null
var _cached_battle_syn: Dictionary = {}
var _corner_lights: Array[OmniLight3D] = []
var _battle_pending_orbs: Dictionary = {}
var _battle_orbs_total: int = 0
var _battle_orbs_triggered: bool = true
var _battle_super_orbs_active: bool = false
var _elite_affix_active: String = ""
var _elite_regen_accum: float = 0.0
var _elite_telegraph_cd: float = 4.5
var _battle_orbs_auto_timer: float = 0.0
var _battle_orbs_last_sec: int = -1
const BATTLE_ORB_AUTO_DELAY := 6.0
var _speed_mult: float = 1.0
var _first_ally_fallen_name: String = ""
var _combat_vfx: BattleCombatVfx = BattleCombatVfx.new()
var _boss_ctrl: BattleBossController = BattleBossController.new()
var _skills: BattleCombatSkills = BattleCombatSkills.new()
var _floor_tiles: Dictionary = {}
var _env_tiles_mm: MultiMeshInstance3D
var _absorb_target_uid: int = -1
var _hit_flash_mat: StandardMaterial3D = null
var _hit_tint_mat: StandardMaterial3D = null
var _in_qa_step: bool = false
const MAX_ACTIVE_FLOATERS := 26
const DROP_PICKUP_RADIUS := 0.72 * BOARD_SCALE
var _prep_phase: bool = false
var _drag_uid: int = -1


func is_dragging_unit() -> bool:
	return _drag_uid >= 0
var _selected_uid: int = -1
var _inspected_actor: Dictionary = {}
var _press_screen_pos: Vector2 = Vector2.ZERO
var _select_ring: MeshInstance3D
var _range_ring: MeshInstance3D
var _absorb_hover_lbl: Label3D
var _prep_zone_guide: MeshInstance3D
var _active_board_tiles: Array[Dictionary] = []
var _board_tiles_wave: int = -1
var _board_tiles_act: int = -1
var _board_tiles_root: Node3D = null
var _telegraph_root: Node3D = null
var _prep_telegraphs: Array[Dictionary] = []
var _telegraph_fade_t: float = 0.0
const ABSORB_DROP_RADIUS := 0.62
var _drag_plane := Plane(Vector3.UP, 0.0)
var _drag_torso_plane := Plane(Vector3.UP, 0.34)
const BENCH_DROP_MAX_X := -2.35


static func get_wave_enemy_hp_scale(w: int, act_id: int = 1, is_boss: bool = false) -> float:
	return BalanceTuning.get_wave_enemy_hp_scale(w, act_id, is_boss)


static func compute_overfeed_mult(overfeed_lv: int) -> float:
	return BalanceTuning.compute_overfeed_mult(overfeed_lv)


static func get_wave_enemy_atk_scale(w: int, act_id: int = 1) -> float:
	return BalanceTuning.get_wave_enemy_atk_scale(w, act_id)
const OVERTIME_START_S := 28.0
const BATTLE_TIMEOUT_S := 48.0
var _overtime_active: bool = false
var _overtime_warned: bool = false
var _floater_slot: int = 0
const FLOATER_LANES := [
	Vector3(-0.34, 0.04, 0.06),
	Vector3(0.34, 0.14, -0.04),
	Vector3(-0.18, 0.28, -0.06),
	Vector3(0.22, 0.02, 0.08),
	Vector3(0.0, 0.36, 0.0),
	Vector3(-0.38, 0.20, -0.04),
]


func _ready() -> void:
	_speed_mult = SaveManager.get_battle_speed_mult()
	_build_board()
	_units_root = Node3D.new()
	_units_root.name = "BattleUnits"
	_units_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_units_root)
	_vfx_root = Node3D.new()
	_vfx_root.name = "BattleVFX"
	_vfx_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_vfx_root)
	_combat_vfx.bind_root(_vfx_root)
	_boss_ctrl.bind(_vfx_root, _combat_vfx, TILE_SIZE, TILE_SIZE_Z, COLS, ROWS, BOARD_SCALE)
	_prep_preview.attach(self)
	_hit_flash_mat = StandardMaterial3D.new()
	_hit_flash_mat.albedo_color = Color(1.0, 0.82, 0.48, 0.34)
	_hit_flash_mat.emission_enabled = false
	_hit_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hit_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_hit_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hit_tint_mat = StandardMaterial3D.new()
	_hit_tint_mat.albedo_color = Color(0.78, 0.42, 0.22, 0.22)
	_hit_tint_mat.emission_enabled = false
	_hit_tint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hit_tint_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_hit_tint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drops_root = Node3D.new()
	_drops_root.name = "BattleFieldDrops"
	_drops_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_drops_root)

	EventBus.roster_changed.connect(_on_roster_changed)
	EventBus.wave_changed.connect(func(_w): _refresh_prep_preview())
	EventBus.synergy_highlight_changed.connect(func(sk: String):
		_prep_preview.set_synergy_highlight(sk)
		if _prep_phase and not _in_battle:
			_prep_preview.update_preview(_actors, _selected_uid, BOARD_SCALE)
	)
	_init_floater_pool()
	_apply_battle_light_budget(ProfileManager.profile)
	EventBus.profile_changed.connect(_apply_battle_light_budget)
	EventBus.battle_start_requested.connect(start_battle)
	EventBus.battle_orbs_trigger_requested.connect(_on_battle_action_requested)
	_ensure_inspect_rings()
	EventBus.unit_absorb_mode_requested.connect(start_absorb_mode)
	EventBus.unit_evolved.connect(func(e_uid: int, e_br: String):
		if not _in_battle:
			_refresh_prep_preview()
		var ev_act := _find_actor_by_roster_uid(e_uid)
		if not ev_act.is_empty():
			var ev_pos: Vector3 = (ev_act["node"] as Node3D).position
			var ev_star := int(ev_act.get("star", 2))
			_combat_vfx.spawn_evolution_vfx(ev_pos, e_br, ev_star)
			_pop_actor_scale(ev_act)
			AudioManager.play_evolution_sfx(ev_star, false)
			FeedbackBus.trigger("small", ev_pos, {"trauma_scale": 0.95, "skip_hit_stop": true})
	)
	EventBus.phase_changed.connect(func(p, _prev):
		_prep_phase = stage_active and not _in_battle and p == "PREP"
		_sync_prep_zone_guide()
		clear_inspection()
	)
	EventBus.unit_acquired.connect(func(_uid: String, merged: bool):
		if merged:
			_combat_vfx.spawn_evolution_vfx(Vector3(0.0, 0.08, 0.0), "", 2)
			AudioManager.play_evolution_sfx(2, false)
	)
	_refresh_prep_preview()


func set_stage_active(active: bool, cull_when_inactive: bool = false) -> void:
	if not active:
		_battle_settle_pending = false
		_battle_settle_t = 0.0
	super.set_stage_active(active, cull_when_inactive)
	for a in _actors:
		BattleWeaponSockets.set_actor_stage_active(a, active)
	if not active:
		_clear_transient_vfx()
		_absorb_target_uid = -1
		if _absorb_hover_lbl != null and is_instance_valid(_absorb_hover_lbl):
			_absorb_hover_lbl.visible = false
		_prep_preview.hide_all()
	_sync_prep_zone_guide()
	if _env_tiles_mm != null and is_instance_valid(_env_tiles_mm):
		_env_tiles_mm.visible = active and _floor_tiles.size() > 0


func _build_board() -> void:
	# Artisan Walnut & Brushed Brass Tabletop Diorama Board (4 draws, 852 tris)
	var board_scene: PackedScene = load("res://assets/stage_modular/battle_board_artisan.glb")
	if board_scene != null:
		var bmodel := board_scene.instantiate() as Node3D
		bmodel.name = "ArtisanBattleBoard"
		bmodel.scale = Vector3(BOARD_SCALE, 1.0, BOARD_SCALE)
		add_child(bmodel)
		var crystal_mat: ShaderMaterial = null
		if ResourceLoader.exists("res://scripts/shaders/mana_crystal.gdshader"):
			crystal_mat = ShaderMaterial.new()
			crystal_mat.shader = load("res://scripts/shaders/mana_crystal.gdshader")
		for child in bmodel.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if crystal_mat != null and "Crystal" in mi.name:
				mi.material_override = crystal_mat
				mi.scale = Vector3(0.72, 0.76, 0.72)
			elif mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var smat := mi.get_active_material(si)
					if smat is StandardMaterial3D:
						var bdup := smat.duplicate() as StandardMaterial3D
						bdup.albedo_color = Color(bdup.albedo_color.r * 0.78, bdup.albedo_color.g * 0.74, bdup.albedo_color.b * 0.68, bdup.albedo_color.a)
						bdup.roughness = clampf(bdup.roughness, 0.44, 0.78)
						mi.set_surface_override_material(si, bdup)

	# 20 checkerboard tiles in 1 MultiMeshInstance3D (1 draw call!)
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(TILE_SIZE - 0.04, 0.05, TILE_SIZE - 0.04)
	var tile_mat := StandardMaterial3D.new()
	tile_mat.vertex_color_use_as_albedo = true
	tile_mat.albedo_texture = _make_tile_texture()
	tile_mat.roughness = 0.56
	tile_mat.metallic = 0.06
	tile_mesh.material = tile_mat

	_tiles_mm = MultiMeshInstance3D.new()
	_tiles_mm.name = "BoardTilesMultiMesh"
	_tiles_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tile_mesh
	mm.instance_count = COLS * ROWS
	var idx := 0
	for c in range(COLS):
		for r in range(ROWS):
			var pos := grid_to_local(Vector2i(c, r))
			mm.set_instance_transform(idx, Transform3D(Basis(), Vector3(pos.x, -0.02, pos.z)))
			var is_light := (c + r) % 2 == 0
			var col := Color("#b8d9be") if (c < 2 and is_light) else (Color("#f0e8d4") if is_light else Color("#d9ceb6"))
			mm.set_instance_color(idx, col)
			idx += 1
	_tiles_mm.multimesh = mm
	_tiles_mm.visible = false  # D1 hand-painted 5x4 marble UV board renders directly on battle_board_artisan.glb
	add_child(_tiles_mm)
	_build_corner_crystal_glow()
	_build_unit_shadows()
	_build_prep_zone_guide()
	_build_env_floor_tiles()


func _build_corner_crystal_glow() -> void:
	_corner_lights.append_array(BattleArenaVisuals.build_corner_crystal_glow(self, BOARD_SCALE))


func _build_unit_shadows() -> void:
	_shadow_mm = BattleArenaVisuals.build_unit_shadows(self)
	var pl: Dictionary = BattleArenaVisuals.build_unit_plinths(self)
	_plinth_mm = pl["plinth_mm"]
	_plinth_ring_mm = pl["ring_mm"]


func _sync_unit_shadows() -> void:
	BattleArenaVisuals.sync_unit_shadows(_actors, _shadow_mm, _plinth_mm, _plinth_ring_mm, _idle_anim_t, get_branch_visual)


func _make_tile_texture() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var d := mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y))
			var v := 0.95
			if d < 3:
				v = 0.56
			elif d < 5:
				v = 0.78 if (x > y) else 1.0
			elif d == 8:
				v = 0.84
			else:
				var n := float(((x * 37 + y * 17) ^ (x * 13 - y * 29)) & 15) / 15.0
				v = 0.91 + n * 0.07
			img.set_pixel(x, y, Color(v, v * 0.985, v * 0.95, 1.0))
	return ImageTexture.create_from_image(img)

func grid_to_local(gp: Vector2i) -> Vector3:
	var ox := (float(gp.x) - float(COLS - 1) * 0.5) * TILE_SIZE
	var oz := (float(gp.y) - float(ROWS - 1) * 0.5) * TILE_SIZE_Z
	return Vector3(ox, 0.0, oz)


func set_speed_multiplier(mult: float) -> void:
	_speed_mult = clampf(mult, 1.0, 3.0)


func _on_roster_changed() -> void:
	if not _in_battle:
		_refresh_prep_preview()


func _clear_actors() -> void:
	for a in _actors:
		var root_node: Node3D = a["node"]
		if is_instance_valid(root_node):
			root_node.queue_free()
	_actors.clear()
	_parry_log.clear()
	_sync_unit_shadows()
	_clear_field_drops()
	_clear_transient_vfx()


func get_parry_log() -> Array[Dictionary]:
	return _parry_log


static func get_branch_visual(branch_id: String) -> Dictionary:
	return BRANCH_VISUALS.get(branch_id, {})


static func get_guard_parry_contract(actor: Dictionary) -> Dictionary:
	if not bool(actor.get("ally", false)):
		return {}
	var br_id := String(actor.get("branch", ""))
	if br_id != "" and GUARD_PARRY_CONTRACTS.has(br_id):
		return GUARD_PARRY_CONTRACTS[br_id]
	var def_id := String(actor.get("id", ""))
	if GUARD_PARRY_CONTRACTS.has(def_id):
		return GUARD_PARRY_CONTRACTS[def_id]
	return {}


static func open_parry_window(actor: Dictionary, battle_t: float, duration_override: float = -1.0) -> void:
	var cfg := get_guard_parry_contract(actor)
	if cfg.is_empty():
		return
	var dur := duration_override if duration_override > 0.0 else float(cfg["parry_window_s"])
	actor["parry_window_start_t"] = battle_t
	actor["parry_window_end_t"] = battle_t + dur
	actor["parry_consumed"] = false
	actor["parry_next_ready_t"] = battle_t + float(cfg["parry_cd_s"])


static func evaluate_guard_parry(defender: Dictionary, attacker: Dictionary, dmg_kind: String, battle_t: float) -> Dictionary:
	var none := {"outcome": "none", "dmg_mult": 1.0, "riposte": false, "in_arc": false, "window_active": false, "riposte_dmg_mult": 0.0}
	if dmg_kind in ["thorns", "guard_redirect", "burn", "parry_riposte"]:
		return none
	var cfg := get_guard_parry_contract(defender)
	if cfg.is_empty() or attacker.is_empty():
		return none
	var dn: Node3D = defender.get("node") as Node3D
	var an: Node3D = attacker.get("node") as Node3D
	if not is_instance_valid(dn) or not is_instance_valid(an):
		return none
	var to_atk := an.position - dn.position
	to_atk.y = 0.0
	if to_atk.length_squared() < 0.0001:
		return none
	var ry := dn.rotation.y
	var fwd := Vector3(sin(ry), 0.0, cos(ry))
	var cos_half := cos(deg_to_rad(float(cfg["guard_arc_deg"]) * 0.5))
	var in_arc := fwd.dot(to_atk.normalized()) >= cos_half
	var window_active := (
		not bool(defender.get("parry_consumed", false))
		and defender.has("parry_window_start_t")
		and battle_t >= float(defender.get("parry_window_start_t", -10.0))
		and battle_t <= float(defender.get("parry_window_end_t", -10.0))
	)
	if in_arc and window_active:
		return {
			"outcome": "parry",
			"dmg_mult": 0.50 if dmg_kind == "boss_sw" else float(cfg["parry_chip_mult"]),
			"riposte": true,
			"in_arc": true,
			"window_active": true,
			"riposte_dmg_mult": float(cfg["riposte_dmg_mult"]),
		}
	if in_arc:
		return {
			"outcome": "guard",
			"dmg_mult": float(cfg["guard_chip_mult"]),
			"riposte": false,
			"in_arc": true,
			"window_active": window_active,
			"riposte_dmg_mult": 0.0,
		}
	return none


func _ensure_drop_assets() -> void:
	if _drop_mesh != null:
		return
	_drop_mesh = SphereMesh.new()
	_drop_mesh.radius = 0.11
	_drop_mesh.height = 0.22
	_drop_mesh.radial_segments = 12
	_drop_mesh.rings = 6
	_drop_mat = StandardMaterial3D.new()
	_drop_mat.albedo_color = Color("#ffd859")
	_drop_mat.emission_enabled = true
	_drop_mat.emission = Color("#ffd859")
	_drop_mat.emission_energy_multiplier = 2.0
	_drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _acquire_drop_marker(world_pos: Vector3) -> MeshInstance3D:
	_ensure_drop_assets()
	var marker: MeshInstance3D = null
	while not _drop_marker_pool.is_empty():
		var cand: MeshInstance3D = _drop_marker_pool.pop_back()
		if is_instance_valid(cand):
			marker = cand
			break
	if marker == null:
		marker = MeshInstance3D.new()
		marker.mesh = _drop_mesh
		marker.material_override = _drop_mat
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_drops_root.add_child(marker)
	elif marker.get_parent() == null:
		_drops_root.add_child(marker)
	marker.position = Vector3(world_pos.x, 0.22, world_pos.z)
	marker.visible = true
	return marker


func _release_drop_marker(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	if n is MeshInstance3D and _drop_marker_pool.size() < 24:
		n.visible = false
		if not _drop_marker_pool.has(n as MeshInstance3D):
			_drop_marker_pool.append(n as MeshInstance3D)
		return
	n.queue_free()


func _clear_field_drops() -> void:
	for d in _field_drops:
		var n: Node3D = d.get("node")
		_release_drop_marker(n)
	_field_drops.clear()


func _make_floater_label(tier: String, fsize: int, osize: int) -> Label3D:
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 12
	lbl.pixel_size = 0.0074
	lbl.font_size = fsize
	lbl.outline_size = osize
	lbl.outline_modulate = Color("#0d0705")
	lbl.visible = false
	lbl.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lbl.set_meta("pooled_floater", true)
	lbl.set_meta("floater_tier", tier)
	if _vfx_root != null:
		_vfx_root.add_child(lbl)
	return lbl


func _init_floater_pool() -> void:
	if _floater_pool_sm.is_empty():
		for _i in range(16):
			_floater_pool_sm.append(_make_floater_label("sm", 32, 11))
	if _floater_pool_lg.is_empty():
		for _i in range(12):
			_floater_pool_lg.append(_make_floater_label("lg", 48, 15))


func _exit_tree() -> void:
	if _combat_vfx != null:
		_combat_vfx.dispose_pools()
	_active_floater_anims.clear()
	for pool in [_floater_pool_sm, _floater_pool_lg]:
		for lbl in pool:
			if is_instance_valid(lbl) and lbl.get_parent() == null:
				lbl.free()
		pool.clear()
	for dm in _drop_marker_pool:
		if is_instance_valid(dm) and dm.get_parent() == null:
			dm.free()
	_drop_marker_pool.clear()


func _apply_battle_light_budget(profile: RenderProfile) -> void:
	var allow_extra := profile == null or profile.max_active_lights > 2
	for l in _corner_lights:
		if is_instance_valid(l):
			l.visible = allow_extra


func _recycle_floater(lbl: Label3D) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.visible = false
	if String(lbl.get_meta("floater_tier", "sm")) == "lg":
		if not _floater_pool_lg.has(lbl):
			_floater_pool_lg.append(lbl)
	else:
		if not _floater_pool_sm.has(lbl):
			_floater_pool_sm.append(lbl)
	_active_floaters = maxi(0, _active_floaters - 1)


func _clear_transient_vfx() -> void:
	_active_floater_anims.clear()
	_active_floaters = 0
	_boss_ctrl.clear_visuals()
	_combat_vfx.clear()
	if _vfx_root == null:
		return
	for ch in _vfx_root.get_children():
		if not is_instance_valid(ch):
			continue
		if ch is Label3D and ch.get_meta("pooled_floater", false):
			_recycle_floater(ch as Label3D)
			continue
		if ch.get_meta("pooled_vfx", false):
			if ch is Node3D:
				(ch as Node3D).visible = false
			continue
		if ch != _select_ring and ch != _range_ring and ch != _focus_ring and not _boss_ctrl.owns_node(ch):
			ch.queue_free()
	if is_instance_valid(_focus_ring):
		_focus_ring.visible = false
	_active_floaters = 0


func _build_prep_zone_guide() -> void:
	var w := (ALLY_MAX_X - ALLY_MIN_X) + 0.16
	var d := (ALLY_MAX_Z - ALLY_MIN_Z) + 0.18
	var qm := QuadMesh.new()
	qm.size = Vector2(w, d)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _make_prep_zone_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	_prep_zone_guide = MeshInstance3D.new()
	_prep_zone_guide.name = "PrepAllyZoneGuide"
	_prep_zone_guide.mesh = qm
	_prep_zone_guide.material_override = mat
	_prep_zone_guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prep_zone_guide.rotation.x = -PI * 0.5
	_prep_zone_guide.position = Vector3((ALLY_MIN_X + ALLY_MAX_X) * 0.5, 0.015, (ALLY_MIN_Z + ALLY_MAX_Z) * 0.5)
	_prep_zone_guide.visible = false
	add_child(_prep_zone_guide)


func _make_prep_zone_texture() -> ImageTexture:
	# Refined inlaid antique-gold & emerald arcane rune deployment border (lets marble shine through!)
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var fill_col := Color(0.24, 0.66, 0.54, 0.025)
	var gold_outer := Color(0.92, 0.78, 0.42, 0.56)
	var gold_inner := Color(0.68, 0.90, 0.86, 0.34)
	var div_col := Color(0.90, 0.76, 0.40, 0.20)
	var c1 := w / 3
	var c2 := (w * 2) / 3
	for y in range(h):
		for x in range(w):
			var edge := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			var corner_d := mini(x, w - 1 - x) + mini(y, h - 1 - y)
			if edge < 3:
				img.set_pixel(x, y, gold_outer)
			elif edge >= 6 and edge < 8 and (((x + y) / 6) % 2 == 0):
				img.set_pixel(x, y, gold_inner)
			elif corner_d < 22 and corner_d >= 16:
				img.set_pixel(x, y, gold_outer)
			elif (absi(x - c1) <= 1 or absi(x - c2) <= 1) and ((y / 12) % 2 == 0) and edge > 10:
				img.set_pixel(x, y, div_col)
			else:
				img.set_pixel(x, y, fill_col)
	return ImageTexture.create_from_image(img)


func _sync_prep_zone_guide() -> void:
	var show_prep := _prep_phase and stage_active and not _in_battle
	if _prep_zone_guide != null and is_instance_valid(_prep_zone_guide):
		_prep_zone_guide.visible = show_prep
	if show_prep:
		_prep_preview.update_preview(_actors, _selected_uid, BOARD_SCALE)
	else:
		_prep_preview.hide_all()


func _build_env_floor_tiles() -> void:
	var qm := QuadMesh.new()
	qm.size = Vector2(TILE_SIZE * 0.88, TILE_SIZE_Z * 0.88)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _make_env_tile_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = mat
	_env_tiles_mm = MultiMeshInstance3D.new()
	_env_tiles_mm.name = "EnvFloorTilesMM"
	_env_tiles_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = qm
	mm.instance_count = 3
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	for i in range(3):
		mm.set_instance_transform(i, hidden)
		mm.set_instance_color(i, Color(1, 1, 1, 0.4))
	_env_tiles_mm.multimesh = mm
	_env_tiles_mm.visible = false
	add_child(_env_tiles_mm)


func _make_env_tile_texture() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var edge := mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y))
			var dx := absf(float(x) - 31.5) / 31.5
			var dy := absf(float(y) - 31.5) / 31.5
			var a := 0.92 if edge < 4 else (0.45 if absf(dx + dy - 0.65) < 0.08 else 0.22)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _sync_floor_tiles() -> void:
	_floor_tiles = BattleCombatSkills.build_wave_tiles(RunState.wave, RunState.get_wave_subseed("tiles"))
	if _env_tiles_mm == null or _env_tiles_mm.multimesh == null:
		return
	var mm := _env_tiles_mm.multimesh
	var flat_rot := Basis(Vector3.RIGHT, -PI * 0.5)
	var slot := 0
	for gp_v in _floor_tiles.keys():
		if slot >= mm.instance_count:
			break
		var gp: Vector2i = gp_v
		var kind := String(_floor_tiles[gp])
		var pos := grid_to_local(gp)
		mm.set_instance_transform(slot, Transform3D(flat_rot, Vector3(pos.x, 0.016, pos.z)))
		var col := Color(0.20, 0.88, 1.0, 0.52) if kind == "overclock" else (Color(0.42, 0.72, 1.0, 0.50) if kind == "bulwark" else Color(1.0, 0.55, 0.14, 0.52))
		mm.set_instance_color(slot, col)
		slot += 1
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	for j in range(slot, mm.instance_count):
		mm.set_instance_transform(j, hidden)
	_env_tiles_mm.visible = stage_active and _floor_tiles.size() > 0


func get_unit_board_xz(u: Dictionary) -> Vector2:
	if bool(u.get("has_free_pos", false)) and u.get("board_pos") is Vector2:
		var bp: Vector2 = u["board_pos"]
		return Vector2(clampf(bp.x, ALLY_MIN_X, ALLY_MAX_X), clampf(bp.y, ALLY_MIN_Z, ALLY_MAX_Z))
	var p := grid_to_local(u["grid_pos"])
	return Vector2(p.x, p.z)


func get_field_drop_count() -> int:
	return _field_drops.size()


func get_active_floater_count() -> int:
	return _active_floaters


func get_last_battle_damage_dealt() -> int:
	return _battle_damage_dealt


func _refresh_prep_preview(include_bench: bool = true) -> void:
	_clear_actors()
	# Spawn deployed heroes on left ally half (freeform XZ or default grid center)
	for u in RunState.get_deployed_units():
		var uid_key: String = u["unit_id"]
		var star: int = int(u["star"])
		var xz := get_unit_board_xz(u)
		var act := _spawn_actor(true, uid_key, star, Vector3(xz.x, 0.0, xz.y), u)
		act["roster_uid"] = int(u["uid"])
	if include_bench:
		# Compact 2-column x 3-row bench rack on left keeps all 6 bench units inside camera frame
		var b := 0
		for u in RunState.get_bench_units():
			var uid_key: String = u["unit_id"]
			var star: int = int(u["star"])
			var b_col := b / 3
			var b_row := b % 3
			var bench_pos := Vector3(-2.91 - float(b_col) * 0.64, -0.018, -0.676 + float(b_row) * 0.676)
			b += 1
			var act_b := _spawn_actor(true, uid_key, star, bench_pos, u)
			act_b["roster_uid"] = int(u["uid"])
			act_b["bench_preview"] = true
	_sync_floor_tiles()
	_sync_prep_zone_guide()
	_update_select_ring()

	# Spawn wave enemies preview on right side (cols 3-4)
	var enemies := GameCatalog.get_wave_enemies(RunState.wave, RunState.current_act, RunState.current_node_type)
	if TutorialManager.tutorial_wave_rules():
		enemies = ["enemy_dust", "enemy_dust"]
	for i in range(enemies.size()):
		var eid: String = enemies[i]
		var col := 3 + (i % 3)
		var row := i % ROWS
		_spawn_actor(false, eid, 1, grid_to_local(Vector2i(col, row)))
	_sync_board_tiles()
	_refresh_prep_telegraphs()
	_sync_unit_shadows()


func _spawn_actor(is_ally: bool, def_id: String, star: int, pos: Vector3, roster_entry: Dictionary = {}) -> Dictionary:
	var def: Dictionary = GameCatalog.UNITS[def_id] if is_ally else GameCatalog.ENEMIES[def_id]
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = PI * 0.5 if is_ally else -PI * 0.5
	_units_root.add_child(holder)

	# Decoupled visual pivot so lunge/squash/recoil never fight gameplay position or HP bar
	var visual_pivot := Node3D.new()
	visual_pivot.name = "VisualPivot"
	holder.add_child(visual_pivot)

	# Always use full 3D battle_glb so mobile web_phone allies render with full 3D geometry & textures
	var br_id := String(roster_entry.get("branch", "")) if is_ally else ""
	var br_vis := get_branch_visual(br_id)
	var br_col: Color = br_vis.get("color", Color("#e5be62"))
	var br_tag := String(br_vis.get("tag", ""))
	var w_tint: Color = br_vis.get("weapon_tint", Color.WHITE)
	var base_glb_path: String = String(def["battle_glb"])
	var glb_path: String = BattleWeaponSockets.resolve_hero_glb(def_id, star, br_id, base_glb_path) if is_ally else base_glb_path
	var uses_bespoke_rig := glb_path != base_glb_path
	var is_boss_pre := bool(def.get("is_boss", false))
	var rt_id := String(roster_entry.get("reborn_trait", "")) if is_ally else ""
	var rt_def: Dictionary = GameCatalog.HERO_REBORN_TRAITS.get(rt_id, {}) if rt_id != "" else {}
	var rt_col: Color = rt_def.get("color", Color("#f0abfc"))
	var model := _instantiate_model(glb_path, is_ally, is_boss_pre, star)
	var tier_mult := (1.00 if star <= 1 else (1.18 if star == 2 else 1.34)) if is_ally else (1.24 if is_boss_pre else 0.90)
	var base_scale := float(def.get("scale", 0.85)) * 0.74 * tier_mult * (1.09 if rt_id != "" else 1.0)
	var attached_weapons: Array[Node3D] = []
	var anim_player: AnimationPlayer = null
	if model != null:
		model.scale = Vector3.ONE * base_scale
		model.position.y = 0.044
		visual_pivot.add_child(model)
		if br_id != "" and not uses_bespoke_rig:
			_apply_branch_vinyl_accent(model, br_id, br_col)
		var allow_cc := ProfileManager.profile != null and ProfileManager.profile.enable_clearcoat
		var final_w_tint := Color.WHITE if uses_bespoke_rig else w_tint
		attached_weapons = BattleWeaponSockets.attach_weapons(model, def_id, stage_active, true, allow_cc, final_w_tint, star, br_id)
		anim_player = BattleWeaponSockets.init_rig_anim(model, stage_active)
	else:
		var fb := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.24
		cm.height = 0.72
		fb.mesh = cm
		fb.position.y = 0.36
		visual_pivot.add_child(fb)

	# Gold-framed billboard HP bar (1 draw call via cached hp_bar_frame.gdshader & shared QuadMesh)
	var is_boss_unit := bool(def.get("is_boss", false))
	if _hp_quad_normal == null:
		_hp_quad_normal = QuadMesh.new()
		_hp_quad_normal.size = Vector2(0.40, 0.052)
		_hp_quad_boss = QuadMesh.new()
		_hp_quad_boss.size = Vector2(0.56, 0.070)
		if ResourceLoader.exists("res://scripts/shaders/hp_bar_frame.gdshader"):
			_hp_shader = load("res://scripts/shaders/hp_bar_frame.gdshader") as Shader
	var hp_bar := MeshInstance3D.new()
	hp_bar.mesh = _hp_quad_boss if is_boss_unit else _hp_quad_normal
	if _hp_shader != null:
		var hsm := ShaderMaterial.new()
		hsm.shader = _hp_shader
		hsm.set_shader_parameter("fill_ratio", 1.0)
		hsm.set_shader_parameter("trail_ratio", 1.0)
		hsm.set_shader_parameter("shield_ratio", 0.0)
		hsm.set_shader_parameter("mana_ratio", 0.0)
		hsm.set_shader_parameter("fill_color", Color("#36a860") if is_ally else (Color("#d93640") if is_boss_unit else Color("#bf3e3e")))
		hsm.set_shader_parameter("border_color", br_col if br_id != "" else (Color("#e5be62") if (is_boss_unit or star >= 2) else Color("#b88e42")))
		hp_bar.material_override = hsm
	else:
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color("#46e078") if is_ally else Color("#e64c4c")
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hp_bar.material_override = hm
	hp_bar.position = Vector3(0.0, 1.05 * base_scale + 0.20, 0.0)
	hp_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_bar.visible = stage_active
	holder.add_child(hp_bar)
	var badge: Label3D = null
	var abs_cnt := int(roster_entry.get("absorb_count", 0)) if is_ally else 0
	var of_lv := int(roster_entry.get("overfeed_lv", 0)) if is_ally else 0
	var cur_xp_b := int(roster_entry.get("xp", 0)) if is_ally else 0
	if is_boss_unit or star >= 2 or abs_cnt > 0 or cur_xp_b > 0 or rt_id != "":
		badge = Label3D.new()
		if is_boss_unit:
			badge.text = "BOSS"
		elif star >= 3:
			var s3_base := "★★★ %s" % br_tag if br_tag != "" else "★★★"
			badge.text = "%s+%d" % [s3_base, of_lv] if of_lv > 0 else s3_base
		elif star == 2:
			var s2_base := "★★ %s" % br_tag if br_tag != "" else "★★"
			badge.text = "%s+%d" % [s2_base, abs_cnt] if abs_cnt > 0 else s2_base
		elif rt_id != "":
			badge.text = "각성"
		else:
			badge.text = "★+%d" % maxi(1, abs_cnt)
		if rt_id != "":
			badge.text = "❖ " + badge.text
		badge.font_size = 28 if is_boss_unit else (24 if (star >= 2 or rt_id != "") else 21)
		badge.pixel_size = 0.0055
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.modulate = Color("#ff5c5c") if is_boss_unit else (rt_col if rt_id != "" else (br_col if br_id != "" else (Color("#ffe270") if star >= 2 else Color("#f0abfc"))))
		badge.outline_modulate = Color("#18100c")
		badge.outline_size = 8
		badge.position = hp_bar.position + Vector3(0.0, 0.14, 0.0)
		badge.visible = stage_active
		holder.add_child(badge)

	var reborn_aura: MeshInstance3D = null
	if rt_id != "":
		if _reborn_aura_mesh == null:
			_reborn_aura_mesh = TorusMesh.new()
			_reborn_aura_mesh.inner_radius = 0.30
			_reborn_aura_mesh.outer_radius = 0.39
			_reborn_aura_mesh.rings = 16
			_reborn_aura_mesh.ring_segments = 8
		reborn_aura = MeshInstance3D.new()
		reborn_aura.name = "RebornAuraRing"
		reborn_aura.mesh = _reborn_aura_mesh
		var ra_mat := StandardMaterial3D.new()
		ra_mat.albedo_color = Color(rt_col.r, rt_col.g, rt_col.b, 0.85)
		ra_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ra_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ra_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ra_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		reborn_aura.material_override = ra_mat
		reborn_aura.position = Vector3(0.0, 0.045, 0.0)
		reborn_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reborn_aura.visible = stage_active
		holder.add_child(reborn_aura)

	var star_mult := 1.0 if star <= 1 else (1.50 if star == 2 else 2.45)
	var overfeed_mult := compute_overfeed_mult(int(roster_entry.get("overfeed_lv", 0))) if is_ally else 1.0
	var br_def: Dictionary = (def.get("branches", {}) as Dictionary).get(br_id, {}) if br_id != "" else {}
	var core_br: Dictionary = GameCatalog.CORE_BRANCH_EFFECTS.get(br_id, {}) if (GameCatalog.CORE_ONLY_MODE and GameCatalog.feature_enabled("evolution_branch") and br_id != "") else {}
	var br_hp_m := float(core_br.get("hp_mult", br_def.get("hp_mult", 1.0)))
	var br_atk_m := float(core_br.get("atk_mult", br_def.get("atk_mult", 1.0)))
	var br_aps_m := float(core_br.get("aps_mult", br_def.get("aps_mult", 1.0)))
	var max_hp := int(roundf((float(def["hp"]) * star_mult + float(roster_entry.get("bonus_hp", 0))) * br_hp_m * overfeed_mult * BalanceTuning.BATTLE_HP_PACING_MULT))
	var atk := int(roundf((float(def["atk"]) * star_mult + float(roster_entry.get("bonus_atk", 0))) * br_atk_m * overfeed_mult))
	var aps_val := (float(def["aps"]) + float(roster_entry.get("bonus_aps", 0.0))) * br_aps_m
	var imps_copy: Array = (roster_entry.get("imprints", []) as Array).duplicate() if (is_ally and GameCatalog.is_act_feature_enabled("imprints", RunState.current_act, 1)) else []
	var dps_key := "%s_%d" % [def_id, int(roster_entry.get("uid", _actors.size()))]
	var actor_uid := _next_actor_uid
	_next_actor_uid += 1
	var actor := {
		"uid": actor_uid,
		"ally": is_ally,
		"id": def_id,
		"star": star,
		"node": holder,
		"visual_pivot": visual_pivot,
		"model": model,
		"weapons": attached_weapons,
		"body_meshes": model.find_children("*", "MeshInstance3D", true, false) if model != null else [],
		"hit_flash_t": 0.0,
		"pending_atk": {},
		"windup_t": 0.0,
		"anim_player": anim_player,
		"hp_bar": hp_bar,
		"badge": badge,
		"hp_bar_y": hp_bar.position.y,
		"max_hp": max_hp,
		"hp": max_hp,
		"max_mana": float(def.get("max_mana", 0)) if (is_ally and GameCatalog.feature_enabled("skills")) else 0.0,
		"mana": roundf(float(def.get("max_mana", 0)) * 0.22) if (is_ally and GameCatalog.feature_enabled("skills")) else 0.0,
		"mana_lock_t": 0.0,
		"target_rule": String(def.get("target_rule", "nearest")),
		"branch": br_id,
		"imprints": imps_copy,
		"reborn_trait": rt_id,
		"reborn_aura": reborn_aura,
		"mythic_imprints": (roster_entry.get("mythic_imprints", []) as Array).duplicate() if is_ally else [],
		"dps_key": dps_key,
		"taunt_t": 0.0,
		"stun_t": 0.0,
		"burn_stacks": 0,
		"thorns": 0,
		"crit_chance": 0.12 + float(core_br.get("crit_chance", 0.0)),
		"lifesteal": float(core_br.get("lifesteal", 0.0)),
		"vuln_mult": 1.0,
		"had_bulwark_shield": false,
		"floor_tile": "",
		"is_drone": false,
		"trail_ratio": 1.0,
		"trail_hold_t": 0.0,
		"shield": int(core_br.get("shield", 0)),
		"armor": int(core_br.get("armor", 0)),
		"atk_count": 0,
		"atk": atk,
		"range": float(def["range"]),
		"aps": aps_val,
		"cd": RunState.rng.randf_range(0.05, 0.25),
		"slow_t": 0.0,
		"gem_slow_t": 0.0,
		"lunge_t": 0.0,
		"hit_t": 0.0,
		"recoil_dir": Vector3.ZERO,
		"is_boss": bool(def.get("is_boss", false)),
		"phase2_triggered": false,
		"telegraph_t": 0.0,
		"idle_phase": randf_range(0.0, TAU),
		"shadow_scale": clampf(base_scale * (1.28 if is_boss_unit else 1.08), 0.62, 1.45),
		"parry_next_ready_t": 0.6,
		"parry_window_start_t": -10.0,
		"parry_window_end_t": -10.0,
		"parry_consumed": true,
		"alive": true,
	}
	if is_boss_unit:
		_boss_ctrl.init_boss_poise(actor)
		_sync_hp_bar(actor)
	_actors.append(actor)
	return actor


func _spawn_clockwork_drone(idx: int, cw_lv: int) -> Dictionary:
	if not GameCatalog.is_act_feature_enabled("drones", RunState.current_act):
		return {}
	var holder := Node3D.new()
	var lane := posmod(idx, 4)
	holder.position = Vector3(-0.92 - float((idx / 4) % 2) * 0.44, 0.0, -0.82 + float(lane) * 0.55)
	holder.rotation.y = PI * 0.5
	_units_root.add_child(holder)

	var vp := Node3D.new()
	vp.name = "VisualPivot"
	holder.add_child(vp)

	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.24
	body.mesh = sm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("#e0a63b")
	bm.metallic = 0.72
	bm.roughness = 0.28
	body.material_override = bm
	body.position.y = 0.34
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(body)

	var hp_bar := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.46, 0.08)
	hp_bar.mesh = qm
	if ResourceLoader.exists("res://scripts/shaders/hp_bar_frame.gdshader"):
		var hsm := ShaderMaterial.new()
		hsm.shader = load("res://scripts/shaders/hp_bar_frame.gdshader")
		hsm.set_shader_parameter("fill_ratio", 1.0)
		hsm.set_shader_parameter("trail_ratio", 1.0)
		hsm.set_shader_parameter("shield_ratio", 0.0)
		hsm.set_shader_parameter("mana_ratio", 0.0)
		hsm.set_shader_parameter("fill_color", Color("#f59e0b"))
		hsm.set_shader_parameter("border_color", Color("#fde68a"))
		hp_bar.material_override = hsm
	hp_bar.position = Vector3(0.0, 0.72, 0.0)
	hp_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_bar.visible = stage_active
	holder.add_child(hp_bar)

	var team_star_sum := 0.0
	var team_cnt := 0
	for act in _actors:
		if bool(act.get("ally", false)) and not bool(act.get("is_drone", false)) and not bool(act.get("bench_preview", false)):
			team_star_sum += float(act.get("star", 1))
			team_cnt += 1
	var avg_star := (team_star_sum / float(team_cnt)) if team_cnt > 0 else 1.0
	var dr_mult := 1.0 + (avg_star - 1.0) * 0.45
	var max_hp := int(roundf((72.0 if cw_lv >= 2 else 54.0) * dr_mult))
	var drone := {
		"ally": true,
		"id": "clockwork_drone",
		"label": "태엽 드론",
		"star": 1,
		"node": holder,
		"visual_pivot": vp,
		"model": null,
		"weapons": [],
		"body_meshes": [body],
		"hit_flash_t": 0.0,
		"pending_atk": {},
		"windup_t": 0.0,
		"anim_player": null,
		"hp_bar": hp_bar,
		"badge": null,
		"hp_bar_y": 0.72,
		"max_hp": max_hp,
		"hp": max_hp,
		"max_mana": 0.0,
		"mana": 0.0,
		"mana_lock_t": 0.0,
		"target_rule": "nearest",
		"branch": "",
		"imprints": [],
		"reborn_trait": "",
		"mythic_imprints": [],
		"dps_key": "clockwork_drone",
		"taunt_t": 0.0,
		"stun_t": 0.0,
		"burn_stacks": 0,
		"thorns": 0,
		"crit_chance": 0.10,
		"lifesteal": 0.0,
		"vuln_mult": 1.0,
		"had_bulwark_shield": false,
		"floor_tile": "",
		"is_drone": true,
		"cw_lv": cw_lv,
		"trail_ratio": 1.0,
		"trail_hold_t": 0.0,
		"shield": 0,
		"armor": 0,
		"atk_count": 0,
		"atk": int(roundf((10.0 if cw_lv >= 2 else 7.0) * dr_mult)),
		"range": 2.6,
		"aps": 1.35 if cw_lv >= 2 else 1.15,
		"cd": 0.25,
		"slow_t": 0.0,
		"gem_slow_t": 0.0,
		"lunge_t": 0.0,
		"hit_t": 0.0,
		"recoil_dir": Vector3.ZERO,
		"is_boss": false,
		"phase2_triggered": false,
		"telegraph_t": 0.0,
		"idle_phase": randf_range(0.0, TAU),
		"shadow_scale": 0.48,
		"alive": true,
	}
	_actors.append(drone)
	return drone


func _instantiate_model(path: String, is_ally: bool = true, is_boss_unit: bool = false, star: int = 1) -> Node3D:
	if not _model_cache.has(path):
		_model_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _model_cache[path]
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst != null:
		_apply_vinyl_sheen(inst, is_ally, is_boss_unit, star)
		# Battle units use dedicated ground contact shadow MultiMesh + plinths (avoids 2x shadow pass skinning!)
		_strip_shadows(inst)
	return inst


func _apply_vinyl_sheen(node: Node, is_ally: bool = true, is_boss_unit: bool = false, star: int = 1) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var role_tag := ("ally_s%d" % clampi(star, 1, 3)) if is_ally else ("boss" if is_boss_unit else "enemy")
					var key := "%d_%s" % [mat.get_instance_id(), role_tag]
					if not _vinyl_mat_cache.has(key):
						var dup := mat.duplicate() as StandardMaterial3D
						dup.clearcoat_enabled = false
						dup.rim_enabled = true
						if is_ally and star >= 3:
							dup.metallic = clampf(dup.metallic + 0.22, 0.20, 0.88)
							dup.roughness = clampf(dup.roughness - 0.12, 0.16, 0.64)
							dup.rim = 0.64
							dup.rim_tint = 0.72
						elif is_ally and star == 2:
							dup.metallic = clampf(dup.metallic + 0.14, 0.14, 0.82)
							dup.roughness = clampf(dup.roughness - 0.08, 0.18, 0.72)
							dup.rim = 0.46
							dup.rim_tint = 0.56
						else:
							dup.metallic = clampf(dup.metallic, 0.04, 0.72)
							dup.roughness = clampf(dup.roughness, 0.24, 0.80)
							dup.rim = 0.30 if is_ally else (0.46 if is_boss_unit else 0.36)
							dup.rim_tint = 0.48
						_vinyl_mat_cache[key] = dup
					mi.set_surface_override_material(s, _vinyl_mat_cache[key])
	for c in node.get_children():
		_apply_vinyl_sheen(c, is_ally, is_boss_unit, star)


func _apply_branch_vinyl_accent(node: Node, br_id: String, br_col: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var key := "%d_br_%s" % [mat.get_instance_id(), br_id]
					if not _vinyl_mat_cache.has(key):
						var dup := mat.duplicate() as StandardMaterial3D
						dup.emission_enabled = true
						dup.emission = Color(
							lerpf(0.08, br_col.r, 0.55),
							lerpf(0.07, br_col.g, 0.55),
							lerpf(0.06, br_col.b, 0.55)
						)
						dup.emission_energy_multiplier = 0.26
						_vinyl_mat_cache[key] = dup
					mi.set_surface_override_material(s, _vinyl_mat_cache[key])
	for c in node.get_children():
		_apply_branch_vinyl_accent(c, br_id, br_col)


func _strip_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_strip_shadows(c)


static func calc_orb_stack(n: int) -> float:
	if n <= 0:
		return 0.0
	return float(n) if n <= 3 else 3.0 + float(n - 3) * 0.5


func _spawn_field_drop(world_pos: Vector3, _is_boss_unit: bool) -> void:
	var payload := _roll_enemy_drop_payload()
	payload["node"] = _acquire_drop_marker(world_pos)
	_field_drops.append(payload)
	TutorialManager.notify_battle_loot()


func _roll_enemy_drop_payload() -> Dictionary:
	var wave := RunState.wave
	var tut: Dictionary = PusherItemsBalance.DROP_TABLE["tutorial_overrides"]
	var coins := 0
	var gems: Array[String] = []
	var fragments := 0
	if tut.has(str(wave)) and bool(tut[str(wave)].get("coins_only", false)):
		coins = int(tut[str(wave)].get("coins_per_enemy", 1))
	else:
		var table_key := "boss_wave_enemy" if PusherItemsBalance.is_drop_boss_wave(wave) else "normal_wave_enemy"
		var row: Dictionary = PusherItemsBalance.DROP_TABLE[table_key]
		coins = int(row["coins"])
		if table_key == "boss_wave_enemy":
			for _i in range(int(row.get("gem_count", 1))):
				gems.append(PusherItemsBalance.roll_gem_type(RunState.rng))
			if RunState.rng.randf() < float(row.get("fragment_chance", 0.0)):
				fragments = 1
		else:
			if RunState.rng.randf() < float(row.get("gem_chance", 0.0)):
				gems.append(PusherItemsBalance.roll_gem_type(RunState.rng))
			if RunState.rng.randf() < float(row.get("fragment_chance", 0.0)):
				fragments = 1
		if tut.has(str(wave)) and bool(tut[str(wave)].get("guarantee_first_gem", false)) and _drop_wave_gems == 0 and gems.is_empty():
			gems.append(PusherItemsBalance.roll_gem_type(RunState.rng))
		if tut.has(str(wave)) and bool(tut[str(wave)].get("guarantee_first_fragment", false)) and _drop_wave_fragments == 0 and fragments == 0:
			fragments = 1
	_drop_wave_gems += gems.size()
	_drop_wave_fragments += fragments
	return {"coins": coins, "gems": gems, "fragments": fragments, "claw_parts": 0, "mini_figures": 0}


func _spawn_boss_wave_bonus_drop(world_pos: Vector3) -> void:
	var row: Dictionary = PusherItemsBalance.DROP_TABLE["boss_wave_bonus"]
	var claw_parts := int(row.get("claw_part", 0))
	var mini := 1 if RunState.rng.randf() < float(row.get("mini_figure_chance", 0.0)) else 0
	if RunState.should_pity_summon_fragment():
		var payload := {"coins": 0, "gems": [], "fragments": 1, "claw_parts": claw_parts, "mini_figures": mini}
		_drop_wave_fragments += 1
		_spawn_field_drop_visual(world_pos, payload)
		return
	var payload := {"coins": 0, "gems": [], "fragments": 0, "claw_parts": claw_parts, "mini_figures": mini}
	_spawn_field_drop_visual(world_pos, payload)


func _spawn_field_drop_visual(world_pos: Vector3, payload: Dictionary) -> void:
	payload["node"] = _acquire_drop_marker(world_pos)
	_field_drops.append(payload)


func _pickup_field_drop(index: int) -> bool:
	if index < 0 or index >= _field_drops.size():
		return false
	var d: Dictionary = _field_drops[index]
	EventBus.pusher_drop_requested.emit({
		"coins": int(d.get("coins", 0)),
		"gems": d.get("gems", []),
		"fragments": int(d.get("fragments", 0)),
		"claw_parts": int(d.get("claw_parts", 0)),
		"mini_figures": int(d.get("mini_figures", 0)),
	})
	var n: Node3D = d.get("node")
	_release_drop_marker(n)
	_field_drops.remove_at(index)
	AudioManager.play_sfx("coin_clink", randf_range(0.96, 1.10))
	return true


func _ally_near_drop(drop_pos: Vector3) -> bool:
	for a in _actors:
		if not a["ally"] or not a["alive"]:
			continue
		var p := (a["node"] as Node3D).position
		if Vector2(p.x, p.z).distance_to(Vector2(drop_pos.x, drop_pos.z)) <= DROP_PICKUP_RADIUS:
			return true
	return false


func _try_auto_pickup_field_drops() -> void:
	for i in range(_field_drops.size() - 1, -1, -1):
		var n: Node3D = _field_drops[i]["node"]
		if is_instance_valid(n) and _ally_near_drop(n.position):
			_pickup_field_drop(i)


func _collect_all_field_drops_for_pusher() -> void:
	while _field_drops.size() > 0:
		_pickup_field_drop(0)


func _can_reuse_prep_actors() -> bool:
	var deployed := RunState.get_deployed_units()
	var want_enemies := ["enemy_dust", "enemy_dust"] if TutorialManager.tutorial_wave_rules() else GameCatalog.get_wave_enemies(RunState.wave, RunState.current_act, RunState.current_node_type)
	var live_allies: Array[Dictionary] = []
	var live_enemies: Array[Dictionary] = []
	for a in _actors:
		if bool(a.get("bench_preview", false)):
			continue
		if not bool(a.get("alive", false)) or bool(a.get("is_drone", false)):
			return false
		var n: Node3D = a.get("node")
		if not is_instance_valid(n):
			return false
		if bool(a.get("ally", false)):
			live_allies.append(a)
		else:
			live_enemies.append(a)
	if live_allies.size() != deployed.size() or live_enemies.size() != want_enemies.size():
		return false
	for i in range(deployed.size()):
		var u: Dictionary = deployed[i]
		var found := false
		for la in live_allies:
			if int(la.get("roster_uid", -1)) == int(u["uid"]) and String(la.get("id", "")) == String(u["unit_id"]) and int(la.get("star", 0)) == int(u["star"]):
				found = true
				break
		if not found:
			return false
	for j in range(want_enemies.size()):
		if String(live_enemies[j].get("id", "")) != String(want_enemies[j]):
			return false
	return true


func _strip_bench_previews_and_reuse_board() -> void:
	for i in range(_actors.size() - 1, -1, -1):
		var a := _actors[i]
		if bool(a.get("bench_preview", false)):
			var rn: Node3D = a.get("node")
			if is_instance_valid(rn):
				rn.queue_free()
			_actors.remove_at(i)
		else:
			a["hp"] = a["max_hp"]
			a["shield"] = int(GameCatalog.CORE_BRANCH_EFFECTS.get(String(a.get("branch", "")), {}).get("shield", 0)) if (GameCatalog.CORE_ONLY_MODE and GameCatalog.feature_enabled("evolution_branch") and bool(a.get("ally", false))) else 0
			a["mana"] = roundf(float(a.get("max_mana", 0.0)) * 0.22)
			a["mana_lock_t"] = 0.0
			a["trail_ratio"] = 1.0
			a["trail_hold_t"] = 0.0
			a["pending_atk"] = {}
			a["windup_t"] = 0.0
			a["lunge_t"] = 0.0
			a["hit_t"] = 0.0
			a["hit_flash_t"] = 0.0
			a["taunt_t"] = 0.0
			a["stun_t"] = 0.0
			a["slow_t"] = 0.0
			a["gem_slow_t"] = 0.0
			a["burn_stacks"] = 0
			a["atk_count"] = 0
			a["phase2_triggered"] = false
			a["telegraph_t"] = 0.0
			a["cd"] = RunState.rng.randf_range(0.05, 0.25)
			_set_actor_hit_flash(a, false)
	_first_ally_fallen_name = ""
	if RunState.booth_hp == 1 and not TutorialManager.is_run_active():
		var ls_cnt := 0
		for a in _actors:
			if bool(a.get("ally", false)) and bool(a.get("alive", true)):
				var ls_sh := maxi(30, int(roundf(float(a.get("max_hp", 100.0)) * 0.15)))
				a["shield"] = int(a.get("shield", 0)) + ls_sh
				ls_cnt += 1
		if ls_cnt > 0:
			EventBus.toast_requested.emit("★ 최후의 보루! 아군 전체 보호막 부여!", Color("#fde047"))
	if DisplayServer.get_name() != "headless" and not TutorialManager.is_run_active() and not bool(SaveManager.meta.get("hint_focus_target", false)):
		SaveManager.meta["hint_focus_target"] = true
		SaveManager.save_meta()
		EventBus.toast_requested.emit("팁: 적 유닛을 클릭하면 8초간 아군이 집중 공격합니다!", Color("#93c5fd"))
	_clear_field_drops()
	_clear_transient_vfx()
	_sync_unit_shadows()


func start_battle() -> void:
	_selected_uid = -1
	_absorb_target_uid = -1
	_prep_phase = false
	_prep_preview.hide_all()
	_in_battle = true
	_battle_settle_pending = false
	_battle_settle_t = 0.0
	_skills.reset_battle()
	if _can_reuse_prep_actors():
		_strip_bench_previews_and_reuse_board()
	else:
		_refresh_prep_preview(false)
	_battle_timer = 0.0
	_clutch_triggered = false
	_thermal_shock_accum = 0.0
	_last_bastion_triggered = false
	_overtime_active = false
	_overtime_warned = false
	_floater_slot = 0
	_hitstop_timer = 0.0
	_hitstop_cd = 0.0
	_counter_slowmo_t = 0.0
	_counter_slowmo_used_this_window = false
	_proc_vfx_cd.clear()
	_parry_log.clear()
	_boss_ctrl.reset_battle()
	EventBus.boss_phase2_lighting_changed.emit(false)
	_elite_regen_accum = 0.0
	_elite_telegraph_cd = 4.5
	_elite_affix_active = RunState.roll_elite_affix_for_wave(RunState.wave) if (GameCatalog.feature_enabled("elite_affixes") and RunState.current_node_type == "elite" and not TutorialManager.tutorial_wave_rules()) else ""
	_smash_charge = 0.55
	# v7.3: Core branch team_shield (지휘관 -> 성군 grants shield to ALL alive allies)
	if GameCatalog.CORE_ONLY_MODE and GameCatalog.feature_enabled("evolution_branch"):
		var team_sh_total := 0
		for a in _actors:
			if bool(a.get("ally", false)) and bool(a.get("alive", true)):
				var br_s := String(a.get("branch", ""))
				if br_s != "":
					team_sh_total += int(GameCatalog.CORE_BRANCH_EFFECTS.get(br_s, {}).get("team_shield", 0))
		if team_sh_total > 0:
			for a in _actors:
				if bool(a.get("ally", false)) and bool(a.get("alive", true)):
					a["shield"] = int(a.get("shield", 0)) + team_sh_total
	var triad_b := RunState.consume_battle_triad_bonus()
	_battle_super_orbs_active = bool(triad_b.get("super_orbs", false))
	var pre_smash := float(triad_b.get("smash_precharge", 0.0))
	if pre_smash > _smash_charge:
		_smash_charge = pre_smash
	if _battle_super_orbs_active or pre_smash >= 0.85:
		EventBus.toast_requested.emit("★ Triad 시너지 발동! 슈퍼 오브(+35%%) · SMASH 85%% 충전!", Color("#38bdf8"))
	_smash_uses = 0
	_smash_last_emit_pct = -1
	_smash_last_counter_flag = false
	_smash_log.clear()
	clear_focus_target()
	_kill_streak = 0
	_kill_streak_t = 0.0
	_combo_haste_t = 0.0
	_boss_hud_accum_t = 0.0
	_boss_hud_was_visible = false
	_battle_damage_dealt = 0
	_ally_damage_taken.clear()
	_drop_wave_gems = 0
	_drop_wave_fragments = 0
	_boss_wave_bonus_pending = PusherItemsBalance.is_drop_boss_wave(RunState.wave) and RunState.wave < RunState.max_waves

	# Apply 4 core synergies (+ unlock 4-synergy guild achievement) and cache for battle hot loop
	var syn := RunState.compute_active_synergies()
	_cached_battle_syn = syn
	for sv in syn.values():
		if int(sv) >= 4:
			SaveManager.unlock_achievement("ach_synergy4")
	var iron_lv: int = int(syn.get("iron", 0))
	var volt_lv: int = int(syn.get("volt", 0))
	var jp_lv: int = int(syn.get("jackpot", 0))
	for a in _actors:
		if a["ally"]:
			if iron_lv >= 2:
				a["max_hp"] = int(roundf(float(a["max_hp"]) * (1.18 if iron_lv < 4 else 1.30)))
				a["hp"] = a["max_hp"]
				a["armor"] = maxi(int(a.get("armor", 0)), 16 if iron_lv < 4 else 30)
			if volt_lv >= 2:
				a["aps"] = float(a["aps"]) * (1.16 if volt_lv < 4 else 1.34)
			if jp_lv >= 1:
				a["crit_chance"] = float(a.get("crit_chance", 0.12)) + (0.22 if jp_lv >= 2 else 0.12)

	# Apply v5.9 Atelier Tactical Board Tile buffs & fade out prep telegraphs
	_sync_board_tiles()
	_apply_board_tile_buffs()
	_apply_synergy4_signature_openers(syn)
	_begin_telegraph_fadeout()

	# Apply Real Junk Prop Passive Buffs (rock=HP, can=shield, rubberduck=APS)
	var jbuff := RunState.consume_pending_junk_buffs()
	var j_hp := int(jbuff.get("hp", 0))
	var j_sh := int(jbuff.get("shield", 0))
	var j_aps := int(jbuff.get("aps", 0))
	if j_hp + j_sh + j_aps > 0:
		for a in _actors:
			if a["ally"]:
				a["max_hp"] = int(a["max_hp"]) + j_hp
				a["hp"] = int(a["hp"]) + j_hp
				a["shield"] = int(a["shield"]) + j_sh
				if j_aps > 0:
					a["aps"] = float(a["aps"]) * (1.0 + float(j_aps) * 0.01)

	# Stage Pusher Elemental Orbs for hybrid activation (manual button/Space OR 6.0s elastic-floor auto-trigger)
	_battle_pending_orbs = RunState.consume_pending_orbs()
	_battle_orbs_total = int(_battle_pending_orbs.get("fire", 0)) + int(_battle_pending_orbs.get("frost", 0)) + int(_battle_pending_orbs.get("volt", 0)) + int(_battle_pending_orbs.get("heal", 0))
	_battle_orbs_triggered = (_battle_orbs_total <= 0)
	_battle_orbs_auto_timer = BATTLE_ORB_AUTO_DELAY if _battle_orbs_total > 0 else 0.0
	_battle_orbs_last_sec = int(ceilf(_battle_orbs_auto_timer))
	# v5.4: Continuous S-curve 4-Act (10/20/30/30W) + Ascension scaling
	var act_cfg: Dictionary = GameCatalog.get_act_config(RunState.current_act)
	var raw_act_aps: float = float(act_cfg.get("aps_mult", 1.0))
	var act_aps_mult: float = 1.0 + (raw_act_aps - 1.0) * BalanceTuning.get_act_early_ramp(RunState.wave)
	var node_hp_mult := 1.28 if RunState.current_node_type == "elite" else (0.90 if RunState.current_node_type == "workshop" else 1.0)
	var node_atk_mult := 1.18 if RunState.current_node_type == "elite" else (1.12 if RunState.current_node_type == "prism_vault" else 1.0)
	# Phase 3b: Early-wave Ascension ramp-in (W1:45%, W2:70%, W3:90%, W4+:100%)
	# Removes Act 2-4 high-Ascension W1-W2 brick walls while keeping W4+ and all Boss waves at 100%.
	var asc_ramp: float = 0.45 if RunState.wave <= 1 else (0.70 if RunState.wave == 2 else (0.90 if RunState.wave == 3 else 1.0))
	var raw_asc_atk: float = RunState.get_ascension_enemy_atk_mult()
	var asc_hp_mult: float = 1.0 + (RunState.get_ascension_enemy_hp_mult() - 1.0) * asc_ramp
	var asc_atk_mult: float = 1.0 + (raw_asc_atk - 1.0) * asc_ramp
	var asc_aps_mult: float = 1.0 + (RunState.get_ascension_enemy_aps_mult() - 1.0) * asc_ramp
	var enemy_atk_scale: float = get_wave_enemy_atk_scale(RunState.wave, RunState.current_act) * asc_atk_mult * node_atk_mult
	var boss_atk_mult: float = RunState.get_ascension_boss_atk_mult() / maxf(0.01, raw_asc_atk)
	var enemy_aps_mult: float = asc_aps_mult * act_aps_mult
	for a in _actors:
		if not a["ally"]:
			var is_b := bool(a.get("is_boss", false))
			var reg_pace: float = 1.0 if is_b else BalanceTuning.get_regular_enemy_hp_pacing(RunState.wave, RunState.current_act)
			var enemy_hp_scale: float = get_wave_enemy_hp_scale(RunState.wave, RunState.current_act, is_b) * reg_pace * asc_hp_mult * node_hp_mult
			a["max_hp"] = int(roundf(float(a["max_hp"]) * enemy_hp_scale))
			a["hp"] = a["max_hp"]
			var atk_m := enemy_atk_scale * (boss_atk_mult if is_b else 1.0)
			a["atk"] = int(roundf(float(a["atk"]) * atk_m))
			if is_b or RunState.current_node_type == "elite":
				a["aps"] = float(a["aps"]) * enemy_aps_mult
			elif enemy_aps_mult > 1.0:
				a["aps"] = float(a["aps"]) * (1.0 + (enemy_aps_mult - 1.0) * 0.65)
			if is_b:
				_boss_ctrl.init_boss_variant(a, RunState.current_act)
			if is_b and RunState.ascension_level >= 1:
				a["shield"] = int(a.get("shield", 0)) + int(roundf(float(a["max_hp"]) * 0.15))
			var affixes_use: Array = RunState.active_elite_affixes if not RunState.active_elite_affixes.is_empty() else ([_elite_affix_active] if _elite_affix_active != "" else [])
			for af_v in affixes_use:
				var af_s := String(af_v)
				if af_s == "iron_plating":
					a["shield"] = int(a.get("shield", 0)) + int(roundf(float(a["max_hp"]) * 0.28))
					var pm := float(a.get("poise_max", 100.0)) * 1.30
					a["poise_max"] = pm
					a["poise"] = pm
				elif af_s == "overheat_spring":
					a["aps"] = float(a["aps"]) * 1.18
	var aff_toast_list: Array = RunState.active_elite_affixes if not RunState.active_elite_affixes.is_empty() else ([_elite_affix_active] if _elite_affix_active != "" else [])
	if not aff_toast_list.is_empty():
		var af_parts: PackedStringArray = []
		for af_tv in aff_toast_list:
			var adef: Dictionary = RunState.ELITE_AFFIXES.get(String(af_tv), {})
			af_parts.append("[%s]" % String(adef.get("name", String(af_tv))))
		EventBus.toast_requested.emit("★ 엘리트 접사 %s" % " + ".join(af_parts), Color("#fb923c"))
	if TutorialManager.tutorial_wave_rules():
		for a in _actors:
			if not a["ally"]:
				a["max_hp"] = maxi(24, int(float(a["max_hp"]) * 0.22))
				a["hp"] = a["max_hp"]
				a["atk"] = maxi(3, int(float(a["atk"]) * 0.28))
	if RunState.challenge_mode == "mana_overdrive":
		for a in _actors:
			if bool(a.get("ally", false)):
				if float(a.get("max_mana", 0.0)) > 0.0:
					a["max_mana"] = maxf(14.0, roundf(float(a["max_mana"]) * 0.50))
					a["mana"] = minf(float(a["max_mana"]), float(a.get("mana", 0.0)))
			else:
				a["max_hp"] = maxi(20, int(roundf(float(a["max_hp"]) * 1.40)))
				a["hp"] = a["max_hp"]

	# Apply GDD v2.0 Slice 1 openers: Adjacency Auras, Floor Tiles, Imprints, Branch bonuses, Clockwork Drones & Enemy Roles
	if GameCatalog.feature_enabled("synergies") or GameCatalog.feature_enabled("drones") or GameCatalog.feature_enabled("imprints"):
		_skills.apply_battle_openers(_actors, syn, _floor_tiles, BOARD_SCALE, local_to_grid, _spawn_clockwork_drone, _spawn_vfx_ring)
	# Apply GDD v2.0 Slice 2 Relics combat openers
	_apply_relic_battle_openers(syn)
	for a in _actors:
		_sync_hp_bar(a)
	_skills.step_dps_emit(1.0, _actors, true)
	AudioManager.play_bgm("bgm_boss" if RunState.is_boss_wave() else "bgm_workshop")
	EventBus.pending_orbs_changed.emit()
	EventBus.battle_orbs_state_changed.emit(_battle_orbs_total, _battle_orbs_triggered, _battle_orbs_auto_timer)
	_emit_smash_state(true)
	EventBus.battle_combo_changed.emit(0, "")
	_emit_boss_hud_state(true)


func get_smash_charge() -> float:
	return _smash_charge


func is_smash_ready() -> bool:
	return _in_battle and _smash_charge >= 1.0


func get_smash_log() -> Array[Dictionary]:
	return _smash_log


func get_kill_streak() -> int:
	return _kill_streak


func get_focus_target_uid() -> int:
	return _focus_target_uid


func has_active_boss_telegraph() -> bool:
	for a in _actors:
		if not bool(a.get("ally", true)) and bool(a.get("alive", false)) and bool(a.get("is_boss", false)):
			if String(a.get("boss_state", "")) == "TELEGRAPH":
				return true
	return false


func has_active_elite_telegraph() -> bool:
	for a in _actors:
		if not bool(a.get("ally", true)) and bool(a.get("alive", false)) and not bool(a.get("is_boss", false)):
			if bool(a.get("elite_telegraphing", false)):
				return true
	return false


func has_active_counter_window() -> bool:
	return has_active_boss_telegraph() or has_active_elite_telegraph()


func set_focus_target_uid(uid: int) -> bool:
	if not _in_battle:
		return false
	for a in _actors:
		if not bool(a.get("ally", true)) and bool(a.get("alive", false)) and not bool(a.get("bench_preview", false)):
			if int(a.get("uid", -1)) == uid:
				_focus_target_uid = uid
				_focus_target_t = FOCUS_TARGET_DURATION_S
				if is_instance_valid(_focus_ring):
					var n: Node3D = a["node"] as Node3D
					if is_instance_valid(n):
						_focus_ring.position = Vector3(n.position.x, 0.06, n.position.z)
					_focus_ring.visible = true
				return true
	return false


func clear_focus_target() -> void:
	_focus_target_uid = -1
	_focus_target_t = 0.0
	if is_instance_valid(_focus_ring):
		_focus_ring.visible = false


func focus_priority_enemy() -> int:
	if not _in_battle:
		return -1
	var candidates: Array[Dictionary] = []
	for a in _actors:
		if not bool(a.get("ally", true)) and bool(a.get("alive", false)) and not bool(a.get("bench_preview", false)):
			var eid := String(a.get("id", ""))
			var score := 100.0
			if eid == "enemy_mold":
				score = 400.0
			elif bool(a.get("is_boss", false)):
				score = 300.0
			elif eid == "enemy_collector":
				score = 220.0
			elif eid == "enemy_screw":
				score = 160.0
			score += float(a.get("hp", 0)) / 1000.0
			candidates.append({"uid": int(a.get("uid", -1)), "score": score})
	if candidates.is_empty():
		return -1
	candidates.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x["score"]) > float(y["score"])
	)
	var chosen_uid: int = int(candidates[0]["uid"])
	if chosen_uid == _focus_target_uid and candidates.size() >= 2:
		chosen_uid = int(candidates[1]["uid"])
	if set_focus_target_uid(chosen_uid):
		return chosen_uid
	return -1


func _on_battle_action_requested() -> void:
	if _battle_orbs_total > 0 and not _battle_orbs_triggered:
		trigger_battle_orbs_now(true)
		return
	if _in_battle and _smash_charge >= 1.0:
		trigger_battle_smash(true)


func _emit_smash_state(force: bool = false) -> void:
	var pct := int(floor(_smash_charge * 20.0))
	var ctr := has_active_counter_window()
	if not force and pct == _smash_last_emit_pct and ctr == _smash_last_counter_flag:
		return
	_smash_last_emit_pct = pct
	_smash_last_counter_flag = ctr
	EventBus.battle_smash_state_changed.emit(_smash_charge, _smash_charge >= 1.0, ctr, _smash_uses)


func _emit_boss_hud_state(force: bool = false) -> void:
	var boss: Dictionary = {}
	for a in _actors:
		if not bool(a.get("ally", true)) and bool(a.get("alive", false)) and bool(a.get("is_boss", false)):
			boss = a
			break
	if boss.is_empty():
		if _boss_hud_was_visible or force:
			_boss_hud_was_visible = false
			EventBus.battle_boss_hud_updated.emit({"visible": false})
		return
	_boss_hud_was_visible = true
	var boss_id := String(boss.get("id", "boss_red_stamp"))
	var bdef: Dictionary = GameCatalog.ENEMIES.get(boss_id, {})
	var contract: Dictionary = BattleBossController.get_boss_contract(boss_id)
	var is_tele := String(boss.get("boss_state", "")) == "TELEGRAPH"
	EventBus.battle_boss_hud_updated.emit({
		"visible": true,
		"id": boss_id,
		"name": String(bdef.get("name", boss_id)),
		"hp": int(boss.get("hp", 0)),
		"max_hp": maxi(1, int(boss.get("max_hp", 1))),
		"poise": float(boss.get("poise", 100.0)),
		"max_poise": maxf(1.0, float(boss.get("max_poise", 100.0))),
		"phase": int(boss.get("boss_phase", 1)),
		"staggered": bool(boss.get("staggered", false)),
		"stagger_t": float(boss.get("stagger_t", 0.0)),
		"telegraphing": is_tele,
		"telegraph_label": String(contract.get("warn_label", "")) if is_tele else "",
		"smash_ready": _smash_charge >= 1.0,
	})


func trigger_battle_smash(manual: bool = true) -> Dictionary:
	if not _in_battle:
		return {"ok": false, "reason": "not_in_battle"}
	if manual and _smash_charge < 1.0:
		return {"ok": false, "reason": "not_ready"}
	var boss_ctr := has_active_boss_telegraph()
	var elite_ctr := has_active_elite_telegraph()
	var counter := boss_ctr or elite_ctr
	var counter_kind := "boss" if boss_ctr else ("elite" if elite_ctr else "")
	_counter_slowmo_t = 0.0
	_counter_slowmo_used_this_window = false
	_smash_charge = 0.0
	_smash_uses += 1

	var ally_atk_sum := 0.0
	var ally_cnt := 0
	for a0 in _actors:
		if bool(a0.get("ally", false)) and bool(a0.get("alive", false)) and not bool(a0.get("bench_preview", false)):
			ally_atk_sum += float(a0.get("atk", 12))
			ally_cnt += 1
	var avg_atk := maxf(12.0, ally_atk_sum / float(maxi(1, ally_cnt)))
	var base_dmg := maxi(14, int(roundf(avg_atk * (1.55 if counter else 1.15))))
	var hits := 0
	var any_broken := false

	for a in _actors:
		if not bool(a.get("alive", false)) or bool(a.get("bench_preview", false)):
			continue
		if bool(a["ally"]):
			_skills.gain_mana(a, 25.0 if counter else 12.0)
			if counter:
				a["shield"] = int(a.get("shield", 0)) + 20
			_sync_hp_bar(a)
		else:
			var n: Node3D = a["node"] as Node3D
			var push_dir := Vector3.RIGHT
			if is_instance_valid(n):
				var v := Vector3(n.position.x, 0.0, n.position.z)
				push_dir = v.normalized() if v.length_squared() > 0.001 else Vector3.RIGHT
			var is_b := bool(a.get("is_boss", false))
			var eff_dmg := mini(base_dmg, int(roundf(float(a["max_hp"]) * (0.12 if counter else 0.08)))) if is_b else base_dmg
			var was_stg := bool(a.get("staggered", false))
			_damage_actor(a, eff_dmg, "crit" if counter else "volt", push_dir, false)
			hits += 1
			if is_b and bool(a.get("alive", false)) and int(a["hp"]) > 0:
				var extra_poise := 102.0 if counter else 16.0
				var brk_sm := _boss_ctrl.apply_poise_damage(a, extra_poise, "smash_counter" if counter else "smash", _battle_timer, _spawn_damage_floater, _in_qa_step)
				if bool(brk_sm.get("broken", false)):
					_on_boss_poise_broken()
				if not was_stg and bool(a.get("staggered", false)):
					any_broken = true
				_sync_hp_bar(a)
			elif not is_b and bool(a.get("alive", false)):
				if counter and bool(a.get("elite_telegraphing", false)):
					a["elite_telegraphing"] = false
					a["elite_telegraph_t"] = 0.0
				a["stun_t"] = maxf(float(a.get("stun_t", 0.0)), 2.0 if counter else 0.50)
				if is_instance_valid(n):
					n.position.x = clampf(n.position.x + push_dir.x * 0.22, -1.88, 1.88)
					n.position.z = clampf(n.position.z + push_dir.z * 0.22, -1.26, 1.26)

	RunState.add_fever_charge(0.12 if counter else 0.07)
	var ring_a := Color("#fde047") if counter else Color("#f59e0b")
	var ring_b := Color("#ef4444") if counter else Color("#ff6b35")
	_spawn_vfx_ring(Vector3(0.0, 0.22, 0.0), ring_a, 0.42, 3.0 if counter else 2.45, 0.34)
	_spawn_vfx_ring(Vector3(0.0, 0.28, 0.0), ring_b, 0.25, 2.35 if counter else 1.85, 0.28)
	AudioManager.play_combat_sfx("smash_counter" if counter else "smash_impact")
	FeedbackBus.trigger("large" if counter else "medium", Vector3.ZERO, {
		"trauma_scale": 0.90 if counter else 0.62,
		"hit_stop": 0.10 if counter else 0.042,
		"slow_scale": 0.14 if counter else 0.22,
		"skip_hit_stop": _in_qa_step,
	})
	if DisplayServer.get_name() != "headless":
		EventBus.camera_zoom_punch_requested.emit(-4.8 if counter else -3.0, 0.28 if counter else 0.22)
	var msg := "★ 카운터 강타! 브레이크 급가속!" if counter else "★ 테이블 강타! (SMASH)"
	_spawn_damage_floater(Vector3(0.0, 1.48, 0.0), msg, "crit" if counter else "volt")
	EventBus.toast_requested.emit(msg, Color("#fde047") if counter else Color("#f59e0b"))

	var rec := {
		"ok": true,
		"counter": counter,
		"counter_kind": counter_kind,
		"uses": _smash_uses,
		"t": _battle_timer,
		"hits": hits,
		"boss_broken": any_broken,
	}
	if _smash_log.size() < 32:
		_smash_log.append(rec)
	EventBus.battle_smash_triggered.emit(rec.duplicate(false))
	_emit_smash_state(true)
	_emit_boss_hud_state(true)
	return rec


func trigger_battle_orbs_now(manual: bool = true) -> bool:
	if not _in_battle or _battle_orbs_triggered or _battle_orbs_total <= 0:
		return false
	_battle_orbs_triggered = true
	_battle_orbs_auto_timer = 0.0
	var fire_n := int(_battle_pending_orbs.get("fire", 0))
	var frost_n := int(_battle_pending_orbs.get("frost", 0))
	var volt_n := int(_battle_pending_orbs.get("volt", 0))
	var heal_n := int(_battle_pending_orbs.get("heal", 0))
	var fire_def: Dictionary = PusherItemsBalance.ORB_TYPES["fire"]
	var frost_def: Dictionary = PusherItemsBalance.ORB_TYPES["frost"]
	var volt_def: Dictionary = PusherItemsBalance.ORB_TYPES["volt"]
	var heal_def: Dictionary = PusherItemsBalance.ORB_TYPES["heal"]
	var power_mult := (1.40 if manual else 1.0) * (1.35 if _battle_super_orbs_active else 1.0)
	var broke_boss := false
	for a in _actors:
		if not bool(a.get("alive", true)) or bool(a.get("bench_preview", false)):
			continue
		if a["ally"]:
			if volt_n > 0:
				a["aps"] = float(a["aps"]) * (1.0 + float(volt_def["value_per_gem"]) * float(volt_n) * power_mult)
			if heal_n > 0:
				var sh: int = int(roundf(float(a["max_hp"]) * float(heal_def["value_per_gem"]) * float(heal_n) * power_mult))
				a["shield"] = int(a["shield"]) + sh
		else:
			if fire_n > 0:
				var f_raw := int(roundf(float(a["max_hp"]) * float(fire_def["value_per_gem"]) * float(fire_n) * power_mult))
				if bool(a.get("is_boss", false)):
					f_raw = mini(f_raw, int(roundf(float(a["max_hp"]) * (0.14 if manual else 0.10))))
				_damage_actor(a, f_raw, "crit", Vector3.UP)
			if frost_n > 0:
				a["gem_slow_t"] = float(frost_def["duration_s_per_gem"]) * float(frost_n) * power_mult
			if manual and bool(a.get("alive", true)):
				if bool(a.get("is_boss", false)) and float(a.get("telegraph_t", 0.0)) > 0.0:
					a["telegraph_t"] = 0.0
					a["stun_t"] = maxf(float(a.get("stun_t", 0.0)), 2.0)
					a["vuln_mult"] = maxf(float(a.get("vuln_mult", 1.0)), 1.30)
					a["boss_state"] = "RECOVER"
					a["boss_recover_t"] = 0.25
					_boss_ctrl.clear_visuals()
					broke_boss = true
					_spawn_damage_floater((a["node"] as Node3D).position + Vector3(0.0, 1.35, 0.0), "★ BREAK! 2초 그로기 · 피해 +30%!", "enrage")
				else:
					a["stun_t"] = maxf(float(a.get("stun_t", 0.0)), 0.55)
		_sync_hp_bar(a)
	var orb_rings_emitted := 0
	for orb_spec in [
		[fire_n, Color("#ff6b35"), 0.18, 0.36],
		[frost_n, Color("#60d8ff"), 0.22, 0.38],
		[volt_n, Color("#ffd93d"), 0.26, 0.36],
		[heal_n, Color("#4ade80"), 0.30, 0.38],
	]:
		if int(orb_spec[0]) > 0 and orb_rings_emitted < 2:
			_spawn_vfx_ring(Vector3(0.0, float(orb_spec[2]), 0.0), orb_spec[1], 0.35, 2.4, float(orb_spec[3]))
			orb_rings_emitted += 1
	FeedbackBus.trigger("small", Vector3.ZERO, {
		"sfx": "crit",
		"pitch": 1.08 if manual else 1.0,
		"trauma_scale": 0.40,
		"skip_hit_stop": true,
	})
	var label := ("★ 보석 해방! +40% & 보스 시전 차단!" if broke_boss else "★ 보석 해방! (+40% 위력·적 기절)") if manual else "원소 보석 자동 발동!"
	EventBus.toast_requested.emit("%s (화%d/빙%d/번%d/치%d)" % [label, fire_n, frost_n, volt_n, heal_n], Color("#ffd859") if manual else Color("#ff9840"))
	TutorialManager.notify_orb_used_in_battle()
	_battle_orbs_total = 0
	EventBus.battle_orbs_state_changed.emit(0, true, 0.0)
	return true


func _step_floater_anims(dt: float) -> void:
	var i := _active_floater_anims.size() - 1
	while i >= 0:
		var fa: Dictionary = _active_floater_anims[i]
		var lbl: Label3D = fa.get("lbl")
		if not is_instance_valid(lbl) or not lbl.visible:
			_active_floater_anims.remove_at(i)
			i -= 1
			continue
		var age: float = float(fa["age"]) + dt
		var dur: float = maxf(0.05, float(fa["dur"]))
		fa["age"] = age
		if age >= dur:
			_active_floater_anims.remove_at(i)
			_recycle_floater(lbl)
			i -= 1
			continue
		var u := clampf(age / dur, 0.0, 1.0)
		var q_out := 1.0 - (1.0 - u) * (1.0 - u)
		lbl.position = (fa["start_pos"] as Vector3) + (fa["delta_pos"] as Vector3) * q_out
		var peak_s: float = float(fa["peak_s"])
		if age <= 0.13:
			var bt := age / 0.13 - 1.0
			var b_out := 1.0 + 2.70158 * bt * bt * bt + 1.70158 * bt * bt
			lbl.scale = Vector3.ONE * lerpf(0.55, peak_s, b_out)
		else:
			var su := clampf((age - 0.13) / maxf(0.05, dur - 0.13), 0.0, 1.0)
			lbl.scale = Vector3.ONE * lerpf(peak_s, float(fa["end_s"]), su)
		if u > 0.58:
			var a_fade := 1.0 - clampf((u - 0.58) / 0.42, 0.0, 1.0)
			lbl.modulate.a = float(fa["base_a"]) * a_fade
			lbl.outline_modulate.a = float(fa["outline_a"]) * a_fade
		i -= 1


func _process(delta: float) -> void:
	if not stage_active:
		return
	_idle_anim_t += delta
	if not _active_floater_anims.is_empty():
		_step_floater_anims(delta)
	if not _in_battle:
		if _combat_vfx.get_active_vfx_count() > 0:
			_combat_vfx.update(delta)
		if _battle_settle_pending:
			_battle_settle_t -= delta
			if _battle_settle_t <= 0.0:
				_battle_settle_pending = false
				_finalize_battle_end(_battle_settle_victory, _battle_settle_timed_out)
		if _prep_phase and _drag_uid >= 0:
			_prep_preview.update_preview(_actors, _selected_uid, BOARD_SCALE)
		# Lively tabletop idle breathing & battle-ready micro-stance during PREP
		for a in _actors:
			if not bool(a.get("alive", true)):
				continue
			var vp_idle: Node3D = a.get("visual_pivot")
			if is_instance_valid(vp_idle):
				var ph := float(a.get("idle_phase", 0.0))
				var breath := sin(_idle_anim_t * 2.8 + ph)
				var sway := sin(_idle_anim_t * 1.6 + ph * 1.3)
				vp_idle.scale = Vector3(1.0 - breath * 0.018, 1.0 + breath * 0.028, 1.0 - breath * 0.018)
				vp_idle.rotation = Vector3(0.04 + breath * 0.025, sway * 0.06, sway * 0.025)
			var ra_idle: MeshInstance3D = a.get("reborn_aura") as MeshInstance3D
			if is_instance_valid(ra_idle):
				ra_idle.rotate_y(delta * 1.4)
				var rp := 1.0 + 0.07 * sin(_idle_anim_t * 3.6 + float(a.get("idle_phase", 0.0)))
				ra_idle.scale = Vector3(rp, 1.0, rp)
		return
	if _hitstop_cd > 0.0:
		_hitstop_cd = maxf(0.0, _hitstop_cd - delta)
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return
	var ctr_slow_ready := has_active_counter_window() and _smash_charge >= 1.0
	if ctr_slow_ready:
		if not _counter_slowmo_used_this_window and DisplayServer.get_name() != "headless" and not _in_qa_step and not TutorialManager.is_run_active():
			_counter_slowmo_used_this_window = true
			_counter_slowmo_t = 0.45
	else:
		_counter_slowmo_used_this_window = false
		_counter_slowmo_t = 0.0
	var local_slow := 1.0
	if _counter_slowmo_t > 0.0:
		_counter_slowmo_t = maxf(0.0, _counter_slowmo_t - delta)
		local_slow = 0.38
	var dt := delta * _speed_mult * (1.0 if _in_qa_step else BASE_COMBAT_TEMPO) * local_slow
	_battle_timer += dt
	_skills.battle_elapsed_s = _battle_timer
	_combat_vfx.update(dt)
	if RunState.has_relic("thermal_shock"):
		_thermal_shock_accum += dt
		if _thermal_shock_accum >= 2.0:
			_thermal_shock_accum -= 2.0
			RelicHooks.step_thermal_shock(_actors, _skill_damage_proxy, _spawn_vfx_ring, _spawn_damage_floater, _skills.imprint_procs)
	if _elite_affix_active == "regen_oil" or RunState.active_elite_affixes.has("regen_oil"):
		_elite_regen_accum += dt
		if _elite_regen_accum >= 4.0:
			_elite_regen_accum -= 4.0
			for ea in _actors:
				if not bool(ea.get("ally", true)) and bool(ea.get("alive", false)):
					var heal_amt := maxi(4, int(roundf(float(ea["max_hp"]) * 0.06)))
					ea["hp"] = mini(int(ea["max_hp"]), int(ea["hp"]) + heal_amt)
					_sync_hp_bar(ea)
					var en_n: Node3D = ea["node"] as Node3D
					if is_instance_valid(en_n):
						_combat_vfx.spawn_ring_burst(en_n.position + Vector3(0.0, 0.14, 0.0), Color("#34d399"), 0.22, 0.72, 0.28)
						_spawn_damage_floater(en_n.position + Vector3(0.0, 1.25, 0.0), "+%d 재생" % heal_amt, "heal")
	_smash_charge = minf(1.0, _smash_charge + dt * 0.045)
	if RunState.current_node_type == "elite" and not RunState.is_boss_wave():
		var any_elite_tele := false
		for ea_t in _actors:
			if bool(ea_t.get("ally", true)) or not bool(ea_t.get("alive", false)) or bool(ea_t.get("is_boss", false)):
				continue
			if bool(ea_t.get("elite_telegraphing", false)):
				any_elite_tele = true
				var next_et := float(ea_t.get("elite_telegraph_t", 0.0)) - dt
				ea_t["elite_telegraph_t"] = next_et
				if next_et <= 0.0:
					ea_t["elite_telegraphing"] = false
					var et_n: Node3D = ea_t.get("node") as Node3D
					var et_pos: Vector3 = et_n.position if is_instance_valid(et_n) else Vector3.ZERO
					var clv_dmg := maxi(8, int(roundf(float(ea_t.get("atk", 12)) * 1.45)))
					_spawn_vfx_ring(et_pos + Vector3(0.0, 0.24, 0.0), Color("#f97316"), 0.30, 1.95, 0.30)
					for aa_e in _actors:
						if bool(aa_e.get("ally", false)) and bool(aa_e.get("alive", false)):
							var an_e: Node3D = aa_e.get("node") as Node3D
							if is_instance_valid(an_e) and an_e.position.distance_to(et_pos) <= 1.85 * BOARD_SCALE:
								_damage_actor(aa_e, clv_dmg, "crit", (an_e.position - et_pos).normalized(), true, ea_t)
		if not any_elite_tele:
			_elite_telegraph_cd -= dt
			if _elite_telegraph_cd <= 0.0:
				_elite_telegraph_cd = 5.0
				var cand_e: Dictionary = {}
				var best_ehp := -1
				for ea_c in _actors:
					if not bool(ea_c.get("ally", true)) and bool(ea_c.get("alive", false)) and not bool(ea_c.get("is_boss", false)):
						if int(ea_c.get("hp", 0)) > best_ehp:
							best_ehp = int(ea_c.get("hp", 0))
							cand_e = ea_c
				if not cand_e.is_empty():
					cand_e["elite_telegraphing"] = true
					cand_e["elite_telegraph_t"] = 1.10
					var cn_e: Node3D = cand_e.get("node") as Node3D
					if is_instance_valid(cn_e):
						_spawn_vfx_ring(cn_e.position + Vector3(0.0, 0.22, 0.0), Color("#f97316"), 0.25, 1.50, 0.45)
						_spawn_damage_floater(cn_e.position + Vector3(0.0, 1.48, 0.0), "[!] 엘리트 강타 예고!", "enrage")
	if _combo_haste_t > 0.0:
		_combo_haste_t = maxf(0.0, _combo_haste_t - dt)
	if _kill_streak_t > 0.0:
		_kill_streak_t = maxf(0.0, _kill_streak_t - dt)
		if _kill_streak_t <= 0.0 and _kill_streak > 0:
			_kill_streak = 0
			EventBus.battle_combo_changed.emit(0, "")
	if _focus_target_uid >= 0:
		_focus_target_t = maxf(0.0, _focus_target_t - dt)
		var f_found := false
		for fa in _actors:
			if not bool(fa.get("ally", true)) and bool(fa.get("alive", false)) and int(fa.get("uid", -1)) == _focus_target_uid:
				f_found = true
				if is_instance_valid(_focus_ring):
					var fn_f: Node3D = fa["node"] as Node3D
					if is_instance_valid(fn_f):
						_focus_ring.position = Vector3(fn_f.position.x, 0.06, fn_f.position.z)
					var pulse := 1.0 + sin(_idle_anim_t * 7.0) * 0.10
					_focus_ring.scale = Vector3(pulse, 1.0, pulse)
					_focus_ring.rotate_y(dt * 2.4)
					_focus_ring.visible = true
				break
		if not f_found or _focus_target_t <= 0.0:
			clear_focus_target()
	if _battle_orbs_total > 0 and not _battle_orbs_triggered:
		_battle_orbs_auto_timer = maxf(0.0, _battle_orbs_auto_timer - dt)
		var cur_sec := int(ceilf(_battle_orbs_auto_timer))
		if _battle_orbs_auto_timer <= 0.0:
			trigger_battle_orbs_now(false)
		elif cur_sec != _battle_orbs_last_sec:
			_battle_orbs_last_sec = cur_sec
			EventBus.battle_orbs_state_changed.emit(_battle_orbs_total, false, _battle_orbs_auto_timer)

	# Phase 3: 5-second pre-overtime warning so players anticipate the sudden-death spike
	if not _overtime_warned and not _overtime_active and _battle_timer >= OVERTIME_START_S - 5.0 and not TutorialManager.tutorial_wave_rules():
		_overtime_warned = true
		_spawn_damage_floater(Vector3(0.0, 1.55, 0.0), "◆ 태엽 과부하 5초 전!", "enrage")
		AudioManager.play_sfx("coin_clink", 1.35)
		EventBus.toast_requested.emit("◆ 태엽 과부하(오버타임) 5초 전! 공격·공속 +80% · 보호막/흡혈 반감 예정", Color("#fbbf24"))
	# v2.2 Overclock Overtime (prevents stalling tank matchups & creates tense dramatic closers)
	if not _overtime_active and _battle_timer >= OVERTIME_START_S and not TutorialManager.tutorial_wave_rules():
		_overtime_active = true
		for oa in _actors:
			if bool(oa.get("alive", false)) and not bool(oa.get("bench_preview", false)):
				oa["atk"] = int(roundf(float(oa["atk"]) * 1.80))
				oa["aps"] = float(oa["aps"]) * 1.80
				oa["_ot_prev_shield"] = int(oa.get("shield", 0))
		_spawn_skill_vfx("overclock_overtime", "", Vector3.ZERO, Vector3.ZERO, BOARD_SCALE)
		_spawn_damage_floater(Vector3(0.0, 1.55, 0.0), "★ 태엽 과부하! 공속·공격 +80%", "enrage")
		AudioManager.play_sfx("fever_fanfare", 1.18)
		EventBus.toast_requested.emit("★ 태엽 과부하(오버타임)! 공격·공속 +80% · 보호막/흡혈 반감!", Color("#ff5e57"))

	var allies_alive := 0
	var enemies_alive := 0
	var syn := _cached_battle_syn if not _cached_battle_syn.is_empty() else RunState.compute_active_synergies()

	for a in _actors:
		if not bool(a["alive"]) or bool(a.get("bench_preview", false)):
			continue
		if a["ally"]:
			allies_alive += 1
		else:
			enemies_alive += 1

		# Hit-flash material overlay timer (crisp 0.085s silhouette flash, 0 rest overhead)
		var hft := float(a.get("hit_flash_t", 0.0))
		if hft > 0.0:
			hft = maxf(0.0, hft - dt)
			a["hit_flash_t"] = hft
			if hft <= 0.0:
				_set_actor_hit_flash(a, false)

		# Unified procedural visual juice on visual_pivot (windup coil + lunge jab + hit squash + recoil spring)
		var vp: Node3D = a.get("visual_pivot")
		var lt := float(a["lunge_t"])
		var ht := float(a.get("hit_t", 0.0))
		var wt := float(a.get("windup_t", 0.0))
		if lt > 0.0:
			lt = maxf(0.0, lt - dt * 5.2)
			a["lunge_t"] = lt
		if ht > 0.0:
			ht = maxf(0.0, ht - dt * 6.5)
			a["hit_t"] = ht
		if is_instance_valid(vp):
			var p_scale := Vector3.ONE
			var p_off := Vector3.ZERO
			var p_pitch := 0.0
			if wt > 0.0:
				var w_coil := sin(wt * PI * 0.85)
				p_scale *= Vector3(1.0 + w_coil * 0.06, 1.0 - w_coil * 0.07, 1.0 + w_coil * 0.06)
				p_off.z -= w_coil * 0.07
				p_pitch -= w_coil * 0.11
			if lt > 0.0:
				var l_wave := sin(lt * PI)
				var sy := 1.0 + l_wave * 0.05
				p_scale *= Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy))
				p_off.z += l_wave * 0.13
				p_pitch += l_wave * 0.14
			if ht > 0.0:
				var h_wave := sin(ht * PI)
				p_scale *= Vector3(1.0 + h_wave * 0.22, 1.0 - h_wave * 0.20, 1.0 + h_wave * 0.22)
				var rdir: Vector3 = a.get("recoil_dir", Vector3.ZERO)
				var n_rot := (a["node"] as Node3D).rotation.y
				var local_r := rdir.rotated(Vector3.UP, -n_rot)
				p_off += local_r * (h_wave * 0.12)
				p_pitch -= h_wave * 0.10
			var p_yaw := 0.0
			if lt > 0.0:
				var aid := String(a.get("id", ""))
				if aid == "hero_warrior" or aid == "hero_duelist":
					p_yaw = sin(lt * PI) * (0.42 if aid == "hero_warrior" else 0.34)
				elif aid == "hero_cavalry":
					p_pitch += sin(lt * PI) * 0.14
			vp.scale = p_scale
			vp.position = p_off
			vp.rotation.x = p_pitch
			vp.rotation.y = p_yaw

		# Delayed white damage-trail catchup on HP bar
		var hp_r := clampf(float(a["hp"]) / maxf(1.0, float(a["max_hp"])), 0.0, 1.0)
		var tr := float(a.get("trail_ratio", hp_r))
		if tr > hp_r:
			var thold := float(a.get("trail_hold_t", 0.0))
			if thold > 0.0:
				a["trail_hold_t"] = maxf(0.0, thold - dt)
			else:
				a["trail_ratio"] = maxf(hp_r, tr - dt * 1.45)
				_sync_hp_bar(a)

		if float(a["slow_t"]) > 0.0:
			a["slow_t"] = maxf(0.0, float(a["slow_t"]) - dt)
		if float(a.get("gem_slow_t", 0.0)) > 0.0:
			a["gem_slow_t"] = maxf(0.0, float(a["gem_slow_t"]) - dt)
		if float(a.get("taunt_t", 0.0)) > 0.0:
			a["taunt_t"] = maxf(0.0, float(a["taunt_t"]) - dt)
		if float(a.get("mana_lock_t", 0.0)) > 0.0:
			a["mana_lock_t"] = maxf(0.0, float(a["mana_lock_t"]) - dt)
		if float(a.get("burn_det_cd", 0.0)) > 0.0:
			a["burn_det_cd"] = maxf(0.0, float(a["burn_det_cd"]) - dt)
		if float(a.get("bio_haste_t", 0.0)) > 0.0:
			a["bio_haste_t"] = maxf(0.0, float(a["bio_haste_t"]) - dt)
		if float(a.get("glacial_aura_t", 0.0)) > 0.0:
			a["glacial_aura_t"] = maxf(0.0, float(a["glacial_aura_t"]) - dt)
		if float(a.get("magma_burn_cd", 0.0)) > 0.0:
			a["magma_burn_cd"] = maxf(0.0, float(a["magma_burn_cd"]) - dt)
		if float(a.get("_reactive_aegis_cd", 0.0)) > 0.0:
			a["_reactive_aegis_cd"] = maxf(0.0, float(a["_reactive_aegis_cd"]) - dt)
		if float(a.get("shocked_t", 0.0)) > 0.0:
			a["shocked_t"] = maxf(0.0, float(a["shocked_t"]) - dt)
		if float(a.get("_mana_vamp_cd", 0.0)) > 0.0:
			a["_mana_vamp_cd"] = maxf(0.0, float(a["_mana_vamp_cd"]) - dt)
		if float(a.get("_mirror_plate_cd", 0.0)) > 0.0:
			a["_mirror_plate_cd"] = maxf(0.0, float(a["_mirror_plate_cd"]) - dt)
		if float(a.get("_reborn_recharge_t", 0.0)) > 0.0:
			var next_rc_t := float(a["_reborn_recharge_t"]) - dt
			a["_reborn_recharge_t"] = next_rc_t
			if next_rc_t <= 0.0 and bool(a.get("ally", false)) and bool(a.get("alive", false)) and String(a.get("reborn_trait", "")) == "judgment_chariot":
				if int(a.get("shield", 0)) > 0 and int(a.get("_reborn_recharges_used", 0)) < 3:
					var rc_tgt := _skills.pick_target(a, _actors, _focus_target_uid)
					if not rc_tgt.is_empty():
						a["_reborn_recharges_used"] = int(a.get("_reborn_recharges_used", 0)) + 1
						_skills.execute_reborn_judgment_recharge(a, rc_tgt, _actors, syn, BOARD_SCALE, _skill_damage_proxy, _spawn_vfx_ring, _spawn_damage_floater, _sync_hp_bar)
		if bool(a.get("ally", false)) and int(a.get("shield", 0)) > 0 and (a.get("imprints", []) as Array).has("glacial_ward"):
			var gw_n: Node3D = a.get("node") as Node3D
			if is_instance_valid(gw_n):
				for foe_g in _actors:
					if not bool(foe_g.get("ally", false)) and bool(foe_g.get("alive", false)):
						var fn_g: Node3D = foe_g.get("node") as Node3D
						if is_instance_valid(fn_g) and fn_g.position.distance_to(gw_n.position) <= 1.85 * BOARD_SCALE:
							foe_g["glacial_aura_t"] = 0.45
		if _overtime_active:
			var cur_sh := int(a.get("shield", 0))
			var prev_sh := int(a.get("_ot_prev_shield", cur_sh))
			if cur_sh > prev_sh:
				var sh_gain := cur_sh - prev_sh
				cur_sh = prev_sh + int(sh_gain / 2)
				a["shield"] = cur_sh
				_sync_hp_bar(a)
			a["_ot_prev_shield"] = cur_sh
		# v2.2 Parabolic opening leap animation (dust flanker / assassin) — strictly in-bounds
		var leap_d: Dictionary = a.get("leap_anim", {})
		if not leap_d.is_empty():
			var lt_prog := float(leap_d.get("t", 0.0)) + dt
			var l_dur := maxf(0.10, float(leap_d.get("dur", 0.45)))
			var u := clampf(lt_prog / l_dur, 0.0, 1.0)
			var p_from: Vector3 = leap_d["from"]
			var p_to: Vector3 = leap_d["to"]
			var l_node: Node3D = a["node"]
			var cur_p := p_from.lerp(p_to, u)
			cur_p.y = sin(u * PI) * float(leap_d.get("height", 1.15))
			l_node.position = cur_p
			var l_dir := Vector2(p_to.x - p_from.x, p_to.z - p_from.z)
			if l_dir.length_squared() > 0.0001:
				l_node.rotation.y = atan2(l_dir.x, l_dir.y)
			leap_d["t"] = lt_prog
			if u >= 1.0:
				l_node.position = Vector3(clampf(p_to.x, -1.80, 1.80), 0.0, clampf(p_to.z, -1.20, 1.20))
				a.erase("leap_anim")
				_spawn_vfx_ring(l_node.position + Vector3(0.0, 0.06, 0.0), leap_d.get("color", Color("#f43f5e")), 0.18, 0.95, 0.24)
			continue
		if float(a.get("stun_t", 0.0)) > 0.0:
			a["stun_t"] = maxf(0.0, float(a["stun_t"]) - dt)
			continue

		# Auto-open rhythmic parry stance for frontline shield heroes
		if bool(a.get("ally", false)) and _battle_timer >= float(a.get("parry_next_ready_t", 9999.0)) and not get_guard_parry_contract(a).is_empty():
			open_parry_window(a, _battle_timer)

		# Sprint C: Boss-design & 3-channel Attack-Tell controller (idempotent Phase 2 + Poise Break + Stamp/Shred patterns)
		if not a["ally"] and bool(a.get("is_boss", false)):
			_boss_ctrl.check_phase2_transition(a, _actors, _battle_timer, _spawn_damage_floater)
			_boss_ctrl.maybe_start_cycle_special(a, _actors, _battle_timer)
			var boss_busy := _boss_ctrl.update_boss(dt, a, _actors, _battle_timer, _damage_actor, _in_qa_step, _spawn_boss_barrage_add)
			_sync_hp_bar(a)
			if boss_busy:
				continue

		# Advance pending contact-frame attack windup (damage lands strictly on weapon contact or missile arrival)
		var pend: Dictionary = a.get("pending_atk", {})
		if not pend.is_empty():
			var my_n: Node3D = a["node"]
			var ptgt: Dictionary = pend.get("target", {})
			if ptgt.is_empty() or not bool(ptgt.get("alive", false)):
				ptgt = _find_nearest_enemy(a)
				pend["target"] = ptgt
			if not ptgt.is_empty():
				var td := (ptgt["node"] as Node3D).position - my_n.position
				td.y = 0.0
				if td.length_squared() > 0.0001:
					my_n.rotation.y = atan2(td.x, td.z)
			var rem_d := float(pend["delay"]) - dt
			pend["delay"] = rem_d
			var tot_d := maxf(0.05, float(pend["dur"]))
			a["windup_t"] = clampf(1.0 - rem_d / tot_d, 0.0, 1.0)
			if not bool(pend.get("leadin_done", false)) and not bool(pend.get("is_ranged", false)) and rem_d <= 0.065 and rem_d > 0.0 and not ptgt.is_empty():
				pend["leadin_done"] = true
				_combat_vfx.spawn_melee_leadin(my_n.position, (ptgt["node"] as Node3D).position, String(a.get("id", "")), String(pend.get("elem", "")))
			if rem_d <= 0.0:
				a["pending_atk"] = {}
				a["windup_t"] = 0.0
				a["lunge_t"] = 0.55
				if is_instance_valid(vp):
					vp.scale = Vector3(0.976, 1.05, 0.976)
					vp.position = Vector3(0.0, 0.0, 0.14)
					vp.rotation.x = 0.15
				_execute_attack_contact(a, ptgt, syn, String(pend.get("elem", "")), bool(pend.get("is_ranged", false)))
			continue

		var target := _skills.pick_target(a, _actors, _focus_target_uid)
		if target.is_empty():
			continue

		var my_node: Node3D = a["node"]
		var tgt_node: Node3D = target["node"]
		var diff := tgt_node.position - my_node.position
		diff.y = 0.0
		var dist := diff.length()
		var slow_factor := 1.0
		if float(a.get("gem_slow_t", 0.0)) > 0.0:
			slow_factor *= float(PusherItemsBalance.ORB_TYPES["frost"].get("move_slow_factor", 0.75))
		if float(a["slow_t"]) > 0.0:
			slow_factor *= float(a.get("slow_mult", 0.55))

		var stop_dist := maxf(float(a["range"]) * BOARD_SCALE, 0.46 * BOARD_SCALE)
		# Hero Signature Active Skill trigger at Full Mana (steered by BattleCombatSkills)
		if GameCatalog.feature_enabled("skills") and bool(a["ally"]) and float(a.get("max_mana", 0.0)) > 0.0 and float(a.get("mana", 0.0)) >= float(a["max_mana"]):
			var sk_id := String(GameCatalog.UNITS.get(String(a.get("id", "")), {}).get("skill_id", ""))
			var global_cast := sk_id in ["volt_charge", "flash_execute", "meteor_ignition", "frost_volley"]
			if dist <= stop_dist * 1.25 or global_cast:
				my_node.rotation.y = atan2(diff.x, diff.z)
				if _skills.execute_hero_skill(a, target, _actors, syn, BOARD_SCALE, _skill_damage_proxy, _spawn_vfx_ring, _spawn_lightning_arc, _spawn_damage_floater, _sync_hp_bar, _spawn_clockwork_drone, _spawn_skill_vfx):
					if sk_id == "taunt_slam":
						open_parry_window(a, _battle_timer)
					_smash_charge = minf(1.0, _smash_charge + 0.05)
					a["lunge_t"] = 0.65
					a["cd"] = 0.35
					BattleWeaponSockets.play_rig_anim(a, "skill", true, clampf(_speed_mult * 1.15, 0.9, 2.5))
					continue
		if dist > stop_dist and not bool(a.get("reborn_immobile", false)):
			var step_len := minf((1.45 * BOARD_SCALE) * slow_factor * dt, dist - stop_dist)
			var next_p := my_node.position + diff.normalized() * step_len
			next_p.x = clampf(next_p.x, -1.92, 1.92)
			next_p.z = clampf(next_p.z, -1.32, 1.32)
			my_node.position = next_p
			my_node.rotation.y = atan2(diff.x, diff.z)
			BattleWeaponSockets.play_rig_anim(a, "walk", false, clampf(slow_factor * _speed_mult, 0.5, 3.0))
		else:
			my_node.rotation.y = atan2(diff.x, diff.z)
			BattleWeaponSockets.play_rig_anim(a, "idle", false, _speed_mult)
			var fixed_aps := float(a.get("reborn_fixed_aps", 0.0))
			if fixed_aps > 0.0:
				a["cd"] = float(a["cd"]) - dt * fixed_aps * slow_factor
			else:
				var haste_mult := 1.12 if (bool(a["ally"]) and _combo_haste_t > 0.0) else 1.0
				haste_mult *= ImprintHooks.get_effective_aps_mult(a)
				a["cd"] = float(a["cd"]) - dt * float(a["aps"]) * slow_factor * haste_mult
			if float(a["cd"]) <= 0.0:
				a["cd"] = 1.0
				var def_id := String(a.get("id", ""))
				var anim_spd := clampf(float(a["aps"]) * _speed_mult, 0.85, 2.5)
				BattleWeaponSockets.play_rig_anim(a, "attack", true, anim_spd)
				var sc := BattleCombatVfx.get_schedule(def_id)
				var is_ranged := bool(sc.get("ranged", false)) or bool(a.get("is_drone", false)) or dist > 1.85 * BOARD_SCALE
				var elem := _dominant_element(a, syn)
				var contact_delay := BattleCombatVfx.get_contact_delay(def_id, anim_spd)
				_combat_vfx.spawn_windup_cue(a, def_id, contact_delay, elem)
				a["pending_atk"] = {
					"delay": contact_delay,
					"dur": contact_delay,
					"target": target,
					"elem": elem,
					"is_ranged": is_ranged,
				}

	if RunState.fever_active and enemies_alive > 0 and allies_alive > 0:
		_trigger_battle_fever_overdrive()
	_skills.step_enemy_roles(dt, _actors, _spawn_vfx_ring, _spawn_damage_floater, _sync_hp_bar, _spawn_skill_vfx)
	_skills.step_dps_emit(dt, _actors, false)
	_try_auto_pickup_field_drops()
	_step_telegraph_fadeout(dt)
	_sync_unit_shadows()
	_emit_smash_state(false)
	_boss_hud_accum_t += dt
	if _boss_hud_accum_t >= 0.08:
		_boss_hud_accum_t = 0.0
		_emit_boss_hud_state(false)

	if RunState.has_relic("last_bastion") and not _last_bastion_triggered and enemies_alive > 0:
		var lb_allies: Array[Dictionary] = []
		for a_lb in _actors:
			if bool(a_lb.get("ally", false)) and bool(a_lb.get("alive", false)) and not bool(a_lb.get("is_drone", false)) and not bool(a_lb.get("is_clone", false)):
				lb_allies.append(a_lb)
		if lb_allies.size() == 1:
			_last_bastion_triggered = true
			var solo: Dictionary = lb_allies[0]
			solo["shield"] = int(solo.get("shield", 0)) + int(solo.get("max_hp", 100))
			solo["aps"] = minf(3.2, float(solo.get("aps", 1.0)) * 2.0)
			_sync_hp_bar(solo)
			RelicHooks.record_proc(_skills.imprint_procs, "last_bastion")
			var sn_lb: Node3D = solo.get("node") as Node3D
			if is_instance_valid(sn_lb):
				_spawn_vfx_ring(sn_lb.position + Vector3(0.0, 0.28, 0.0), Color("#fb923c"), 0.35, 2.5, 0.40)
				_spawn_damage_floater(sn_lb.position + Vector3(0.0, 1.56, 0.0), "❖ 최후의 보루!", "shield")

	if not _clutch_triggered and _battle_timer >= 3.0 and enemies_alive > 0:
		var real_allies: Array[Dictionary] = []
		for a_cl in _actors:
			if bool(a_cl.get("ally", false)) and bool(a_cl.get("alive", false)) and not bool(a_cl.get("is_drone", false)) and not bool(a_cl.get("is_clone", false)):
				real_allies.append(a_cl)
		if real_allies.size() == 1:
			var boss_low := false
			for e_cl in _actors:
				if not bool(e_cl.get("ally", false)) and bool(e_cl.get("alive", false)) and bool(e_cl.get("is_boss", false)):
					if float(e_cl["hp"]) <= float(e_cl["max_hp"]) * 0.35:
						boss_low = true
						break
			if enemies_alive <= 2 or boss_low:
				_trigger_clutch_last_stand(real_allies[0])

	var timed_out := _battle_timer >= BATTLE_TIMEOUT_S and not TutorialManager.tutorial_wave_rules()
	if enemies_alive == 0 or allies_alive == 0 or timed_out:
		_skills.step_dps_emit(1.0, _actors, true)
		_in_battle = false
		_battle_orbs_total = 0
		_battle_orbs_triggered = true
		_smash_charge = 0.0
		_kill_streak = 0
		_kill_streak_t = 0.0
		_combo_haste_t = 0.0
		_counter_slowmo_t = 0.0
		_counter_slowmo_used_this_window = false
		clear_focus_target()
		EventBus.battle_orbs_state_changed.emit(0, true, 0.0)
		EventBus.battle_smash_state_changed.emit(0.0, false, false, _smash_uses)
		EventBus.battle_combo_changed.emit(0, "")
		_boss_hud_was_visible = false
		EventBus.battle_boss_hud_updated.emit({"visible": false})
		if _boss_wave_bonus_pending and enemies_alive == 0:
			_boss_wave_bonus_pending = false
			_spawn_boss_wave_bonus_drop(Vector3(0.0, 0.18, 0.0))
		var victory := enemies_alive == 0 and allies_alive > 0
		if DisplayServer.get_name() == "headless":
			_finalize_battle_end(victory, timed_out)
		else:
			_battle_settle_pending = true
			_battle_settle_t = BATTLE_END_SETTLE_S
			_battle_settle_victory = victory
			_battle_settle_timed_out = timed_out
			if victory and not timed_out:
				var fin_pos := Vector3.ZERO
				for a in _actors:
					if not bool(a["ally"]) and is_instance_valid(a.get("node")):
						fin_pos = (a["node"] as Node3D).position
						break
				if _combat_vfx != null:
					_combat_vfx.spawn_finisher_burst(fin_pos)
				EventBus.camera_finisher_push_requested.emit(to_global(fin_pos), 0.42, 0.18, 3.0)
				AudioManager.play_combat_sfx("finisher_impact")
				FeedbackBus.trigger("large", fin_pos, {
					"hit_stop": 0.13,
					"slow_scale": 0.22,
					"trauma_scale": 0.85,
					"ult_dim": 0.42,
					"flash_color": Color("#ffe29a"),
					"skip_hit_stop": _in_qa_step,
				})
				if DisplayServer.get_name() != "headless":
					EventBus.camera_zoom_punch_requested.emit(-5.6, 0.42)


func _finalize_battle_end(victory: bool, timed_out: bool) -> void:
	_collect_all_field_drops_for_pusher()
	if not victory:
		var reason := "timeout" if timed_out else "wiped"
		EventBus.battle_defeat_reason.emit(reason)
		TutorialManager.notify_defeat(reason)
	EventBus.boss_phase2_lighting_changed.emit(false)
	_record_battle_summary(victory)
	if DisplayServer.get_name() != "headless" and not TutorialManager.is_run_active():
		if victory:
			var mvp_n := String(_last_battle_summary.get("mvp_dealer_name", "-"))
			var mvp_d := int(_last_battle_summary.get("mvp_dealer_dmg", 0))
			if mvp_n != "-" and mvp_d > 0:
				EventBus.toast_requested.emit("★ 전투 MVP: %s (피해 %d)" % [mvp_n, mvp_d], Color("#fde68a"))
		else:
			var dtip := String(_last_battle_summary.get("defeat_tip", ""))
			if dtip != "":
				EventBus.toast_requested.emit("◆ %s" % dtip, Color("#fca5a5"))
	EventBus.battle_finished.emit(victory, _battle_damage_dealt)
	RunState.resolve_wave(victory)
	AudioManager.play_bgm("bgm_workshop")


func _find_nearest_enemy(actor: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 999.0
	var p := (actor["node"] as Node3D).position
	for other in _actors:
		if not bool(other["alive"]) or bool(other.get("bench_preview", false)) or other["ally"] == actor["ally"]:
			continue
		var d := p.distance_to((other["node"] as Node3D).position)
		if d < best_d:
			best_d = d
			best = other
	return best


func _dominant_element(actor: Dictionary, syn: Dictionary) -> String:
	if not bool(actor.get("ally", false)):
		return ""
	if int(syn.get("fire", 0)) >= 2:
		return "fire"
	if int(syn.get("volt", 0)) >= 2:
		return "volt"
	if int(syn.get("frost", 0)) >= 2:
		return "frost"
	return ""


func _set_actor_hit_flash(actor: Dictionary, active: bool) -> void:
	var meshes: Array = actor.get("body_meshes", [])
	var overlay: Material = null
	if active:
		var allow_bright := FeedbackBus.request_flash_allowed() if FeedbackBus != null else not SaveManager.get_reduce_flashing()
		overlay = _hit_flash_mat if allow_bright else _hit_tint_mat
		var n3 := actor.get("node") as Node3D
		if n3 != null and is_instance_valid(n3) and DisplayServer.get_name() != "headless" and not SaveManager.get_reduce_flashing():
			var base_sc: Vector3 = actor.get("_base_hit_scale", n3.scale)
			actor["_base_hit_scale"] = base_sc
			var prev_tw = actor.get("_hit_squash_tw", null)
			if prev_tw is Tween and (prev_tw as Tween).is_valid():
				(prev_tw as Tween).kill()
			n3.scale = Vector3(base_sc.x * 1.15, base_sc.y * 0.85, base_sc.z * 1.15)
			var htw := create_tween()
			htw.tween_property(n3, "scale", base_sc, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			actor["_hit_squash_tw"] = htw
	for m in meshes:
		if m is GeometryInstance3D and is_instance_valid(m):
			(m as GeometryInstance3D).material_overlay = overlay


func _execute_attack_contact(a: Dictionary, target: Dictionary, syn: Dictionary, elem: String, is_ranged: bool) -> void:
	if not bool(a.get("alive", false)) or target.is_empty() or not bool(target.get("alive", false)):
		return
	var my_node: Node3D = a["node"]
	var tgt_node: Node3D = target["node"]
	if not is_instance_valid(my_node) or not is_instance_valid(tgt_node):
		return
	var def_id := String(a.get("id", ""))
	if is_ranged:
		var br_str := String(a.get("branch", ""))
		var st_lv := int(a.get("star", 1))
		_combat_vfx.spawn_ranged_projectile(my_node.position, target, def_id, elem, func(_arr_pos: Vector3, arr_dir: Vector3) -> void:
			if _in_battle:
				_resolve_attack_impact(a, target, _cached_battle_syn if not _cached_battle_syn.is_empty() else RunState.compute_active_synergies(), arr_dir, true)
		, br_str, st_lv)
		if bool(a.get("ally", false)) and String(a.get("reborn_trait", "")) == "fixed_turret" and not bool(a.get("_reborn_second_shot", false)):
			var second_tgt: Dictionary = target
			for foe_ft in _actors:
				if not bool(foe_ft.get("ally", true)) and bool(foe_ft.get("alive", false)) and foe_ft != target:
					second_tgt = foe_ft
					break
			a["_reborn_second_shot"] = true
			_combat_vfx.spawn_ranged_projectile(my_node.position, second_tgt, def_id, elem, func(_arr_pos2: Vector3, arr_dir2: Vector3) -> void:
				if _in_battle:
					_resolve_attack_impact(a, second_tgt, _cached_battle_syn if not _cached_battle_syn.is_empty() else RunState.compute_active_synergies(), arr_dir2, true)
			, br_str, st_lv)
			a["_reborn_second_shot"] = false
			RebornHooks.record_proc(_skills.imprint_procs, "fixed_turret")
	else:
		var diff := tgt_node.position - my_node.position
		diff.y = 0.0
		var hit_dir := diff.normalized() if diff.length_squared() > 0.0001 else Vector3.RIGHT
		var is_heavy := (int(a["atk"]) >= 14) or (bool(a["ally"]) and int(a["star"]) >= 2 and int(a["atk"]) >= 12)
		_combat_vfx.spawn_melee_cast(my_node.position, tgt_node.position, def_id, is_heavy, elem)
		_resolve_attack_impact(a, target, syn, hit_dir, false)


func _resolve_attack_impact(a: Dictionary, target: Dictionary, syn: Dictionary, hit_dir: Vector3, from_projectile: bool) -> void:
	if target.is_empty() or not bool(target.get("alive", false)):
		return
	var tgt_node: Node3D = target["node"]
	if not is_instance_valid(tgt_node):
		return
	a["atk_count"] = int(a.get("atk_count", 0)) + 1
	var eff_atk := ImprintHooks.get_effective_atk(a)
	var dmg := eff_atk
	var fire_lv := int(syn.get("fire", 0))
	var frost_lv := int(syn.get("frost", 0))
	var volt_lv := int(syn.get("volt", 0))
	var jp_lv := int(syn.get("jackpot", 0))
	var imps: Array = a.get("imprints", [])
	var rt_a := String(a.get("reborn_trait", "")) if bool(a.get("ally", false)) else ""
	var rolled_crit := false
	if a["ally"]:
		_skills.gain_mana(a, 12.5)
		_sync_hp_bar(a)
		if imps.has("perpetual_core"):
			dmg = maxi(2, int(roundf(float(dmg) * 0.70)))
		if RunState.has_relic("broken_spring"):
			dmg = maxi(2, int(roundf(float(dmg) * 0.70)))
		if RunState.has_relic("golden_bullet") and int(RunState.gold) >= 10 and RelicHooks.is_highest_atk_ally(a, _actors):
			RunState.add_gold(-1)
			dmg = int(roundf(float(dmg) * 1.65))
			RelicHooks.record_proc(_skills.imprint_procs, "golden_bullet")
		if imps.has("backline_hunter") and (float(target.get("range", 1.3)) >= 2.2 or bool(target.get("is_boss", false))):
			dmg = int(roundf(float(dmg) * (1.0 + 0.22 * ImprintHooks.imprint_mult(a, "backline_hunter"))))
		if imps.has("absolute_zero_scope"):
			var src_n_az: Node3D = a.get("node") as Node3D
			var dist_az := src_n_az.position.distance_to(tgt_node.position) if is_instance_valid(src_n_az) else 0.0
			var dist_bonus := clampf((dist_az / maxf(0.1, 4.0 * BOARD_SCALE)) * 0.55 * ImprintHooks.imprint_mult(a, "absolute_zero_scope"), 0.0, 0.96)
			dmg = int(roundf(float(dmg) * (1.0 + dist_bonus)))
			target["slow_t"] = maxf(float(target.get("slow_t", 0.0)), 1.5)
		if imps.has("superconductor_storm"):
			target["slow_t"] = maxf(float(target.get("slow_t", 0.0)), 1.5)
		var target_chilled := float(target.get("slow_t", 0.0)) > 0.0 or float(target.get("gem_slow_t", 0.0)) > 0.0
		var no_crit := bool(a.get("reborn_no_crit", false))
		var force_crit := (rt_a == "one_strike_kill") or (imps.has("superconductor_storm") and target_chilled)
		if not no_crit and (force_crit or RunState.rng.randf() < float(a.get("crit_chance", 0.12))):
			rolled_crit = true
			var has_gt := imps.has("gilded_thunder")
			var gt_m := ImprintHooks.imprint_mult(a, "gilded_thunder") if has_gt else 1.0
			var gt_bonus := minf(1.20 * gt_m, float(int(RunState.gold / 10)) * 0.10 * gt_m) if has_gt else 0.0
			var crit_cap := (3.00 * gt_m) if has_gt else 2.05
			var crit_mult := minf(crit_cap, 1.35 + (0.45 if jp_lv >= 2 else (0.20 if jp_lv >= 1 else 0.0)) + (0.25 if RunState.has_relic("jackpot_bell") else 0.0) + gt_bonus)
			dmg = int(roundf(float(dmg) * crit_mult))
			if has_gt:
				ImprintHooks.record_proc(_skills.imprint_procs, "gilded_thunder")
			if RunState.has_relic("tesla_coil"):
				_skills.gain_mana(a, 6.0)
			var is_assassin := String(a.get("branch", "")) == "assassin"
			if jp_lv >= 1 or is_assassin:
				var last_cg_t := float(a.get("crit_gold_t", -10.0))
				if _battle_timer - last_cg_t >= 1.5:
					a["crit_gold_t"] = _battle_timer
					var crit_gold := (2 if jp_lv >= 2 else (1 if jp_lv >= 1 else 0)) + (1 if is_assassin else 0)
					RunState.add_gold(crit_gold)
					RunState.add_fever_charge(0.06 if jp_lv >= 2 else 0.04)
					_spawn_damage_floater(tgt_node.position + Vector3(0.0, 1.42, 0.0), "+%dG" % crit_gold, "crit")
		if rt_a == "frost_stormer":
			target["slow_t"] = maxf(float(target.get("slow_t", 0.0)), 2.4)
			target["slow_mult"] = minf(float(target.get("slow_mult", 0.65)), 0.55)
			RebornHooks.record_proc(_skills.imprint_procs, "frost_stormer")
	a["_last_hit_was_crit"] = rolled_crit
	if a["ally"] and fire_lv >= 2:
		dmg += int(roundf(float(a["atk"]) * (0.34 if fire_lv >= 4 else 0.18))) + (3 if fire_lv >= 4 else 2)
	var tgt_tile := String(_floor_tiles.get(local_to_grid(tgt_node.position), ""))
	var oil_ignited: bool = bool(a["ally"]) and tgt_tile == "oil" and (fire_lv >= 2 or imps.has("burn_edge") or String(a.get("id", "")) == "hero_mage")
	if oil_ignited:
		dmg = int(roundf(float(dmg) * 1.25))
	if a["ally"] and (frost_lv >= 2 or imps.has("frost_touch")):
		var cryo_bonus := 1.5 if RunState.has_relic("cryo_prism") else 0.0
		target["slow_t"] = maxf(float(target["slow_t"]), (3.0 if frost_lv >= 4 else 2.0) + cryo_bonus)
		target["slow_mult"] = 0.50 if frost_lv >= 4 else 0.65
	if not bool(a["ally"]) and frost_lv >= 2 and float(a.get("slow_t", 0.0)) > 0.0:
		dmg = maxi(2, int(roundf(float(dmg) * (0.78 if frost_lv >= 4 else 0.85))))
	var is_heavy: bool = rolled_crit or (dmg >= 16) or (bool(a["ally"]) and int(a["star"]) >= 2 and dmg >= 13)
	var dmg_kind: String = "crit" if (bool(a["ally"]) and is_heavy) else ("fire" if (bool(a["ally"]) and fire_lv >= 2) else "normal")
	_damage_actor(target, dmg, dmg_kind, hit_dir, from_projectile, a)
	if a["ally"] and rolled_crit and imps.has("chain_crit") and bool(target.get("alive", false)):
		var src_n: Node3D = a.get("node")
		if is_instance_valid(src_n):
			_spawn_lightning_arc(src_n.position + Vector3(0.0, 0.55, 0.0), tgt_node.position + Vector3(0.0, 0.55, 0.0))
		_damage_actor(target, int(roundf(10.0 * ImprintHooks.imprint_mult(a, "chain_crit"))), "volt", hit_dir, true, a)
	if a["ally"] and rolled_crit and imps.has("superconductor_storm") and bool(target.get("alive", false)):
		ImprintHooks.record_proc(_skills.imprint_procs, "superconductor_storm")
		_skills._trigger_chain_arcs(target, a, _actors, 2, maxi(10, int(roundf(float(eff_atk) * 0.45 * ImprintHooks.imprint_mult(a, "superconductor_storm")))), BOARD_SCALE, _skill_damage_proxy, _spawn_lightning_arc)
	if a["ally"] and rt_a == "one_strike_kill" and bool(target.get("alive", false)):
		var cap_osk := 180 if bool(target.get("is_boss", false)) else 300
		var osk_true := mini(cap_osk, maxi(8, int(roundf(float(target["hp"]) * 0.10))))
		RebornHooks.record_proc(_skills.imprint_procs, "one_strike_kill")
		_damage_actor(target, osk_true, "true", hit_dir, true, a)
	if a["ally"] and rolled_crit and rt_a == "phantom_clone" and bool(a.get("alive", false)):
		var cc_pc := int(a.get("_reborn_crit_cnt", 0)) + 1
		a["_reborn_crit_cnt"] = cc_pc
		if cc_pc % 3 == 0:
			var my_uid_pc := int(a.get("uid", -1))
			var alive_clones := 0
			for cl_chk in _actors:
				if bool(cl_chk.get("is_clone", false)) and bool(cl_chk.get("alive", false)) and int(cl_chk.get("_clone_owner_uid", -2)) == my_uid_pc:
					alive_clones += 1
			if alive_clones < 2:
				_spawn_reborn_clone(a)
				RebornHooks.record_proc(_skills.imprint_procs, "phantom_clone")
	if oil_ignited:
		var tp_oil := tgt_node.position
		if _can_emit_proc_vfx("oil_ignite", 0.18):
			_spawn_skill_vfx("oil_ignite", "", tp_oil, tp_oil, BOARD_SCALE)
		var oil_splash := maxi(8, int(roundf(float(a["atk"]) * 0.25)))
		for other_o in _actors:
			if not bool(other_o["ally"]) and bool(other_o["alive"]) and other_o != target:
				var op_o := (other_o["node"] as Node3D).position
				if op_o.distance_to(tp_oil) <= 1.45 * BOARD_SCALE:
					_damage_actor(other_o, oil_splash, "fire", (op_o - tp_oil).normalized(), true, a)
					if bool(other_o["alive"]):
						_skills.apply_burn_stacks(other_o, 1, a, _actors, syn, BOARD_SCALE, _skill_damage_proxy, _spawn_vfx_ring, _spawn_damage_floater, _spawn_skill_vfx)
	if a["ally"] and float(a.get("lifesteal", 0.0)) > 0.0 and bool(a.get("alive", false)):
		var heal_ls := maxi(2, int(roundf(float(dmg) * float(a["lifesteal"]))))
		RelicHooks.apply_ally_heal(a, heal_ls, _overtime_active)
		_sync_hp_bar(a)
	if a["ally"] and imps.has("shadow_predator") and (float(target.get("range", 1.3)) >= 2.2 or bool(target.get("is_boss", false))) and bool(a.get("alive", false)):
		var sp_heal := maxi(2, int(roundf(float(dmg) * 0.35 * ImprintHooks.imprint_mult(a, "shadow_predator"))))
		RelicHooks.apply_ally_heal(a, sp_heal, _overtime_active)
		ImprintHooks.record_proc(_skills.imprint_procs, "shadow_predator")
		_sync_hp_bar(a)
	if a["ally"] and bool(target.get("alive", false)):
		var burn_add := (1 if fire_lv >= 2 else 0) + (1 if imps.has("burn_edge") else 0) + (1 if imps.has("alchemical_flame") else 0) + (1 if tgt_tile == "oil" and fire_lv >= 2 else 0)
		if burn_add > 0:
			_skills.apply_burn_stacks(target, burn_add, a, _actors, syn, BOARD_SCALE, _skill_damage_proxy, _spawn_vfx_ring, _spawn_damage_floater, _spawn_skill_vfx)
		if (frost_lv >= 2 or rt_a == "frost_stormer") and bool(target.get("alive", false)):
			_skills.check_frost_shatter(target, a, _actors, syn, BOARD_SCALE, _skill_damage_proxy, _spawn_vfx_ring, _spawn_damage_floater, _spawn_skill_vfx)
	if not a["ally"] and String(GameCatalog.ENEMIES.get(String(a.get("id", "")), {}).get("enemy_role", "")) == "mortar":
		var tp_m := tgt_node.position
		_spawn_skill_vfx("magma_splash", "", tp_m, tp_m, BOARD_SCALE)
		for other in _actors:
			if other["ally"] and bool(other["alive"]) and other != target:
				var op_m := (other["node"] as Node3D).position
				if op_m.distance_to(tp_m) <= 1.25 * BOARD_SCALE:
					_damage_actor(other, maxi(4, int(roundf(float(dmg) * 0.45))), "ally", (op_m - tp_m).normalized(), true, a)
	if from_projectile and rolled_crit and bool(a["ally"]) and not bool(target.get("is_boss", false)) and bool(target.get("alive", false)) and hit_dir.length_squared() > 0.001 and is_instance_valid(tgt_node):
		tgt_node.position.x = clampf(tgt_node.position.x + hit_dir.x * 0.10, -1.88, 1.88)
		tgt_node.position.z = clampf(tgt_node.position.z + hit_dir.z * 0.10, -1.26, 1.26)
	if a["ally"] and fire_lv >= 4:
		var tp := tgt_node.position
		if _can_emit_proc_vfx("fire4_ring", 0.18):
			_spawn_vfx_ring(tp + Vector3(0.0, 0.26, 0.0), Color("#ff6b35"), 0.22, 1.15, 0.22)
		var fire4_splash := maxi(8, int(roundf(float(a["atk"]) * 0.28)))
		for other in _actors:
			if not other["ally"] and bool(other["alive"]) and other != target:
				var op := (other["node"] as Node3D).position
				if op.distance_to(tp) <= 1.25 * BOARD_SCALE:
					_damage_actor(other, fire4_splash, "fire", (op - tp).normalized(), false, a)
	if a["ally"] and volt_lv >= 2 and int(a["atk_count"]) % 3 == 0:
		var tp_v := tgt_node.position
		var orig_burn_v := int(target.get("burn_stacks", 0))
		var do_arc_v := RunState.has_relic("arc_ignition") and orig_burn_v > 0
		var max_chains := 3 if volt_lv >= 4 else 1
		var chain_dmg := maxi(18, int(roundf(float(a["atk"]) * 0.90))) if volt_lv >= 4 else maxi(10, int(roundf(float(a["atk"]) * 0.55)))
		var chained := 0
		for other in _actors:
			if not other["ally"] and bool(other["alive"]) and other != target:
				var op_v := (other["node"] as Node3D).position
				if op_v.distance_to(tp_v) <= 2.15 * BOARD_SCALE:
					_spawn_lightning_arc(tp_v + Vector3(0.0, 0.50, 0.0), op_v + Vector3(0.0, 0.50, 0.0))
					other["stun_t"] = maxf(float(other.get("stun_t", 0.0)), 0.35 if volt_lv >= 4 else 0.25)
					_damage_actor(other, chain_dmg, "volt", (op_v - tp_v).normalized(), false, a)
					if do_arc_v:
						other["burn_stacks"] = mini(4, maxi(int(other.get("burn_stacks", 0)), orig_burn_v))
						RelicHooks.record_proc(_skills.imprint_procs, "arc_ignition")
					chained += 1
					if chained >= max_chains:
						break
	AudioManager.play_sfx_at_world_x("crit" if is_heavy else "hit", tgt_node.position.x if is_instance_valid(tgt_node) else 0.0, 2.8, randf_range(0.92, 1.12))


func step_qa_frame(dt: float) -> void:
	## Review-only stepped-clock hook: advances combat logic, VFX, and baked AnimationPlayers in lockstep.
	_in_qa_step = true
	_process(dt)
	_in_qa_step = false
	for a in _actors:
		var ap: AnimationPlayer = a.get("anim_player") as AnimationPlayer
		if ap != null and is_instance_valid(ap) and ap.is_playing():
			ap.advance(dt * ap.speed_scale)


func _spawn_vfx_ring(pos: Vector3, col: Color, start_s: float, end_s: float, dur: float) -> void:
	_combat_vfx.spawn_ring_burst(pos, col, start_s, end_s, dur)


func _spawn_lightning_arc(from_pos: Vector3, to_pos: Vector3) -> void:
	_combat_vfx.spawn_jagged_lightning(from_pos, to_pos, Color("#ffffff"), Color("#7dd3fc"), 0.20)


func _pop_actor_scale(actor: Dictionary) -> void:
	var vp: Node3D = actor.get("visual_pivot") as Node3D
	if vp == null or not is_instance_valid(vp) or not is_inside_tree():
		return
	vp.scale = Vector3(1.26, 0.78, 1.26)
	var tw := create_tween()
	tw.tween_property(vp, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _can_emit_proc_vfx(kind: String, cooldown: float = 0.18) -> bool:
	var last_t := float(_proc_vfx_cd.get(kind, -10.0))
	if _battle_timer - last_t < cooldown:
		return false
	_proc_vfx_cd[kind] = _battle_timer
	return true


func _spawn_skill_vfx(kind: String, branch: String, from_pos: Vector3, to_pos: Vector3, b_scale: float) -> void:
	AudioManager.play_skill_sfx(kind)
	if kind in ["taunt_slam", "frost_volley", "glacial_thrust", "meteor_ignition", "volt_charge", "flash_execute"]:
		_combat_vfx.spawn_hero_skill_vfx(kind, branch, from_pos, to_pos, b_scale)
		var is_heavy_ult := kind in ["taunt_slam", "meteor_ignition", "volt_charge", "flash_execute"]
		var do_ult_stop := is_heavy_ult and _hitstop_cd <= 0.0 and not _in_qa_step
		if do_ult_stop:
			_hitstop_cd = 0.55
		var ult_col := Color("#7ce8ff") if kind in ["volt_charge", "frost_volley", "glacial_thrust"] else Color("#ffd86b")
		FeedbackBus.trigger("large" if is_heavy_ult else "medium", to_pos, {
			"trauma_scale": 0.62 if is_heavy_ult else 0.16,
			"hit_stop": 0.048 if do_ult_stop else 0.0,
			"slow_scale": 0.22,
			"skip_hit_stop": not do_ult_stop,
			"ult_dim": 0.34 if is_heavy_ult else 0.0,
			"flash_color": ult_col,
			"skip_duck": not is_heavy_ult,
		})
		if is_heavy_ult and DisplayServer.get_name() != "headless":
			EventBus.camera_zoom_punch_requested.emit(-3.4, 0.26)
	else:
		_combat_vfx.spawn_synergy_proc_vfx(kind, to_pos, b_scale)
		if kind in ["fire_detonate", "frost_shatter", "overclock_overtime"]:
			FeedbackBus.trigger("small", to_pos, {
				"trauma_scale": 0.65 if kind == "overclock_overtime" else 0.18,
				"skip_hit_stop": true,
			})


func _spawn_damage_floater(world_pos: Vector3, text_str: String, kind: String = "normal") -> void:
	if _vfx_root == null or _active_floaters >= MAX_ACTIVE_FLOATERS:
		return
	# Filter noisy normal chip hits when combat is busy so crits/skills/breaks stay crystal clear
	if kind == "normal" and _active_floaters >= 3:
		return
	var use_lg := kind in ["crit", "fire", "volt", "enrage"]
	if _floater_pool_sm.is_empty() or _floater_pool_lg.is_empty():
		_init_floater_pool()
	var pool: Array[Label3D] = _floater_pool_lg if use_lg else _floater_pool_sm
	if pool.is_empty():
		pool.append(_make_floater_label("lg", 48, 15) if use_lg else _make_floater_label("sm", 32, 11))
	_active_floaters += 1
	var lbl: Label3D = pool.pop_back()
	lbl.text = text_str
	lbl.outline_modulate = Color("#0d0705")
	var col := Color(1.0, 0.98, 0.94, 0.95)
	var rise := 0.54
	var dur := 0.40
	var peak_s := 1.08
	var end_s := 0.92
	var y_boost := 0.0
	match kind:
		"crit":
			col = Color("#ffe45e")
			lbl.outline_modulate = Color("#92400e")
			rise = 0.88
			dur = 0.74
			peak_s = 1.48
			end_s = 0.96
			y_boost = 0.18
		"fire":
			col = Color("#ff7847")
			rise = 0.68
			dur = 0.58
			peak_s = 1.05
			end_s = 0.78
			y_boost = 0.08
		"volt":
			col = Color("#ffe040")
			rise = 0.72
			dur = 0.60
			peak_s = 1.08
			end_s = 0.80
			y_boost = 0.10
		"shield":
			col = Color(0.37, 0.95, 0.90, 0.96)
			rise = 0.50
			dur = 0.46
		"ally", "boss_sw":
			col = Color("#ff6b7a") if kind == "boss_sw" else Color(1.0, 0.46, 0.52, 0.96)
			rise = 0.56
			dur = 0.50
			peak_s = 1.32 if kind == "boss_sw" else 1.08
		"enrage":
			col = Color("#ff3b4a")
			rise = 0.96
			dur = 0.92
			peak_s = 1.56
			end_s = 1.08
			y_boost = 0.24
	lbl.modulate = col
	var lane: Vector3 = FLOATER_LANES[_floater_slot % FLOATER_LANES.size()]
	_floater_slot += 1
	var jitter := lane + Vector3(randf_range(-0.03, 0.03), y_boost, randf_range(-0.03, 0.03))
	var start_pos := world_pos + Vector3(0.0, 0.12, 0.0) + jitter
	lbl.position = start_pos
	lbl.scale = Vector3.ONE * 0.55
	if lbl.get_parent() == null:
		_vfx_root.add_child(lbl)
	lbl.visible = true
	_active_floater_anims.append({
		"lbl": lbl,
		"age": 0.0,
		"dur": dur,
		"start_pos": start_pos,
		"delta_pos": Vector3(lane.x * 0.42, rise, 0.0),
		"peak_s": peak_s,
		"end_s": end_s,
		"base_a": col.a,
		"outline_a": 1.0,
	})


func _sync_hp_bar(actor: Dictionary) -> void:
	var bar: MeshInstance3D = actor.get("hp_bar")
	if not is_instance_valid(bar):
		return
	var max_hp := maxf(1.0, float(actor["max_hp"]))
	var hp_r := clampf(float(actor["hp"]) / max_hp, 0.0, 1.0)
	var tr := clampf(float(actor.get("trail_ratio", hp_r)), hp_r, 1.0)
	var sh_r := clampf(float(actor.get("shield", 0)) / max_hp, 0.0, 1.0)
	if bar.material_override is ShaderMaterial:
		var sm := bar.material_override as ShaderMaterial
		if bool(actor.get("is_boss", false)):
			var max_p := maxf(1.0, float(actor.get("max_poise", 100.0)))
			var p_r := clampf(float(actor.get("poise", max_p)) / max_p, 0.0, 1.0)
			var is_stg := bool(actor.get("staggered", false))
			sm.set_shader_parameter("mana_ratio", 0.002 if is_stg else maxf(0.002, p_r))
			sm.set_shader_parameter("mana_color", Color("#fef08a") if is_stg else Color("#f59e0b"))
		else:
			var max_m := float(actor.get("max_mana", 0.0))
			var mana_r := clampf(float(actor.get("mana", 0.0)) / max_m, 0.0, 1.0) if (bool(actor.get("ally", false)) and max_m > 0.0) else 0.0
			sm.set_shader_parameter("mana_ratio", mana_r)
		sm.set_shader_parameter("fill_ratio", hp_r)
		sm.set_shader_parameter("trail_ratio", tr)
		sm.set_shader_parameter("shield_ratio", sh_r)
	else:
		bar.scale.x = maxf(0.02, hp_r)


func _play_death_pop(target: Dictionary) -> void:
	BattleWeaponSockets.play_rig_anim(target, "death", true, _speed_mult)
	var n: Node3D = target["node"]
	if not is_instance_valid(n):
		return
	var is_boss_u := bool(target.get("is_boss", false))
	var is_ally_u := bool(target["ally"])
	if is_ally_u and _first_ally_fallen_name == "":
		_first_ally_fallen_name = String(target.get("name", ""))
	var ring_col := Color("#ef4444") if is_ally_u else (Color("#ffd859") if is_boss_u else Color("#fb923c"))
	_spawn_vfx_ring(n.position + Vector3(0.0, 0.25, 0.0), ring_col, 0.4 if is_boss_u else 0.24, 2.6 if is_boss_u else 1.10, 0.36 if is_boss_u else 0.20)
	if is_boss_u:
		_spawn_vfx_ring(n.position + Vector3(0.0, 0.42, 0.0), Color("#ff5a2a"), 0.5, 3.2, 0.42)
		FeedbackBus.trigger("large", n.position, {"sfx": "jackpot", "pitch": 1.05, "hit_stop": 0.055, "slow_scale": 0.28, "skip_hit_stop": _in_qa_step})
	if _vfx_root == null:
		n.visible = false
		return
	var bar: MeshInstance3D = target.get("hp_bar")
	if is_instance_valid(bar):
		bar.visible = false
	var vp: Node3D = target.get("visual_pivot")
	if is_instance_valid(vp):
		var dtw := n.create_tween().set_parallel(true)
		dtw.tween_property(vp, "scale", Vector3(1.32, 0.35, 1.32), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		dtw.tween_property(vp, "scale", Vector3(0.02, 0.02, 0.02), 0.14).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		dtw.tween_property(vp, "position:y", 0.26, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		dtw.chain().tween_callback(n.hide)
	else:
		n.visible = false


func _skill_damage_proxy(target: Dictionary, amount: int, dmg_kind: String, hit_dir: Vector3, source: Dictionary) -> void:
	var final_amt := amount
	if dmg_kind == "fire" and not bool(target.get("ally", false)) and RunState.has_relic("ember_core"):
		final_amt = int(roundf(float(final_amt) * 1.25))
	if not bool(target.get("ally", false)) and RunState.has_relic("broken_spring"):
		final_amt = int(roundf(float(final_amt) * 1.60))
		RelicHooks.record_proc(_skills.imprint_procs, "broken_spring")
	if not bool(target.get("ally", false)) and not source.is_empty() and (source.get("imprints", []) as Array).has("arcane_executioner"):
		var hp_r := float(target.get("hp", 0)) / maxf(1.0, float(target.get("max_hp", 1)))
		if hp_r <= 0.50:
			final_amt = int(roundf(float(final_amt) * (1.0 + 0.65 * ImprintHooks.imprint_mult(source, "arcane_executioner"))))
			ImprintHooks.record_proc(_skills.imprint_procs, "arcane_executioner")
	_damage_actor(target, final_amt, dmg_kind, hit_dir, false, source)


func _damage_actor(target: Dictionary, amount: int, dmg_kind: String = "normal", hit_dir: Vector3 = Vector3.ZERO, skip_extra_sparks: bool = false, attacker: Dictionary = {}) -> void:
	if not bool(target["alive"]):
		return
	var cryo_amp := 1.15 if ((not bool(target["ally"])) and RunState.has_relic("cryo_prism") and (float(target.get("slow_t", 0.0)) > 0.0 or float(target.get("gem_slow_t", 0.0)) > 0.0)) else 1.0
	var focus_amp := FOCUS_TARGET_VULN_MULT if ((not bool(target["ally"])) and _focus_target_uid >= 0 and int(target.get("uid", -2)) == _focus_target_uid) else 1.0
	var eff_amount := int(roundf(float(amount) * float(target.get("vuln_mult", 1.0)) * cryo_amp * focus_amp * (1.0 - float(target.get("aura_dr", 0.0)))))
	var gp := {"outcome": "none", "dmg_mult": 1.0, "riposte": false, "in_arc": false, "window_active": false, "riposte_dmg_mult": 0.0}
	if not bool(target["ally"]) and dmg_kind == "volt":
		target["shocked_t"] = maxf(float(target.get("shocked_t", 0.0)), 3.0)
	if bool(target["ally"]) and dmg_kind != "guard_redirect" and dmg_kind != "citadel_redirect":
		var cit := RebornHooks.get_citadel_guardian(target, _actors)
		if not cit.is_empty():
			var redir_c := maxi(1, int(roundf(float(eff_amount) * 0.30)))
			eff_amount = maxi(1, eff_amount - redir_c)
			RebornHooks.record_proc(_skills.imprint_procs, "immortal_citadel")
			_damage_actor(cit, redir_c, "citadel_redirect", Vector3.ZERO, true, attacker)
		var guard: Variant = target.get("guarded_by", null)
		if guard is Dictionary and bool((guard as Dictionary).get("alive", false)) and guard != target:
			var redir := maxi(1, int(roundf(float(eff_amount) * 0.35)))
			eff_amount = maxi(1, eff_amount - redir)
			_damage_actor(guard as Dictionary, redir, "guard_redirect", Vector3.ZERO, true, attacker)
		gp = evaluate_guard_parry(target, attacker, dmg_kind, _battle_timer)
		if float(gp["dmg_mult"]) < 0.999:
			eff_amount = maxi(1, int(roundf(float(eff_amount) * float(gp["dmg_mult"]))))
		if bool(target.get("tile_aegis_first_hit", false)) and (dmg_kind in ["crit", "fire", "frost", "volt", "boss_sw"] or eff_amount >= maxi(8, int(roundf(float(target.get("max_hp", 100)) * 0.14)))):
			target["tile_aegis_first_hit"] = false
			var dr := float(GameCatalog.BOARD_TILES["brass_aegis"].get("first_hit_dr", 0.50))
			eff_amount = maxi(1, int(roundf(float(eff_amount) * (1.0 - dr))))
			var an_dr: Node3D = target.get("node", null)
			if is_instance_valid(an_dr):
				_spawn_damage_floater(an_dr.position + Vector3(0.0, 1.38, 0.0), "방벽 -40%!", "shield")
	elif not bool(target["ally"]) and bool(target.get("staggered", false)):
		eff_amount = int(roundf(float(eff_amount) * float(target.get("stagger_vuln_mult", 1.35))))
	if not bool(target["ally"]) and RunState.has_relic("elemental_prism") and RebornHooks.count_debuff_types(target) >= 3:
		eff_amount = int(roundf(float(eff_amount) * 1.45))
		RelicHooks.record_proc(_skills.imprint_procs, "elemental_prism")
	var tgt_imps: Array = target.get("imprints", [])
	var has_reactive := bool(target.get("ally", false)) and tgt_imps.has("reactive_aegis")
	var has_mirror_p := bool(target.get("ally", false)) and RunState.has_relic("mirror_plate")
	if has_reactive and int(target.get("shield", 0)) > 0:
		eff_amount = maxi(1, int(roundf(float(eff_amount) * 0.75)))
	var is_true_dmg := (dmg_kind == "true")
	var armor := 0 if bool(target.get("reborn_zero_armor", false)) else int(target.get("armor", 0))
	var eff_armor := 0.0 if is_true_dmg else (float(armor) * (0.5 if dmg_kind in ["fire", "frost", "volt", "skill"] else 1.0))
	var rem := maxi(2, int(roundf(float(eff_amount) * (100.0 / (100.0 + eff_armor))))) if eff_armor > 0.0 else eff_amount
	var prev_shield := int(target["shield"])
	if has_reactive and prev_shield > 0:
		target["_reactive_shield_peak"] = maxi(int(target.get("_reactive_shield_peak", 0)), prev_shield)
	if has_mirror_p and prev_shield > 0:
		target["_mirror_shield_peak"] = maxi(int(target.get("_mirror_shield_peak", 0)), prev_shield)
	var absorbed := 0
	if prev_shield > 0 and not is_true_dmg:
		absorbed = mini(prev_shield, rem)
		target["shield"] = prev_shield - absorbed
		rem -= absorbed
	target["hp"] = maxi(0, int(target["hp"]) - rem)
	var ally_tanked := rem + absorbed
	if bool(target.get("ally", false)) and ally_tanked > 0:
		var tkey := String(target.get("dps_key", String(target.get("id", ""))))
		_ally_damage_taken[tkey] = int(_ally_damage_taken.get(tkey, 0)) + ally_tanked
	var total_dealt := rem + absorbed
	if not bool(target["ally"]):
		_battle_damage_dealt += total_dealt
		_skills.record_damage(attacker, total_dealt)
	elif total_dealt > 0:
		var dmg_ratio := float(total_dealt) / maxf(1.0, float(target.get("max_hp", 100)))
		_skills.gain_mana(target, clampf(3.0 + dmg_ratio * 28.0, 3.0, 14.0))
	target["hit_t"] = 1.0
	target["hit_flash_t"] = 0.085
	_set_actor_hit_flash(target, true)
	BattleWeaponSockets.play_rig_anim(target, "hit", false, _speed_mult)
	if hit_dir.length_squared() > 0.001:
		target["recoil_dir"] = Vector3(hit_dir.x, 0.0, hit_dir.z).normalized()
	target["trail_hold_t"] = 0.14
	_sync_hp_bar(target)

	var tn: Node3D = target["node"]
	if is_instance_valid(tn):
		if not skip_extra_sparks:
			_combat_vfx.spawn_target_hit_sparks(tn.position + Vector3(0.0, 0.44, 0.0), hit_dir, dmg_kind, bool(target["ally"]))
		var floater_pos := tn.position + Vector3(0.0, float(target.get("hp_bar_y", 1.15)) + 0.18, 0.0)
		if absorbed > 0 and rem <= 0:
			_spawn_damage_floater(floater_pos, "[%d]" % absorbed, "shield")
		else:
			var fk: String = "ally" if bool(target["ally"]) and dmg_kind != "boss_sw" else dmg_kind
			var txt: String = "%d!" % rem if fk == "crit" else ("*%d" % rem if fk == "volt" else ("-%d" % rem if bool(target["ally"]) else "%d" % rem))
			_spawn_damage_floater(floater_pos, txt, fk)
			if absorbed > 0:
				_spawn_damage_floater(floater_pos + Vector3(0.0, 0.18, 0.0), "[%d]" % absorbed, "shield")

	# Frontline Guard / Parry Riposte reaction
	if String(gp["outcome"]) == "parry":
		target["parry_consumed"] = true
		var p_rec := {
			"t": _battle_timer,
			"defender_id": String(target.get("id", "")),
			"attacker_id": String(attacker.get("id", "")),
			"kind": dmg_kind,
			"outcome": "parry",
		}
		if _parry_log.size() < 96:
			_parry_log.append(p_rec)
		_skills.gain_mana(target, 6.0)
		_smash_charge = minf(1.0, _smash_charge + 0.09)
		EventBus.hero_parry_triggered.emit(p_rec.duplicate(false))
		AudioManager.play_combat_sfx("parry_clang")
		if DisplayServer.get_name() != "headless":
			EventBus.camera_zoom_punch_requested.emit(-1.8, 0.16)
		if is_instance_valid(tn):
			_combat_vfx.spawn_target_hit_sparks(tn.position + Vector3(0.0, 0.44, 0.0), -hit_dir, "crit", false)
			_spawn_damage_floater(tn.position + Vector3(0.0, float(target.get("hp_bar_y", 1.15)) + 0.34, 0.0), "[패링!]", "crit")
		if not attacker.is_empty() and bool(attacker.get("alive", false)) and dmg_kind != "parry_riposte":
			var riposte_dmg := maxi(4, int(roundf(float(target["atk"]) * float(gp["riposte_dmg_mult"]))))
			if not bool(attacker.get("is_boss", false)):
				attacker["stun_t"] = maxf(float(attacker.get("stun_t", 0.0)), 0.35)
			_damage_actor(attacker, riposte_dmg, "parry_riposte", -hit_dir, true, target)

	# Boss Poise accumulation & Break check (living boss only; zero duplicate same-tick breaks)
	if not bool(target["ally"]) and bool(target.get("is_boss", false)) and int(target["hp"]) > 0:
		var p_dmg := BattleBossController.get_poise_damage_for_kind(dmg_kind)
		if p_dmg > 0.0:
			var brk_hit := _boss_ctrl.apply_poise_damage(target, p_dmg, dmg_kind, _battle_timer, _spawn_damage_floater, _in_qa_step)
			if bool(brk_hit.get("broken", false)):
				_on_boss_poise_broken()
			_sync_hp_bar(target)

	# Iron Bulwark Shield-Break shockwave + Thorns reflection
	if prev_shield > 0 and int(target["shield"]) <= 0 and bool(target.get("had_bulwark_shield", false)) and is_instance_valid(tn):
		target["had_bulwark_shield"] = false
		_spawn_vfx_ring(tn.position + Vector3(0.0, 0.25, 0.0), Color("#38bdf8"), 0.35, 2.3, 0.32)
		for f in _actors:
			if not f["ally"] and bool(f["alive"]):
				var fp: Vector3 = (f["node"] as Node3D).position
				if fp.distance_to(tn.position) <= 1.55 * BOARD_SCALE:
					f["stun_t"] = maxf(float(f.get("stun_t", 0.0)), 0.85)
					var sb_dmg := maxi(14, int(roundf(float(target.get("max_hp", 160)) * 0.10)))
					_damage_actor(f, sb_dmg, "crit", (fp - tn.position).normalized(), true, target)
	# Reactive Aegis Legendary shield-break shockwave (ICD-guarded)
	if has_reactive and prev_shield > 0 and int(target["shield"]) <= 0 and float(target.get("_reactive_aegis_cd", 0.0)) <= 0.0 and is_instance_valid(tn):
		var peak_sh := maxi(prev_shield, int(target.get("_reactive_shield_peak", prev_shield)))
		target["_reactive_shield_peak"] = 0
		target["_reactive_aegis_cd"] = 1.5
		ImprintHooks.record_proc(_skills.imprint_procs, "reactive_aegis")
		var ra_dmg := clampi(int(roundf(float(peak_sh) * 1.60 * ImprintHooks.imprint_mult(target, "reactive_aegis"))), 18, maxi(18, int(roundf(float(target.get("max_hp", 100)) * 1.8))))
		_spawn_vfx_ring(tn.position + Vector3(0.0, 0.28, 0.0), Color("#60a5fa"), 0.35, 2.55, 0.34)
		_spawn_damage_floater(tn.position + Vector3(0.0, 1.48, 0.0), "★ 충격 방벽 %d!" % ra_dmg, "crit")
		for f_ra in _actors:
			if not bool(f_ra["ally"]) and bool(f_ra["alive"]):
				var fp_ra: Vector3 = (f_ra["node"] as Node3D).position
				if fp_ra.distance_to(tn.position) <= 1.75 * BOARD_SCALE:
					var st_dur := 0.45 if bool(f_ra.get("is_boss", false)) else 1.2
					f_ra["stun_t"] = maxf(float(f_ra.get("stun_t", 0.0)), st_dur)
					_damage_actor(f_ra, ra_dmg, "volt", (fp_ra - tn.position).normalized(), true, target)
	if has_mirror_p and prev_shield > 0 and int(target["shield"]) <= 0 and float(target.get("_mirror_plate_cd", 0.0)) <= 0.0 and is_instance_valid(tn):
		var peak_mp := maxi(prev_shield, int(target.get("_mirror_shield_peak", prev_shield)))
		target["_mirror_shield_peak"] = 0
		target["_mirror_plate_cd"] = 1.0
		RelicHooks.record_proc(_skills.imprint_procs, "mirror_plate")
		var mp_dmg := clampi(int(roundf(float(peak_mp) * 1.80)), 16, maxi(16, int(roundf(float(target.get("max_hp", 100)) * 1.5))))
		_spawn_vfx_ring(tn.position + Vector3(0.0, 0.28, 0.0), Color("#60a5fa"), 0.35, 2.45, 0.32)
		for f_mp in _actors:
			if not bool(f_mp["ally"]) and bool(f_mp["alive"]):
				var fp_mp: Vector3 = (f_mp["node"] as Node3D).position
				if fp_mp.distance_to(tn.position) <= 1.85 * BOARD_SCALE:
					_damage_actor(f_mp, mp_dmg, "volt", (fp_mp - tn.position).normalized(), true, target)
	var thorns := int(target.get("thorns", 0))
	if thorns > 0 and not attacker.is_empty() and bool(attacker.get("alive", false)) and dmg_kind != "thorns" and dmg_kind != "guard_redirect" and dmg_kind != "citadel_redirect":
		var eff_thorns := thorns
		var has_bt := bool(target.get("ally", false)) and tgt_imps.has("bloodthorn_plate")
		if has_bt:
			eff_thorns = maxi(1, int(roundf(float(thorns) * 2.2 * ImprintHooks.imprint_mult(target, "bloodthorn_plate"))))
			ImprintHooks.record_proc(_skills.imprint_procs, "bloodthorn_plate")
		if bool(target.get("ally", false)) and String(target.get("reborn_trait", "")) == "immortal_citadel":
			var miss_r := clampf(1.0 - float(target.get("hp", 0)) / maxf(1.0, float(target.get("max_hp", 1))), 0.0, 1.0)
			eff_thorns = maxi(1, int(roundf(float(eff_thorns) * (1.0 + 2.50 * miss_r))))
			RebornHooks.record_proc(_skills.imprint_procs, "immortal_citadel")
		_damage_actor(attacker, eff_thorns, "thorns", -hit_dir, true, target)
		if has_bt and bool(target.get("alive", false)):
			var bt_heal := maxi(1, int(eff_thorns / 2)) if _overtime_active else eff_thorns
			if RunState.has_relic("compressed_armor"):
				RelicHooks.apply_ally_heal(target, eff_thorns, _overtime_active)
			else:
				var cur_hp_bt := int(target["hp"])
				var max_hp_bt := int(target["max_hp"])
				var new_hp_bt := cur_hp_bt + bt_heal
				if new_hp_bt > max_hp_bt:
					var overheal := new_hp_bt - max_hp_bt
					target["hp"] = max_hp_bt
					target["shield"] = mini(max_hp_bt, int(target.get("shield", 0)) + overheal)
				else:
					target["hp"] = new_hp_bt
			_sync_hp_bar(target)
	if bool(target.get("ally", false)) and tgt_imps.has("magma_carapace") and not attacker.is_empty() and not bool(attacker.get("ally", true)) and bool(attacker.get("alive", false)) and dmg_kind != "thorns" and dmg_kind != "guard_redirect" and float(target.get("magma_burn_cd", 0.0)) <= 0.0:
		target["magma_burn_cd"] = 0.40
		ImprintHooks.record_proc(_skills.imprint_procs, "magma_carapace")
		var mc_syn := _cached_battle_syn if not _cached_battle_syn.is_empty() else RunState.compute_active_synergies()
		_skills.apply_burn_stacks(attacker, 2, target, _actors, mc_syn, BOARD_SCALE, _skill_damage_proxy, _spawn_vfx_ring, _spawn_damage_floater, _spawn_skill_vfx)

	if int(target["hp"]) <= 0:
		target["alive"] = false
		if is_instance_valid(tn):
			var kill_syn := _cached_battle_syn if not _cached_battle_syn.is_empty() else RunState.compute_active_synergies()
			if not bool(target["ally"]) and _in_battle:
				if _elite_affix_active == "overheat_spring" or RunState.active_elite_affixes.has("overheat_spring"):
					_combat_vfx.spawn_ring_burst(tn.position + Vector3(0.0, 0.22, 0.0), Color("#ff5a1f"), 0.28, 1.75, 0.30)
					for aa_b in _actors:
						if bool(aa_b.get("ally", false)) and bool(aa_b.get("alive", false)):
							var an_b: Node3D = aa_b["node"] as Node3D
							if is_instance_valid(an_b) and an_b.position.distance_to(tn.position) <= 1.85:
								var blast_d := maxi(4, int(roundf(float(aa_b["max_hp"]) * 0.10)))
								aa_b["hp"] = maxi(1, int(aa_b["hp"]) - blast_d)
								_sync_hp_bar(aa_b)
								_spawn_damage_floater(an_b.position + Vector3(0.0, 1.28, 0.0), "-%d 과열폭발" % blast_d, "fire")
				_spawn_field_drop(tn.position, bool(target.get("is_boss", false)))
				_skills.on_enemy_killed(attacker, kill_syn, _spawn_damage_floater)
				ImprintHooks.on_enemy_killed_legendary(attacker, target, bool(attacker.get("_last_hit_was_crit", false)), bool(attacker.get("_in_skill_cast", false)), _spawn_damage_floater, _sync_hp_bar, _skills.imprint_procs)
				if RunState.has_relic("mana_vampire") and not attacker.is_empty() and bool(attacker.get("ally", false)) and bool(attacker.get("alive", false)) and float(attacker.get("_mana_vamp_cd", 0.0)) <= 0.0:
					attacker["mana"] = float(attacker.get("max_mana", 0.0))
					attacker["_mana_vamp_cd"] = 1.5
					_sync_hp_bar(attacker)
					RelicHooks.record_proc(_skills.imprint_procs, "mana_vampire")
				if RunState.has_relic("frost_nova_core") and (float(target.get("slow_t", 0.0)) > 0.0 or float(target.get("gem_slow_t", 0.0)) > 0.0):
					_spawn_vfx_ring(tn.position + Vector3(0.0, 0.24, 0.0), Color("#22d3ee"), 0.30, 2.20, 0.34)
					RelicHooks.record_proc(_skills.imprint_procs, "frost_nova_core")
					for f_fn in _actors:
						if not bool(f_fn["ally"]) and bool(f_fn["alive"]) and f_fn != target:
							var fn_n: Node3D = f_fn["node"] as Node3D
							if is_instance_valid(fn_n) and fn_n.position.distance_to(tn.position) <= 2.0 * TILE_SIZE:
								f_fn["stun_t"] = maxf(float(f_fn.get("stun_t", 0.0)), 2.0)
								f_fn["slow_t"] = maxf(float(f_fn.get("slow_t", 0.0)), 2.5)
								f_fn["vuln_mult"] = maxf(float(f_fn.get("vuln_mult", 1.0)), 1.25)
				_smash_charge = minf(1.0, _smash_charge + 0.07)
				if _focus_target_uid >= 0 and int(target.get("uid", -1)) == _focus_target_uid:
					clear_focus_target()
					for aa_f in _actors:
						if bool(aa_f.get("ally", false)) and bool(aa_f.get("alive", false)):
							_skills.gain_mana(aa_f, 6.0)
							_sync_hp_bar(aa_f)
					_spawn_damage_floater(tn.position + Vector3(0.0, 1.48, 0.0), "[표적 처치! 마나+6]", "volt")
				_kill_streak += 1
				_kill_streak_t = KILL_COMBO_WINDOW_S
				if _kill_streak >= 2:
					AudioManager.play_combat_sfx("combo_kill", _kill_streak)
					var c_mana := 8.0 if _kill_streak >= 4 else (6.0 if _kill_streak >= 3 else 4.0)
					var c_lbl := "★ %d연쇄 폭주!" % _kill_streak if _kill_streak >= 4 else ("★ %d연쇄 콤보! 공속↑" % _kill_streak if _kill_streak >= 3 else "%d연쇄!" % _kill_streak)
					for aa_c in _actors:
						if bool(aa_c.get("ally", false)) and bool(aa_c.get("alive", false)):
							_skills.gain_mana(aa_c, c_mana)
							_sync_hp_bar(aa_c)
					if _kill_streak >= 3:
						_combo_haste_t = 2.5
						RunState.add_fever_charge(0.07 if _kill_streak >= 4 else 0.04)
					if _kill_streak >= 4 and DisplayServer.get_name() != "headless":
						EventBus.camera_zoom_punch_requested.emit(-2.4, 0.20)
					_spawn_damage_floater(tn.position + Vector3(0.0, 1.32, 0.0), c_lbl, "crit" if _kill_streak >= 3 else "volt")
					EventBus.battle_combo_changed.emit(_kill_streak, c_lbl)
				var foes_left := 0
				var allies_left := 0
				for chk in _actors:
					if bool(chk.get("alive", false)) and not bool(chk.get("bench_preview", false)):
						if bool(chk["ally"]):
							allies_left += 1
						else:
							foes_left += 1
				if foes_left == 0 and allies_left > 0 and not _in_qa_step:
					FeedbackBus.trigger("large", tn.position, {"hit_stop": 0.11, "slow_scale": 0.16, "trauma_scale": 0.85, "skip_hit_stop": false})
					if DisplayServer.get_name() != "headless":
						EventBus.camera_zoom_punch_requested.emit(-4.6, 0.34)
			elif bool(target.get("is_drone", false)) and _in_battle:
				var cw_cur := maxi(int(target.get("cw_lv", 0)), int(kill_syn.get("clockwork", 0)))
				if cw_cur >= 2:
					_spawn_vfx_ring(tn.position + Vector3(0.0, 0.24, 0.0), Color("#f97316"), 0.35, 2.55, 0.34)
					_spawn_damage_floater(tn.position + Vector3(0.0, 1.12, 0.0), "★ 드론 자폭!", "fire")
					for foe in _actors:
						if not bool(foe["ally"]) and bool(foe["alive"]):
							var fp_d := (foe["node"] as Node3D).position
							if fp_d.distance_to(tn.position) <= 1.65 * BOARD_SCALE:
								var drone_blast := maxi(24, int(roundf(float(target.get("max_hp", 60)) * 0.42)))
								_skill_damage_proxy(foe, drone_blast, "fire", (fp_d - tn.position).normalized(), target)
			_play_death_pop(target)


func local_to_grid(local: Vector3) -> Vector2i:
	var col := int(roundf(local.x / TILE_SIZE + float(COLS - 1) * 0.5))
	var row := int(roundf(local.z / TILE_SIZE_Z + float(ROWS - 1) * 0.5))
	return Vector2i(clampi(col, 0, COLS - 1), clampi(row, 0, ROWS - 1))


func _find_roster_entry(roster_uid: int) -> Dictionary:
	for u in RunState.roster:
		if int(u["uid"]) == roster_uid:
			return u
	return {}


func _ensure_inspect_rings() -> void:
	if _vfx_root == null:
		return
	if _select_ring == null or not is_instance_valid(_select_ring):
		_select_ring = BattleInspectHelper.create_select_ring(_vfx_root)
	if _range_ring == null or not is_instance_valid(_range_ring):
		_range_ring = BattleInspectHelper.create_range_ring(_vfx_root)
	if _absorb_hover_lbl == null or not is_instance_valid(_absorb_hover_lbl):
		_absorb_hover_lbl = BattleInspectHelper.create_absorb_hover_label(_vfx_root)
	if _focus_ring == null or not is_instance_valid(_focus_ring):
		_focus_ring = BattleInspectHelper.create_focus_ring(_vfx_root)


func _build_inspect_info(actor: Dictionary) -> Dictionary:
	var is_ally := bool(actor.get("ally", true))
	var r_uid := int(actor.get("roster_uid", -1))
	var r_entry := _find_roster_entry(r_uid) if (is_ally and r_uid >= 0) else {}
	var ft_kind := ""
	if is_instance_valid(actor.get("node")):
		ft_kind = String(_floor_tiles.get(local_to_grid((actor["node"] as Node3D).position), ""))
	return BattleInspectHelper.build_inspect_info(actor, r_entry, ft_kind)

func start_absorb_mode(target_uid: int) -> void:
	if not _prep_phase or _in_battle:
		return
	if RunState.roster.size() < 2 or _find_roster_entry(target_uid).is_empty():
		EventBus.toast_requested.emit("흡수할 다른 영웅이 없습니다!", Color("#fbbf24"))
		return
	_absorb_target_uid = target_uid
	EventBus.toast_requested.emit("먹일 희생 영웅을 탭하세요! (빈 곳 탭으로 취소)", Color("#38bdf8"))


func inspect_actor(actor: Dictionary) -> void:
	if actor.is_empty():
		clear_inspection()
		return
	_inspected_actor = actor
	_update_select_ring()
	EventBus.unit_inspected.emit(_build_inspect_info(actor))


func clear_inspection() -> void:
	_selected_uid = -1
	_inspected_actor = {}
	_update_select_ring()
	EventBus.unit_inspected.emit({})


func _update_select_ring() -> void:
	_ensure_inspect_rings()
	if _select_ring == null:
		return
	if _absorb_hover_lbl != null and is_instance_valid(_absorb_hover_lbl):
		_absorb_hover_lbl.visible = false
	if not _prep_phase:
		_select_ring.visible = false
		if _range_ring != null:
			_range_ring.visible = false
		_prep_preview.hide_all()
		return
	if stage_active and not _in_battle:
		_prep_preview.update_preview(_actors, _selected_uid, BOARD_SCALE)
	var target_actor: Dictionary = {}
	if _selected_uid >= 0:
		for a in _actors:
			if a["ally"] and int(a.get("roster_uid", -1)) == _selected_uid:
				target_actor = a
				break
	elif not _inspected_actor.is_empty() and _actors.has(_inspected_actor):
		target_actor = _inspected_actor
	if target_actor.is_empty():
		_select_ring.visible = false
		if _range_ring != null:
			_range_ring.visible = false
		return
	var n: Node3D = target_actor.get("node")
	if not is_instance_valid(n):
		_select_ring.visible = false
		if _range_ring != null:
			_range_ring.visible = false
		return
	var is_ally := bool(target_actor.get("ally", true))
	var smat := _select_ring.material_override as StandardMaterial3D
	if smat != null:
		var scol := Color("#ffd859") if is_ally else Color("#fb7185")
		smat.albedo_color = scol
		smat.emission = scol
	_select_ring.position = Vector3(n.position.x, 0.04, n.position.z)
	_select_ring.visible = true
	if _range_ring != null:
		var rmat := _range_ring.material_override as StandardMaterial3D
		if rmat != null:
			var rcol := Color(0.22, 0.74, 0.97, 0.45) if is_ally else Color(0.96, 0.25, 0.37, 0.45)
			rmat.albedo_color = rcol
			rmat.emission = Color("#38bdf8") if is_ally else Color("#f43f5e")
		var rad := maxf(0.45, float(target_actor.get("range", 1.3)) * TILE_SIZE)
		_range_ring.position = Vector3(n.position.x, 0.032, n.position.z)
		_range_ring.scale = Vector3(rad, 1.0, rad)
		_range_ring.visible = true


func prep_place_unit(roster_uid: int, grid: Vector2i) -> bool:
	if _in_battle:
		return false
	if grid == Vector2i(-1, -1):
		if TutorialManager.is_run_active():
			return false
		var cur := _find_roster_entry(roster_uid)
		if cur.is_empty() or (cur["grid_pos"] as Vector2i).x < 0:
			return false
		if RunState.get_deployed_units().size() <= 1:
			EventBus.toast_requested.emit("최소 1명의 영웅은 보드에 배치해야 합니다!", Color("#fbbf24"))
			return false
		if RunState.get_bench_units().size() >= RunState.MAX_BENCH_SLOTS:
			EventBus.toast_requested.emit("대기석이 가득 찼습니다 (6/6)!", Color("#fbbf24"))
			return false
		RunState.move_unit_to_grid(roster_uid, Vector2i(-1, -1))
		_refresh_prep_preview()
		return true
	if grid.x < 0 or grid.x > 2:
		return false
	if not TutorialManager.allowed_grid_pos(grid):
		return false
	RunState.move_unit_to_grid(roster_uid, grid)
	TutorialManager.on_placement_committed()
	EventBus.tutorial_placement_done.emit()
	_refresh_prep_preview()
	return true


func _resolve_free_separation(roster_uid: int, desired: Vector2) -> Vector2:
	var pos := Vector2(clampf(desired.x, ALLY_MIN_X, ALLY_MAX_X), clampf(desired.y, ALLY_MIN_Z, ALLY_MAX_Z))
	var others: Array[Vector2] = []
	for u in RunState.get_deployed_units():
		if int(u["uid"]) != roster_uid:
			others.append(get_unit_board_xz(u))
	for _iter in range(8):
		var moved := false
		for o in others:
			var diff := pos - o
			var d := diff.length()
			if d < MIN_UNIT_SPACING:
				var dir := (diff / d) if d > 0.001 else Vector2(0.0, 1.0 if pos.y <= 0.0 else -1.0)
				pos = o + dir * (MIN_UNIT_SPACING + 0.01)
				pos.x = clampf(pos.x, ALLY_MIN_X, ALLY_MAX_X)
				pos.y = clampf(pos.y, ALLY_MIN_Z, ALLY_MAX_Z)
				moved = true
		if not moved:
			break
	return pos


func prep_place_unit_free(roster_uid: int, local_xz: Vector2) -> bool:
	if _in_battle or not _prep_phase:
		return false
	if local_xz.x < BENCH_DROP_MAX_X:
		return prep_place_unit(roster_uid, Vector2i(-1, -1))
	if local_xz.x > 0.05:
		return false
	var clamped := Vector2(clampf(local_xz.x, ALLY_MIN_X, ALLY_MAX_X), clampf(local_xz.y, ALLY_MIN_Z, ALLY_MAX_Z))
	var target_grid := local_to_grid(Vector3(clamped.x, 0.0, clamped.y))
	if target_grid.x < 0 or target_grid.x > 2:
		return false
	if not TutorialManager.allowed_grid_pos(target_grid):
		return false
	var swap_uid := -1
	var best_swap_d := SWAP_RADIUS
	for u in RunState.get_deployed_units():
		var ouid := int(u["uid"])
		if ouid == roster_uid:
			continue
		var d := get_unit_board_xz(u).distance_to(clamped)
		if d <= best_swap_d:
			best_swap_d = d
			swap_uid = ouid
	var final_xz := clamped
	if swap_uid < 0:
		final_xz = _resolve_free_separation(roster_uid, clamped)
		if TutorialManager.is_run_active():
			if target_grid.x == 2:
				final_xz.x = clampf(final_xz.x, -TILE_SIZE + 0.06, ALLY_MAX_X)
			elif target_grid.x == 0:
				final_xz.x = clampf(final_xz.x, ALLY_MIN_X, -TILE_SIZE * 2.0 - 0.06)
		target_grid = local_to_grid(Vector3(final_xz.x, 0.0, final_xz.y))
	var ok := RunState.move_unit_free(roster_uid, final_xz, target_grid, swap_uid)
	if ok:
		AudioManager.play_sfx_at_world_x("wood_clack", final_xz.x, 2.8, randf_range(0.94, 1.08), -2.0)
	if not ok:
		EventBus.toast_requested.emit("최대 배치 인원(%d명)입니다! 기존 영웅 위에 놓아 교체하세요." % RunState.max_deploy_slots, Color("#fbbf24"))
		return false
	TutorialManager.on_placement_committed()
	EventBus.tutorial_placement_done.emit()
	_refresh_prep_preview()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if _in_battle and stage_active and not RunState.run_over_modal_open:
		if event is InputEventKey:
			var ke := event as InputEventKey
			if ke.pressed and not ke.echo and ke.keycode == KEY_TAB:
				var f_uid := focus_priority_enemy()
				if f_uid >= 0:
					AudioManager.play_combat_sfx("ui_click")
					for fa in _actors:
						if int(fa.get("uid", -1)) == f_uid:
							var fn: Node3D = fa.get("node") as Node3D
							if is_instance_valid(fn):
								_spawn_damage_floater(fn.position + Vector3(0.0, float(fa.get("hp_bar_y", 1.15)) + 0.30, 0.0), "[집중 표적 +15%!]", "enrage")
							break
					get_viewport().set_input_as_handled()
				return
		var is_press := (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).pressed) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
		if is_press:
			var cam_b := get_viewport().get_camera_3d()
			if cam_b != null:
				var pos_b: Vector2 = (event as InputEventMouseButton).position if event is InputEventMouseButton else (event as InputEventScreenTouch).position
				var picked_b := _pick_any_actor_ray(cam_b.project_ray_origin(pos_b), cam_b.project_ray_normal(pos_b))
				if not picked_b.is_empty() and not bool(picked_b.get("ally", true)) and bool(picked_b.get("alive", false)):
					var p_uid := int(picked_b.get("uid", -1))
					if _focus_target_uid == p_uid:
						clear_focus_target()
					elif set_focus_target_uid(p_uid):
						AudioManager.play_combat_sfx("ui_click")
						var pn: Node3D = picked_b.get("node") as Node3D
						if is_instance_valid(pn):
							_spawn_damage_floater(pn.position + Vector3(0.0, float(picked_b.get("hp_bar_y", 1.15)) + 0.30, 0.0), "[집중 표적 +15%!]", "enrage")
					get_viewport().set_input_as_handled()
		return
	if not _prep_phase or _in_battle or not stage_active or RunState.run_over_modal_open:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var from := cam.project_ray_origin(mb.position)
		var dir := cam.project_ray_normal(mb.position)
		if mb.pressed:
			_press_screen_pos = mb.position
			_drag_uid = _pick_roster_uid_ray(from, dir)
			if _drag_uid >= 0:
				get_viewport().set_input_as_handled()
		else:
			var moved: float = mb.position.distance_to(_press_screen_pos)
			var hit: Variant = _drag_plane.intersects_ray(from, dir)
			var hit_torso: Variant = _drag_torso_plane.intersects_ray(from, dir)
			var torso_xz := Vector2(999.0, 999.0)
			if hit_torso is Vector3:
				var lpt := to_local(hit_torso as Vector3)
				torso_xz = Vector2(lpt.x, lpt.z)
			if _drag_uid >= 0 and moved >= 12.0:
				_selected_uid = -1
				if _absorb_hover_lbl != null and is_instance_valid(_absorb_hover_lbl):
					_absorb_hover_lbl.visible = false
				if hit is Vector3:
					var lp := to_local(hit as Vector3)
					var absorb_res := prep_try_drag_absorb(_drag_uid, Vector2(lp.x, lp.z), Input.is_key_pressed(KEY_SHIFT) or _absorb_target_uid >= 0, torso_xz)
					if bool(absorb_res.get("ok", false)):
						_absorb_target_uid = -1
						var t_uid_a := int(absorb_res["target_uid"])
						_selected_uid = t_uid_a
						inspect_actor(_find_actor_by_roster_uid(t_uid_a))
					elif not prep_place_unit_free(_drag_uid, Vector2(lp.x, lp.z)):
						_refresh_prep_preview()
						if TutorialManager.is_run_active():
							EventBus.toast_requested.emit("노란 표시 영역으로 끌어 놓아 봐!", Color("#ffd859"))
						elif lp.x > 0.05:
							EventBus.toast_requested.emit("아군 진영(왼쪽 녹색 영역) 안에 배치하세요!", Color("#fbbf24"))
				else:
					_refresh_prep_preview()
			elif moved < 12.0:
				if _absorb_target_uid >= 0:
					var t_uid := _absorb_target_uid
					_absorb_target_uid = -1
					if _drag_uid >= 0 and _drag_uid != t_uid:
						var s_act := _find_actor_by_roster_uid(_drag_uid)
						var t_act0 := _find_actor_by_roster_uid(t_uid)
						var s_pos := (s_act["node"] as Node3D).position if (not s_act.is_empty() and is_instance_valid(s_act["node"])) else Vector3.ZERO
						var t_pos0 := (t_act0["node"] as Node3D).position if (not t_act0.is_empty() and is_instance_valid(t_act0["node"])) else Vector3.ZERO
						var res := RunState.absorb_unit(t_uid, _drag_uid)
						if bool(res.get("ok", false)):
							var prom := bool(res.get("promoted", false))
							var nst := int(res.get("star", 1))
							_combat_vfx.spawn_absorb_vfx(s_pos, t_pos0, prom)
							if prom:
								_combat_vfx.spawn_evolution_vfx(t_pos0, "", nst)
							AudioManager.play_evolution_sfx(nst, not prom)
							EventBus.toast_requested.emit("★ 흡수 완료! XP +%d (현재 ★%d)" % [int(res["gained_xp"]), nst], Color("#ffd859"))
							_refresh_prep_preview()
							_selected_uid = t_uid
							var t_act1 := _find_actor_by_roster_uid(t_uid)
							if not t_act1.is_empty():
								_pop_actor_scale(t_act1)
								inspect_actor(t_act1)
					else:
						EventBus.toast_requested.emit("흡수 모드를 취소했습니다", Color("#cbd5e1"))
					_drag_uid = -1
					return
				# Tap-to-select/inspect (allies + enemies) & tap-to-place/swap
				if _drag_uid >= 0:
					if _selected_uid == -1:
						_selected_uid = _drag_uid
						var ally_act := _find_actor_by_roster_uid(_selected_uid)
						if not ally_act.is_empty():
							inspect_actor(ally_act)
						else:
							_update_select_ring()
					elif _selected_uid == _drag_uid:
						clear_inspection()
					else:
						var tgt_entry := _find_roster_entry(_drag_uid)
						var tgt_gp: Vector2i = tgt_entry.get("grid_pos", Vector2i(-1, -1))
						var ok_swap := false
						if tgt_gp.x >= 0:
							ok_swap = prep_place_unit_free(_selected_uid, get_unit_board_xz(tgt_entry))
						elif not TutorialManager.is_run_active():
							var sel_entry := _find_roster_entry(_selected_uid)
							if not sel_entry.is_empty() and (sel_entry["grid_pos"] as Vector2i).x >= 0:
								ok_swap = RunState.move_unit_free(_selected_uid, Vector2.ZERO, Vector2i(-1, -1), _drag_uid)
								if ok_swap:
									_refresh_prep_preview()
						if ok_swap:
							clear_inspection()
						else:
							_selected_uid = _drag_uid
							inspect_actor(_find_actor_by_roster_uid(_selected_uid))
				else:
					var picked_any := _pick_any_actor_ray(from, dir)
					if not picked_any.is_empty() and not bool(picked_any.get("ally", true)):
						_selected_uid = -1
						inspect_actor(picked_any)
					elif _selected_uid >= 0 and hit is Vector3:
						var lp2 := to_local(hit as Vector3)
						prep_place_unit_free(_selected_uid, Vector2(lp2.x, lp2.z))
						clear_inspection()
					else:
						clear_inspection()
			if _drag_uid >= 0:
				get_viewport().set_input_as_handled()
			_drag_uid = -1
	elif event is InputEventMouseMotion and _drag_uid >= 0:
		get_viewport().set_input_as_handled()
		var cam2 := get_viewport().get_camera_3d()
		if cam2 == null:
			return
		var r_from := cam2.project_ray_origin(event.position)
		var r_dir := cam2.project_ray_normal(event.position)
		var hit2: Variant = _drag_plane.intersects_ray(r_from, r_dir)
		var hit2_t: Variant = _drag_torso_plane.intersects_ray(r_from, r_dir)
		var torso_xz2 := Vector2(999.0, 999.0)
		if hit2_t is Vector3:
			var lpt2 := to_local(hit2_t as Vector3)
			torso_xz2 = Vector2(lpt2.x, lpt2.z)
		if hit2 is Vector3:
			_move_preview_unit(_drag_uid, to_local(hit2 as Vector3), torso_xz2)


func _find_actor_by_roster_uid(roster_uid: int) -> Dictionary:
	for a in _actors:
		if bool(a.get("ally", false)) and int(a.get("roster_uid", -1)) == roster_uid:
			return a
	return {}


func _pick_any_actor_ray(from: Vector3, dir: Vector3) -> Dictionary:
	var local_hit: Variant = _drag_plane.intersects_ray(from, dir)
	if not local_hit is Vector3:
		return {}
	var lp := to_local(local_hit as Vector3)
	var best_act: Dictionary = {}
	var best_d := 0.72
	for a in _actors:
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		var ap := node.position
		var d := Vector2(lp.x, lp.z).distance_to(Vector2(ap.x, ap.z))
		if d < best_d:
			best_d = d
			best_act = a
	return best_act


func _pick_roster_uid_ray(from: Vector3, dir: Vector3) -> int:
	var best_uid := -1
	var best_d := 0.72
	var local_hit: Variant = _drag_plane.intersects_ray(from, dir)
	if not local_hit is Vector3:
		return -1
	var lp := to_local(local_hit as Vector3)
	for a in _actors:
		if not a["ally"] or int(a.get("roster_uid", -1)) < 0:
			continue
		var node: Node3D = a["node"]
		var ap := node.position
		var d := Vector2(lp.x, lp.z).distance_to(Vector2(ap.x, ap.z))
		if d < best_d:
			best_d = d
			best_uid = int(a["roster_uid"])
	return best_uid


func _find_nearest_ally_drop_target(drag_uid: int, local_xz: Vector2, torso_xz: Vector2 = Vector2(999.0, 999.0)) -> Dictionary:
	var best_uid := -1
	var best_pos := Vector3.ZERO
	var best_d := ABSORB_DROP_RADIUS
	var use_torso := torso_xz.x < 500.0
	for a in _actors:
		if not bool(a.get("ally", false)):
			continue
		var ouid := int(a.get("roster_uid", -1))
		if ouid < 0 or ouid == drag_uid:
			continue
		var n: Node3D = a.get("node")
		if not is_instance_valid(n):
			continue
		var n_xz := Vector2(n.position.x, n.position.z)
		var d := n_xz.distance_to(local_xz)
		if use_torso:
			d = minf(d, n_xz.distance_to(torso_xz))
		if d <= best_d:
			best_d = d
			best_uid = ouid
			best_pos = n.position
	if best_uid < 0:
		return {}
	return {"uid": best_uid, "pos": best_pos, "dist": best_d}


func get_drag_absorb_preview(drag_uid: int, local_xz: Vector2, force_board_absorb: bool = false, torso_xz: Vector2 = Vector2(999.0, 999.0)) -> Dictionary:
	if not _prep_phase or _in_battle or TutorialManager.is_run_active():
		return {}
	var drag_entry := _find_roster_entry(drag_uid)
	if drag_entry.is_empty():
		return {}
	var hit_t := _find_nearest_ally_drop_target(drag_uid, local_xz, torso_xz)
	if hit_t.is_empty():
		return {}
	var target_entry := _find_roster_entry(int(hit_t["uid"]))
	if target_entry.is_empty():
		return {}
	return BattleInspectHelper.build_drag_absorb_preview(drag_uid, drag_entry, hit_t, target_entry, _absorb_target_uid, force_board_absorb)

func prep_try_drag_absorb(drag_uid: int, local_xz: Vector2, force_board_absorb: bool = false, torso_xz: Vector2 = Vector2(999.0, 999.0)) -> Dictionary:
	var prev := get_drag_absorb_preview(drag_uid, local_xz, force_board_absorb, torso_xz)
	if prev.is_empty():
		return {"ok": false}
	var target_uid := int(prev["target_uid"])
	var sac_uid := int(prev.get("sacrifice_uid", drag_uid))
	var t_pos: Vector3 = prev["target_pos"]
	var src_act := _find_actor_by_roster_uid(sac_uid)
	var from_pos: Vector3 = (src_act["node"] as Node3D).position if (not src_act.is_empty() and is_instance_valid(src_act["node"])) else Vector3(local_xz.x, 0.0, local_xz.y)
	var gain_hp := int(prev.get("gain_hp", 14))
	var gain_atk := int(prev.get("gain_atk", 3))
	var res := RunState.absorb_unit(target_uid, sac_uid)
	if not bool(res.get("ok", false)):
		return {"ok": false}
	var promoted := bool(res.get("promoted", false))
	var new_star := int(res.get("star", 1))
	var kept_u := _find_roster_entry(target_uid)
	var cur_xp := int(kept_u.get("xp", 0))
	var xp_next := int(kept_u.get("xp_next", RunState.XP_TO_STAR2))
	_combat_vfx.spawn_absorb_vfx(from_pos, t_pos, promoted)
	if promoted:
		_combat_vfx.spawn_evolution_vfx(t_pos, String(kept_u.get("branch", "")), new_star)
	AudioManager.play_evolution_sfx(new_star, not promoted)
	FeedbackBus.trigger("small", t_pos, {"trauma_scale": 0.90 if promoted else 0.45, "skip_hit_stop": true})
	var flt_txt := "★ %d성 진화! HP+%d ATK+%d" % [new_star, gain_hp, gain_atk] if promoted else "★ 강화! HP+%d ATK+%d (%d/%d)" % [gain_hp, gain_atk, cur_xp, xp_next]
	_spawn_damage_floater(t_pos + Vector3(0.0, 1.35, 0.0), flt_txt, "crit" if promoted else "volt")
	if promoted and new_star == 2:
		EventBus.toast_requested.emit("★ 합체 진화! HP+%d ATK+%d → ★★ 전직 분기를 선택하세요!" % [gain_hp, gain_atk], Color("#fde047"))
	else:
		EventBus.toast_requested.emit("★ 합체 강화! HP+%d · ATK+%d · XP %d/%d (★%d)" % [gain_hp, gain_atk, cur_xp, xp_next, new_star], Color("#e879f9"))
	_refresh_prep_preview()
	var tgt_act := _find_actor_by_roster_uid(target_uid)
	if not tgt_act.is_empty():
		_pop_actor_scale(tgt_act)
	res["target_uid"] = target_uid
	return res


func _move_preview_unit(roster_uid: int, local_pos: Vector3, torso_xz: Vector2 = Vector2(999.0, 999.0)) -> void:
	for a in _actors:
		if a["ally"] and int(a.get("roster_uid", -1)) == roster_uid:
			var node: Node3D = a["node"]
			node.position = Vector3(local_pos.x, node.position.y, local_pos.z)
			_sync_unit_shadows()
			_ensure_inspect_rings()
			var xz := Vector2(local_pos.x, local_pos.z)
			var abs_prev := get_drag_absorb_preview(roster_uid, xz, Input.is_key_pressed(KEY_SHIFT) or _absorb_target_uid >= 0, torso_xz)
			if not abs_prev.is_empty():
				var tp: Vector3 = abs_prev["target_pos"]
				if _select_ring != null:
					var smat := _select_ring.material_override as StandardMaterial3D
					if smat != null:
						smat.albedo_color = Color("#34d399")
						smat.emission = Color("#10b981")
					_select_ring.position = Vector3(tp.x, 0.06, tp.z)
					var abs_p := 1.16 + sin(_idle_anim_t * 8.0) * 0.08
					_select_ring.scale = Vector3(abs_p, 1.0, abs_p)
					_select_ring.visible = true
				if _range_ring != null:
					_range_ring.visible = false
				if _absorb_hover_lbl != null and is_instance_valid(_absorb_hover_lbl):
					_absorb_hover_lbl.text = "★ 흡수 " + String(abs_prev["label"])
					_absorb_hover_lbl.modulate = Color("#fde047") if (bool(abs_prev.get("will_evolve_2", false)) or bool(abs_prev.get("will_star_3", false))) else Color("#6ee7b7")
					_absorb_hover_lbl.position = Vector3(tp.x, 1.48, tp.z)
					_absorb_hover_lbl.visible = true
			else:
				var swap_hit := _find_nearest_ally_drop_target(roster_uid, xz, torso_xz)
				if _absorb_hover_lbl != null and is_instance_valid(_absorb_hover_lbl):
					if not swap_hit.is_empty() and not TutorialManager.is_run_active():
						var sp_pos: Vector3 = swap_hit["pos"]
						_absorb_hover_lbl.text = "⇄ 자리 교체 (같은 영웅 겹치면 합체!)"
						_absorb_hover_lbl.modulate = Color("#93c5fd")
						_absorb_hover_lbl.position = Vector3(sp_pos.x, 1.42, sp_pos.z)
						_absorb_hover_lbl.visible = true
					else:
						_absorb_hover_lbl.visible = false
				if _select_ring != null:
					var smat2 := _select_ring.material_override as StandardMaterial3D
					if smat2 != null:
						smat2.albedo_color = Color("#ffd859")
						smat2.emission = Color("#ffd859")
					_select_ring.position = Vector3(local_pos.x, 0.04, local_pos.z)
					_select_ring.scale = Vector3.ONE
					_select_ring.visible = true
				if _range_ring != null:
					var rad := maxf(0.45, float(a.get("range", 1.3)) * TILE_SIZE)
					_range_ring.position = Vector3(local_pos.x, 0.032, local_pos.z)
					_range_ring.scale = Vector3(rad, 1.0, rad)
					_range_ring.visible = true
			break


func _apply_relic_battle_openers(syn: Dictionary) -> void:
	if RunState.relics.is_empty():
		return
	var has_ember := RunState.has_relic("ember_core")
	var has_cryo := RunState.has_relic("cryo_prism")
	var has_tesla := RunState.has_relic("tesla_coil")
	var has_aegis := RunState.has_relic("aegis_plate")
	var has_bell := RunState.has_relic("jackpot_bell")
	var has_vamp := RunState.has_relic("vampire_fang")
	for a in _actors:
		if bool(a.get("bench_preview", false)):
			continue
		if a["ally"]:
			if has_tesla:
				a["aps"] = float(a["aps"]) * 1.14
			if has_aegis and (a["node"] as Node3D).position.x >= -TILE_SIZE * 1.65:
				a["shield"] = int(a.get("shield", 0)) + 40
				a["had_bulwark_shield"] = true
			if has_bell:
				a["crit_chance"] = float(a.get("crit_chance", 0.12)) + 0.12
			if has_vamp:
				a["lifesteal"] = float(a.get("lifesteal", 0.0)) + 0.10
				if RunState.vampire_fang_stacks > 0:
					a["shield"] = int(a.get("shield", 0)) + RunState.vampire_fang_stacks * 14
		else:
			if has_ember:
				a["burn_stacks"] = int(a.get("burn_stacks", 0)) + 2
			if has_cryo:
				a["aps"] = float(a["aps"]) * 0.78
	if RunState.has_relic("brass_factory"):
		_spawn_clockwork_drone(2, maxi(1, int(syn.get("clockwork", 0))))
	var volley_proj_fn := func(from_pos: Vector3, tgt_actor: Dictionary, elem: String, is_coin: bool) -> void:
		if DisplayServer.get_name() == "headless":
			return
		var tgt_n: Node3D = tgt_actor.get("node") as Node3D
		var hit_pos: Vector3 = tgt_n.position if is_instance_valid(tgt_n) else from_pos + Vector3(1.5, 0.0, 0.0)
		_combat_vfx.spawn_ranged_projectile(from_pos, tgt_actor, "hero_mage", elem, func():
			_combat_vfx.spawn_target_hit_sparks(hit_pos + Vector3(0.0, 0.35, 0.0), Vector3.RIGHT, "volt", false)
			AudioManager.play_sfx("coin_clink" if is_coin else "hit", randf_range(0.96, 1.18), -4.0)
		)
	RelicHooks.apply_battle_openers(_actors, BOARD_SCALE, TILE_SIZE, _skill_damage_proxy, _spawn_vfx_ring, _spawn_damage_floater, _sync_hp_bar, _skills.imprint_procs, volley_proj_fn)


func _trigger_battle_fever_overdrive() -> void:
	RunState.fever_active = false
	RunState.fever_gauge = 0.0
	EventBus.pusher_fever_changed.emit(false, 0.0)
	var total_dmg := 0
	for a in _actors:
		if not bool(a.get("alive", false)) or bool(a.get("bench_preview", false)):
			continue
		if a["ally"]:
			_skills.gain_mana(a, 10.0)
			a["shield"] = int(a.get("shield", 0)) + 28
			_sync_hp_bar(a)
		else:
			var is_fboss := bool(a.get("is_boss", false))
			var fpct := 0.05 if is_fboss else 0.10
			var fdmg := maxi(14, int(roundf(float(a["max_hp"]) * fpct)))
			if is_fboss:
				fdmg = mini(fdmg, 95)
			total_dmg += fdmg
			_damage_actor(a, fdmg, "crit", Vector3.UP)
			_spawn_damage_floater((a["node"] as Node3D).position + Vector3(0.0, 1.35, 0.0), "★ 피버 폭격!", "crit")
	_spawn_vfx_ring(Vector3(0.0, 0.28, 0.0), Color("#fde047"), 0.40, 2.9, 0.40)
	var gold_bonus := 8 if RunState.has_relic("jackpot_bell") else 3
	RunState.add_gold(gold_bonus)
	RunState.bank_battle_fever_coins(2)
	if not TutorialManager.is_run_active():
		RunState.advance_prism_pity(2, "battle_fever")
	AudioManager.play_sfx("fever_fanfare", 1.08)
	EventBus.battle_fever_overdrive_triggered.emit(gold_bonus, total_dmg)
	EventBus.toast_requested.emit("★ 전투 피버 폭격! +%dG · 아군 마나+10 · 푸셔 코인 4개 적립!" % gold_bonus, Color("#fde047"))


# ==============================================================================
# v5.9: Atelier Tactical Board Tiles & Live Prep Enemy Telegraphs
# ==============================================================================

func get_active_board_tiles() -> Array[Dictionary]:
	_sync_board_tiles()
	return _active_board_tiles.duplicate(true)


func get_prep_telegraphs() -> Array[Dictionary]:
	return _prep_telegraphs.duplicate(true)


func _ensure_tactical_roots() -> void:
	if not is_instance_valid(_board_tiles_root):
		_board_tiles_root = Node3D.new()
		_board_tiles_root.name = "AtelierBoardTiles"
		add_child(_board_tiles_root)
	if not is_instance_valid(_telegraph_root):
		_telegraph_root = Node3D.new()
		_telegraph_root.name = "PrepEnemyTelegraphs"
		add_child(_telegraph_root)


func _sync_board_tiles(force: bool = false) -> void:
	if not GameCatalog.feature_enabled("board_tiles"):
		_active_board_tiles.clear()
		_rebuild_board_tile_visuals()
		return
	var w := RunState.wave
	var act := RunState.current_act
	if not force and _board_tiles_wave == w and _board_tiles_act == act and not _active_board_tiles.is_empty():
		_refresh_board_tile_occupancy()
		return
	_board_tiles_wave = w
	_board_tiles_act = act
	_active_board_tiles.clear()
	var sub_rng := RandomNumberGenerator.new()
	sub_rng.seed = RunState.get_wave_subseed("board_tiles", w)
	if TutorialManager.tutorial_wave_rules():
		_active_board_tiles.append({"grid_pos": Vector2i(2, 1), "tile_id": "brass_aegis"})
	elif w <= 2:
		var tid := "brass_aegis" if (sub_rng.randi() % 2 == 0) else "clockwork_haste"
		var col := 2 if tid == "brass_aegis" else 0
		var row := sub_rng.randi_range(0, ROWS - 1)
		_active_board_tiles.append({"grid_pos": Vector2i(col, row), "tile_id": tid})
	else:
		var r1 := sub_rng.randi_range(0, ROWS - 1)
		var r2 := (r1 + sub_rng.randi_range(1, ROWS - 1)) % ROWS
		var twist := sub_rng.randf() < 0.25
		var col_aegis := 1 if twist else 2
		var col_haste := 1 if (not twist and sub_rng.randf() < 0.20) else 0
		if col_aegis == col_haste:
			col_haste = 0
		_active_board_tiles.append({"grid_pos": Vector2i(col_aegis, r1), "tile_id": "brass_aegis"})
		_active_board_tiles.append({"grid_pos": Vector2i(col_haste, r2), "tile_id": "clockwork_haste"})
		if w >= 4:
			var r3 := 0
			for cand in range(ROWS):
				if cand != r1 and cand != r2:
					r3 = cand
					break
			var col_clone := 1 if (col_aegis != 1 and col_haste != 1) else (0 if col_haste != 0 else 2)
			_active_board_tiles.append({"grid_pos": Vector2i(col_clone, r3), "tile_id": "mirror_clone"})
	_rebuild_board_tile_visuals()


func _rebuild_board_tile_visuals() -> void:
	_ensure_tactical_roots()
	BattleTacticalOverlay.rebuild_board_tile_visuals(_board_tiles_root, _active_board_tiles, TILE_SIZE, TILE_SIZE_Z, grid_to_local)
	_refresh_board_tile_occupancy()


func _refresh_board_tile_occupancy() -> void:
	BattleTacticalOverlay.refresh_board_tile_occupancy(_board_tiles_root, _actors, TILE_SIZE, grid_to_local, local_to_grid)

func _find_board_tile_for_pos(pos: Vector3) -> String:
	var gp := local_to_grid(pos)
	for entry in _active_board_tiles:
		var tgp: Vector2i = entry["grid_pos"]
		if gp == tgp:
			return String(entry["tile_id"])
		var tpos := grid_to_local(tgp)
		if Vector2(pos.x - tpos.x, pos.z - tpos.z).length() <= TILE_SIZE * 0.52:
			return String(entry["tile_id"])
	return ""


func _apply_board_tile_buffs() -> void:
	var clone_sources: Array[Dictionary] = []
	for a in _actors:
		if not bool(a.get("ally", false)) or not bool(a.get("alive", false)):
			continue
		if bool(a.get("is_drone", false)) or bool(a.get("is_clone", false)):
			continue
		var an: Node3D = a.get("node", null)
		if not is_instance_valid(an):
			continue
		var tid := _find_board_tile_for_pos(an.position)
		if tid == "":
			continue
		a["board_tile_id"] = tid
		var def: Dictionary = GameCatalog.BOARD_TILES.get(tid, {})
		if tid == "clockwork_haste":
			a["aps"] = float(a["aps"]) * float(def.get("aps_mult", 1.30))
			a["mana_gain_mult"] = float(a.get("mana_gain_mult", 1.0)) * float(def.get("mana_gain_mult", 1.35))
			_skills.gain_mana(a, float(def.get("start_mana", 15.0)))
			_spawn_damage_floater(an.position + Vector3(0.0, 1.45, 0.0), "태엽 가속!", "volt")
		elif tid == "brass_aegis":
			var sh := maxi(10, int(roundf(float(a["max_hp"]) * float(def.get("shield_pct", 0.28)))))
			a["shield"] = int(a.get("shield", 0)) + sh
			a["tile_aegis_first_hit"] = true
			a["taunt_t"] = maxf(float(a.get("taunt_t", 0.0)), float(def.get("taunt_s", 3.0)))
			_sync_hp_bar(a)
			_spawn_damage_floater(an.position + Vector3(0.0, 1.45, 0.0), "황동 방벽 +%d!" % sh, "shield")
		elif tid == "mirror_clone":
			clone_sources.append(a)
	if not clone_sources.is_empty():
		var clone_def: Dictionary = GameCatalog.BOARD_TILES.get("mirror_clone", {})
		for src in clone_sources:
			_spawn_mirror_clone(src, clone_def)


func _spawn_mirror_clone(src: Dictionary, def: Dictionary) -> Dictionary:
	var src_n: Node3D = src.get("node", null)
	if not is_instance_valid(src_n):
		return {}
	var holder := Node3D.new()
	var off_z := 0.34 if src_n.position.z <= 0.0 else -0.34
	holder.position = Vector3(
		clampf(src_n.position.x - 0.18, -2.35, -0.35),
		0.0,
		clampf(src_n.position.z + off_z, -1.35, 1.35)
	)
	holder.rotation.y = PI * 0.5
	_units_root.add_child(holder)

	var vp := Node3D.new()
	vp.name = "VisualPivot"
	holder.add_child(vp)

	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.14
	cm.height = 0.44
	body.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.75, 0.52, 0.99, 0.82)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.emission_enabled = true
	bm.emission = Color("#a855f7")
	bm.emission_energy_multiplier = 0.65
	bm.roughness = 0.25
	body.material_override = bm
	body.position.y = 0.30
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(body)

	var hp_bar := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.46, 0.08)
	hp_bar.mesh = qm
	if ResourceLoader.exists("res://scripts/shaders/hp_bar_frame.gdshader"):
		var hsm := ShaderMaterial.new()
		hsm.shader = load("res://scripts/shaders/hp_bar_frame.gdshader")
		hsm.set_shader_parameter("fill_ratio", 1.0)
		hsm.set_shader_parameter("trail_ratio", 1.0)
		hsm.set_shader_parameter("shield_ratio", 0.0)
		hsm.set_shader_parameter("mana_ratio", 0.0)
		hsm.set_shader_parameter("fill_color", Color("#c084fc"))
		hsm.set_shader_parameter("border_color", Color("#f3e8ff"))
		hp_bar.material_override = hsm
	hp_bar.position = Vector3(0.0, 0.72, 0.0)
	hp_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_bar.visible = stage_active
	holder.add_child(hp_bar)

	var hp_pct := float(def.get("hp_pct", 0.42))
	var atk_pct := float(def.get("atk_pct", 0.42))
	var aps_mult := float(def.get("aps_mult", 0.85))
	var c_hp := maxi(24, int(roundf(float(src["max_hp"]) * hp_pct)))
	var c_atk := maxi(4, int(roundf(float(src["atk"]) * atk_pct)))
	var src_imps: Array = src.get("imprints", []) as Array
	var inh_imps: Array = []
	for si_v in src_imps:
		var si_s := String(si_v)
		if si_s != "" and inh_imps.size() < 2:
			inh_imps.append(si_s)
	var clone := {
		"ally": true,
		"id": String(src.get("id", "mirror_clone")),
		"label": "%s 분신" % String(src.get("label", "거울")),
		"star": int(src.get("star", 1)),
		"node": holder,
		"visual_pivot": vp,
		"model": null,
		"weapons": [],
		"body_meshes": [body],
		"hit_flash_t": 0.0,
		"pending_atk": {},
		"windup_t": 0.0,
		"anim_player": null,
		"hp_bar": hp_bar,
		"badge": null,
		"hp_bar_y": 0.72,
		"max_hp": c_hp,
		"hp": c_hp,
		"max_mana": 0.0,
		"mana": 0.0,
		"mana_lock_t": 0.0,
		"target_rule": String(src.get("target_rule", "nearest")),
		"branch": "",
		"imprints": inh_imps,
		"dps_key": String(src.get("dps_key", src.get("id", "mirror_clone"))),
		"taunt_t": 0.0,
		"stun_t": 0.0,
		"burn_stacks": 0,
		"thorns": 0,
		"crit_chance": float(src.get("crit_chance", 0.10)),
		"lifesteal": 0.0,
		"vuln_mult": 1.0,
		"had_bulwark_shield": false,
		"floor_tile": "",
		"is_drone": true,
		"is_clone": true,
		"trail_ratio": 1.0,
		"trail_hold_t": 0.0,
		"shield": 0,
		"armor": 0,
		"atk_count": 0,
		"atk": c_atk,
		"range": float(src.get("range", 1.2)),
		"aps": maxf(0.55, float(src.get("aps", 0.9)) * aps_mult),
		"cd": 0.30,
		"slow_t": 0.0,
		"gem_slow_t": 0.0,
		"lunge_t": 0.0,
		"hit_t": 0.0,
		"recoil_dir": Vector3.ZERO,
		"is_boss": false,
		"phase2_triggered": false,
		"telegraph_t": 0.0,
		"idle_phase": randf_range(0.0, TAU),
		"shadow_scale": 0.50,
		"alive": true,
	}
	clone["reborn_trait"] = ""
	clone["mythic_imprints"] = []
	_actors.append(clone)
	_spawn_vfx_ring(holder.position + Vector3(0.0, 0.22, 0.0), Color("#c084fc"), 0.25, 1.35, 0.34)
	_spawn_damage_floater(holder.position + Vector3(0.0, 1.35, 0.0), "★ 거울 분신!", "volt")
	return clone


func _spawn_reborn_clone(src: Dictionary) -> Dictionary:
	var c := _spawn_mirror_clone(src, {"hp_pct": 0.35, "atk_pct": 0.65, "aps_mult": 1.0})
	if not c.is_empty():
		c["_clone_owner_uid"] = int(src.get("uid", -1))
	return c


func _spawn_boss_barrage_add(count: int, origin: Vector3) -> void:
	for ai in range(mini(2, count)):
		var off := Vector3(clampf(origin.x + (0.35 if ai == 0 else -0.35), -1.6, 1.8), 0.0, clampf(origin.z + (0.55 if ai == 0 else -0.55), -1.1, 1.1))
		var add_actor: Dictionary = _spawn_actor(false, "enemy_screw", 1, off, {})
		if not add_actor.is_empty():
			var hp_s: float = get_wave_enemy_hp_scale(RunState.wave, RunState.current_act, false) * 0.45
			var atk_s: float = get_wave_enemy_atk_scale(RunState.wave, RunState.current_act) * 0.45
			add_actor["max_hp"] = maxi(24, int(roundf(float(add_actor.get("max_hp", 80)) * hp_s)))
			add_actor["hp"] = add_actor["max_hp"]
			add_actor["atk"] = maxi(4, int(roundf(float(add_actor.get("atk", 8)) * atk_s)))
			add_actor["is_barrage_add"] = true
			_sync_hp_bar(add_actor)


func _trigger_clutch_last_stand(ally: Dictionary) -> void:
	_clutch_triggered = true
	var an: Node3D = ally.get("node", null)
	if not is_instance_valid(an):
		return
	ally["aps"] = float(ally.get("aps", 1.0)) * 1.18
	ally["lifesteal"] = float(ally.get("lifesteal", 0.0)) + 0.12
	var sh := maxi(15, int(roundf(float(ally["max_hp"]) * 0.12)))
	ally["shield"] = int(ally.get("shield", 0)) + sh
	_sync_hp_bar(ally)
	_spawn_vfx_ring(an.position + Vector3(0.0, 0.26, 0.0), Color("#facc15"), 0.35, 2.2, 0.42)
	_spawn_damage_floater(an.position + Vector3(0.0, 1.65, 0.0), "★ 최후의 일격!", "enrage")
	if DisplayServer.get_name() != "headless":
		EventBus.toast_requested.emit("★ 최후의 일격! %s 공속·흡혈 각성!" % String(ally.get("label", "영웅")), Color("#facc15"))
		FeedbackBus.trigger("medium", an.position, {
			"sfx": "crit",
			"pitch": 1.12,
			"hit_stop": 0.055,
			"slow_scale": 0.35,
			"trauma_scale": 0.50,
		})


func _apply_synergy4_signature_openers(syn: Dictionary) -> void:
	var banners: PackedStringArray = []
	var banner_col := Color("#fde68a")
	if int(syn.get("iron", 0)) >= 4:
		_spawn_vfx_ring(Vector3(-0.95, 0.24, 0.0), Color("#60a5fa"), 0.5, 2.8, 0.42)
		banners.append("4철벽: 보호막·반사 강화!")
		banner_col = Color("#60a5fa")
	if int(syn.get("fire", 0)) >= 4:
		_spawn_vfx_ring(Vector3(0.95, 0.26, 0.0), Color("#f97316"), 0.5, 3.0, 0.44)
		for e in _actors:
			if not bool(e.get("ally", false)) and bool(e.get("alive", false)) and not bool(e.get("bench_preview", false)):
				e["burn_stacks"] = mini(4, int(e.get("burn_stacks", 0)) + 2)
		banners.append("4기폭: 적 전원 화상 2스택 점화!")
		banner_col = Color("#fb923c")
	if int(syn.get("frost", 0)) >= 4:
		_spawn_vfx_ring(Vector3(0.95, 0.24, 0.0), Color("#38bdf8"), 0.5, 3.0, 0.44)
		banners.append("4파쇄: 적 전원 개전 빙결!")
		banner_col = Color("#38bdf8")
	if int(syn.get("volt", 0)) >= 4:
		_spawn_vfx_ring(Vector3(-0.95, 0.28, 0.0), Color("#facc15"), 0.5, 2.9, 0.42)
		for al in _actors:
			if bool(al.get("ally", false)) and bool(al.get("alive", false)) and not bool(al.get("is_drone", false)) and not bool(al.get("bench_preview", false)):
				_skills.gain_mana(al, 15.0)
				_sync_hp_bar(al)
		banners.append("4과부하: 아군 시작 마나 +15!")
		banner_col = Color("#facc15")
	if not banners.is_empty() and DisplayServer.get_name() != "headless":
		EventBus.toast_requested.emit("★ %s" % " · ".join(banners), banner_col)


func _on_boss_poise_broken() -> void:
	for al in _actors:
		if bool(al.get("ally", false)) and bool(al.get("alive", false)) and not bool(al.get("is_drone", false)) and not bool(al.get("bench_preview", false)):
			_skills.gain_mana(al, 18.0)
			_sync_hp_bar(al)
			var an: Node3D = al.get("node", null)
			if is_instance_valid(an):
				_spawn_damage_floater(an.position + Vector3(0.0, 1.35, 0.0), "+18 마나!", "volt")


func _refresh_prep_telegraphs() -> void:
	if not GameCatalog.feature_enabled("prep_telegraphs"):
		_prep_telegraphs.clear()
		if _telegraph_root != null:
			for ch in _telegraph_root.get_children():
				ch.queue_free()
		return
	_ensure_tactical_roots()
	for ch in _telegraph_root.get_children():
		ch.queue_free()
	_prep_telegraphs.clear()
	_telegraph_fade_t = 0.0
	if _in_battle or not _prep_phase:
		_telegraph_root.visible = false
		return
	_telegraph_root.visible = true
	_prep_telegraphs = BattleTacticalOverlay.build_prep_telegraphs(_telegraph_root, _actors, _find_board_tile_for_pos)

func _begin_telegraph_fadeout() -> void:
	_telegraph_fade_t = 0.25


func _step_telegraph_fadeout(dt: float) -> void:
	if _telegraph_fade_t <= 0.0 or not is_instance_valid(_telegraph_root):
		return
	_telegraph_fade_t = maxf(0.0, _telegraph_fade_t - dt)
	if _telegraph_fade_t <= 0.0:
		_telegraph_root.visible = false
		for ch in _telegraph_root.get_children():
			ch.queue_free()
		_prep_telegraphs.clear()


func _record_battle_summary(victory: bool) -> void:
	_last_battle_summary = BattleInspectHelper.build_battle_summary(
		victory, _battle_timer, _actors, _skills.dps_totals, _ally_damage_taken, _first_ally_fallen_name, _skills.dps_casts, _skills.imprint_procs
	)

func get_last_battle_summary() -> Dictionary:
	return _last_battle_summary.duplicate(true)
