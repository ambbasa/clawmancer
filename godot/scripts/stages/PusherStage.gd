class_name PusherStage
extends StageBase

## Independent D1 Fantasy Guild 2-Tier Coin Pusher stage:
## - Long continuous AnimatableBody3D upper pusher slab (100% flush on lower deck, ZERO air gap,
##   rear tail remains inside the Z = -0.68 backwall slot even at max extension -> ZERO rear hole)
## - Compact front drop slot (Z in [+1.20, +1.40]) with angled brass win-funnel and 4-row backwall pachinko pegboard
## - MultiMeshInstance3D batching for ALL coins (1 draw call) and ALL elemental orbs (1 draw call)
## - Golden Fever mode (2x speed + coin cascade)
## - Strictly freezes all RigidBody3Ds when inactive (zero Jolt cost during Claw/Battle)

const MAX_ORBS := 16
const MAX_MISC_ITEMS := 20
const SHELF_MIN_Z := -0.78
const SHELF_MAX_Z := -0.40
const DECK_FRONT_LIP_Z := 1.02
const DROP_SCORE_Z := 1.44
const NOZZLE_Z := -0.635
const PEG_ROWS := [
	{"y": 1.36, "xs": [-0.660, -0.220, 0.220, 0.660]},
	{"y": 1.08, "xs": [-0.840, -0.440, 0.000, 0.440, 0.840]},
	{"y": 0.80, "xs": [-0.660, -0.220, 0.220, 0.660]},
	{"y": 0.54, "xs": [-0.840, -0.440, 0.000, 0.440, 0.840]},
]
const AIM_MIN_X := -0.78
const AIM_MAX_X := 0.78
const AIM_OSC_SPEED := 1.15
const AIM_MANUAL_SPEED := 1.65
const PUSHER_PROP_PATHS := {
	"relic_choice": "res://assets/props/pusher_relic_chest.glb",
	"relic_random": "res://assets/props/pusher_relic_orb.glb",
	"claw_part": "res://assets/props/pusher_claw_gear.glb",
	"fragment": "res://assets/props/pusher_summon_crystal.glb",
}
const RELIC_JEWEL_SHADER_PATH := "res://scripts/shaders/pusher_relic_jewel.gdshader"

static var _prop_scenes: Dictionary = {}
static var _jewel_shader: Shader = null

var _pusher_slab: AnimatableBody3D
var _drop_nozzle: MeshInstance3D
var _drop_guide_dot: MeshInstance3D
var _drop_guide_mat: StandardMaterial3D
var _phase_t: float = 0.0
var _fever_timer: float = 0.0
var _impact_lights: ImpactLightPool = null
var _impact_particles: ImpactParticlePool = null
var _fever_wave_used: bool = false
var _modal_paused: bool = false
var _aim_x: float = 0.0
var _aim_dir: float = 1.0
var _manual_aim_hold_t: float = 0.0
var _coin_combo_count: int = 0
var _coin_combo_timer: float = 0.0
var _nozzle_tween: Tween = null

var _coin_mm: MultiMeshInstance3D
var _orb_mm: MultiMeshInstance3D
var _orb_cage_mm: MultiMeshInstance3D
var _orb_aura_mm: MultiMeshInstance3D
var _shadow_mm: MultiMeshInstance3D
var _coins: Array[RigidBody3D] = []
var _pusher_speed_mult: float = 1.0
var _orbs: Array[Dictionary] = []
var _misc_items: Array[Dictionary] = []
var _items_root: Node3D
var _led_mat: StandardMaterial3D
var _vfx_root: Node3D
var _drop_spark_pool: Array[Dictionary] = []
var _drop_spark_mesh: TorusMesh = null

# v5.2 Moving Pachinko x2 Gate + Edge-Teeter Glint + Triad Cascade
var _gate_root: Node3D = null
var _gate_bar_mat: StandardMaterial3D = null
var _gate_label: Label3D = null
var _gate_x: float = 0.0
var _gate_phase: float = 0.0
var _gate_mode: int = 0
var _gate_mode_t: float = 0.0
var _gate_flash_t: float = 0.0
const MAX_WAVE_AUTO_BONUS_COINS: int = 5
const MAX_WAVE_AUTO_ORBS: int = 2
const MAX_WAVE_AUTO_MISC: int = 2
var _wave_auto_coins_spawned: int = 0
var _wave_auto_orbs_spawned: int = 0
var _wave_auto_misc_spawned: int = 0
var _wave_auto_budget_wave: int = -1
var _edge_glint: MeshInstance3D = null
var _edge_glint_mat: StandardMaterial3D = null
var _edge_glint_t: float = 0.0
var _cascade_triad_triggered_wave: bool = false


func _ready() -> void:
	_build_housing()
	_build_multimeshes()
	_init_drop_spark_pool()
	_build_pachinko_gate_and_glint()
	_spawn_initial_bed()
	EventBus.pusher_drop_requested.connect(_on_drop_requested)
	EventBus.pusher_fever_changed.connect(_on_fever_changed)
	EventBus.prism_jackpot_triggered.connect(_on_prism_jackpot_triggered)
	EventBus.blocking_modal_state_changed.connect(set_modal_paused)


func set_modal_paused(paused: bool) -> void:
	_modal_paused = paused
	if not stage_active:
		return
	for i in range(_managed_bodies.size() - 1, -1, -1):
		var rb: RigidBody3D = _managed_bodies[i]
		if not is_instance_valid(rb):
			_managed_bodies.remove_at(i)
			continue
		rb.freeze = paused
		if not paused:
			rb.sleeping = false


func set_stage_active(active: bool, cull_when_inactive: bool = false) -> void:
	super.set_stage_active(active, cull_when_inactive)
	if not active:
		_sweep_lip_coins_on_exit()
		_modal_paused = false
		if AudioManager.get_bgm_current_key() == "bgm_pusher_fever":
			AudioManager.play_bgm("bgm_workshop", 0.60)
	elif RunState.blocking_modal_open or _modal_paused:
		set_modal_paused(true)
	if _drop_nozzle != null:
		_drop_nozzle.visible = active
	if _drop_guide_dot != null:
		_drop_guide_dot.visible = active


func _add_col_only(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	parent.add_child(cs)


func _build_housing() -> void:
	# Mount D1 Fantasy Guild 2-Tier Coin Pusher GLB (9 draws, 3,690 tris, 4-row pegboard)
	var pusher_scene: PackedScene = load("res://assets/stage_modular/pusher_cabinet_blueprint.glb")
	if pusher_scene != null:
		var model := pusher_scene.instantiate()
		model.name = "PusherCabinetVisual"
		add_child(model)
		for child in model.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if "LED" in mi.name:
				_led_mat = StandardMaterial3D.new()
				_led_mat.albedo_color = Color("#ffcf60")
				_led_mat.emission_enabled = true
				_led_mat.emission = Color("#ffb830")
				_led_mat.emission_energy_multiplier = 1.4
				mi.material_override = _led_mat
			elif "DarkInterior" in mi.name:
				var dm := StandardMaterial3D.new()
				dm.albedo_color = Color("#2a1812")
				dm.roughness = 0.64
				dm.metallic = 0.14
				mi.material_override = dm
	_vfx_root = Node3D.new()
	_vfx_root.name = "PusherVFX"
	add_child(_vfx_root)

	var showcase_light := OmniLight3D.new()
	showcase_light.name = "PusherShowcaseLight"
	showcase_light.position = Vector3(0.0, 0.96, 0.44)
	showcase_light.light_color = Color("#fff0d0")
	showcase_light.light_energy = 2.35
	showcase_light.omni_range = 6.0
	showcase_light.shadow_enabled = false
	add_child(showcase_light)

	var front_fill := OmniLight3D.new()
	front_fill.name = "PusherFrontFill"
	front_fill.position = Vector3(0.0, -1.05, 2.35)
	front_fill.light_color = Color("#ffebc8")
	front_fill.light_energy = 0.62
	front_fill.omni_range = 4.6
	front_fill.shadow_enabled = false
	add_child(front_fill)

	var brass_slab_mat := StandardMaterial3D.new()
	brass_slab_mat.vertex_color_use_as_albedo = true
	brass_slab_mat.albedo_color = Color("#ffffff")
	brass_slab_mat.roughness = 0.30
	brass_slab_mat.metallic = 0.62
	brass_slab_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	brass_slab_mat.cull_mode = BaseMaterial3D.CULL_BACK
	brass_slab_mat.emission_enabled = true
	brass_slab_mat.emission = Color("#5a3b14")
	brass_slab_mat.emission_energy_multiplier = 0.16
	var brass_nrm: Texture2D = load("res://assets/textures/d1_brushed_brass_tile_normal.jpg")
	if brass_nrm != null:
		brass_slab_mat.normal_enabled = true
		brass_slab_mat.normal_texture = brass_nrm
		brass_slab_mat.normal_scale = 0.42
		brass_slab_mat.uv1_triplanar = true
		brass_slab_mat.uv1_scale = Vector3(1.1, 1.1, 1.1)

	var walls := StaticBody3D.new()
	walls.name = "PusherHousing"
	walls.collision_layer = 1
	walls.collision_mask = 8  # Layer 4: Pusher_Coins
	var pm := PhysicsMaterial.new()
	pm.friction = float(BalanceTuning.PUSHER_PHYSICS["deck_friction"])
	pm.bounce = float(BalanceTuning.PUSHER_PHYSICS["deck_bounce"])
	walls.physics_material_override = pm
	add_child(walls)

	# 1. Deep extended fixed lower playfield deck (top Y = 0.00, Z in [-0.68, +1.02], widened drop slot beyond +1.02)
	_add_col_only(walls, Vector3(0.0, -0.06, 0.17), Vector3(2.20, 0.12, 1.70))
	# 2. Flat vertical side glass walls (X = +/-1.15, ZERO raised side shelves)
	_add_col_only(walls, Vector3(-1.15, 0.52, 0.36), Vector3(0.10, 2.52, 2.26))
	_add_col_only(walls, Vector3(1.15, 0.52, 0.36), Vector3(0.10, 2.52, 2.26))
	# 3. Inner vertical backwall ABOVE the 0.24m pusher slot (pushes upper coins off as pusher retracts)
	_add_col_only(walls, Vector3(0.0, 1.06, -0.73), Vector3(2.28, 1.64, 0.10))
	# 4. Extended clear front glass collider (keeps falling coins inside the 0.40m front drop chasm!)
	_add_col_only(walls, Vector3(0.0, 0.52, DROP_SCORE_Z), Vector3(2.28, 2.52, 0.04))

	# 5. Backwall Pachinko Bounce Pegboard (22 staggered brass pegs across 4 rows, flush coin drop lane)
	var pegs_body := StaticBody3D.new()
	pegs_body.name = "PusherPegs"
	pegs_body.collision_layer = 1
	pegs_body.collision_mask = 8
	var peg_pm := PhysicsMaterial.new()
	peg_pm.friction = 0.03
	peg_pm.bounce = 0.26
	pegs_body.physics_material_override = peg_pm
	add_child(pegs_body)
	for row_def in PEG_ROWS:
		var py: float = float(row_def["y"])
		for px_v in row_def["xs"]:
			var peg_cs := CollisionShape3D.new()
			var peg_cyl := CylinderShape3D.new()
			peg_cyl.radius = 0.015
			peg_cyl.height = 0.12
			peg_cs.shape = peg_cyl
			peg_cs.position = Vector3(float(px_v), py, -0.617)
			peg_cs.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			pegs_body.add_child(peg_cs)

	# Seamless curved S-profile showcase glass tucked cleanly from marquee soffit (Y=1.84) into crimson bumper lip (Y=-0.14) — ZERO floating cut line!
	var front_glass := MeshInstance3D.new()
	front_glass.name = "PusherFrontGlass"
	front_glass.mesh = _build_curved_showcase_glass_mesh()
	if ResourceLoader.exists("res://scripts/shaders/arcade_glass_fresnel.gdshader"):
		var fg_sm := ShaderMaterial.new()
		fg_sm.shader = load("res://scripts/shaders/arcade_glass_fresnel.gdshader")
		fg_sm.set_shader_parameter("tint_color", Color(0.92, 0.98, 0.96, 0.015))
		fg_sm.set_shader_parameter("edge_glass_color", Color(0.60, 0.82, 0.74, 0.34))
		fg_sm.set_shader_parameter("rim_color", Color(1.0, 0.96, 0.88, 0.28))
		fg_sm.set_shader_parameter("fresnel_power", 3.4)
		fg_sm.set_shader_parameter("glare_strength", 0.14)
		front_glass.material_override = fg_sm
	else:
		var glass_mat := StandardMaterial3D.new()
		glass_mat.albedo_color = Color(0.86, 0.94, 1.0, 0.08)
		glass_mat.roughness = 0.05
		glass_mat.metallic = 0.06
		glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		front_glass.material_override = glass_mat
	front_glass.position = Vector3.ZERO
	front_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(front_glass)

	# Long continuous moving dark antique-bronze pusher slab with gilded brass front face (1 draw, 100% FLUSH on Y=0.00 deck!)
	_pusher_slab = AnimatableBody3D.new()
	_pusher_slab.name = "PusherSlab"
	_pusher_slab.sync_to_physics = false
	_pusher_slab.collision_layer = 1
	_pusher_slab.collision_mask = 8
	_pusher_slab.position = Vector3(0.0, 0.12, SHELF_MIN_Z)
	add_child(_pusher_slab)
	var slab_cs := CollisionShape3D.new()
	var slab_bs := BoxShape3D.new()
	slab_bs.size = Vector3(2.16, 0.24, 1.10)
	slab_cs.shape = slab_bs
	_pusher_slab.add_child(slab_cs)
	var slab_mi := MeshInstance3D.new()
	slab_mi.mesh = _build_pusher_slab_mesh(Vector3(2.16, 0.24, 1.10))
	slab_mi.material_override = brass_slab_mat
	slab_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pusher_slab.add_child(slab_mi)

	# Sleek antique-brass drop chute nozzle + subtle translucent golden vertical drop-beam guide
	_drop_nozzle = MeshInstance3D.new()
	_drop_nozzle.name = "DropAimNozzle"
	var noz_m := CylinderMesh.new()
	noz_m.top_radius = 0.072
	noz_m.bottom_radius = 0.048
	noz_m.height = 0.12
	noz_m.radial_segments = 14
	var nozzle_gold_mat := StandardMaterial3D.new()
	nozzle_gold_mat.albedo_color = Color("#cfa14e")
	nozzle_gold_mat.metallic = 0.78
	nozzle_gold_mat.roughness = 0.26
	nozzle_gold_mat.emission_enabled = true
	nozzle_gold_mat.emission = Color("#5a3b0e")
	nozzle_gold_mat.emission_energy_multiplier = 0.16
	_drop_nozzle.mesh = noz_m
	_drop_nozzle.material_override = nozzle_gold_mat
	_drop_nozzle.position = Vector3(0.0, 1.72, NOZZLE_Z)
	_drop_nozzle.scale = Vector3(1.0, 1.0, 0.56)
	_drop_nozzle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop_nozzle.visible = false
	add_child(_drop_nozzle)

	_drop_guide_dot = MeshInstance3D.new()
	_drop_guide_dot.name = "DropAimGuideRing"
	var gqm := QuadMesh.new()
	gqm.size = Vector2(0.065, 0.28)
	_drop_guide_dot.mesh = gqm
	_drop_guide_mat = StandardMaterial3D.new()
	_drop_guide_mat.albedo_color = Color(1.0, 0.90, 0.52, 0.36)
	_drop_guide_mat.emission_enabled = true
	_drop_guide_mat.emission = Color("#f5c24c")
	_drop_guide_mat.emission_energy_multiplier = 1.25
	_drop_guide_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_drop_guide_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drop_guide_mat.no_depth_test = false
	_drop_guide_dot.material_override = _drop_guide_mat
	_drop_guide_dot.position = Vector3(0.0, 1.54, NOZZLE_Z + 0.015)
	_drop_guide_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop_guide_dot.visible = false
	add_child(_drop_guide_dot)


func _build_multimeshes() -> void:
	_items_root = Node3D.new()
	_items_root.name = "PusherItems"
	add_child(_items_root)

	var max_coins := ProfileManager.profile.max_pusher_coins if ProfileManager.profile != null else 30

	# 1 draw call for all coins — 24-sided embossed Royal Guild Gold Coin with custom PBR relief maps
	var coin_mesh: Mesh = _build_guild_coin_mesh(0.118, 0.032, 24)
	var coin_mat := StandardMaterial3D.new()
	coin_mat.albedo_color = Color("#fff4d2")
	coin_mat.metallic = 0.86
	coin_mat.roughness = 0.24
	coin_mat.clearcoat_enabled = true
	coin_mat.clearcoat = 0.32
	coin_mat.clearcoat_roughness = 0.12
	coin_mat.emission_enabled = true
	coin_mat.emission = Color("#c88618")
	coin_mat.emission_energy_multiplier = 0.06
	var c_alb: Texture2D = load("res://assets/textures/guild_coin_albedo.png")
	var c_nrm: Texture2D = load("res://assets/textures/guild_coin_normal.png")
	var c_rgh: Texture2D = load("res://assets/textures/guild_coin_roughness.png")
	if c_alb != null:
		coin_mat.albedo_texture = c_alb
	if c_nrm != null:
		coin_mat.normal_enabled = true
		coin_mat.normal_texture = c_nrm
		coin_mat.normal_scale = 1.25
	if c_rgh != null:
		coin_mat.roughness = 1.0
		coin_mat.roughness_texture = c_rgh
	coin_mesh.surface_set_material(0, coin_mat)

	_coin_mm = MultiMeshInstance3D.new()
	_coin_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_coin_mm.name = "CoinsMultiMesh"
	_coin_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm_c := MultiMesh.new()
	mm_c.transform_format = MultiMesh.TRANSFORM_3D
	mm_c.mesh = coin_mesh
	mm_c.instance_count = max_coins + 48
	_coin_mm.multimesh = mm_c
	add_child(_coin_mm)

	# 1 draw call for all elemental orbs — smooth glass crystal spheres with glowing view-aligned elemental icons
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.108
	orb_mesh.height = 0.216
	orb_mesh.radial_segments = 20
	orb_mesh.rings = 12
	var orb_mat_ov: Material = null
	if ResourceLoader.exists("res://scripts/shaders/orb_crystal.gdshader"):
		var osm := ShaderMaterial.new()
		osm.shader = load("res://scripts/shaders/orb_crystal.gdshader")
		orb_mat_ov = osm
	else:
		var orb_mat := StandardMaterial3D.new()
		orb_mat.vertex_color_use_as_albedo = true
		orb_mat.roughness = 0.12
		orb_mat.emission_enabled = true
		orb_mat.emission = Color("#ffffff")
		orb_mat.emission_energy_multiplier = 0.38
		orb_mat_ov = orb_mat

	_orb_mm = MultiMeshInstance3D.new()
	_orb_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_orb_mm.name = "OrbsMultiMesh"
	_orb_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb_mm.material_override = orb_mat_ov
	var mm_o := MultiMesh.new()
	mm_o.transform_format = MultiMesh.TRANSFORM_3D
	mm_o.use_colors = true
	mm_o.mesh = orb_mesh
	mm_o.instance_count = MAX_ORBS
	_orb_mm.multimesh = mm_o
	add_child(_orb_mm)

	# v2.5: Synchronized Antique Brass Filigree Cage MultiMesh (+1 draw call for all 16 elemental orbs)
	var cage_mesh: Mesh = _extract_glb_mesh("res://assets/props/pusher_element_orb_cage.glb")
	if cage_mesh != null:
		_orb_cage_mm = MultiMeshInstance3D.new()
		_orb_cage_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_orb_cage_mm.name = "OrbsBrassCageMultiMesh"
		_orb_cage_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cage_mat := StandardMaterial3D.new()
		cage_mat.albedo_color = Color("#e3b554")
		cage_mat.metallic = 0.90
		cage_mat.roughness = 0.22
		cage_mat.emission_enabled = true
		cage_mat.emission = Color("#4a330e")
		cage_mat.emission_energy_multiplier = 0.28
		_orb_cage_mm.material_override = cage_mat
		var mm_oc := MultiMesh.new()
		mm_oc.transform_format = MultiMesh.TRANSFORM_3D
		mm_oc.mesh = cage_mesh
		mm_oc.instance_count = MAX_ORBS
		_orb_cage_mm.multimesh = mm_oc
		add_child(_orb_cage_mm)

	# v3.0: 1-draw additive OrbAuraMM (glowing halo behind each crystal orb + colored floor light bounce beneath!)
	var aura_sh := Shader.new()
	aura_sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled;
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r2 = dot(d, d);
	float soft = exp(-r2 * 4.4) * 0.58 + exp(-r2 * 1.9) * 0.24;
	float edge = 1.0 - smoothstep(0.68, 1.0, r2);
	float a = clamp(soft * edge, 0.0, 0.85);
	ALBEDO = COLOR.rgb * (a * COLOR.a);
	ALPHA = a * COLOR.a;
}
"""
	var aura_mat := ShaderMaterial.new()
	aura_mat.shader = aura_sh
	var aura_qm := QuadMesh.new()
	aura_qm.size = Vector2(0.90, 0.90)
	_orb_aura_mm = MultiMeshInstance3D.new()
	_orb_aura_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_orb_aura_mm.name = "OrbAuraMultiMesh"
	_orb_aura_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb_aura_mm.material_override = aura_mat
	var mm_a := MultiMesh.new()
	mm_a.transform_format = MultiMesh.TRANSFORM_3D
	mm_a.use_colors = true
	mm_a.mesh = aura_qm
	mm_a.instance_count = MAX_ORBS * 2
	_orb_aura_mm.multimesh = mm_a
	add_child(_orb_aura_mm)

	# v3.0: 1-draw soft radial contact shadows grounding every gold coin & crystal orb onto the dark antique-bronze deck!
	var sh_sh := Shader.new()
	sh_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled;
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r2 = dot(d, d);
	float a = exp(-r2 * 3.8) * (1.0 - smoothstep(0.65, 1.0, r2)) * 0.56;
	ALBEDO = vec3(0.05, 0.03, 0.015);
	ALPHA = a;
}
"""
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = sh_sh
	var sh_qm := QuadMesh.new()
	sh_qm.size = Vector2(0.28, 0.28)
	_shadow_mm = MultiMeshInstance3D.new()
	_shadow_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shadow_mm.name = "PusherShadowMultiMesh"
	_shadow_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow_mm.material_override = sh_mat
	var mm_s := MultiMesh.new()
	mm_s.transform_format = MultiMesh.TRANSFORM_3D
	mm_s.mesh = sh_qm
	mm_s.instance_count = max_coins + 48 + MAX_ORBS
	_shadow_mm.multimesh = mm_s
	add_child(_shadow_mm)


func _spawn_initial_bed() -> void:
	var lower_base_n: int = int(BalanceTuning.PUSHER_PHYSICS["initial_lower_coins"])
	for i in range(lower_base_n):
		var col := i % 6
		var row := i / 6
		var stagger := 0.09 if (row % 2 == 1) else 0.0
		var x := -0.84 + float(col) * 0.31 + stagger + randf_range(-0.015, 0.015)
		var z := 0.16 + float(row) * 0.165 + randf_range(-0.01, 0.01)
		_spawn_coin(Vector3(clampf(x, -0.92, 0.92), 0.022, clampf(z, 0.15, 0.99)))
	var upper_n := 8
	for j in range(upper_n):
		var ucol := j % 4
		var urow := j / 4
		var ux := -0.68 + float(ucol) * 0.44 + randf_range(-0.02, 0.02)
		var uz := -0.56 + float(urow) * 0.16 + randf_range(-0.015, 0.015)
		_spawn_coin(Vector3(clampf(ux, -0.88, 0.88), 0.268, clampf(uz, -0.60, -0.30)))
	# Clean elemental showcase (3 orbs + 1 relic capsule, no clutter avalanche)
	_spawn_orb("fire",  Vector3(-0.56, 0.36, -0.36))
	_spawn_orb("frost", Vector3( 0.00, 0.36, -0.34))
	_spawn_orb("volt",  Vector3( 0.56, 0.36, -0.36))
	_spawn_misc_item("relic_random", Vector3(-0.42, 0.15, 0.50))


func _spawn_coin(pos: Vector3, vertical_drop: bool = false, is_manual_drop: bool = false) -> void:
	if _coins.size() >= _coin_mm.multimesh.instance_count:
		if not vertical_drop:
			return
		# Always honor manual/active vertical drops by recycling the oldest non-falling bed coin
		var evict_idx := -1
		for ci in range(_coins.size()):
			var cand: RigidBody3D = _coins[ci]
			if is_instance_valid(cand) and not cand.get_meta("peg_lane", false) and cand.position.z < 0.78:
				evict_idx = ci
				break
		if evict_idx < 0 and _coins.size() > 0:
			evict_idx = 0
		if evict_idx >= 0:
			var old_rb: RigidBody3D = _coins[evict_idx]
			if is_instance_valid(old_rb):
				unregister_body(old_rb)
				old_rb.queue_free()
			_coins.remove_at(evict_idx)
	var rb := RigidBody3D.new()
	rb.set_meta("manual_drop", is_manual_drop)
	rb.collision_layer = 8  # Layer 4: Pusher_Coins
	rb.collision_mask = 1 | 8
	rb.mass = 0.35
	rb.linear_damp = float(BalanceTuning.PUSHER_PHYSICS["coin_vertical_linear_damp"]) if vertical_drop else float(BalanceTuning.PUSHER_PHYSICS["coin_linear_damp"])
	rb.angular_damp = float(BalanceTuning.PUSHER_PHYSICS["coin_vertical_angular_damp"]) if vertical_drop else float(BalanceTuning.PUSHER_PHYSICS["coin_angular_damp"])
	rb.continuous_cd = vertical_drop
	var pm := PhysicsMaterial.new()
	pm.friction = float(BalanceTuning.PUSHER_PHYSICS["coin_vertical_friction"]) if vertical_drop else float(BalanceTuning.PUSHER_PHYSICS["coin_friction"])
	pm.bounce = 0.34 if vertical_drop else 0.05
	rb.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.118
	cyl.height = 0.028
	cs.shape = cyl
	rb.add_child(cs)
	rb.position = pos
	if not vertical_drop:
		rb.basis = Basis(Vector3.UP, randf_range(0.0, TAU))
	if vertical_drop:
		# Flat upright flush against the backwall (PusherStage is rotated -90 deg Y -> local Z = world -X)
		rb.basis = Basis(Vector3.BACK, randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, PI * 0.5)
		rb.axis_lock_linear_x = true
		rb.axis_lock_angular_y = true
		rb.axis_lock_angular_z = true
		rb.set_meta("peg_lane", true)
		rb.set_meta("peg_t", 0.0)
		rb.contact_monitor = true
		rb.max_contacts_reported = 2
		rb.body_entered.connect(func(body: Node):
			if is_instance_valid(rb) and rb.get_meta("peg_lane", false) and body != null and body.name == "PusherPegs":
				AudioManager.play_sfx_at_world_x("pusher_peg_ping", pos.x, 0.90, randf_range(0.94, 1.24), -7.5)
		)
		var kick_sign := -1.0 if randf() < 0.5 else 1.0
		var local_v := Vector3(kick_sign * randf_range(0.14, 0.36), -0.85, 0.0)
		var local_w := Vector3(0.0, 0.0, randf_range(-6.5, 6.5))
		rb.linear_velocity = global_transform.basis * local_v
		rb.angular_velocity = global_transform.basis * local_w
	_items_root.add_child(rb)
	register_body(rb)
	_coins.append(rb)


func _count_active_relic_capsules() -> int:
	var n := 0
	for ment in _misc_items:
		var k := String(ment.get("kind", ""))
		if (k == "relic_random" or k == "relic_choice") and is_instance_valid(ment.get("rb")):
			n += 1
	return n


func _flush_queued_relic_capsules() -> void:
	var queued := RunState.consume_pending_pusher_relic_capsules()
	for idx in range(queued.size()):
		var qk := queued[idx]
		var sx := clampf(-0.32 + float(idx % 3) * 0.32 + randf_range(-0.08, 0.08), -0.68, 0.68)
		if qk == "choice":
			# Spawn Golden Relic Chest on lower-mid deck so 1-2 coin pushes drop it into the chute!
			_spawn_misc_item("relic_choice", Vector3(sx, 0.24, randf_range(0.42, 0.60)))
			_spawn_drop_spark(Vector3(sx, 0.26, 0.50), Color("#f5d0fe"))
		else:
			_spawn_misc_item("relic_random", Vector3(sx, 0.36, randf_range(-0.36, -0.26)))


func _spawn_misc_item(kind: String, pos: Vector3) -> RigidBody3D:
	var is_relic := (kind == "relic_random" or kind == "relic_choice")
	if _misc_items.size() >= MAX_MISC_ITEMS and not is_relic:
		return null
	var def_key := kind if kind != "fragment" else "summon_fragment"
	var def: Dictionary = PusherItemsBalance.PUSHER_ITEMS.get(def_key, {})
	var col: Color = Color("#e879f9") if kind == "relic_random" else (Color("#fbbf24") if kind == "relic_choice" else def.get("color", Color.WHITE))
	var rb := RigidBody3D.new()
	rb.collision_layer = 8
	rb.collision_mask = 1 | 8
	rb.mass = 0.54 if kind == "relic_choice" else (0.48 if kind == "relic_random" else 0.42)
	rb.linear_damp = 0.40 if is_relic else 0.45
	rb.angular_damp = 0.78 if is_relic else 0.85
	var mpm := PhysicsMaterial.new()
	mpm.friction = 0.28 if is_relic else 0.36
	mpm.bounce = 0.04
	rb.physics_material_override = mpm
	var cs := CollisionShape3D.new()
	if kind == "claw_part":
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.16, 0.10, 0.16)
		cs.shape = bx
	elif kind == "relic_choice":
		var cbx := BoxShape3D.new()
		cbx.size = Vector3(0.19, 0.13, 0.15)
		cs.shape = cbx
	else:
		var ss := SphereShape3D.new()
		ss.radius = 0.110 if kind == "relic_random" else (0.095 if kind == "fragment" else 0.105)
		cs.shape = ss
	rb.add_child(cs)
	var glb_visual: Node3D = _instantiate_pusher_prop(kind)
	if glb_visual != null:
		rb.add_child(glb_visual)
	else:
		var mi := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		sm.radial_segments = 14
		sm.rings = 8
		mi.mesh = sm
		mat.albedo_color = col
		mat.metallic = 0.22
		mat.roughness = 0.14
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.60
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.52
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(mi)
	rb.position = pos
	_items_root.add_child(rb)
	register_body(rb)
	_misc_items.append({"rb": rb, "kind": kind, "color": col})
	return rb


func _spawn_orb(orb_type: String, pos: Vector3) -> void:
	if _orbs.size() >= MAX_ORBS:
		return
	var def: Dictionary = PusherItemsBalance.ORB_TYPES.get(orb_type, PusherItemsBalance.ORB_TYPES["fire"])
	var rb := RigidBody3D.new()
	rb.collision_layer = 8
	rb.collision_mask = 1 | 8
	rb.mass = 0.44
	rb.linear_damp = 0.45
	rb.angular_damp = 0.85
	var opm := PhysicsMaterial.new()
	opm.friction = 0.36
	opm.bounce = 0.04
	rb.physics_material_override = opm
	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = 0.105
	cs.shape = ss
	rb.add_child(cs)
	rb.position = pos
	_items_root.add_child(rb)
	register_body(rb)
	_orbs.append({"rb": rb, "orb_type": orb_type, "color": def["color"]})


func _sync_wave_auto_budget() -> void:
	if _wave_auto_budget_wave != RunState.wave:
		_wave_auto_budget_wave = RunState.wave
		_wave_auto_coins_spawned = 0
		_wave_auto_orbs_spawned = 0
		_wave_auto_misc_spawned = 0


func _on_drop_requested(bundle: Dictionary) -> void:
	_sync_wave_auto_budget()
	var raw_coin_n := int(bundle.get("coins", 0))
	var coin_room := maxi(0, MAX_WAVE_AUTO_BONUS_COINS - _wave_auto_coins_spawned)
	var coin_n := mini(raw_coin_n, coin_room)
	for i in range(coin_n):
		var slot_idx := _wave_auto_coins_spawned + i
		var cx := lerpf(-0.64, 0.64, float(slot_idx % 5) / 4.0) + randf_range(-0.06, 0.06)
		_spawn_coin(Vector3(cx, 1.56 + float(i) * 0.24, NOZZLE_Z), true, false)
	_wave_auto_coins_spawned += coin_n

	var gems: Array = bundle.get("gems", [])
	var orb_room := maxi(0, MAX_WAVE_AUTO_ORBS - _wave_auto_orbs_spawned)
	var orb_n := mini(gems.size(), orb_room)
	for gi in range(orb_n):
		var ox := (-0.42 if (_wave_auto_orbs_spawned + gi) % 2 == 0 else 0.42) + randf_range(-0.10, 0.10)
		_spawn_orb(String(gems[gi]), Vector3(ox, 0.66 + float(gi) * 0.26, -0.38))
	_wave_auto_orbs_spawned += orb_n

	var raw_frags := int(bundle.get("fragments", 0))
	var frag_n := mini(raw_frags, maxi(0, MAX_WAVE_AUTO_MISC - _wave_auto_misc_spawned))
	for fi in range(frag_n):
		_spawn_misc_item("fragment", Vector3(randf_range(-0.52, 0.52), 0.72 + float(fi) * 0.24, -0.36))
	_wave_auto_misc_spawned += frag_n

	# Boss claw_part is always guaranteed (never dropped by cap)
	for pi in range(int(bundle.get("claw_parts", 0))):
		_spawn_misc_item("claw_part", Vector3(randf_range(-0.46, 0.46), 0.76 + float(pi) * 0.22, -0.34))

	var raw_minis := int(bundle.get("mini_figures", 0))
	var mini_n := mini(raw_minis, maxi(0, MAX_WAVE_AUTO_MISC - _wave_auto_misc_spawned))
	for mi in range(mini_n):
		_spawn_misc_item("mini_figure", Vector3(randf_range(-0.52, 0.52), 0.80 + float(mi) * 0.24, -0.34))
	_wave_auto_misc_spawned += mini_n


func _on_fever_changed(active: bool, _gauge: float) -> void:
	if not active or not stage_active or _fever_timer > 0.0 or _fever_wave_used:
		return
	_fever_wave_used = true
	_fever_timer = 8.0
	RunState.grant_bonus_pusher_drops(2)
	_on_drop_requested({"coins": 2, "gems": ["fire"], "fragments": 0, "claw_parts": 0, "mini_figures": 0})
	AudioManager.play_sfx("fever_fanfare", 1.0)
	var fev_p := Vector3(0.0, 0.42, 0.55)
	if _impact_lights != null and is_instance_valid(_impact_lights):
		_impact_lights.pulse(fev_p, Color("#fde047"), 5.5, 5.6, 0.72, 4)
	if _impact_particles != null and is_instance_valid(_impact_particles):
		_impact_particles.burst_confetti(fev_p, 28, 1.15, 0.95)
		_impact_particles.burst_ring_sparks(fev_p, Color("#fbbf24"), 18, 3.8, 0.48)
	if FeedbackBus != null:
		FeedbackBus.trigger("large", to_global(fev_p), {"hit_stop": 0.08, "slow_scale": 0.25, "ult_dim": 0.30, "flash_color": Color("#fde047"), "trauma_scale": 0.65, "skip_duck": true})
	AudioManager.play_bgm("bgm_pusher_fever", 0.45)
	EventBus.toast_requested.emit("★ 골든 피버 발동! 코인 폭포 + 추가 투하 2회!", Color("#ffe040"))


func _on_prism_jackpot_triggered(_source: String, _reward_text: String) -> void:
	if not stage_active:
		return
	_spawn_drop_spark(Vector3(0.0, 0.35, 0.25), Color("#e879f9"))
	_on_drop_requested({"coins": 2, "gems": [], "fragments": 0, "claw_parts": 0, "mini_figures": 0})
	_flush_queued_relic_capsules()


func get_aim_x() -> float:
	return _aim_x


func set_aim_x(x: float) -> void:
	_aim_x = clampf(x, AIM_MIN_X, AIM_MAX_X)
	_manual_aim_hold_t = 0.85
	if _drop_nozzle != null:
		_drop_nozzle.position.x = _aim_x
	if _drop_guide_dot != null:
		_drop_guide_dot.position.x = _aim_x


func _build_pachinko_gate_and_glint() -> void:
	_gate_root = Node3D.new()
	_gate_root.name = "PachinkoMultiplierGate"
	_gate_root.position = Vector3(0.0, 0.56, NOZZLE_Z)
	_gate_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_gate_root)

	_gate_bar_mat = StandardMaterial3D.new()
	_gate_bar_mat.albedo_color = Color("#fde047")
	_gate_bar_mat.emission_enabled = true
	_gate_bar_mat.emission = Color("#f59e0b")
	_gate_bar_mat.emission_energy_multiplier = 2.0
	_gate_bar_mat.roughness = 0.25
	_gate_bar_mat.metallic = 0.65

	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.032, 0.05)
	bar.mesh = bm
	bar.material_override = _gate_bar_mat
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gate_root.add_child(bar)

	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.03, 0.11, 0.05)
		post.mesh = pm
		post.position = Vector3(side * 0.18, 0.04, 0.0)
		post.material_override = _gate_bar_mat
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gate_root.add_child(post)

	_gate_label = Label3D.new()
	_gate_label.text = "x2 코인"
	_gate_label.font_size = 24
	_gate_label.pixel_size = 0.0024
	_gate_label.position = Vector3(0.0, 0.11, 0.03)
	_gate_label.modulate = Color("#fff3c4")
	_gate_label.outline_modulate = Color("#0b0f1a")
	_gate_label.outline_size = 6
	_gate_label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_gate_root.add_child(_gate_label)

	# Pre-allocated Edge-Teeter Glint halo (zero-alloc in _process)
	_edge_glint_mat = StandardMaterial3D.new()
	_edge_glint_mat.albedo_color = Color(1.0, 0.92, 0.48, 0.72)
	_edge_glint_mat.emission_enabled = true
	_edge_glint_mat.emission = Color("#fde047")
	_edge_glint_mat.emission_energy_multiplier = 2.6
	_edge_glint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_edge_glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_edge_glint = MeshInstance3D.new()
	var gm := TorusMesh.new()
	gm.inner_radius = 0.085; gm.outer_radius = 0.12; gm.rings = 12; gm.ring_segments = 6
	_edge_glint.mesh = gm
	_edge_glint.material_override = _edge_glint_mat
	_edge_glint.visible = false
	_edge_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge_glint.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_edge_glint)


func get_pachinko_gate_x() -> float:
	return _gate_x


func ensure_wave_floor_bed() -> void:
	_fever_wave_used = false
	_cascade_triad_triggered_wave = false
	_sync_wave_auto_budget()
	# Flush bonus coins banked from Battle Fever Overdrive or Prism Vault
	var banked := RunState.consume_pending_battle_fever_coins()
	if banked > 0:
		_on_drop_requested({"coins": banked, "gems": [], "fragments": 0, "claw_parts": 0, "mini_figures": 0})
	# v5.2 Triad Claw -> Pusher flush (Double Grab / TECH GRAB golden tokens + Fever)
	var claw_triad := RunState.consume_claw_triad_bonus()
	var triad_tokens := int(claw_triad.get("tokens", 0))
	var triad_fever := float(claw_triad.get("fever", 0.0))
	if triad_tokens > 0 or triad_fever > 0.0:
		if triad_tokens > 0:
			_on_drop_requested({"coins": mini(3, triad_tokens), "gems": [], "fragments": 0, "claw_parts": 0, "mini_figures": 0})
		if triad_fever > 0.0:
			RunState.add_fever(triad_fever / 100.0)
		EventBus.toast_requested.emit("★ Triad 연쇄! 클로 황금 토큰 %d개 · 피버 +%d%% 투입!" % [triad_tokens, int(roundf(triad_fever))], Color("#fde047"))
	# Flush queued Golden Relic Chests (Elite / Mid-Boss / Prism Jackpot) onto the Pusher shelf
	_flush_queued_relic_capsules()
	# Keep at least 1 physical Relic Capsule active on the shelf on wave transitions (max 2 active)
	if not TutorialManager.is_run_active() and _count_active_relic_capsules() == 0:
		_spawn_misc_item("relic_random", Vector3(randf_range(-0.42, 0.42), 0.34, -0.34))
	# Restore baseline coin bed ONLY between waves (prevents within-wave infinite coin copy exploit)
	var target_min: int = int(BalanceTuning.PUSHER_PHYSICS["wave_bed_target_min"])
	var idx := 0
	while _coins.size() < target_min:
		var ux := lerpf(-0.82, 0.82, float(idx % 6) / 5.0) + randf_range(-0.02, 0.02)
		if idx < 20:
			var lz := clampf(0.20 + float(idx / 6) * 0.24 + randf_range(-0.015, 0.015), 0.18, 0.96)
			_spawn_coin(Vector3(clampf(ux, -0.88, 0.88), 0.028, lz))
		else:
			var uz := -0.56 + float(((idx - 10) / 4) % 2) * 0.16
			_spawn_coin(Vector3(clampf(ux, -0.88, 0.88), 0.28, uz))
		idx += 1


func drop_manual_coin() -> bool:
	if not stage_active or RunState.run_over_modal_open:
		return false
	if RunState.pusher_manual_drops_left <= 0:
		EventBus.toast_requested.emit("이번 웨이브 코인 투하를 모두 사용했습니다! 다음 웨이브로 이동하세요.", Color("#fbbf24"))
		return false
	if not RunState.consume_pusher_manual_drop():
		var cost := int(PusherItemsBalance.PUSHER_ITEMS["coin"].get("manual_drop_cost", 3))
		EventBus.toast_requested.emit("골드가 부족합니다 (%dG 필요)" % cost, Color("#f87171"))
		return false
	_spawn_coin(Vector3(_aim_x, 1.56, NOZZLE_Z), true, true)
	_spawn_drop_spark(Vector3(_aim_x, 1.56, NOZZLE_Z + 0.04), Color("#ffe066"))
	AudioManager.play_sfx_layered([
		{"key": "joystick_click", "pitch": 1.18, "jitter": 0.05, "vol_db": -4.0},
		{"key": "coin_clink", "pitch": 0.98, "jitter": 0.06, "vol_db": -0.5, "delay": 0.025},
	], "pusher_drop", 45)
	if _drop_nozzle != null and is_instance_valid(_drop_nozzle):
		if _nozzle_tween != null and _nozzle_tween.is_valid():
			_nozzle_tween.kill()
		_drop_nozzle.scale = Vector3(1.18, 0.82, 0.68)
		_nozzle_tween = create_tween()
		_nozzle_tween.tween_property(_drop_nozzle, "scale", Vector3(1.0, 1.0, 0.58), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not TutorialManager.is_run_active():
		RunState.advance_prism_pity(1, "pusher_drop")
	TutorialManager.on_pusher_coin_dropped()
	return true


func _physics_process(delta: float) -> void:
	if not stage_active or _modal_paused or RunState.blocking_modal_open:
		return
	if _coin_combo_timer > 0.0:
		_coin_combo_timer = maxf(0.0, _coin_combo_timer - delta)
		if _coin_combo_timer <= 0.0:
			_coin_combo_count = 0
	var speed := 2.4
	if _impact_lights == null:
		_impact_lights = ImpactLightPool.new()
		add_child(_impact_lights)
	if _impact_particles == null:
		_impact_particles = ImpactParticlePool.new()
		add_child(_impact_particles)
	_impact_lights.update_lights(delta)
	_impact_particles.update_particles(delta)
	if _fever_timer > 0.0:
		_fever_timer = maxf(0.0, _fever_timer - delta)
		speed = 4.6
		if _fever_timer <= 0.0:
			RunState.fever_active = false
			RunState.fever_gauge = 0.0
			EventBus.pusher_fever_changed.emit(false, 0.0)
			if AudioManager.get_bgm_current_key() == "bgm_pusher_fever":
				AudioManager.play_bgm("bgm_workshop", 0.60)

	_phase_t += delta * speed * _pusher_speed_mult
	var z := lerpf(SHELF_MIN_Z, SHELF_MAX_Z, (sin(_phase_t) + 1.0) * 0.5)
	_pusher_slab.position.z = z

	# v5.2 Moving Pachinko x2 Multiplier Gate oscillation & mode cycling
	_gate_phase += delta * 0.85
	_gate_x = sin(_gate_phase) * 0.58
	_gate_mode_t += delta
	if _gate_mode_t >= 5.0:
		_gate_mode_t = 0.0
		_gate_mode = (_gate_mode + 1) % 3
	if _gate_root != null:
		_gate_root.position.x = _gate_x
	if _gate_flash_t > 0.0:
		_gate_flash_t = maxf(0.0, _gate_flash_t - delta)
	if _gate_label != null and _gate_bar_mat != null:
		_gate_bar_mat.emission_energy_multiplier = 3.6 if _gate_flash_t > 0.0 else 1.4
		if _gate_mode == 0:
			_gate_label.text = "x2 코인"
			_gate_bar_mat.emission = Color("#f59e0b")
		elif _gate_mode == 1:
			_gate_label.text = "★ 원소 오브"
			_gate_bar_mat.emission = Color("#38bdf8")
		else:
			_gate_label.text = "피버 +18%"
			_gate_bar_mat.emission = Color("#f43f5e")

	# Aiming rail: manual A/D or Left/Right fine-aiming, otherwise smooth auto-oscillation
	var manual_dir := 0.0
	if not RunState.run_over_modal_open:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			manual_dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			manual_dir += 1.0
	if absf(manual_dir) > 0.01:
		_aim_x = clampf(_aim_x + manual_dir * AIM_MANUAL_SPEED * delta, AIM_MIN_X, AIM_MAX_X)
		_manual_aim_hold_t = 0.85
	elif _manual_aim_hold_t > 0.0:
		_manual_aim_hold_t = maxf(0.0, _manual_aim_hold_t - delta)
	else:
		var osc_spd := 1.55 if _fever_timer > 0.0 else AIM_OSC_SPEED
		_aim_x += _aim_dir * osc_spd * delta
		if _aim_x >= AIM_MAX_X:
			_aim_x = AIM_MAX_X
			_aim_dir = -1.0
		elif _aim_x <= AIM_MIN_X:
			_aim_x = AIM_MIN_X
			_aim_dir = 1.0
	if _drop_nozzle != null:
		_drop_nozzle.position.x = _aim_x
	if _drop_guide_dot != null:
		_drop_guide_dot.position.x = _aim_x
		var sweet_spot := z < -0.60
		if _drop_guide_mat != null:
			_drop_guide_mat.albedo_color = Color(1.0, 0.94, 0.62, 0.52) if sweet_spot else Color(0.96, 0.72, 0.24, 0.28)
			_drop_guide_mat.emission = Color("#fde68a") if sweet_spot else Color("#d99124")
			_drop_guide_mat.emission_energy_multiplier = 1.8 if sweet_spot else 0.85

	# Check scored coins falling through the front drop slot (lip at Z = +1.20) & release pegboard locks below Y = 0.44
	for i in range(_coins.size() - 1, -1, -1):
		var rb: RigidBody3D = _coins[i]
		if not is_instance_valid(rb):
			_coins.remove_at(i)
			continue
		if rb.get_meta("peg_lane", false):
			var pt: float = float(rb.get_meta("peg_t", 0.0)) + delta
			rb.set_meta("peg_t", pt)
			if rb.get_meta("manual_drop", false) and not rb.get_meta("gate_hit", false) and rb.position.y <= 0.65 and rb.position.y >= 0.45 and absf(rb.position.x - _gate_x) <= 0.21:
				rb.set_meta("gate_hit", true)
				_gate_flash_t = 0.28
				_spawn_drop_spark(Vector3(_gate_x, 0.56, NOZZLE_Z), Color("#fde047"))
				_spawn_drop_spark(Vector3(_gate_x, 0.62, NOZZLE_Z), Color("#fef08a"))
				AudioManager.play_sfx_at_world_x("coin_clink", _gate_x, 0.90, 1.38)
				FeedbackBus.trigger("medium", Vector3(_gate_x, 0.56, NOZZLE_Z), {"sfx": "jackpot", "pitch": 1.24, "hit_stop": 0.040, "slow_scale": 0.35})
				if _gate_mode == 0:
					_spawn_coin(Vector3(clampf(_gate_x + randf_range(-0.12, 0.12), -0.74, 0.74), 0.34, -0.36), false)
					EventBus.toast_requested.emit("★ 파친코 x2 게이트! 보너스 코인 1개 추가 투하!", Color("#fde047"))
				elif _gate_mode == 1:
					var okeys := ["fire", "frost", "volt", "heal"]
					_spawn_orb(okeys[randi() % okeys.size()], Vector3(clampf(_gate_x, -0.62, 0.62), 0.42, -0.32))
					EventBus.toast_requested.emit("★ 파친코 오브 게이트! 원소 오브 생성!", Color("#38bdf8"))
				else:
					RunState.add_fever(0.18)
					EventBus.toast_requested.emit("★ 파친코 피버 게이트! 피버 게이지 +18%%!", Color("#fb7185"))
			if rb.position.y <= 0.44 or pt >= 1.6:
				rb.set_meta("peg_lane", false)
				rb.axis_lock_linear_x = false
				rb.axis_lock_angular_y = false
				rb.axis_lock_angular_z = false
				rb.linear_damp = float(BalanceTuning.PUSHER_PHYSICS["coin_linear_damp"])
				rb.angular_damp = float(BalanceTuning.PUSHER_PHYSICS["coin_angular_damp"])
				rb.linear_velocity += global_transform.basis * Vector3(0.0, 0.0, randf_range(0.26, 0.46))
				rb.angular_velocity += global_transform.basis * Vector3(randf_range(2.5, 4.8), 0.0, 0.0)
			elif rb.linear_velocity.length() < 0.14:
				var nudge_dir := -1.0 if randf() < 0.5 else 1.0
				rb.linear_velocity += global_transform.basis * Vector3(nudge_dir * 0.42, -0.18, 0.0)
		if rb.position.y < -0.42 or rb.position.z > DROP_SCORE_Z:
			var coin_def: Dictionary = PusherItemsBalance.PUSHER_ITEMS["coin"]
			var reward := (int(coin_def["gold_per_coin_fever"]) if _fever_timer > 0.0 else int(coin_def["gold_per_coin"])) + (1 if RunState.has_relic("heavy_pusher") else 0)
			RunState.add_gold(reward)
			var spark_p := Vector3(clampf(rb.position.x, -0.95, 0.95), -0.12, 1.22)
			_spawn_drop_spark(spark_p, Color("#ffd859"))
			if _impact_lights != null:
				_impact_lights.pulse(spark_p, Color("#ffd859"), 3.4 if _fever_timer > 0.0 else 2.2, 2.8, 0.20, 1)
			if _impact_particles != null:
				_impact_particles.burst_sparks(spark_p, Vector3.UP, Color("#ffe28a"), 10 if _fever_timer > 0.0 else 6, 3.2, 0.28)
			_coin_combo_count = mini(_coin_combo_count + 1, 10)
			_coin_combo_timer = 0.78
			AudioManager.play_pusher_coin_combo(_coin_combo_count, rb.position.x)
			if _coin_combo_count >= 5 and not _cascade_triad_triggered_wave:
				_cascade_triad_triggered_wave = true
				RunState.bank_pusher_cascade_triad()
				FeedbackBus.trigger("large", Vector3(0.0, 0.2, 1.1), {"sfx": "jackpot", "pitch": 1.12, "skip_hit_stop": true, "ult_dim": 0.26, "flash_color": Color("#7ce8ff")})
				if _impact_lights != null:
					_impact_lights.pulse(Vector3(0.0, 0.25, 1.15), Color("#4ce0ff"), 5.2, 4.6, 0.55, 4)
				if _impact_particles != null:
					_impact_particles.burst_confetti(Vector3(0.0, 0.25, 1.15), 26, 1.0, 0.88)
				EventBus.toast_requested.emit("★ Triad 코인 폭포! 다음 전투 슈퍼 오브(+35%%) · SMASH 85%% 예약!", Color("#38bdf8"))
			EventBus.pusher_coin_scored.emit(reward)
			unregister_body(rb)
			rb.queue_free()
			_coins.remove_at(i)

	# Check scored elemental orbs falling through the open drop chasm
	for i in range(_orbs.size() - 1, -1, -1):
		var entry: Dictionary = _orbs[i]
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			_orbs.remove_at(i)
			continue
		if rb.position.y < -0.42 or rb.position.z > DROP_SCORE_Z:
			var ot: String = entry["orb_type"]
			RunState.add_orb_buff(ot)
			if not TutorialManager.is_run_active():
				RunState.advance_prism_pity(1, "pusher_orb")
			AudioManager.play_pusher_item_score("orb")
			EventBus.pusher_orb_scored.emit(ot)
			_spawn_drop_spark(Vector3(clampf(rb.position.x, -0.95, 0.95), -0.14, 1.22), entry["color"])
			var oname: String = PusherItemsBalance.ORB_TYPES[ot]["name"]
			EventBus.toast_requested.emit("%s 획득! 다음 전투 시작 시 자동 발동" % oname, entry["color"])
			unregister_body(rb)
			rb.queue_free()
			_orbs.remove_at(i)

	for i in range(_misc_items.size() - 1, -1, -1):
		var ment: Dictionary = _misc_items[i]
		var mrb: RigidBody3D = ment["rb"]
		if not is_instance_valid(mrb):
			_misc_items.remove_at(i)
			continue
		if mrb.position.y < -0.42 or mrb.position.z > DROP_SCORE_Z:
			var kind: String = ment["kind"]
			match kind:
				"fragment":
					RunState.add_summon_fragment()
					EventBus.pusher_fragment_scored.emit()
				"claw_part":
					RunState.bank_claw_part()
					EventBus.pusher_claw_part_scored.emit()
				"mini_figure":
					RunState.grant_mini_figure_hero()
					EventBus.pusher_mini_figure_scored.emit()
				"relic_random":
					var gained_rid := RunState.grant_random_relic("pusher_capsule")
					EventBus.pusher_relic_scored.emit(gained_rid, false)
				"relic_choice":
					RunState.request_relic_pick("pusher_chest")
					EventBus.pusher_relic_scored.emit("", true)
			AudioManager.play_pusher_item_score(kind)
			if kind == "relic_choice" or kind == "relic_random":
				FeedbackBus.trigger("large" if kind == "relic_choice" else "medium", mrb.global_position, {"trauma_scale": 0.95 if kind == "relic_choice" else 0.65, "skip_hit_stop": true, "ult_dim": 0.30, "flash_color": Color("#ffe59e")})
				if _impact_lights != null:
					_impact_lights.pulse(Vector3(clampf(mrb.position.x, -0.95, 0.95), 0.15, 1.20), ment["color"], 5.0, 4.4, 0.55, 4)
				if _impact_particles != null:
					_impact_particles.burst_confetti(Vector3(clampf(mrb.position.x, -0.95, 0.95), 0.15, 1.20), 28, 1.05, 0.92)
			_spawn_drop_spark(Vector3(clampf(mrb.position.x, -0.95, 0.95), -0.14, 1.22), ment["color"])
			if kind == "fragment":
				EventBus.toast_requested.emit("소환석 조각 획득!", ment["color"])
			elif kind == "claw_part":
				EventBus.toast_requested.emit("집게 부품 획득! 모드를 선택해 무료 강화!", ment["color"])
			elif kind == "mini_figure":
				EventBus.toast_requested.emit("미니 피규어! 대기석에 영웅 합류!", ment["color"])
			elif kind == "relic_choice":
				EventBus.toast_requested.emit("★ 황금 유물함 획득! 유물 3종 중 1종을 고르세요!", Color("#f5d0fe"))
			if kind == "relic_choice" or kind == "relic_random":
				EventBus.camera_finisher_push_requested.emit(mrb.global_position, 0.30, 0.15, 1.8)
			unregister_body(mrb)
			mrb.queue_free()
			_misc_items.remove_at(i)


func _init_drop_spark_pool() -> void:
	if _vfx_root == null or not _drop_spark_pool.is_empty():
		return
	_drop_spark_mesh = TorusMesh.new()
	_drop_spark_mesh.inner_radius = 0.08
	_drop_spark_mesh.outer_radius = 0.14
	_drop_spark_mesh.rings = 10
	_drop_spark_mesh.ring_segments = 6
	for _i in range(8):
		var ring := MeshInstance3D.new()
		ring.mesh = _drop_spark_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.85, 0.35, 0.0)
		mat.emission_enabled = true
		mat.emission = Color("#ffd859")
		mat.emission_energy_multiplier = 2.6
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		ring.visible = false
		_vfx_root.add_child(ring)
		_drop_spark_pool.append({"node": ring, "mat": mat, "age": -1.0, "dur": 0.30})


func _spawn_drop_spark(pos: Vector3, col: Color) -> void:
	if _drop_spark_pool.is_empty():
		_init_drop_spark_pool()
	var chosen: Dictionary = {}
	for entry in _drop_spark_pool:
		if float(entry["age"]) < 0.0:
			chosen = entry
			break
	if chosen.is_empty() and not _drop_spark_pool.is_empty():
		chosen = _drop_spark_pool[0]
	if chosen.is_empty():
		return
	var ring: MeshInstance3D = chosen["node"]
	var mat: StandardMaterial3D = chosen["mat"]
	mat.albedo_color = col
	mat.emission = col
	ring.position = pos
	ring.scale = Vector3.ONE
	ring.visible = true
	chosen["age"] = 0.0


func _process(delta: float) -> void:
	if not _drop_spark_pool.is_empty():
		for sp in _drop_spark_pool:
			var age := float(sp["age"])
			if age < 0.0:
				continue
			age += delta
			var dur := float(sp["dur"])
			var ring: MeshInstance3D = sp["node"]
			var mat: StandardMaterial3D = sp["mat"]
			if age >= dur:
				sp["age"] = -1.0
				ring.visible = false
			else:
				sp["age"] = age
				var t := age / dur
				var ease_out := 1.0 - (1.0 - t) * (1.0 - t)
				ring.scale = Vector3.ONE * lerpf(1.0, 3.4, ease_out)
				var c := mat.albedo_color
				c.a = 1.0 - t
				mat.albedo_color = c
	if _led_mat != null:
		var surge := clampf((sin(_phase_t) + 1.0) * 0.5, 0.0, 1.0)
		if _fever_timer > 0.0:
			_led_mat.emission = Color("#ffe066").lerp(Color("#f472b6"), 0.35 * absf(sin(_phase_t * 6.0)))
			_led_mat.emission_energy_multiplier = 2.0 + 1.4 * absf(sin(_phase_t * 8.5))
		else:
			var chase_spd := lerpf(1.4, 5.2, surge * surge)
			_led_mat.emission = Color("#ffae33").lerp(Color("#fde68a"), surge * 0.45)
			_led_mat.emission_energy_multiplier = 0.95 + (0.65 + 0.85 * surge) * absf(sin(_phase_t * chase_spd))
	if not visible:
		return
	var hide_xf := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -50, 0))
	var flat_rot := Basis(Vector3.RIGHT, -PI * 0.5)
	var collar_basis := Basis().scaled(Vector3(0.82, 0.28, 0.82))
	var mm_c := _coin_mm.multimesh
	var mm_s: MultiMesh = _shadow_mm.multimesh if _shadow_mm != null else null
	var inv_self := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	var sh_idx := 0
	var teeter_found := false
	var teeter_pos := Vector3.ZERO
	var teeter_max_z := 0.92
	for i in range(mm_c.instance_count):
		if i < _coins.size() and is_instance_valid(_coins[i]):
			var crb := _coins[i]
			var cxf := (inv_self * crb.get_global_transform_interpolated()) if crb.is_inside_tree() else crb.transform
			mm_c.set_instance_transform(i, cxf)
			if cxf.origin.z >= teeter_max_z and cxf.origin.z <= 1.24 and cxf.origin.y > -0.10:
				teeter_max_z = cxf.origin.z
				teeter_pos = cxf.origin
				teeter_found = true
			if mm_s != null and sh_idx < mm_s.instance_count:
				var cp := cxf.origin
				if not crb.get_meta("peg_lane", false) and cp.z < DECK_FRONT_LIP_Z and cp.y > -0.02 and cp.y < 0.36:
					var sy := 0.244 if cp.y > 0.20 else 0.006
					mm_s.set_instance_transform(sh_idx, Transform3D(flat_rot, Vector3(cp.x, sy, cp.z)))
				else:
					mm_s.set_instance_transform(sh_idx, hide_xf)
				sh_idx += 1
		else:
			mm_c.set_instance_transform(i, hide_xf)
			if mm_s != null and sh_idx < mm_s.instance_count:
				mm_s.set_instance_transform(sh_idx, hide_xf)
				sh_idx += 1
	if _edge_glint != null and _edge_glint_mat != null:
		if teeter_found and stage_active:
			_edge_glint_t += delta * 7.5
			var gs := 1.0 + 0.14 * sin(_edge_glint_t)
			_edge_glint.position = Vector3(teeter_pos.x, maxf(0.02, teeter_pos.y + 0.03), teeter_pos.z)
			_edge_glint.scale = Vector3(gs, 1.0, gs)
			_edge_glint.visible = true
		else:
			_edge_glint.visible = false

	var mm_o := _orb_mm.multimesh
	var mm_oc: MultiMesh = _orb_cage_mm.multimesh if _orb_cage_mm != null else null
	var mm_a: MultiMesh = _orb_aura_mm.multimesh if _orb_aura_mm != null else null
	for i in range(mm_o.instance_count):
		if i < _orbs.size() and is_instance_valid(_orbs[i]["rb"]):
			var orb_rb := _orbs[i]["rb"] as RigidBody3D
			var xf: Transform3D = (inv_self * orb_rb.get_global_transform_interpolated()) if orb_rb.is_inside_tree() else orb_rb.transform
			var op := xf.origin
			var col: Color = _orbs[i]["color"]
			mm_o.set_instance_transform(i, xf)
			mm_o.set_instance_color(i, col)
			if mm_oc != null:
				# Sleek basal antique-gold setting collar cupping the bottom of the crystal orb (never covers glowing icon!)
				mm_oc.set_instance_transform(i, Transform3D(collar_basis, op + Vector3(0.0, -0.056, 0.0)))
			if mm_a != null:
				# Halo quad slightly behind orb facing front (+Z) + colored floor bounce disc beneath orb!
				var pulse := 0.94 + 0.06 * sin(_phase_t * 2.2 + float(i) * 1.4)
				mm_a.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (pulse * 1.12)), op + Vector3(0.0, 0.01, -0.055)))
				mm_a.set_instance_color(i, Color(col.r, col.g, col.b, 1.0))
				var by := 0.246 if op.y > 0.22 else 0.008
				mm_a.set_instance_transform(MAX_ORBS + i, Transform3D(flat_rot.scaled(Vector3(1.42, 1.0, 1.42)), Vector3(op.x, by, op.z)))
				mm_a.set_instance_color(MAX_ORBS + i, Color(col.r, col.g, col.b, 0.92))
			if mm_s != null and sh_idx < mm_s.instance_count:
				var osy := 0.244 if op.y > 0.22 else 0.006
				mm_s.set_instance_transform(sh_idx, Transform3D(flat_rot.scaled(Vector3(1.15, 1.0, 1.15)), Vector3(op.x, osy, op.z)))
				sh_idx += 1
		else:
			mm_o.set_instance_transform(i, hide_xf)
			if mm_oc != null:
				mm_oc.set_instance_transform(i, hide_xf)
			if mm_a != null:
				mm_a.set_instance_transform(i, hide_xf)
				mm_a.set_instance_transform(MAX_ORBS + i, hide_xf)
			if mm_s != null and sh_idx < mm_s.instance_count:
				mm_s.set_instance_transform(sh_idx, hide_xf)
				sh_idx += 1


func _build_guild_coin_mesh(r_outer: float, h: float, segs: int) -> ArrayMesh:
	# Embossed 3D Royal Guild Gold Coin: chamfered milled rim + dual-sided recessed medallion with planar UVs & tangents (1 draw call)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hh := h * 0.5
	var r_chamf := r_outer * 0.94
	var r_in := r_outer * 0.82
	var y_edge := hh * 0.72
	var y_rec := hh * 0.64
	var inv_d := 0.5 / r_outer
	var uv_of := func(v: Vector3) -> Vector2:
		return Vector2(0.5 + v.x * inv_d, 0.5 + v.z * inv_d)
	var emit_tri := func(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
		st.set_uv(ua); st.add_vertex(a)
		st.set_uv(ub); st.add_vertex(b)
		st.set_uv(uc); st.add_vertex(c)

	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		# Outer cylindrical milled band (subtle gold rim UV near r=0.92)
		var te0 := Vector3(c0 * r_outer, y_edge, s0 * r_outer)
		var te1 := Vector3(c1 * r_outer, y_edge, s1 * r_outer)
		var be0 := Vector3(c0 * r_outer, -y_edge, s0 * r_outer)
		var be1 := Vector3(c1 * r_outer, -y_edge, s1 * r_outer)
		var u_rim0 := Vector2(0.5 + c0 * 0.46, 0.5 + s0 * 0.46)
		var u_rim1 := Vector2(0.5 + c1 * 0.46, 0.5 + s1 * 0.46)
		emit_tri.call(te0, be0, be1, u_rim0, u_rim0, u_rim1)
		emit_tri.call(te0, be1, te1, u_rim0, u_rim1, u_rim1)

		# Top outer chamfer -> raised rim -> inner recessed medallion face
		var tc0 := Vector3(c0 * r_chamf, hh, s0 * r_chamf)
		var tc1 := Vector3(c1 * r_chamf, hh, s1 * r_chamf)
		var ti0 := Vector3(c0 * r_in, y_rec, s0 * r_in)
		var ti1 := Vector3(c1 * r_in, y_rec, s1 * r_in)
		var t_center := Vector3(0.0, y_rec, 0.0)
		emit_tri.call(te0, te1, tc1, uv_of.call(te0), uv_of.call(te1), uv_of.call(tc1))
		emit_tri.call(te0, tc1, tc0, uv_of.call(te0), uv_of.call(tc1), uv_of.call(tc0))
		emit_tri.call(tc0, tc1, ti1, uv_of.call(tc0), uv_of.call(tc1), uv_of.call(ti1))
		emit_tri.call(tc0, ti1, ti0, uv_of.call(tc0), uv_of.call(ti1), uv_of.call(ti0))
		emit_tri.call(t_center, ti0, ti1, Vector2(0.5, 0.5), uv_of.call(ti0), uv_of.call(ti1))

		# Bottom outer chamfer -> raised rim -> inner recessed medallion face (mirrored so flipped coins shine!)
		var bc0 := Vector3(c0 * r_chamf, -hh, s0 * r_chamf)
		var bc1 := Vector3(c1 * r_chamf, -hh, s1 * r_chamf)
		var bi0 := Vector3(c0 * r_in, -y_rec, s0 * r_in)
		var bi1 := Vector3(c1 * r_in, -y_rec, s1 * r_in)
		var b_center := Vector3(0.0, -y_rec, 0.0)
		emit_tri.call(be0, bc1, be1, uv_of.call(be0), uv_of.call(bc1), uv_of.call(be1))
		emit_tri.call(be0, bc0, bc1, uv_of.call(be0), uv_of.call(bc0), uv_of.call(bc1))
		emit_tri.call(bc0, bi1, bc1, uv_of.call(bc0), uv_of.call(bi1), uv_of.call(bc1))
		emit_tri.call(bc0, bi0, bi1, uv_of.call(bc0), uv_of.call(bi0), uv_of.call(bi1))
		emit_tri.call(b_center, bi1, bi0, Vector2(0.5, 0.5), uv_of.call(bi1), uv_of.call(bi0))
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func _instantiate_pusher_prop(kind: String) -> Node3D:
	if not PUSHER_PROP_PATHS.has(kind):
		return null
	if not _prop_scenes.has(kind):
		var path: String = String(PUSHER_PROP_PATHS[kind])
		if ResourceLoader.exists(path):
			_prop_scenes[kind] = load(path) as PackedScene
		else:
			_prop_scenes[kind] = null
	var scene: PackedScene = _prop_scenes.get(kind) as PackedScene
	if scene == null:
		return null
	if _jewel_shader == null and ResourceLoader.exists(RELIC_JEWEL_SHADER_PATH):
		_jewel_shader = load(RELIC_JEWEL_SHADER_PATH) as Shader
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = "PropVisual_" + kind
	var gem_base := Color("#d946ef")
	var gem_core := Color("#fdf4ff")
	var pulse_spd := 2.5
	if kind == "fragment":
		gem_base = Color("#7c3aed")
		gem_core = Color("#ddd6fe")
		pulse_spd = 2.0
	elif kind == "claw_part":
		gem_base = Color("#06b6d4")
		gem_core = Color("#cffafe")
		pulse_spd = 3.0
	elif kind == "relic_choice":
		gem_base = Color("#e879f9")
		gem_core = Color("#fff0ff")
		pulse_spd = 2.5
	_enhance_pusher_prop_materials(inst, gem_base, gem_core, pulse_spd)
	return inst


func _enhance_pusher_prop_materials(node: Node, gem_base: Color, gem_core: Color, pulse_spd: float) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var n_low := mi.name.to_lower()
		var is_gem := ("gem" in n_low or "spire" in n_low or "servo_glow" in n_low)
		if is_gem and _jewel_shader != null:
			var sm := ShaderMaterial.new()
			sm.shader = _jewel_shader
			sm.set_shader_parameter("base_color", gem_base)
			sm.set_shader_parameter("core_color", gem_core)
			sm.set_shader_parameter("rim_power", 2.3)
			sm.set_shader_parameter("rim_strength", 1.70)
			sm.set_shader_parameter("core_glow", 0.98)
			sm.set_shader_parameter("pulse_speed", pulse_spd)
			mi.material_override = sm
		elif mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var surf_mat := mi.mesh.surface_get_material(si)
				if surf_mat is StandardMaterial3D:
					var dup := (surf_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if dup.metallic >= 0.70:
						dup.emission_enabled = true
						dup.emission = dup.albedo_color
						dup.emission_energy_multiplier = 0.16
					mi.set_surface_override_material(si, dup)
	for child in node.get_children():
		_enhance_pusher_prop_materials(child, gem_base, gem_core, pulse_spd)

func _extract_glb_mesh(glb_path: String) -> Mesh:
	if not ResourceLoader.exists(glb_path):
		return null
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate()
	var found: Mesh = null
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			found = (cur as MeshInstance3D).mesh
			break
		for ch in cur.get_children():
			stack.append(ch)
	inst.free()
	return found

func _build_curved_showcase_glass_mesh() -> ArrayMesh:
	# Smooth S-curve glass ribbon seated inside the gilded side-cheek brass trim (Y=1.84 down to Y=-0.14)
	var curve_zy := [
		Vector2(1.155,  1.84),
		Vector2(0.980,  1.68),
		Vector2(0.760,  1.42),
		Vector2(0.660,  1.10),
		Vector2(0.740,  0.76),
		Vector2(0.960,  0.46),
		Vector2(1.320,  0.22),
		Vector2(1.422,  0.00),
		Vector2(1.422, -0.14),
	]
	var half_w := 1.14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arc_len: PackedFloat32Array = [0.0]
	var total := 0.0
	for k in range(1, curve_zy.size()):
		total += (curve_zy[k] as Vector2).distance_to(curve_zy[k - 1] as Vector2)
		arc_len.append(total)
	for k in range(curve_zy.size() - 1):
		var p0: Vector2 = curve_zy[k]
		var p1: Vector2 = curve_zy[k + 1]
		var v0 := arc_len[k] / maxf(total, 0.001)
		var v1 := arc_len[k + 1] / maxf(total, 0.001)
		var tl := Vector3(-half_w, p0.y, p0.x)
		var tr := Vector3( half_w, p0.y, p0.x)
		var bl := Vector3(-half_w, p1.y, p1.x)
		var br := Vector3( half_w, p1.y, p1.x)
		# Front-facing (+Z) winding
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(tl)
		st.set_uv(Vector2(1.0, v0)); st.add_vertex(tr)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(br)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(tl)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(br)
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(bl)
	st.generate_normals()
	return st.commit()


func _build_pusher_slab_mesh(sz: Vector3) -> ArrayMesh:
	# 1-draw dual-tone solid pusher slab (CW outward winding verified for front +Z pushing face!)
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var top_col := Color("#5c3d22")
	var side_col := Color("#472e18")
	var front_trim_col := Color("#f0cf7a")
	var front_wall_col := Color("#d9a94c")
	var front_base_col := Color("#6a4624")
	var lip_col := Color("#e8c36c")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var emit_quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(a)
		st.set_color(col); st.set_uv(Vector2(1, 0)); st.add_vertex(b)
		st.set_color(col); st.set_uv(Vector2(1, 1)); st.add_vertex(c)
		st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(a)
		st.set_color(col); st.set_uv(Vector2(1, 1)); st.add_vertex(c)
		st.set_color(col); st.set_uv(Vector2(0, 1)); st.add_vertex(d)
	# Top face (+Y, CW from above)
	var lip_z := hz - 0.06
	emit_quad.call(Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, lip_z), Vector3(-hx, hy, lip_z), top_col)
	emit_quad.call(Vector3(-hx, hy, lip_z), Vector3(hx, hy, lip_z), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), lip_col)
	# Front pushing face (+Z, CW from +Z): bright top trim + satin-brass bumper wall + dark bronze base flange
	var y_trim_b := hy - 0.038
	var y_base_t := -hy + 0.032
	emit_quad.call(Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, y_trim_b, hz), Vector3(-hx, y_trim_b, hz), front_trim_col)
	emit_quad.call(Vector3(-hx, y_trim_b, hz), Vector3(hx, y_trim_b, hz), Vector3(hx, y_base_t, hz), Vector3(-hx, y_base_t, hz), front_wall_col)
	emit_quad.call(Vector3(-hx, y_base_t, hz), Vector3(hx, y_base_t, hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), front_base_col)
	# Left (-X), Right (+X), Back (-Z), Bottom (-Y) faces (all CW outward)
	emit_quad.call(Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz), side_col)
	emit_quad.call(Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), side_col)
	emit_quad.call(Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), side_col)
	emit_quad.call(Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), side_col)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()



func set_speed_multiplier(mult: float) -> void:
	_pusher_speed_mult = clampf(mult, 1.0, 2.0)


func _sweep_lip_coins_on_exit() -> void:
	if _coins.is_empty():
		return
	var swept_cnt := 0
	var swept_gold := 0
	for i in range(_coins.size() - 1, -1, -1):
		var rb: RigidBody3D = _coins[i]
		if not is_instance_valid(rb):
			_coins.remove_at(i)
			continue
		if rb.position.z >= DECK_FRONT_LIP_Z - 0.14 and rb.position.y > -0.25:
			var val := int(rb.get_meta("gold_value", 1))
			swept_cnt += 1
			swept_gold += val
			rb.queue_free()
			_coins.remove_at(i)
	if swept_gold > 0:
		RunState.add_gold(swept_gold)
		EventBus.toast_requested.emit("★ 턱에 걸친 코인 %d개 자동 수거 (+%dG)" % [swept_cnt, swept_gold], Color("#fde047"))
