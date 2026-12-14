class_name ClawRig
extends Node3D

signal prize_collected(spec: Dictionary)
signal grab_attempt_finished(collected_any: bool)
signal multi_grab_scored(count: int)
signal caption_requested(msg: String)
signal solenoid_clicked()
signal vr2_dropped()
signal ceiling_thud(intensity: float)
signal prize_impacted(mat_kind: String, strength: float)
signal chute_flashed()
signal pusher_feed_dropped(spec: Dictionary)
signal perfect_clamp_scored(world_pos: Vector3)
signal target_prize_changed(spec: Dictionary, world_pos: Vector3)
signal prize_grabbed_bite(world_pos: Vector3)
signal claw_released()
signal prize_slipped_midair(world_pos: Vector3)

const BIN_W := 2.45
const BIN_D := 2.20
const BIN_H := 3.35
const CEILING_Y := BIN_H - 0.14
const MIN_CABLE_LEN := 0.28
const MAX_CABLE_LEN := 2.68
const CABLE_SEGS := 8
const CHUTE_POS := Vector3(0.82, CEILING_Y, 0.70)
const CHUTE_POS_LEFT := Vector3(-0.82, CEILING_Y, 0.70)
var _target_chute_pos := CHUTE_POS

var claw_state: String = "idle" # idle, descending, closing, ascending, to_chute, releasing
var trolley_pos := Vector3(-0.3, CEILING_Y, 0.0)
var trolley_vel := Vector3.ZERO
var cable_len := MIN_CABLE_LEN
var state_timer := 0.0
var _descend_elapsed := 0.0
var _slack_timer := 0.0
var _last_cable_dist := MIN_CABLE_LEN
var _vr2_switched := false
var collected_this_drop := false
var _drop_collect_count := 0

# Mod & upgrade configuration
var claw_torque := 2.4
var rubber_friction := 0.95
var speed_mult := 1.0
var has_laser := false
var has_vr2_hold := false
var has_rubber := false
var has_l_hook := false
var has_stopper := false
var has_damper := false
var has_swivel := false
var has_drop_brake := false
var claw_head_id := "standard"
var _head_aura: MeshInstance3D
var _head_aura_mat: StandardMaterial3D
var _hub_sprite: Sprite3D = null
var _capsule_dome_mat: ShaderMaterial = null
var _capsule_dome_gold_mat: ShaderMaterial = null
var _capsule_seam_mat: StandardMaterial3D = null
var _capsule_seam_gold_mat: StandardMaterial3D = null
var _capsule_hemi_cache: Dictionary = {}
var _capsule_seam_cache: Dictionary = {}
var _capsule_fig_scene_cache: Dictionary = {}
var _capsule_cup_mat_cache: Dictionary = {}

# Live telemetry for AudioSynth
var current_move_ratio := 0.0
var current_winch_ratio := 0.0

var claw_hub: RigidBody3D
var gantry_bar: MeshInstance3D
var trolley_box: MeshInstance3D
var cable_segs: Array[MeshInstance3D] = []
var laser_beam: MeshInstance3D
var laser_dot: MeshInstance3D
var drop_shadow_disc: MeshInstance3D
var surface_reticle: MeshInstance3D
var plumb_beam: MeshInstance3D
var _reticle_spin: float = 0.0
var _last_hover_rb_id: int = -1
var fever_claw_active: bool = false
var _clamp_ring_mesh: MeshInstance3D
var _clamp_ring_t: float = 0.0
var carrying_prize: bool = false
var _had_carry_this_drop: bool = false
var _slip_emitted: bool = false
var _slip_grace_t: float = 0.0
var _bite_emitted: bool = false
var _drop_torque_mult: float = 1.0
var _release_extra_wait: float = 0.0
var _grip_latched_ids: Dictionary = {}
var _auto_return: bool = false
var _ceiling_led_mat: StandardMaterial3D
var _rail_ptr_x: MeshInstance3D
var _rail_ptr_z: MeshInstance3D
var _console_stick_pivot: Node3D
var _console_btn: MeshInstance3D
var _console_btn_press: float = 0.0
var _chute_ir_beam: MeshInstance3D
var _chute_ir_mat: StandardMaterial3D
var chute_led: MeshInstance3D
var chute_led_mat: StandardMaterial3D
var _chute_led_timer := 0.0
var _chute_cover_body: StaticBody3D = null
var _chute_cover_timer := 0.0
var cabinet_visual: Node3D
var boxes_root: Node3D

var prongs: Array[RigidBody3D] = []
var hinges: Array[HingeJoint3D] = []
var tip_meshes: Array[MeshInstance3D] = []
var hook_cols: Array[CollisionShape3D] = []
var hook_meshes: Array[MeshInstance3D] = []
var stock_tip_mat: StandardMaterial3D
var rubber_tip_mat: StandardMaterial3D
var rubber_mat_phys: PhysicsMaterial
var prize_boxes: Array[RigidBody3D] = []

var _cabinet_rock := 0.0
var _rock_phase := 0.0

func _ready() -> void:
	_build_cabinet()
	_build_claw_assembly()
	_build_focus_reticle()

func _build_focus_reticle() -> void:
	var ret_tex := load("res://assets/claw/claw_reticle_brass.png") as Texture2D
	surface_reticle = MeshInstance3D.new()
	var rqm := QuadMesh.new()
	rqm.size = Vector2(0.58, 0.58)
	surface_reticle.mesh = rqm
	surface_reticle.rotation.x = -PI * 0.5
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = ret_tex
	rmat.albedo_color = Color("#ffe7a3")
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.no_depth_test = false
	surface_reticle.material_override = rmat
	surface_reticle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface_reticle.visible = false
	add_child(surface_reticle)

	plumb_beam = MeshInstance3D.new()
	var pbm := CylinderMesh.new()
	pbm.top_radius = 0.008
	pbm.bottom_radius = 0.012
	pbm.height = 1.0
	pbm.radial_segments = 6
	plumb_beam.mesh = pbm
	var pbmat := StandardMaterial3D.new()
	pbmat.albedo_color = Color(1.0, 0.86, 0.44, 0.34)
	pbmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pbmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pbmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plumb_beam.material_override = pbmat
	plumb_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plumb_beam.visible = false
	add_child(plumb_beam)

	_clamp_ring_mesh = MeshInstance3D.new()
	var ctm := TorusMesh.new()
	ctm.inner_radius = 0.24
	ctm.outer_radius = 0.32
	ctm.rings = 20
	ctm.ring_segments = 8
	_clamp_ring_mesh.mesh = ctm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.90, 0.42, 0.95)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_clamp_ring_mesh.material_override = cmat
	_clamp_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clamp_ring_mesh.visible = false
	add_child(_clamp_ring_mesh)

func _make_pbr_metal_mat(col: Color, rough: float = 0.22, metal: float = 1.0, aniso: float = 0.3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.anisotropy_enabled = true
	m.anisotropy = aniso
	return m

func _make_std_mat(col: Color, rough: float = 1.0, metal: float = 0.0, alpha: float = 1.0, emit: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = alpha
	if emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = 1.3
	return m

func _add_static_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, layer: int = 1, visible_mesh: bool = true, cast_shadow: bool = true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = layer
	sb.collision_mask = 0
	sb.position = pos
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	sb.add_child(col)
	if visible_mesh:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sb.add_child(mi)
	parent.add_child(sb)
	return sb

func _build_cabinet() -> void:
	cabinet_visual = Node3D.new()
	add_child(cabinet_visual)

	var frame_tex := PixelHeroArt.get_claw_asset("cabinet_frame")
	var wood_mat := _make_std_mat(Color.WHITE, 0.94)
	wood_mat.albedo_texture = frame_tex if frame_tex != null else PixelHeroArt.get_kraft_cardboard_texture(Color("#c49664"))
	wood_mat.uv1_triplanar = true
	var floor_mat := _make_std_mat(Color("#c4a880"), 0.95)
	floor_mat.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color("#9e7d52"))
	floor_mat.uv1_triplanar = true
	var glass_mat := ShaderMaterial.new()
	glass_mat.shader = load("res://scripts/glass_fresnel.gdshader") as Shader
	var glass_sheen_mat := _make_std_mat(Color("#fff6e4"), 0.14, 0.0, 0.028)
	var chute_mat := _make_std_mat(Color("#e8d9be"), 0.88, 0.0, 0.38)
	var chute_edge_mat := _make_std_mat(Color("#c9a566"), 0.85, 0.05, 0.92)
	var led_mat := _make_std_mat(Color("#fff4cc"), 0.2, 0.0, 1.0, Color("#ffe39f"))
	_ceiling_led_mat = led_mat
	var tick_mat := _make_std_mat(Color("#d8d0e8"), 0.35, 0.6)

	# Floor (Option A: Single unified front-right chute; front-left+center is a wide 1.64m open bin!)
	_add_static_box(cabinet_visual, Vector3(BIN_W, 0.16, 1.40), Vector3(0.0, 0.08, -0.40), floor_mat)
	_add_static_box(cabinet_visual, Vector3(1.64, 0.16, 0.80), Vector3(-0.405, 0.08, 0.70), floor_mat)
	# Temporary settling cover over the front-right chute during initial spawn/reroll (prevents free bounce-outs!)
	_chute_cover_body = _add_static_box(cabinet_visual, Vector3(0.82, 0.14, 0.80), Vector3(0.82, 0.09, 0.70), floor_mat, 1, false, false)
	_chute_cover_body.collision_layer = 0
	# Subtle invisible 45-deg floor perimeter kickers (away from chute) so boxes don't wedge dead flat against glass corners
	var wedge_specs := [
		{"sz": Vector3(0.14, 0.14, BIN_D - 0.12), "pos": Vector3(-BIN_W * 0.5 + 0.05, 0.14, 0.0), "rot": Vector3(0.0, 0.0, deg_to_rad(45.0))},
		{"sz": Vector3(BIN_W - 0.12, 0.14, 0.14), "pos": Vector3(0.0, 0.14, -BIN_D * 0.5 + 0.05), "rot": Vector3(deg_to_rad(-45.0), 0.0, 0.0)},
		{"sz": Vector3(1.56, 0.14, 0.14), "pos": Vector3(-0.42, 0.14, BIN_D * 0.5 - 0.05), "rot": Vector3(deg_to_rad(45.0), 0.0, 0.0)},
		{"sz": Vector3(0.14, 0.14, 1.32), "pos": Vector3(BIN_W * 0.5 - 0.05, 0.14, -0.42), "rot": Vector3(0.0, 0.0, deg_to_rad(-45.0))},
	]
	for ws in wedge_specs:
		var wb := _add_static_box(cabinet_visual, ws["sz"], ws["pos"], floor_mat, 1, false, false)
		wb.rotation = ws["rot"]

	# Toy & Figurine Arcade Cabinet Materials (Candy-Red Enamel + Polished Gold + Glossy Cream)
	var crown_mat := StandardMaterial3D.new()
	crown_mat.albedo_color = Color("#b81d2c")
	crown_mat.roughness = 0.20
	crown_mat.metallic = 0.06
	crown_mat.clearcoat_enabled = true
	crown_mat.clearcoat = 1.0
	crown_mat.clearcoat_roughness = 0.10
	var brass_card_mat := StandardMaterial3D.new()
	brass_card_mat.albedo_color = Color("#ffd166")
	brass_card_mat.roughness = 0.20
	brass_card_mat.metallic = 0.82
	brass_card_mat.clearcoat_enabled = true
	brass_card_mat.clearcoat = 0.65
	brass_card_mat.clearcoat_roughness = 0.12

	# Sculpted Rounded Candy-Red & Gold Lower Cabinet Base GLB (with side louver vents)
	var ped_vmat := StandardMaterial3D.new()
	ped_vmat.vertex_color_use_as_albedo = true
	ped_vmat.roughness = 0.22
	ped_vmat.metallic = 0.14
	ped_vmat.clearcoat_enabled = true
	ped_vmat.clearcoat = 0.90
	ped_vmat.clearcoat_roughness = 0.10
	var ped_inst := AssetPaths.instantiate_stage("stage_3d/claw_pedestal_base.glb", ped_vmat)
	if ped_inst != null:
		cabinet_visual.add_child(ped_inst)

	# Sculpted Rounded-Bevel Candy-Red Arcade Canopy + Corner Columns + 3D Gold Marquee GLB
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.vertex_color_use_as_albedo = true
	canopy_mat.roughness = 0.22
	canopy_mat.metallic = 0.14
	canopy_mat.clearcoat_enabled = true
	canopy_mat.clearcoat = 0.88
	canopy_mat.clearcoat_roughness = 0.12
	var canopy_v3 := AssetPaths.is_v3("stage_3d/claw_canopy_marquee.glb")
	var canopy_inst := AssetPaths.instantiate_stage("stage_3d/claw_canopy_marquee.glb", canopy_mat)
	if canopy_inst != null:
		canopy_inst.position = Vector3(0.0, BIN_H, 0.0)
		cabinet_visual.add_child(canopy_inst)

	# Crisp Baked Power-of-Two CLAWMANCER Marquee Plaque (alpha pill seated cleanly on gold bezel!)
	var mq_tex := load(AssetPaths.resolve("stage_3d/marquee_clawmancer.png")) as Texture2D
	if mq_tex != null and not canopy_v3:
		var mq_quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.96, 0.44)
		mq_quad.mesh = qm
		var mq_mat := StandardMaterial3D.new()
		mq_mat.albedo_texture = mq_tex
		mq_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mq_mat.roughness = 0.18
		mq_mat.emission_enabled = true
		mq_mat.emission_texture = mq_tex
		mq_mat.emission_energy_multiplier = 0.36
		mq_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mq_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		mq_quad.material_override = mq_mat
		mq_quad.position = Vector3(0.0, BIN_H + 0.555, BIN_D * 0.36 + 0.185)
		mq_quad.rotation_degrees.x = -12.0
		mq_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabinet_visual.add_child(mq_quad)

	if not canopy_v3:
		var vled_mat := StandardMaterial3D.new()
		vled_mat.albedo_color = Color("#a5f3fc")
		vled_mat.emission_enabled = true
		vled_mat.emission = Color("#38bdf8")
		vled_mat.emission_energy_multiplier = 1.35
		vled_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var vlm := BoxMesh.new()
		vlm.size = Vector3(0.026, BIN_H - 0.22, 0.026)
		for sx_l in [-1.0, 1.0]:
			for sz_l in [-1.0, 1.0]:
				var vled := MeshInstance3D.new()
				vled.mesh = vlm
				vled.material_override = vled_mat
				vled.position = Vector3(sx_l * (BIN_W * 0.5 - 0.13), BIN_H * 0.5, sz_l * (BIN_D * 0.5 - 0.13))
				vled.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cabinet_visual.add_child(vled)

	if not OS.has_feature("web"):
		var cab_cyan_light := OmniLight3D.new()
		cab_cyan_light.name = "CabinetInteriorCyanLight"
		cab_cyan_light.light_color = Color("#ccf4ff")
		cab_cyan_light.light_energy = 0.55
		cab_cyan_light.omni_range = 4.2
		cab_cyan_light.omni_attenuation = 1.15
		cab_cyan_light.position = Vector3(0.0, BIN_H * 0.56, 0.15)
		cabinet_visual.add_child(cab_cyan_light)

	if not OS.has_feature("web"):
		var cab_probe := ReflectionProbe.new()
		cab_probe.update_mode = ReflectionProbe.UPDATE_ONCE
		cab_probe.box_projection = true
		cab_probe.size = Vector3(BIN_W + 0.6, BIN_H + 0.6, BIN_D + 0.6)
		cab_probe.position = Vector3(0.0, BIN_H * 0.5, 0.0)
		cabinet_visual.add_child(cab_probe)

	# 4 Containment Glass Walls (Layer 1, visible on all 4 sides, no shadow cast)
	_add_static_box(cabinet_visual, Vector3(0.06, BIN_H, BIN_D), Vector3(-BIN_W * 0.5, BIN_H * 0.5, 0), glass_mat, 1, true, false)
	_add_static_box(cabinet_visual, Vector3(0.06, BIN_H, BIN_D), Vector3(BIN_W * 0.5, BIN_H * 0.5, 0), glass_mat, 1, true, false)
	_add_static_box(cabinet_visual, Vector3(BIN_W, BIN_H, 0.06), Vector3(0, BIN_H * 0.5, -BIN_D * 0.5), glass_mat, 1, true, false)
	_add_static_box(cabinet_visual, Vector3(BIN_W, BIN_H, 0.06), Vector3(0, BIN_H * 0.5, BIN_D * 0.5), glass_mat, 1, true, false)
	# Thick invisible backing containment walls (0.50m) + ceiling cap so pinched prizes can never tunnel out!
	var wall_h := BIN_H + 1.40
	var wall_cy := BIN_H * 0.5 + 0.10
	_add_static_box(cabinet_visual, Vector3(0.50, wall_h, BIN_D + 1.00), Vector3(-BIN_W * 0.5 - 0.22, wall_cy, 0.0), glass_mat, 1, false, false)
	_add_static_box(cabinet_visual, Vector3(0.50, wall_h, BIN_D + 1.00), Vector3(BIN_W * 0.5 + 0.22, wall_cy, 0.0), glass_mat, 1, false, false)
	_add_static_box(cabinet_visual, Vector3(BIN_W + 1.00, wall_h, 0.50), Vector3(0.0, wall_cy, -BIN_D * 0.5 - 0.22), glass_mat, 1, false, false)
	_add_static_box(cabinet_visual, Vector3(BIN_W + 1.00, wall_h, 0.50), Vector3(0.0, wall_cy, BIN_D * 0.5 + 0.22), glass_mat, 1, false, false)
	_add_static_box(cabinet_visual, Vector3(BIN_W + 1.00, 0.50, BIN_D + 1.00), Vector3(0.0, BIN_H + 0.25, 0.0), glass_mat, 1, false, false)

	# Substantial @papercraft Walnut & Brass Crown Frame Rails (top & bottom, zero tacky tape!)
	if not canopy_v3:
		for sz in [-1.0, 1.0]:
			var top_r := MeshInstance3D.new()
			top_r.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(BIN_W + 0.18, 0.18, 0.16))
			top_r.material_override = crown_mat
			top_r.position = Vector3(0.0, BIN_H - 0.02, sz * (BIN_D * 0.5))
			cabinet_visual.add_child(top_r)
			var bot_r := MeshInstance3D.new()
			bot_r.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(BIN_W + 0.16, 0.12, 0.14))
			bot_r.material_override = crown_mat
			bot_r.position = Vector3(0.0, 0.14, sz * (BIN_D * 0.5))
			cabinet_visual.add_child(bot_r)
		for sx in [-1.0, 1.0]:
			var side_top := MeshInstance3D.new()
			side_top.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.16, 0.18, BIN_D + 0.18))
			side_top.material_override = crown_mat
			side_top.position = Vector3(sx * (BIN_W * 0.5), BIN_H - 0.02, 0.0)
			cabinet_visual.add_child(side_top)
			var side_bot := MeshInstance3D.new()
			side_bot.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.14, 0.12, BIN_D + 0.16))
			side_bot.material_override = crown_mat
			side_bot.position = Vector3(sx * (BIN_W * 0.5), 0.14, 0.0)
			cabinet_visual.add_child(side_bot)

	# Subtle Glass Sheen Highlights (front & left viewing windows)
	if not canopy_v3:
		var front_sheen := MeshInstance3D.new()
		var fsm := BoxMesh.new()
		fsm.size = Vector3(0.18, BIN_H * 0.85, 0.01)
		front_sheen.mesh = fsm
		front_sheen.material_override = glass_sheen_mat
		front_sheen.position = Vector3(-0.75, BIN_H * 0.5, BIN_D * 0.5 - 0.03)
		front_sheen.rotation.z = deg_to_rad(14.0)
		front_sheen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabinet_visual.add_child(front_sheen)

		var left_sheen := MeshInstance3D.new()
		var lsm := BoxMesh.new()
		lsm.size = Vector3(0.01, BIN_H * 0.85, 0.18)
		left_sheen.mesh = lsm
		left_sheen.material_override = glass_sheen_mat
		left_sheen.position = Vector3(-BIN_W * 0.5 + 0.03, BIN_H * 0.5, 0.45)
		left_sheen.rotation.x = deg_to_rad(-14.0)
		left_sheen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabinet_visual.add_child(left_sheen)

	var tape_mat := brass_card_mat

	# Ceiling LED Strips & Overhead Shadow SpotLight (depth perception clue!)
	var lm_bar := BoxMesh.new()
	lm_bar.size = Vector3(BIN_W - 0.35, 0.04, 0.06)
	for sz in [-1.0, 1.0]:
		var led := MeshInstance3D.new()
		led.mesh = lm_bar
		led.material_override = led_mat
		led.position = Vector3(0.0, BIN_H - 0.04, sz * (BIN_D * 0.5 - 0.22))
		led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabinet_visual.add_child(led)

	if not OS.has_feature("web"):
		var top_spot := SpotLight3D.new()
		top_spot.light_color = Color("#f5dfb8")
		top_spot.light_energy = 0.24
		top_spot.spot_range = 6.2
		top_spot.spot_angle = 52.0
		top_spot.shadow_enabled = (RenderingServer.get_current_rendering_method() == "forward_plus")
		top_spot.position = Vector3(0.0, BIN_H + 0.45, 0.0)
		top_spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		cabinet_visual.add_child(top_spot)

	# Rail Tick Marks (0.4m intervals along front/back X and left/right Z, shared meshes & no shadows)
	var tick_x_mesh := BoxMesh.new()
	tick_x_mesh.size = Vector3(0.025, 0.05, 0.04)
	for ix in range(-3, 4):
		var tx := float(ix) * 0.4
		for sz in [-1.0, 1.0]:
			var tick := MeshInstance3D.new()
			tick.mesh = tick_x_mesh
			tick.material_override = tick_mat
			tick.position = Vector3(tx, CEILING_Y + 0.06, sz * (BIN_D * 0.5 - 0.10))
			tick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cabinet_visual.add_child(tick)

	var tick_z_mesh := BoxMesh.new()
	tick_z_mesh.size = Vector3(0.04, 0.05, 0.025)
	for iz in range(-3, 4):
		var tz := float(iz) * 0.4
		for sx in [-1.0, 1.0]:
			var tick := MeshInstance3D.new()
			tick.mesh = tick_z_mesh
			tick.material_override = tick_mat
			tick.position = Vector3(sx * (BIN_W * 0.5 - 0.10), CEILING_Y + 0.06, tz)
			tick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cabinet_visual.add_child(tick)

	# Chute Partition Walls (taller Layer 1 acrylic walls: top at y = 1.18)
	_add_static_box(cabinet_visual, Vector3(0.07, 1.02, 0.84), Vector3(0.40, 0.67, 0.68), chute_mat, 1, true, false)
	_add_static_box(cabinet_visual, Vector3(0.84, 1.02, 0.07), Vector3(0.82, 0.67, 0.28), chute_mat, 1, true, false)

	# Level Sandstone Exit Threshold bridging Claw Cabinet directly onto the 0.88m Elevated Balcony Queue (zero sloped clutter!)
	var thresh := MeshInstance3D.new()
	thresh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.28, 0.08, 0.74))
	thresh.material_override = brass_card_mat
	thresh.position = Vector3(BIN_W * 0.5 + 0.10, 0.02, 0.68)
	thresh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabinet_visual.add_child(thresh)

	var edge1 := MeshInstance3D.new()
	var e1m := BoxMesh.new()
	e1m.size = Vector3(0.08, 0.03, 0.85)
	edge1.mesh = e1m
	edge1.material_override = chute_edge_mat
	edge1.position = Vector3(0.40, 1.19, 0.68)
	edge1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabinet_visual.add_child(edge1)

	var edge2 := MeshInstance3D.new()
	var e2m := BoxMesh.new()
	e2m.size = Vector3(0.85, 0.03, 0.08)
	edge2.mesh = e2m
	edge2.material_override = chute_edge_mat
	edge2.position = Vector3(0.82, 1.19, 0.28)
	edge2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabinet_visual.add_child(edge2)

	# Chute IR Sensor LED
	chute_led_mat = _make_std_mat(Color("#2a6f68"), 0.3, 0.1, 1.0, Color("#103c38"))
	chute_led = MeshInstance3D.new()
	var clm := BoxMesh.new()
	clm.size = Vector3(0.12, 0.05, 0.05)
	chute_led.mesh = clm
	chute_led.material_override = chute_led_mat
	chute_led.position = Vector3(0.40, 1.21, 0.28)
	chute_led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabinet_visual.add_child(chute_led)

	# Optical IR sensor beam spanning across the chute throat (amber idle -> bright emerald on prize drop!)
	_chute_ir_mat = StandardMaterial3D.new()
	_chute_ir_mat.albedo_color = Color(0.95, 0.68, 0.24, 0.32)
	_chute_ir_mat.emission_enabled = true
	_chute_ir_mat.emission = Color("#f5a623")
	_chute_ir_mat.emission_energy_multiplier = 0.65
	_chute_ir_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_chute_ir_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_chute_ir_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_chute_ir_beam = MeshInstance3D.new()
	var ir_cm := CylinderMesh.new()
	ir_cm.top_radius = 0.008
	ir_cm.bottom_radius = 0.008
	ir_cm.height = 0.78
	_chute_ir_beam.mesh = ir_cm
	_chute_ir_beam.material_override = _chute_ir_mat
	_chute_ir_beam.position = Vector3(0.82, 0.16, 0.70)
	_chute_ir_beam.rotation.z = PI * 0.5
	_chute_ir_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabinet_visual.add_child(_chute_ir_beam)

	# Diegetic 2-Axis Brass Alignment Pointers sliding along Front (X) & Left (Z) top rails
	var ptr_mat := _make_std_mat(Color("#f2c14e"), 0.78, 0.08, 1.0, Color("#d49b2a"))
	_rail_ptr_x = MeshInstance3D.new()
	var pxm := PrismMesh.new()
	pxm.size = Vector3(0.11, 0.13, 0.06)
	_rail_ptr_x.mesh = pxm
	_rail_ptr_x.material_override = ptr_mat
	_rail_ptr_x.rotation.z = PI
	_rail_ptr_x.position = Vector3(trolley_pos.x, CEILING_Y + 0.04, BIN_D * 0.5 + 0.09)
	cabinet_visual.add_child(_rail_ptr_x)

	_rail_ptr_z = MeshInstance3D.new()
	var pzm := PrismMesh.new()
	pzm.size = Vector3(0.11, 0.13, 0.06)
	_rail_ptr_z.mesh = pzm
	_rail_ptr_z.material_override = ptr_mat
	_rail_ptr_z.rotation = Vector3(0.0, PI * 0.5, PI)
	_rail_ptr_z.position = Vector3(-BIN_W * 0.5 - 0.09, CEILING_Y + 0.04, trolley_pos.z)
	cabinet_visual.add_child(_rail_ptr_z)

	# Diegetic 3D Arcade Control Ledge on Front Pedestal (physical tilting joystick + crimson drop button!)
	var ledge := MeshInstance3D.new()
	ledge.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(1.18, 0.10, 0.28))
	ledge.material_override = crown_mat
	ledge.position = Vector3(-0.26, -0.02, BIN_D * 0.5 + 0.18)
	cabinet_visual.add_child(ledge)
	var stick_base := MeshInstance3D.new()
	var sbm := CylinderMesh.new()
	sbm.top_radius = 0.085; sbm.bottom_radius = 0.095; sbm.height = 0.035; sbm.radial_segments = 14
	stick_base.mesh = sbm
	stick_base.material_override = brass_card_mat
	stick_base.position = Vector3(-0.52, 0.04, BIN_D * 0.5 + 0.19)
	cabinet_visual.add_child(stick_base)
	_console_stick_pivot = Node3D.new()
	_console_stick_pivot.position = Vector3(-0.52, 0.05, BIN_D * 0.5 + 0.19)
	cabinet_visual.add_child(_console_stick_pivot)
	var shaft := MeshInstance3D.new()
	var sh_m := CylinderMesh.new()
	sh_m.top_radius = 0.016; sh_m.bottom_radius = 0.018; sh_m.height = 0.14; sh_m.radial_segments = 10
	shaft.mesh = sh_m
	shaft.material_override = brass_card_mat
	shaft.position = Vector3(0.0, 0.07, 0.0)
	_console_stick_pivot.add_child(shaft)
	var knob := MeshInstance3D.new()
	var kn_m := SphereMesh.new()
	kn_m.radius = 0.052; kn_m.height = 0.104; kn_m.radial_segments = 12; kn_m.rings = 6
	knob.mesh = kn_m
	knob.material_override = _make_std_mat(Color("#c44536"), 0.86, 0.0)
	knob.position = Vector3(0.0, 0.155, 0.0)
	_console_stick_pivot.add_child(knob)
	var btn_bezel := MeshInstance3D.new()
	var bzm := CylinderMesh.new()
	bzm.top_radius = 0.082; bzm.bottom_radius = 0.090; bzm.height = 0.032; bzm.radial_segments = 14
	btn_bezel.mesh = bzm
	btn_bezel.material_override = brass_card_mat
	btn_bezel.position = Vector3(-0.04, 0.04, BIN_D * 0.5 + 0.19)
	cabinet_visual.add_child(btn_bezel)
	_console_btn = MeshInstance3D.new()
	var btm := CylinderMesh.new()
	btm.top_radius = 0.062; btm.bottom_radius = 0.066; btm.height = 0.045; btm.radial_segments = 14
	_console_btn.mesh = btm
	_console_btn.material_override = _make_std_mat(Color("#d94a38"), 0.85, 0.0, 1.0, Color("#a82c1e"))
	_console_btn.position = Vector3(-0.04, 0.065, BIN_D * 0.5 + 0.19)
	cabinet_visual.add_child(_console_btn)

	# Chute Sensor Area3D below the open chute hole
	var chute_area := Area3D.new()
	chute_area.position = Vector3(0.82, -0.04, 0.70)
	chute_area.collision_layer = 0
	chute_area.collision_mask = 2
	var cshape := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(0.76, 0.80, 0.76)
	cshape.shape = cbox
	chute_area.add_child(cshape)
	chute_area.body_entered.connect(_on_chute_body_entered)
	cabinet_visual.add_child(chute_area)

	# Ramp removed per user request: items drop directly from the chute onto the pusher tray below!



	# Gantry Bar, Trolley Carriage, Cable & Optional Laser
	gantry_bar = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(BIN_W - 0.12, 0.07, 0.07)
	gantry_bar.mesh = gm
	gantry_bar.material_override = _make_pbr_metal_mat(Color("#dbe5f4"), 0.22, 1.0, 0.3)
	gantry_bar.position = Vector3(0.0, CEILING_Y + 0.05, 0.0)
	cabinet_visual.add_child(gantry_bar)

	trolley_box = MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(0.22, 0.11, 0.22)
	trolley_box.mesh = tbm
	trolley_box.material_override = _make_std_mat(Color("#e63946"), 0.18, 0.12)
	trolley_box.position = trolley_pos
	cabinet_visual.add_child(trolley_box)

	var rope_mat := _make_std_mat(Color("#3f4756"), 0.45, 0.45)
	var seg_cm := CylinderMesh.new()
	seg_cm.top_radius = 0.005
	seg_cm.bottom_radius = 0.005
	seg_cm.height = 1.0
	for _i in range(CABLE_SEGS):
		var seg := MeshInstance3D.new()
		seg.mesh = seg_cm
		seg.material_override = rope_mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabinet_visual.add_child(seg)
		cable_segs.append(seg)

	laser_beam = MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.010
	lm.bottom_radius = 0.010
	lm.height = 1.0
	laser_beam.mesh = lm
	laser_beam.material_override = _make_std_mat(Color("#ff4757"), 0.2, 0.0, 0.55, Color("#ff4757"))
	laser_beam.visible = false
	laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabinet_visual.add_child(laser_beam)

	# Experience Engine P0: Always-on soft floor Drop Shadow Reticle (Z-axis Variable Redundancy!)
	drop_shadow_disc = MeshInstance3D.new()
	var dsm := CylinderMesh.new()
	dsm.top_radius = 0.28
	dsm.bottom_radius = 0.28
	dsm.height = 0.008
	dsm.radial_segments = 24
	drop_shadow_disc.mesh = dsm
	var ds_mat := _make_std_mat(Color(0.10, 0.08, 0.06), 0.96, 0.0, 0.36)
	drop_shadow_disc.material_override = ds_mat
	drop_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop_shadow_disc.position = Vector3(0.0, 0.036, 0.0)
	cabinet_visual.add_child(drop_shadow_disc)

	laser_dot = MeshInstance3D.new()
	var ldm := SphereMesh.new()
	ldm.radius = 0.042
	ldm.height = 0.042
	laser_dot.mesh = ldm
	laser_dot.material_override = _make_std_mat(Color("#ff4757"), 0.1, 0.0, 0.92, Color("#ff4757"))
	laser_dot.visible = false
	laser_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cabinet_visual.add_child(laser_dot)

	boxes_root = Node3D.new()
	cabinet_visual.add_child(boxes_root)

func _build_claw_assembly() -> void:
	# Dynamic Claw Hub suspended from trolley by virtual steel cable!
	claw_hub = RigidBody3D.new()
	claw_hub.freeze = false
	claw_hub.mass = 1.8
	claw_hub.continuous_cd = true
	claw_hub.can_sleep = false
	claw_hub.linear_damp = 0.35
	claw_hub.angular_damp = 5.5
	claw_hub.contact_monitor = true
	claw_hub.max_contacts_reported = 4
	claw_hub.collision_layer = 4
	claw_hub.collision_mask = 1 | 2
	claw_hub.position = trolley_pos - Vector3(0, cable_len + 0.12, 0)

	var hub_col := CollisionShape3D.new()
	var hub_sh := CylinderShape3D.new()
	hub_sh.radius = 0.125
	hub_sh.height = 0.16
	hub_col.shape = hub_sh
	claw_hub.add_child(hub_col)

	# Handcrafted Riveted Brass Papercraft Gear Hub Cutout (matches marquee emblem!)
	# Gleaming 3D Chrome & Candy-Red Toy Arcade Claw Hub
	var hub_chrome := _make_pbr_metal_mat(Color("#eef4ff"), 0.22, 1.0, 0.3)
	var hub_red := _make_std_mat(Color("#e63946"), 0.16, 0.08)
	hub_red.clearcoat_enabled = true
	hub_red.clearcoat = 1.0
	var hub_mi := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.12
	hub_mesh.bottom_radius = 0.145
	hub_mesh.height = 0.16
	hub_mesh.radial_segments = 20
	hub_mi.mesh = hub_mesh
	hub_mi.material_override = hub_chrome
	hub_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	claw_hub.add_child(hub_mi)
	var hub_cap := MeshInstance3D.new()
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.115
	cap_mesh.height = 0.13
	cap_mesh.radial_segments = 18
	hub_cap.mesh = cap_mesh
	hub_cap.position = Vector3(0.0, 0.08, 0.0)
	hub_cap.material_override = hub_red
	claw_hub.add_child(hub_cap)
	_head_aura = MeshInstance3D.new()
	var am := TorusMesh.new()
	am.inner_radius = 0.22; am.outer_radius = 0.30; am.rings = 16; am.ring_segments = 8
	_head_aura.mesh = am
	_head_aura_mat = StandardMaterial3D.new()
	_head_aura_mat.albedo_color = Color(0.25, 0.88, 0.85, 0.55)
	_head_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_head_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_head_aura.material_override = _head_aura_mat
	_head_aura.position = Vector3(0.0, -0.32, 0.0)
	_head_aura.visible = false
	claw_hub.add_child(_head_aura)
	cabinet_visual.add_child(claw_hub)

	rubber_mat_phys = PhysicsMaterial.new()
	rubber_mat_phys.friction = rubber_friction
	rubber_mat_phys.rough = true
	rubber_mat_phys.bounce = 0.03

	var metal_mat := _make_pbr_metal_mat(Color("#edf3ff"), 0.22, 1.0, 0.3)
	stock_tip_mat = _make_pbr_metal_mat(Color("#d0d9e8"), 0.22, 1.0, 0.3)
	rubber_tip_mat = _make_std_mat(Color("#ff4757"), 0.32, 0.04)
	rubber_tip_mat.clearcoat_enabled = true
	rubber_tip_mat.clearcoat = 0.65
	var hook_vis_mat := _make_std_mat(Color("#ffd166"), 0.16, 0.88)

	var hub_pos := claw_hub.position
	var shared_upper_cm := CylinderMesh.new()
	shared_upper_cm.top_radius = 0.028; shared_upper_cm.bottom_radius = 0.032; shared_upper_cm.height = 0.36; shared_upper_cm.radial_segments = 16
	var shared_elbow_sm := SphereMesh.new()
	shared_elbow_sm.radius = 0.036; shared_elbow_sm.height = 0.072; shared_elbow_sm.radial_segments = 16; shared_elbow_sm.rings = 8
	var shared_lower_cm := CylinderMesh.new()
	shared_lower_cm.top_radius = 0.028; shared_lower_cm.bottom_radius = 0.022; shared_lower_cm.height = 0.30; shared_lower_cm.radial_segments = 16
	var shared_tip_sm := SphereMesh.new()
	shared_tip_sm.radius = 0.042; shared_tip_sm.height = 0.084
	var shared_hook_bm := BoxMesh.new()
	shared_hook_bm.size = Vector3(0.09, 0.026, 0.036)
	for i in range(3):
		var yaw := (float(i) / 3.0) * TAU + 0.3
		var radial := Vector3(cos(yaw), 0.0, sin(yaw))

		var prong := RigidBody3D.new()
		prong.mass = 0.26
		prong.continuous_cd = true
		prong.can_sleep = false
		prong.linear_damp = 0.45
		prong.angular_damp = 1.4
		prong.contact_monitor = true
		prong.max_contacts_reported = 4
		prong.collision_layer = 4
		prong.collision_mask = 1 | 2 # Collides with cabinet walls/floor/chute AND prizes!
		prong.physics_material_override = rubber_mat_phys
		prong.position = hub_pos + radial * 0.13 + Vector3(0, -0.06, 0)
		prong.rotation = Vector3(0, -yaw, deg_to_rad(24.0))

		# 1. Upper curved arm
		var upper_col := CollisionShape3D.new()
		var upper_sh := BoxShape3D.new()
		upper_sh.size = Vector3(0.052, 0.36, 0.058)
		upper_col.shape = upper_sh
		upper_col.position = Vector3(0.125, -0.15, 0)
		upper_col.rotation.z = deg_to_rad(38.0)
		prong.add_child(upper_col)

		# 2. Lower inward hook (physics collider preserved!)
		var lower_col := CollisionShape3D.new()
		var lower_sh := BoxShape3D.new()
		lower_sh.size = Vector3(0.048, 0.30, 0.052)
		lower_col.shape = lower_sh
		lower_col.position = Vector3(0.165, -0.41, 0)
		lower_col.rotation.z = deg_to_rad(-28.0)
		prong.add_child(lower_col)

		# Gleaming 3D Chrome Arcade Prongs (shared meshes, visual gauge tuned to match collider footprint!)
		var upper_mi := MeshInstance3D.new()
		upper_mi.mesh = shared_upper_cm
		upper_mi.material_override = metal_mat
		upper_mi.transform = upper_col.transform
		upper_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		prong.add_child(upper_mi)
		var elbow_mi := MeshInstance3D.new()
		elbow_mi.mesh = shared_elbow_sm
		elbow_mi.material_override = metal_mat
		elbow_mi.position = Vector3(0.22, -0.285, 0.0)
		prong.add_child(elbow_mi)
		var lower_mi := MeshInstance3D.new()
		lower_mi.mesh = shared_lower_cm
		lower_mi.material_override = metal_mat
		lower_mi.transform = lower_col.transform
		lower_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		prong.add_child(lower_mi)

		# 3. Rubber Thimble Grip Tip (collider & visual 1:1 matched!)
		var tip_col := CollisionShape3D.new()
		var tip_sh := SphereShape3D.new()
		tip_sh.radius = 0.042
		tip_col.shape = tip_sh
		tip_col.position = Vector3(0.10, -0.56, 0)
		prong.add_child(tip_col)

		var tip_mi := MeshInstance3D.new()
		tip_mi.mesh = shared_tip_sm
		tip_mi.material_override = rubber_tip_mat if has_rubber else stock_tip_mat
		tip_mi.visible = true
		tip_mi.position = tip_col.position
		prong.add_child(tip_mi)
		tip_meshes.append(tip_mi)

		# 4. Optional L-Hook Tip (mod: l_hook)
		var hook_col := CollisionShape3D.new()
		var hook_sh := BoxShape3D.new()
		hook_sh.size = Vector3(0.09, 0.026, 0.036)
		hook_col.shape = hook_sh
		hook_col.position = Vector3(0.055, -0.57, 0)
		hook_col.rotation.z = deg_to_rad(-12.0)
		hook_col.disabled = not has_l_hook
		prong.add_child(hook_col)
		hook_cols.append(hook_col)

		var hook_mi := MeshInstance3D.new()
		hook_mi.mesh = shared_hook_bm
		hook_mi.material_override = hook_vis_mat
		hook_mi.transform = hook_col.transform
		hook_mi.visible = has_l_hook
		prong.add_child(hook_mi)
		hook_meshes.append(hook_mi)

		cabinet_visual.add_child(prong)
		prongs.append(prong)

		var hinge := HingeJoint3D.new()
		hinge.position = prong.position
		hinge.rotation = Vector3(0, -yaw, 0)
		hinge.node_a = claw_hub.get_path()
		hinge.node_b = prong.get_path()
		hinge.exclude_nodes_from_collision = true
		hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		# Measured 1:1: LOWER=-2.0° => OPEN tip inner diam ~0.72m (~1.8x capsule); UPPER=+30.0° => CLOSED tip inner diam ~0.24m (cradles 0.37~0.41m sphere!)
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(6.0))
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(34.0))
		hinge.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, -2.4)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, 1.2)
		cabinet_visual.add_child(hinge)
		hinges.append(hinge)

func set_claw_config(cfg: Dictionary) -> void:
	claw_torque = float(cfg.get("torque", 2.4))
	rubber_friction = float(cfg.get("friction", 0.95))
	speed_mult = float(cfg.get("spd_mult", 1.0))
	has_laser = bool(cfg.get("laser", false))
	has_vr2_hold = bool(cfg.get("vr2_hold", false))
	has_rubber = bool(cfg.get("rubber", false))
	has_l_hook = bool(cfg.get("l_hook", false))
	has_stopper = bool(cfg.get("stopper", false))
	has_damper = bool(cfg.get("damper", false))
	has_swivel = bool(cfg.get("swivel", false))
	has_drop_brake = bool(cfg.get("drop_brake", false))
	claw_head_id = str(cfg.get("head_id", "standard"))
	if claw_head_id == "wide":
		claw_torque *= 0.88
	elif claw_head_id == "magnet":
		speed_mult *= 0.82
	elif claw_head_id == "vacuum":
		claw_torque *= 0.78
	for h: HingeJoint3D in hinges:
		h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(-3.0 if claw_head_id == "wide" else 6.0))
		h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(34.0))
	if _hub_sprite != null:
		match claw_head_id:
			"wide": _hub_sprite.modulate = Color("#fde68a")
			"magnet": _hub_sprite.modulate = Color("#67e8f9")
			"vacuum": _hub_sprite.modulate = Color("#fbbf24")
			_: _hub_sprite.modulate = Color.WHITE
	if _head_aura != null:
		_head_aura.visible = (claw_head_id != "standard")
		if claw_head_id == "wide":
			_head_aura_mat.albedo_color = Color(0.95, 0.78, 0.35, 0.32)
			_head_aura.scale = Vector3(1.25, 1.0, 1.25)
		elif claw_head_id == "magnet":
			_head_aura_mat.albedo_color = Color(0.22, 0.86, 0.88, 0.65)
			_head_aura.scale = Vector3(1.0, 1.0, 1.0)
		elif claw_head_id == "vacuum":
			_head_aura_mat.albedo_color = Color(0.98, 0.82, 0.34, 0.65)
			_head_aura.scale = Vector3(1.12, 1.0, 1.12)

	if rubber_mat_phys:
		rubber_mat_phys.friction = rubber_friction
	for tm in tip_meshes:
		tm.material_override = rubber_tip_mat
		tm.visible = has_rubber
	for i in range(hook_cols.size()):
		hook_cols[i].disabled = true
		hook_meshes[i].visible = has_l_hook
	if claw_hub:
		if has_damper and not has_swivel:
			claw_hub.linear_damp = 1.4
			claw_hub.angular_damp = 8.5
		elif has_swivel and not has_damper:
			claw_hub.linear_damp = 0.34
			claw_hub.angular_damp = 5.0
		else:
			claw_hub.linear_damp = 0.35
			claw_hub.angular_damp = 5.5

func _set_prongs_motor(closing: bool, max_torque_override: float = -1.0) -> void:
	var tq := claw_torque if max_torque_override < 0.0 else max_torque_override
	# Real physical torque drives the 3-prong cradle: strong enough to scoop & hold capsules without artificial magnetism
	var phys_tq := clampf(tq * 0.72, 0.95, 2.65)
	for h in hinges:
		if closing:
			h.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, 2.65)
			h.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, phys_tq)
		else:
			h.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, -2.6)
			h.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, 1.25)

func reset_claw(keep_position: bool = false) -> void:
	if not keep_position:
		trolley_pos = Vector3(-0.3, CEILING_Y, 0.0)
	trolley_vel = Vector3.ZERO
	cable_len = MIN_CABLE_LEN
	claw_state = "idle"
	state_timer = 0.0
	_descend_elapsed = 0.0
	_slack_timer = 0.0
	_vr2_switched = false
	collected_this_drop = false
	_set_prongs_motor(false)

	if claw_hub:
		var hub_p := trolley_pos - Vector3(0, cable_len + 0.12, 0)
		claw_hub.linear_velocity = Vector3.ZERO
		claw_hub.angular_velocity = Vector3.ZERO
		claw_hub.position = hub_p
		claw_hub.reset_physics_interpolation()
		claw_hub.rotation = Vector3.ZERO
		for i in range(prongs.size()):
			var yaw := (float(i) / 3.0) * TAU + 0.3
			var radial := Vector3(cos(yaw), 0.0, sin(yaw))
			prongs[i].linear_velocity = Vector3.ZERO
			prongs[i].angular_velocity = Vector3.ZERO
			prongs[i].position = hub_p + radial * 0.13 + Vector3(0, -0.06, 0)
			prongs[i].rotation = Vector3(0, -yaw, deg_to_rad(24.0))
			prongs[i].reset_physics_interpolation()

func request_drop_or_brake() -> bool:
	if claw_state == "idle":
		if trolley_pos.x > 0.42 and trolley_pos.z > 0.30:
			caption_requested.emit("출구 위입니다! 경품 위로 집게를 이동해 주세요!")
			return false
		claw_state = "descending"
		_console_btn_press = 1.0
		carrying_prize = false
		_had_carry_this_drop = false
		_slip_emitted = false
		_slip_grace_t = 0.0
		_bite_emitted = false
		_drop_torque_mult = 1.0
		_release_extra_wait = 0.0
		_grip_latched_ids.clear()
		_descend_elapsed = 0.0
		_slack_timer = 0.0
		_vr2_switched = false
		collected_this_drop = false
		_drop_collect_count = 0
		trolley_vel = Vector3.ZERO
		if claw_hub:
			var keep_sway := 0.35 if has_swivel else 0.28
			claw_hub.linear_velocity.x *= keep_sway
			claw_hub.linear_velocity.z *= keep_sway
			claw_hub.linear_velocity.y = minf(claw_hub.linear_velocity.y, -1.6)
		return true
	elif claw_state == "descending" and _descend_elapsed >= 0.14:
		_console_btn_press = 1.0
		var is_perfect := false
		if claw_hub != null:
			var from := claw_hub.global_position - Vector3(0.0, 0.10, 0.0)
			var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, -1.05, 0.0), 2)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				var d := from.y - float(hit["position"].y)
				if d >= 0.14 and d <= 0.92:
					is_perfect = true
			claw_hub.linear_velocity *= (0.28 if has_drop_brake else 0.42)
		var t_mult := 1.22 if (is_perfect and has_drop_brake) else (1.18 if has_drop_brake else (1.16 if is_perfect else 1.04))
		if fever_claw_active:
			t_mult = maxf(t_mult, 1.25)
		_enter_closing_state(t_mult)
		if is_perfect and claw_hub != null:
			_clamp_ring_t = 0.42
			_clamp_ring_mesh.global_position = claw_hub.global_position - Vector3(0.0, 0.18, 0.0)
			_clamp_ring_mesh.visible = true
			perfect_clamp_scored.emit(claw_hub.global_position)
		return true
	return false

func _enter_closing_state(torque_mult: float = 1.0) -> void:
	claw_state = "closing"
	state_timer = 0.52 if claw_head_id == "wide" else 0.46
	_vr2_switched = false
	var eff_mult := maxf(torque_mult, 1.25) if fever_claw_active else torque_mult
	_drop_torque_mult = eff_mult
	_set_prongs_motor(true, claw_torque * eff_mult)
	solenoid_clicked.emit()

func populate_bin(specs: Array[Dictionary], is_reroll: bool = false) -> void:
	for b in prize_boxes:
		if is_instance_valid(b):
			b.queue_free()
	prize_boxes.clear()

	if _chute_cover_body != null:
		_chute_cover_body.collision_layer = 1
		_chute_cover_timer = 1.25
	for idx in range(specs.size()):
		spawn_prize_box(specs[idx], idx, is_reroll)

	if is_reroll:
		_cabinet_rock = 0.75
		caption_requested.emit("[리롤] 통 리롤! 새 경품들이 와르르 쏟아집니다!")

func spawn_prize_box(sp: Dictionary, idx: int, high_drop: bool = false) -> void:
	var shape_type: String = str(sp.get("shape_type", "box"))
	if sp["kind"] == "capsule":
		shape_type = "capsule"
	elif sp["kind"] == "junk":
		shape_type = "junk"
	elif sp["kind"] == "tag_hazard":
		shape_type = "tag_hazard"

	var rb := RigidBody3D.new()
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	rb.continuous_cd = not OS.has_feature("web")
	rb.can_sleep = true
	rb.contact_monitor = not OS.has_feature("web")
	rb.max_contacts_reported = 2 if rb.contact_monitor else 0
	rb.mass = float(sp.get("mass", 1.0))
	rb.linear_damp = 0.25
	rb.angular_damp = 0.35

	var pm := PhysicsMaterial.new()
	pm.friction = float(sp.get("friction", 0.44))
	pm.bounce = 0.06
	rb.physics_material_override = pm

	var mat_kind := "box"
	if shape_type == "plush":
		mat_kind = "plush"
		_build_plush_prize(rb, sp)
	elif shape_type == "capsule":
		mat_kind = "capsule"
		pm.bounce = 0.12
		_build_capsule_prize(rb, sp)
	elif shape_type == "junk":
		var jid := str(sp.get("junk_id", "rock"))
		mat_kind = "duck" if jid == "rubberduck" else jid
		_build_junk_prize(rb, jid)
	else:
		mat_kind = "box"
		_build_box_prize(rb, sp)

	# Dense 3-layer piled spawn positions inside wide bin (strictly avoiding front-right chute!)
	var rx := randf_range(-0.94, 0.84)
	var rz := randf_range(-0.82, 0.58)
	if rx > 0.10 and rz > 0.00:
		rz = randf_range(-0.82, -0.06)
	var lgroup := int(sp.get("layer_group", idx / 7))
	var ry := (1.85 + float(lgroup) * 0.45 + randf() * 0.15) if high_drop else (0.38 + float(lgroup) * 0.42 + float(idx % 5) * 0.07 + randf() * 0.06)
	rb.position = Vector3(rx, ry, rz)
	rb.rotation = Vector3(randf_range(-0.45, 0.45), randf_range(0.0, TAU), randf_range(-0.45, 0.45))

	rb.set_meta("spec", sp)
	rb.set_meta("mat_kind", mat_kind)
	rb.set_meta("impact_cd", 0.0)
	rb.body_entered.connect(_on_prize_body_entered.bind(rb))

	boxes_root.add_child(rb)
	prize_boxes.append(rb)

func _build_plush_prize(rb: RigidBody3D, sp: Dictionary) -> void:
	var ud := GameData.get_unit(str(sp.get("unit_id", "warrior")))
	var body_col := Color(ud["pal"]["cape"])
	var trim_col := Color(ud["pal"]["trim"])
	var skin_col := Color(ud["pal"]["skin"])

	var vis_root := Node3D.new()
	vis_root.name = "PlushVisual"
	rb.add_child(vis_root)
	rb.set_meta("plush_vis", vis_root)
	rb.set_meta("jelly_amp", 0.0)

	var body_mat := _make_std_mat(body_col, 0.92, 0.0)
	var trim_mat := _make_std_mat(trim_col, 0.88, 0.0)
	var head_mat := _make_std_mat(skin_col, 0.90, 0.0)
	var tag_mat := _make_std_mat(Color("#fff8e7"), 0.70, 0.0)

	# 1. Torso
	var torso_col := CollisionShape3D.new()
	var torso_sh := CapsuleShape3D.new()
	torso_sh.radius = 0.145
	torso_sh.height = 0.34
	torso_col.shape = torso_sh
	rb.add_child(torso_col)

	var torso_mi := MeshInstance3D.new()
	var torso_cm := CapsuleMesh.new()
	torso_cm.radius = 0.145
	torso_cm.height = 0.34
	torso_mi.mesh = torso_cm
	torso_mi.material_override = body_mat
	torso_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	vis_root.add_child(torso_mi)

	# 2. Head (creates neck groove for prongs!)
	var head_col := CollisionShape3D.new()
	var head_sh := SphereShape3D.new()
	head_sh.radius = 0.135
	head_col.shape = head_sh
	head_col.position = Vector3(0.0, 0.22, 0.0)
	rb.add_child(head_col)

	var head_mi := MeshInstance3D.new()
	var head_sm := SphereMesh.new()
	head_sm.radius = 0.135
	head_sm.height = 0.27
	head_mi.mesh = head_sm
	head_mi.material_override = head_mat
	head_mi.position = head_col.position
	head_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	vis_root.add_child(head_mi)

	# 64x64 pixel face badge on front of head
	var face_tex := PixelHeroArt.get_box_front_texture(str(sp.get("unit_id", "warrior")), bool(sp.get("is_merge", false)))
	var face_mat := StandardMaterial3D.new()
	face_mat.albedo_texture = face_tex
	face_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var face_mi := MeshInstance3D.new()
	var face_qm := QuadMesh.new()
	face_qm.size = Vector2(0.18, 0.18)
	face_mi.mesh = face_qm
	face_mi.material_override = face_mat
	face_mi.position = Vector3(0.0, 0.22, 0.138)
	face_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis_root.add_child(face_mi)

	# 3. Arms & Legs (armpit/hip grooves for prong hooking!)
	for sx in [-1.0, 1.0]:
		var arm_col := CollisionShape3D.new()
		var arm_sh := CapsuleShape3D.new()
		arm_sh.radius = 0.055
		arm_sh.height = 0.22
		arm_col.shape = arm_sh
		arm_col.position = Vector3(sx * 0.17, 0.05, 0.0)
		arm_col.rotation.z = deg_to_rad(-sx * 48.0)
		rb.add_child(arm_col)

		var arm_mi := MeshInstance3D.new()
		var arm_cm := CapsuleMesh.new()
		arm_cm.radius = 0.055
		arm_cm.height = 0.22
		arm_mi.mesh = arm_cm
		arm_mi.material_override = trim_mat
		arm_mi.transform = arm_col.transform
		vis_root.add_child(arm_mi)

		var leg_col := CollisionShape3D.new()
		var leg_sh := CapsuleShape3D.new()
		leg_sh.radius = 0.062
		leg_sh.height = 0.21
		leg_col.shape = leg_sh
		leg_col.position = Vector3(sx * 0.085, -0.19, 0.02)
		leg_col.rotation.z = deg_to_rad(-sx * 16.0)
		rb.add_child(leg_col)

		var leg_mi := MeshInstance3D.new()
		var leg_cm := CapsuleMesh.new()
		leg_cm.radius = 0.062
		leg_cm.height = 0.21
		leg_mi.mesh = leg_cm
		leg_mi.material_override = body_mat
		leg_mi.transform = leg_col.transform
		vis_root.add_child(leg_mi)

	# 4. Real ㄷ-shaped Paper Tag Loop Collider on the back (allows physical L-hook / prong snagging!)
	var loop_parts := [
		{"pos": Vector3(-0.048, 0.16, -0.19), "rot": Vector3(PI * 0.5, 0.0, 0.0), "len": 0.11},
		{"pos": Vector3(0.048, 0.16, -0.19), "rot": Vector3(PI * 0.5, 0.0, 0.0), "len": 0.11},
		{"pos": Vector3(0.0, 0.16, -0.245), "rot": Vector3(0.0, 0.0, PI * 0.5), "len": 0.11},
	]
	for lp in loop_parts:
		var tcol := CollisionShape3D.new()
		var tsh := CapsuleShape3D.new()
		tsh.radius = 0.018
		tsh.height = float(lp["len"])
		tcol.shape = tsh
		tcol.position = lp["pos"]
		tcol.rotation = lp["rot"]
		rb.add_child(tcol)

		var tmi := MeshInstance3D.new()
		var tcm := CapsuleMesh.new()
		tcm.radius = 0.016
		tcm.height = float(lp["len"])
		tmi.mesh = tcm
		tmi.material_override = tag_mat
		tmi.transform = tcol.transform
		vis_root.add_child(tmi)

func _build_box_prize(rb: RigidBody3D, sp: Dictionary) -> void:
	var rarity := str(sp.get("rarity", "common"))
	# True 1:1 Spherical Gacha Capsule Physics Collider (exact match with visual radius, ZERO prong clipping!)
	var cap_r := 0.185
	if sp["kind"] == "tag_hazard":
		cap_r = 0.175
	elif rarity == "epic":
		cap_r = 0.205
	elif rarity == "rare":
		cap_r = 0.195

	# Weighted bottom-cup center of mass so capsules roll and self-right like real gachapon balls!
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = Vector3(randf_range(-0.012, 0.012), -cap_r * 0.24, randf_range(-0.012, 0.012))

	var col := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = cap_r
	col.shape = sh
	rb.add_child(col)
	var cap_palette := [
		Color("#a78bfa"), Color("#34d399"), Color("#38bdf8"),
		Color("#fb7185"), Color("#facc15"), Color("#fb923c")
	]
	var col_idx := (rb.get_instance_id() + absi(str(sp.get("unit_id", "warrior")).hash())) % cap_palette.size()
	var bot_c: Color = cap_palette[col_idx]
	var is_gold := (rarity == "epic" or rarity == "legendary" or bool(sp.get("gold_special", false)))
	if sp["kind"] == "tag_hazard":
		bot_c = Color("#ef4444")
	elif is_gold:
		bot_c = Color("#fbbf24")
	_add_gacha_capsule_visual(rb, cap_r, bot_c, sp, is_gold)

func _build_capsule_prize(rb: RigidBody3D, sp: Dictionary) -> void:
	var r := 0.205
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	rb.center_of_mass = Vector3(0.0, -r * 0.24, 0.0)
	var col := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r
	col.shape = sh
	rb.add_child(col)

	var is_leg: bool = (sp.get("rarity") == "legendary" or bool(sp.get("gold_special", false)))
	var cap_palette := [
		Color("#a78bfa"), Color("#34d399"), Color("#38bdf8"),
		Color("#fb7185"), Color("#facc15"), Color("#fb923c")
	]
	var bot_col: Color = Color("#fbbf24") if is_leg else cap_palette[rb.get_instance_id() % cap_palette.size()]
	_add_gacha_capsule_visual(rb, r, bot_col, sp, is_leg)

func _ensure_capsule_shared_mats() -> void:
	if _capsule_dome_mat == null:
		var dome_sh := load("res://scripts/capsule_dome.gdshader") as Shader
		if dome_sh != null:
			_capsule_dome_mat = ShaderMaterial.new()
			_capsule_dome_mat.shader = dome_sh
			_capsule_dome_mat.set_shader_parameter("tint_color", Color(0.95, 0.98, 1.0))
			_capsule_dome_mat.set_shader_parameter("base_alpha", 0.04)
			_capsule_dome_mat.set_shader_parameter("edge_alpha", 0.52)
			_capsule_dome_mat.set_shader_parameter("fresnel_power", 2.8)
			_capsule_dome_mat.set_shader_parameter("glass_roughness", 0.03)
			_capsule_dome_mat.set_shader_parameter("glass_specular", 0.95)
			_capsule_dome_mat.set_shader_parameter("highlight_strength", 0.78)
			_capsule_dome_gold_mat = _capsule_dome_mat.duplicate() as ShaderMaterial
			_capsule_dome_gold_mat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.84))
			_capsule_dome_gold_mat.set_shader_parameter("edge_alpha", 0.68)
	if _capsule_seam_mat == null:
		_capsule_seam_mat = _make_std_mat(Color("#fff8ec"), 0.14, 0.08)
		_capsule_seam_mat.clearcoat_enabled = not OS.has_feature("web")
		_capsule_seam_mat.clearcoat = 1.0
		_capsule_seam_mat.clearcoat_roughness = 0.06
	if _capsule_seam_gold_mat == null:
		_capsule_seam_gold_mat = _make_std_mat(Color("#ffd97d"), 0.16, 0.85)
		_capsule_seam_gold_mat.clearcoat_enabled = not OS.has_feature("web")
		_capsule_seam_gold_mat.clearcoat = 1.0
		_capsule_seam_gold_mat.clearcoat_roughness = 0.05

func _get_capsule_hemi_mesh(r: float) -> ArrayMesh:
	var key := int(round(r * 1000.0))
	if _capsule_hemi_cache.has(key):
		return _capsule_hemi_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18 if OS.has_feature("web") else 28
	var rings := 8 if OS.has_feature("web") else 12
	for j in range(rings):
		var phi0 := (float(j) / float(rings)) * (PI * 0.5)
		var phi1 := (float(j + 1) / float(rings)) * (PI * 0.5)
		var y0 := sin(phi0) * r
		var r0 := cos(phi0) * r
		var y1 := sin(phi1) * r
		var r1 := cos(phi1) * r
		for i in range(segs):
			var th0 := (float(i) / float(segs)) * TAU
			var th1 := (float(i + 1) / float(segs)) * TAU
			var p00 := Vector3(cos(th0) * r0, y0, sin(th0) * r0)
			var p10 := Vector3(cos(th1) * r0, y0, sin(th1) * r0)
			var p01 := Vector3(cos(th0) * r1, y1, sin(th0) * r1)
			var p11 := Vector3(cos(th1) * r1, y1, sin(th1) * r1)
			# Outward-facing normals & Godot CW front-face winding viewed from outside
			st.set_normal(p00.normalized()); st.add_vertex(p00)
			st.set_normal(p10.normalized()); st.add_vertex(p10)
			st.set_normal(p01.normalized()); st.add_vertex(p01)
			st.set_normal(p10.normalized()); st.add_vertex(p10)
			st.set_normal(p11.normalized()); st.add_vertex(p11)
			st.set_normal(p01.normalized()); st.add_vertex(p01)
	var mesh := st.commit()
	_capsule_hemi_cache[key] = mesh
	return mesh

func _get_capsule_seam_mesh(r: float) -> TorusMesh:
	var key := int(round(r * 1000.0))
	if _capsule_seam_cache.has(key):
		return _capsule_seam_cache[key] as TorusMesh
	var srm := TorusMesh.new()
	srm.inner_radius = r * 0.93
	srm.outer_radius = r * 1.03
	srm.rings = 16 if OS.has_feature("web") else 28
	srm.ring_segments = 6 if OS.has_feature("web") else 10
	_capsule_seam_cache[key] = srm
	return srm

func _spawn_capsule_figurine(rb: RigidBody3D, r: float, bot_col: Color, sp: Dictionary) -> void:
	var heroes: Array[String] = ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"]
	var fam := ""
	var uid := str(sp.get("unit_id", ""))
	if uid != "":
		var ud := GameData.get_unit(uid)
		var cand := str(ud.get("family", ""))
		if heroes.has(cand):
			fam = cand
	if fam == "":
		fam = heroes[absi(rb.get_instance_id() + uid.hash()) % heroes.size()]

	var asset_name := "hero_" + fam
	var scene: PackedScene = null
	if _capsule_fig_scene_cache.has(asset_name):
		scene = _capsule_fig_scene_cache[asset_name] as PackedScene
	else:
		var path := AssetPaths.resolve_static_figurine(asset_name)
		if ResourceLoader.exists(path):
			scene = ResourceLoader.load(path) as PackedScene
		_capsule_fig_scene_cache[asset_name] = scene

	if scene != null:
		var inst := scene.instantiate() as Node3D
		if inst != null:
			var fig_holder := Node3D.new()
			fig_holder.position = Vector3(0.0, -r * 0.62, 0.0)
			fig_holder.rotation.y = randf_range(-0.42, 0.42)
			var sc := r * 1.32
			inst.scale = Vector3.ONE * sc
			fig_holder.add_child(inst)
			# Freeze pose at idle frame 0 & disable inner shadow casting for WebGL2 speed
			var stack: Array[Node] = [inst]
			while not stack.is_empty():
				var cur: Node = stack.pop_back()
				if cur is MeshInstance3D:
					var fmi := cur as MeshInstance3D
					fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					if fmi.mesh != null:
						for si in range(fmi.mesh.get_surface_count()):
							var fm := fmi.mesh.surface_get_material(si) as BaseMaterial3D
							if fm != null and fm.albedo_texture == null:
								fm.vertex_color_use_as_albedo = true
								fm.roughness = 0.42
				elif cur is AnimationPlayer:
					var ap := cur as AnimationPlayer
					if ap.has_animation("idle"):
						ap.play("idle")
						ap.seek(0.0, true)
						ap.advance(0.0)
						ap.pause()
					else:
						ap.stop()
					ap.active = false
					ap.process_mode = Node.PROCESS_MODE_DISABLED
				stack.append_array(cur.get_children())
			rb.add_child(fig_holder)
			return

	# Fallback chibi figurine if GLB unavailable
	var mini_head := MeshInstance3D.new()
	var mhm := SphereMesh.new()
	mhm.radius = r * 0.34; mhm.height = r * 0.68; mhm.radial_segments = 14; mhm.rings = 8
	mini_head.mesh = mhm
	mini_head.position = Vector3(0.0, r * 0.22, 0.0)
	mini_head.material_override = _make_std_mat(Color("#fde2c4"), 0.28, 0.0)
	mini_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mini_head)
	var mini_body := MeshInstance3D.new()
	var mbm := CylinderMesh.new()
	mbm.top_radius = r * 0.18; mbm.bottom_radius = r * 0.28; mbm.height = r * 0.36; mbm.radial_segments = 12
	mini_body.mesh = mbm
	mini_body.position = Vector3(0.0, -r * 0.08, 0.0)
	mini_body.material_override = _make_std_mat(bot_col.lightened(0.20), 0.28, 0.0)
	mini_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mini_body)

func _add_gacha_capsule_visual(rb: RigidBody3D, r: float, bot_col: Color, sp: Dictionary, is_gold: bool) -> void:
	_ensure_capsule_shared_mats()
	var hemi := _get_capsule_hemi_mesh(r)

	# 1. Candy-pastel glossy bottom cup (cached by color+gold to eliminate duplicate material state binds!)
	var cup_key := "%s_%d" % [bot_col.to_html(false), 1 if is_gold else 0]
	var bot_mat: StandardMaterial3D
	if _capsule_cup_mat_cache.has(cup_key):
		bot_mat = _capsule_cup_mat_cache[cup_key] as StandardMaterial3D
	else:
		bot_mat = _make_std_mat(bot_col, 0.10, 0.32 if is_gold else 0.04)
		bot_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
		bot_mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		bot_mat.clearcoat_enabled = not OS.has_feature("web")
		bot_mat.clearcoat = 1.0
		bot_mat.clearcoat_roughness = 0.04
		bot_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_capsule_cup_mat_cache[cup_key] = bot_mat

	var bot_mi := MeshInstance3D.new()
	bot_mi.mesh = hemi
	bot_mi.rotation.x = PI
	bot_mi.material_override = bot_mat
	bot_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rb.add_child(bot_mi)

	# 2. Glossy interlocking cream/gold equatorial rim seam
	var seam_mi := MeshInstance3D.new()
	seam_mi.mesh = _get_capsule_seam_mesh(r)
	seam_mi.material_override = _capsule_seam_gold_mat if is_gold else _capsule_seam_mat
	seam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(seam_mi)

	# 3. Real 3D vinyl toy hero figurine nested inside the capsule
	_spawn_capsule_figurine(rb, r, bot_col, sp)

	# 4. Crystal-clear Fresnel + Studio Softbox top dome (added last for clean alpha sorting!)
	var top_mi := MeshInstance3D.new()
	top_mi.mesh = hemi
	if _capsule_dome_mat != null:
		top_mi.material_override = _capsule_dome_gold_mat if is_gold else _capsule_dome_mat
	else:
		var fb_m := _make_std_mat(Color(0.95, 0.98, 1.0), 0.03, 0.0, 0.12)
		fb_m.clearcoat_enabled = true
		fb_m.clearcoat = 1.0
		top_mi.material_override = fb_m
	top_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(top_mi)
func _build_junk_prize(rb: RigidBody3D, junk_id: String) -> void:
	if junk_id == "can":
		var col := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.14
		sh.height = 0.36
		col.shape = sh
		rb.add_child(col)

		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 0.14
		cm.height = 0.36
		mi.mesh = cm
		mi.material_override = _make_std_mat(Color("#94a3b8"), 0.25, 0.85)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(mi)
	elif junk_id == "rubberduck":
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.30, 0.30, 0.22)
		col.shape = sh
		rb.add_child(col)
		var dtex := PixelHeroArt.get_claw_asset("duck_card")
		var dmat := _make_std_mat(Color.WHITE, 0.92, 0.0)
		if dtex != null:
			dmat.albedo_texture = dtex
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sh.size
		mi.mesh = bm
		mi.material_override = dmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(mi)
	else: # rock
		var rock_mat := _make_std_mat(Color("#5c5566"), 0.92, 0.05)
		for rot in [Vector3.ZERO, Vector3(0.55, 0.72, 0.45)]:
			var col := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.32, 0.26, 0.30)
			col.shape = sh
			col.rotation = rot
			rb.add_child(col)

			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = sh.size
			mi.mesh = bm
			mi.rotation = rot
			mi.material_override = rock_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			rb.add_child(mi)

func _on_prize_body_entered(other: Node, rb: RigidBody3D) -> void:
	if not is_instance_valid(rb):
		return
	var cd := float(rb.get_meta("impact_cd", 0.0))
	if cd > 0.0:
		return
	var speed := rb.linear_velocity.length()
	if other is RigidBody3D:
		speed = maxf(speed, (rb.linear_velocity - other.linear_velocity).length())
	if speed < 0.85:
		return
	rb.set_meta("impact_cd", 0.12)
	var kind := str(rb.get_meta("mat_kind", "box"))
	if kind == "plush":
		rb.set_meta("jelly_amp", clampf(speed * 0.06, 0.05, 0.22))
	prize_impacted.emit(kind, clampf(speed / 4.0, 0.25, 1.3))

func shake_bin() -> void:
	_cabinet_rock = 1.0
	for b in prize_boxes:
		if not is_instance_valid(b) or b.sleeping:
			continue
		b.sleeping = false
		var up_boost := 4.8 if b.position.y < 0.65 else 2.6
		b.apply_central_impulse(Vector3(randf_range(-2.6, 2.6), up_boost + randf() * 1.4, randf_range(-2.4, 2.4)) * b.mass)
		b.apply_torque_impulse(Vector3(randf_range(-0.7, 0.7), randf_range(-0.6, 0.6), randf_range(-0.7, 0.7)) * b.mass)
	caption_requested.emit("[흔들기] 기계 흔들기! 아래 깔린 경품들이 뒤집혀 올라옵니다!")

func _on_chute_body_entered(body: Node3D) -> void:
	if body is RigidBody3D and body.has_meta("spec"):
		var spec: Dictionary = body.get_meta("spec")
		body.remove_meta("spec")
		prize_boxes.erase(body)
		body.queue_free()
		collected_this_drop = true
		_drop_collect_count += 1
		_chute_led_timer = 0.60
		if claw_state == "releasing" and state_timer > 0.22:
			state_timer = 0.22
		chute_flashed.emit()
		var k := String(spec.get("kind", ""))
		if k == "unit" or k == "prism":
			prize_collected.emit(spec)
		else:
			pusher_feed_dropped.emit(spec)

func _on_left_chute_body_entered(body: Node3D) -> void:
	if body is RigidBody3D and body.has_meta("spec"):
		var spec: Dictionary = body.get_meta("spec")
		body.remove_meta("spec")
		prize_boxes.erase(body)
		body.queue_free()
		collected_this_drop = true
		_drop_collect_count += 1
		_chute_led_timer = 0.50
		chute_flashed.emit()
		var k := String(spec.get("kind", ""))
		if k == "unit" or k == "prism":
			prize_collected.emit(spec)
		else:
			pusher_feed_dropped.emit(spec)

func _pick_target_chute_for_held_prize() -> Vector3:
	if claw_hub == null:
		return CHUTE_POS
	var best_d := 0.95
	var best_spec: Dictionary = {}
	for b: RigidBody3D in prize_boxes:
		if not is_instance_valid(b) or not b.has_meta("spec"):
			continue
		var d := b.global_position.distance_to(claw_hub.global_position + Vector3(0.0, -0.35, 0.0))
		if d < best_d:
			best_d = d
			best_spec = b.get_meta("spec")
	if best_spec.is_empty():
		return CHUTE_POS
	var k := String(best_spec.get("kind", ""))
	# Unified single front-right chute auto-routes units -> BattleBoard and coins/orbs -> PusherRig!
	return CHUTE_POS

func _apply_cable_pendulum(delta: float) -> float:
	if not claw_hub:
		return cable_len
	var anchor := cabinet_visual.to_global(trolley_pos)
	var eyebolt := claw_hub.to_global(Vector3(0.0, 0.14, 0.0))
	var offset := eyebolt - anchor
	var dist := offset.length()

	if dist > cable_len and dist > 0.001:
		var dir := offset / dist
		var stretch := dist - cable_len
		var rel_vel := claw_hub.linear_velocity - trolley_vel
		var radial_vel := rel_vel.dot(dir)
		if radial_vel > 0.0:
			claw_hub.linear_velocity -= dir * radial_vel
		claw_hub.linear_velocity -= dir * minf(stretch * 18.0, 3.5)
		var arm := eyebolt - claw_hub.global_position
		claw_hub.apply_torque(arm.cross(-dir * (claw_hub.mass * 9.8)))

	# Horizontal (XZ) sway damping only (preserves full vertical freefall)
	var sway_damp := 0.0
	var swivel_carry := has_swivel and (claw_state == "ascending" or claw_state == "to_chute")
	if cable_len < 0.45:
		sway_damp = 12.0 if has_damper else (7.8 if swivel_carry else (5.2 if has_swivel else 8.8))
	else:
		sway_damp = 8.0 if has_damper else (5.0 if swivel_carry else (3.6 if has_swivel else 5.4))
	var sway_x := claw_hub.linear_velocity.x - trolley_vel.x
	var sway_z := claw_hub.linear_velocity.z - trolley_vel.z
	var k_sway := clampf(sway_damp * delta, 0.0, 0.45)
	claw_hub.linear_velocity.x -= sway_x * k_sway
	claw_hub.linear_velocity.z -= sway_z * k_sway

	# Real arcade claw gantry/solenoid upright stability: allows natural ±18° pendulum swing
	# while preventing the hub from flopping 90-120° sideways on rounded capsule piles!
	var up_now := claw_hub.global_transform.basis.y
	var tilt_axis := up_now.cross(Vector3.UP)
	if tilt_axis.length_squared() > 0.000001:
		claw_hub.apply_torque(tilt_axis * (claw_hub.mass * 26.0))
	claw_hub.angular_velocity.x *= maxf(0.0, 1.0 - 6.5 * delta)
	claw_hub.angular_velocity.z *= maxf(0.0, 1.0 - 6.5 * delta)
	var max_tilt := deg_to_rad(22.0)
	if absf(claw_hub.rotation.x) > max_tilt or absf(claw_hub.rotation.z) > max_tilt:
		claw_hub.rotation.x = clampf(claw_hub.rotation.x, -max_tilt, max_tilt)
		claw_hub.rotation.z = clampf(claw_hub.rotation.z, -max_tilt, max_tilt)
		claw_hub.angular_velocity.x *= 0.2
		claw_hub.angular_velocity.z *= 0.2

	# Clamp hub inside cabinet safety bounds and cap linear velocity
	var spd := claw_hub.linear_velocity.length()
	if spd > 8.5:
		claw_hub.linear_velocity = claw_hub.linear_velocity * (8.5 / spd)
	claw_hub.position.x = clampf(claw_hub.position.x, -BIN_W * 0.5 + 0.18, BIN_W * 0.5 - 0.18)
	claw_hub.position.z = clampf(claw_hub.position.z, -BIN_D * 0.5 + 0.18, BIN_D * 0.5 - 0.18)
	claw_hub.position.y = clampf(claw_hub.position.y, 0.25, CEILING_Y - 0.08)
	return dist

func _step_prize_effects(delta: float) -> void:
	for b in prize_boxes:
		if not is_instance_valid(b):
			continue
		var cd := float(b.get_meta("impact_cd", 0.0))
		if cd > 0.0:
			b.set_meta("impact_cd", maxf(0.0, cd - delta))
		if b.has_meta("plush_vis"):
			var vis: Node3D = b.get_meta("plush_vis")
			var amp := float(b.get_meta("jelly_amp", 0.0))
			if amp > 0.002:
				amp = maxf(0.0, amp - delta * 0.45)
				b.set_meta("jelly_amp", amp)
				var sq := 1.0 + sin(Time.get_ticks_msec() * 0.025) * amp
				vis.scale = Vector3(sq, 2.0 - sq, sq)
			elif vis.scale != Vector3.ONE:
				vis.scale = Vector3.ONE

func _contain_prize_boxes() -> void:
	var lim_x := BIN_W * 0.5 - 0.14
	var lim_z := BIN_D * 0.5 - 0.14
	var lim_y := CEILING_Y - 0.10
	for b in prize_boxes:
		if not is_instance_valid(b):
			continue
		var lv := b.linear_velocity
		var spd := lv.length()
		if spd > 6.2:
			lv = lv * (6.2 / spd)
			b.linear_velocity = lv
		var av := b.angular_velocity
		var aspd := av.length()
		if aspd > 14.0:
			b.angular_velocity = av * (14.0 / aspd)
		var p := b.position
		var clamped := false
		if p.x < -lim_x:
			p.x = -lim_x
			if b.linear_velocity.x < 0.0:
				b.linear_velocity.x = -b.linear_velocity.x * 0.15
			clamped = true
		elif p.x > lim_x:
			p.x = lim_x
			if b.linear_velocity.x > 0.0:
				b.linear_velocity.x = -b.linear_velocity.x * 0.15
			clamped = true
		if p.z < -lim_z:
			p.z = -lim_z
			if b.linear_velocity.z < 0.0:
				b.linear_velocity.z = -b.linear_velocity.z * 0.15
			clamped = true
		elif p.z > lim_z:
			p.z = lim_z
			if b.linear_velocity.z > 0.0:
				b.linear_velocity.z = -b.linear_velocity.z * 0.15
			clamped = true
		if p.y > lim_y:
			p.y = lim_y
			b.linear_velocity.y = minf(b.linear_velocity.y, -0.25)
			clamped = true
		elif p.y < 0.05 and not (p.x > 0.38 and p.z > 0.26):
			p.y = 0.30
			b.linear_velocity.y = maxf(b.linear_velocity.y, 0.0)
			clamped = true
		if clamped:
			b.position = p
			b.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if _chute_cover_timer > 0.0:
		_chute_cover_timer = maxf(0.0, _chute_cover_timer - delta)
		if _chute_cover_timer <= 0.0 and _chute_cover_body != null:
			_chute_cover_body.collision_layer = 0
	_last_cable_dist = _apply_cable_pendulum(delta)
	_step_cradle_grip(delta)
	_contain_prize_boxes()
	_sync_cable_and_laser_visuals()

func step_claw(delta: float, move_dir: Vector2, fine: bool, has_mouse_target: bool = false, mouse_local_xz: Vector2 = Vector2.ZERO) -> void:
	if _cabinet_rock > 0.0:
		_cabinet_rock = maxf(0.0, _cabinet_rock - 2.4 * delta)
		_rock_phase += delta * 42.0
		cabinet_visual.position.x = sin(_rock_phase) * _cabinet_rock * 0.12
	else:
		cabinet_visual.position.x = 0.0

	if _chute_led_timer > 0.0:
		_chute_led_timer = maxf(0.0, _chute_led_timer - delta)
		chute_led_mat.albedo_color = Color("#51cf66") if _chute_led_timer > 0.0 else Color("#2a6f68")
		chute_led_mat.emission = Color("#51cf66") if _chute_led_timer > 0.0 else Color("#103c38")
		if _chute_ir_mat != null:
			_chute_ir_mat.albedo_color = Color(0.32, 0.96, 0.54, 0.85) if _chute_led_timer > 0.0 else Color(0.95, 0.68, 0.24, 0.28)
			_chute_ir_mat.emission = Color("#51cf66") if _chute_led_timer > 0.0 else Color("#f5a623")
			_chute_ir_mat.emission_energy_multiplier = 1.8 if _chute_led_timer > 0.0 else 0.55
		if _ceiling_led_mat != null:
			var blink := (int(Time.get_ticks_msec() / 90) % 2 == 0) if _chute_led_timer > 0.0 else false
			_ceiling_led_mat.emission = Color("#ffe066") if blink else Color("#ffe39f")
			_ceiling_led_mat.emission_energy_multiplier = 2.4 if blink else 1.3

	if _console_btn != null:
		_console_btn_press = maxf(0.0, _console_btn_press - delta * 4.5)
		_console_btn.position.y = lerpf(0.065, 0.044, _console_btn_press)
	if _console_stick_pivot != null:
		var tx_tilt := clampf(trolley_vel.z * 0.10, -0.34, 0.34)
		var tz_tilt := clampf(-trolley_vel.x * 0.10, -0.34, 0.34)
		_console_stick_pivot.rotation.x = lerpf(_console_stick_pivot.rotation.x, tx_tilt, minf(1.0, delta * 14.0))
		_console_stick_pivot.rotation.z = lerpf(_console_stick_pivot.rotation.z, tz_tilt, minf(1.0, delta * 14.0))

	_step_prize_effects(delta)
	_step_claw_head_forces(delta)

	var move_ratio := 0.0
	var winch_ratio := 0.0
	var prev_cable := cable_len

	match claw_state:
		"idle":
			_set_prongs_motor(false)
			var spd := 2.65 * speed_mult * (0.42 if fine else 1.0)
			var accel := 11.8 if has_swivel else 11.0
			var eff_dir := move_dir
			if eff_dir.length_squared() > 0.001 or has_mouse_target:
				_auto_return = false
			if eff_dir.length_squared() < 0.001 and has_mouse_target:
				var tx := clampf(mouse_local_xz.x, -0.96, 0.96)
				var tz := clampf(mouse_local_xz.y, -0.84, 0.84)
				var delta_xz := Vector2(tx - trolley_pos.x, tz - trolley_pos.z)
				var dist_xz := delta_xz.length()
				if dist_xz > 0.02:
					eff_dir = (delta_xz / dist_xz) * minf(1.0, dist_xz * 3.8)
			elif _auto_return:
				var home_d := Vector2(-0.18 - trolley_pos.x, 0.0 - trolley_pos.z)
				var hd_len := home_d.length()
				if hd_len > 0.08:
					eff_dir = (home_d / hd_len) * minf(0.76, hd_len * 1.8)
				else:
					_auto_return = false
			trolley_vel.x = move_toward(trolley_vel.x, eff_dir.x * spd, accel * delta)
			trolley_vel.z = move_toward(trolley_vel.z, eff_dir.y * spd, accel * delta)
			trolley_pos.x = clampf(trolley_pos.x + trolley_vel.x * delta, -0.96, 0.96)
			trolley_pos.z = clampf(trolley_pos.z + trolley_vel.z * delta, -0.84, 0.84)
			trolley_pos.y = CEILING_Y
			cable_len = move_toward(cable_len, MIN_CABLE_LEN, 2.5 * delta)
			move_ratio = clampf(Vector2(trolley_vel.x, trolley_vel.z).length() / 3.1, 0.0, 1.0)
		"descending":
			_descend_elapsed += delta
			cable_len = minf(MAX_CABLE_LEN, cable_len + 3.85 * delta)
			winch_ratio = 0.85
			var dist := _last_cable_dist
			if _descend_elapsed >= 0.22 and claw_hub.linear_velocity.y > -0.18 and cable_len > dist + 0.08:
				_slack_timer += delta
			else:
				_slack_timer = 0.0
			var reached_bottom := cable_len >= MAX_CABLE_LEN - 0.01 or claw_hub.position.y <= 0.62
			if _slack_timer >= 0.07 or reached_bottom:
				_enter_closing_state()
		"closing":
			state_timer -= delta
			carrying_prize = _check_carrying_prize()
			if carrying_prize and not _bite_emitted and state_timer <= 0.18:
				_bite_emitted = true
				if claw_hub != null:
					prize_grabbed_bite.emit(claw_hub.global_position - Vector3(0.0, 0.34, 0.0))
			if state_timer <= 0.0:
				claw_state = "ascending"
				_descend_elapsed = 0.0
		"ascending":
			_descend_elapsed += delta
			var now_c := _check_carrying_prize()
			if now_c:
				_slip_grace_t = 0.0
				if claw_hub != null and claw_hub.position.y > 1.28:
					_had_carry_this_drop = true
			elif _had_carry_this_drop and not _slip_emitted and not collected_this_drop:
				_slip_grace_t += delta
				if _slip_grace_t >= 0.18 and not (trolley_pos.x > 0.20 and trolley_pos.z > 0.10):
					_slip_emitted = true
					if claw_hub != null:
						prize_slipped_midair.emit(claw_hub.global_position)
			carrying_prize = now_c
			if not _vr2_switched and _descend_elapsed >= 0.24:
				_vr2_switched = true
				var vr2_ratio := 1.15 if fever_claw_active else (0.90 if has_vr2_hold else 0.56)
				_set_prongs_motor(true, claw_torque * vr2_ratio)
				vr2_dropped.emit()
			var asc_spd := (1.48 if _descend_elapsed < 0.40 else 2.30) if carrying_prize else (2.05 if _descend_elapsed < 0.32 else 2.85)
			cable_len = maxf(MIN_CABLE_LEN, cable_len - asc_spd * speed_mult * delta)
			winch_ratio = 1.0
			if cable_len <= MIN_CABLE_LEN + 0.005:
				cable_len = MIN_CABLE_LEN
				var shock := 0.06 if fever_claw_active else (0.16 if has_stopper else 0.58)
				if claw_hub:
					claw_hub.apply_central_impulse(Vector3(randf_range(-0.22, 0.22), -0.68, randf_range(-0.22, 0.22)) * shock)
				ceiling_thud.emit(shock)
				_target_chute_pos = _pick_target_chute_for_held_prize()
				claw_state = "to_chute"
		"to_chute":
			var now_tc := _check_carrying_prize()
			if now_tc:
				_slip_grace_t = 0.0
				_had_carry_this_drop = true
			elif _had_carry_this_drop and not _slip_emitted and not collected_this_drop:
				_slip_grace_t += delta
				if _slip_grace_t >= 0.18 and not (trolley_pos.x > 0.20 and trolley_pos.z > 0.10):
					_slip_emitted = true
					if claw_hub != null:
						prize_slipped_midair.emit(claw_hub.global_position)
			carrying_prize = now_tc
			var target := _target_chute_pos
			var diff := target - trolley_pos
			diff.y = 0.0
			var dist_to_chute := diff.length()
			if dist_to_chute > 0.06:
				var max_tc_spd := 2.45 if (carrying_prize or _had_carry_this_drop) else 3.40
				var want_spd := clampf(dist_to_chute * 5.2, 0.85, max_tc_spd)
				var want_vel := diff.normalized() * want_spd
				trolley_vel.x = move_toward(trolley_vel.x, want_vel.x, 9.5 * delta)
				trolley_vel.z = move_toward(trolley_vel.z, want_vel.z, 9.5 * delta)
				var step_v := Vector3(trolley_vel.x, 0.0, trolley_vel.z) * delta
				if step_v.length() > dist_to_chute:
					step_v = diff
				trolley_pos += step_v
				move_ratio = clampf(Vector2(trolley_vel.x, trolley_vel.z).length() / 3.4, 0.2, 0.85)
			else:
				trolley_vel = Vector3.ZERO
				claw_state = "releasing"
				state_timer = 0.95 if (carrying_prize or _had_carry_this_drop) else 0.24
				_release_extra_wait = 0.45
				carrying_prize = false
				_grip_latched_ids.clear()
				_set_prongs_motor(false)
				claw_released.emit()
		"releasing":
			state_timer -= delta
			if state_timer <= 0.0:
				var falling_in_chute := false
				if _release_extra_wait > 0.0:
					for b: RigidBody3D in prize_boxes:
						if is_instance_valid(b) and b.position.x > 0.34 and b.position.z > 0.22 and b.position.y < 2.65:
							falling_in_chute = true
							break
				if falling_in_chute:
					_release_extra_wait -= delta
				else:
					claw_state = "idle"
					_auto_return = true
					if _drop_collect_count >= 2:
						multi_grab_scored.emit(_drop_collect_count)
					grab_attempt_finished.emit(collected_this_drop)

	if absf(cable_len - prev_cable) < 0.0005:
		winch_ratio = 0.0
	current_move_ratio = move_ratio
	current_winch_ratio = winch_ratio

func _sync_cable_and_laser_visuals() -> void:
	if not gantry_bar or not trolley_box:
		return
	gantry_bar.position.z = trolley_pos.z
	trolley_box.position = trolley_pos
	if _rail_ptr_x != null:
		_rail_ptr_x.position.x = trolley_pos.x
	if _rail_ptr_z != null:
		_rail_ptr_z.position.z = trolley_pos.z
	if claw_hub:
		var eyebolt := claw_hub.to_global(Vector3(0.0, 0.14, 0.0))
		var anchor := cabinet_visual.to_global(trolley_pos)
		var d := anchor.distance_to(eyebolt)
		var slack := maxf(0.0, cable_len - d)
		var sag := sqrt(slack * cable_len * 0.28) if slack > 0.015 else 0.0
		for i in range(cable_segs.size()):
			var t0 := float(i) / float(CABLE_SEGS)
			var t1 := float(i + 1) / float(CABLE_SEGS)
			var p0 := anchor.lerp(eyebolt, t0) - Vector3(0.0, 4.0 * t0 * (1.0 - t0) * sag, 0.0)
			var p1 := anchor.lerp(eyebolt, t1) - Vector3(0.0, 4.0 * t1 * (1.0 - t1) * sag, 0.0)
			var seg_vec := p1 - p0
			var seg_len := seg_vec.length()
			if seg_len > 0.002:
				cable_segs[i].visible = true
				cable_segs[i].global_position = (p0 + p1) * 0.5
				cable_segs[i].global_basis = Basis(Quaternion(Vector3.DOWN, seg_vec / seg_len)).scaled(Vector3(1.0, seg_len + 0.004, 1.0))
			else:
				cable_segs[i].visible = false

		if drop_shadow_disc != null:
			var show_ds := (claw_state == "idle" or claw_state == "descending")
			drop_shadow_disc.visible = show_ds
			if show_ds:
				var h_ratio := clampf((claw_hub.position.y - 0.35) / 2.4, 0.0, 1.0)
				var ds_sc := lerpf(0.56, 1.05, h_ratio)
				drop_shadow_disc.position = Vector3(claw_hub.position.x, 0.036, claw_hub.position.z)
				drop_shadow_disc.scale = Vector3(ds_sc, 1.0, ds_sc)
		var aiming_now := (claw_state == "idle" or claw_state == "descending")
		var from := claw_hub.global_position - Vector3(0, 0.10, 0)
		var to := from + Vector3(0, -4.2, 0)
		var hit: Dictionary = {}
		if aiming_now:
			var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
			hit = get_world_3d().direct_space_state.intersect_ray(q)
		var hit_y := 0.18
		var hit_col: Object = null
		if not hit.is_empty():
			hit_y = float(hit["position"].y)
			hit_col = hit.get("collider")
		var beam_len := maxf(0.08, from.y - hit_y)

		if surface_reticle != null:
			surface_reticle.visible = aiming_now
			if aiming_now:
				_reticle_spin += 0.014
				surface_reticle.global_position = Vector3(from.x, hit_y + 0.024, from.z)
				surface_reticle.rotation.y = _reticle_spin
				var in_sweet := (claw_state == "descending" and hit_col is RigidBody3D and beam_len >= 0.14 and beam_len <= 0.92)
				var rmat_s := surface_reticle.material_override as StandardMaterial3D
				if rmat_s != null:
					rmat_s.albedo_color = Color("#7dffb3") if in_sweet else Color("#ffe7a3")
				var pulse := 1.0 + sin(_reticle_spin * (9.0 if in_sweet else 4.0)) * (0.11 if in_sweet else 0.055)
				var rsc := (1.18 if in_sweet else (0.94 if hit_col is RigidBody3D else 0.72)) * pulse
				surface_reticle.scale = Vector3(rsc, rsc, rsc)
		if plumb_beam != null:
			plumb_beam.visible = aiming_now
			if aiming_now:
				plumb_beam.global_position = Vector3(from.x, hit_y + beam_len * 0.5, from.z)
				plumb_beam.scale.y = beam_len

		if aiming_now and hit_col is RigidBody3D and (hit_col as RigidBody3D).has_meta("spec"):
			var hrb := hit_col as RigidBody3D
			var rid := hrb.get_instance_id()
			if rid != _last_hover_rb_id:
				_last_hover_rb_id = rid
				target_prize_changed.emit(hrb.get_meta("spec") as Dictionary, hrb.global_position)
		elif _last_hover_rb_id != -1:
			_last_hover_rb_id = -1
			target_prize_changed.emit({}, Vector3.ZERO)

		if _clamp_ring_t > 0.0 and _clamp_ring_mesh != null:
			_clamp_ring_t = maxf(0.0, _clamp_ring_t - 0.016)
			var p := 1.0 - (_clamp_ring_t / 0.42)
			_clamp_ring_mesh.scale = Vector3.ONE * lerpf(0.65, 2.35, p)
			var cm := _clamp_ring_mesh.material_override as StandardMaterial3D
			if cm != null:
				cm.albedo_color.a = clampf(1.0 - p, 0.0, 1.0)
			if _clamp_ring_t <= 0.0:
				_clamp_ring_mesh.visible = false

		var show_laser := has_laser and aiming_now
		laser_beam.visible = show_laser
		laser_dot.visible = show_laser
		if show_laser:
			laser_beam.global_position = Vector3(from.x, hit_y + beam_len * 0.5, from.z)
			laser_beam.scale.y = beam_len
			laser_dot.global_position = Vector3(from.x, hit_y + 0.02, from.z)

func _step_claw_head_forces(delta: float) -> void:
	if claw_hub == null or (claw_head_id != "magnet" and claw_head_id != "vacuum"):
		return
	var active_pull := (claw_state == "closing" or claw_state == "ascending" or claw_state == "to_chute")
	if _head_aura != null and _head_aura.visible:
		_head_aura.rotation.y += delta * (6.5 if active_pull else 1.8)
	if not active_pull:
		return
	var anchor := claw_hub.global_position + Vector3(0.0, -0.38, 0.0)
	for b: RigidBody3D in prize_boxes:
		if not is_instance_valid(b) or not b.has_meta("spec"):
			continue
		var sp: Dictionary = b.get_meta("spec")
		var diff := anchor - b.global_position
		var dist := diff.length()
		if claw_head_id == "magnet":
			var rty: String = str(sp.get("rarity", "common"))
			var is_mag := (rty == "rare" or rty == "epic" or rty == "legendary" or bool(sp.get("is_prism", false)) or str(sp.get("kind", "")) == "tag_hazard")
			if is_mag and dist < 0.56 and dist > 0.03:
				b.sleeping = false
				b.apply_central_force(diff.normalized() * (14.2 * b.mass))
		elif claw_head_id == "vacuum":
			var is_light := (b.mass <= 1.05 or str(sp.get("kind", "")) == "junk")
			if is_light and dist < 0.60 and dist > 0.03:
				b.sleeping = false
				b.apply_central_force(diff.normalized() * (10.8 * b.mass))

func spawn_prism_capsule() -> void:
	var rb := RigidBody3D.new()
	rb.mass = 0.88
	rb.continuous_cd = not OS.has_feature("web")
	rb.linear_damp = 0.22
	rb.angular_damp = 0.45
	rb.collision_layer = 2
	rb.collision_mask = 1 | 2 | 4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.72
	pm.bounce = 0.25
	rb.physics_material_override = pm
	rb.position = Vector3(randf_range(-0.45, 0.25), 2.45, randf_range(-0.35, 0.35))
	var spec := {"kind": "prism", "shape_type": "capsule", "rarity": "legendary", "is_prism": true, "mass": 0.88, "friction": 0.72}
	rb.set_meta("spec", spec)
	rb.set_meta("mat_kind", "capsule")

	var col := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.24
	col.shape = sh
	rb.add_child(col)

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24; sm.height = 0.48; sm.radial_segments = 12; sm.rings = 8
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#c4623e")
	mat.emission_enabled = true
	mat.emission = Color("#c4623e")
	mat.emission_energy_multiplier = 0.35
	mat.roughness = 0.95
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mi.material_override = mat
	rb.add_child(mi)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22; tm.outer_radius = 0.27; tm.rings = 14; tm.ring_segments = 6
	ring.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("#d9a441")
	rmat.metallic = 1.0
	rmat.roughness = 0.3
	ring.material_override = rmat
	rb.add_child(ring)

	boxes_root.add_child(rb)
	prize_boxes.append(rb)

func _step_cradle_grip(delta: float) -> void:
	if claw_hub == null:
		return
	var active_grip := (claw_state == "closing" or claw_state == "ascending" or claw_state == "to_chute")
	var want_hook_col := has_l_hook and (claw_state == "ascending" or claw_state == "to_chute")
	for hc: CollisionShape3D in hook_cols:
		if is_instance_valid(hc) and hc.disabled == want_hook_col:
			hc.disabled = not want_hook_col
	if not active_grip:
		if not _grip_latched_ids.is_empty():
			_grip_latched_ids.clear()
		return
	# True physical pocket center: measured Y=-0.44m below hub (between lower arm Y=-0.486m and tips Y=-0.628m)
	var pocket_center := claw_hub.global_position + Vector3(0.0, -0.44, 0.0)
	var hub_cols := claw_hub.get_colliding_bodies()
	for b: RigidBody3D in prize_boxes:
		if not is_instance_valid(b) or not b.has_meta("spec"):
			continue
		var rid := b.get_instance_id()
		var rel_p := b.global_position - claw_hub.global_position
		var xz_dist := Vector2(rel_p.x, rel_p.z).length()
		var in_pocket := (xz_dist <= 0.22 and rel_p.y <= -0.22 and rel_p.y >= -0.66)
		var contacts := 0
		for pr: RigidBody3D in prongs:
			if is_instance_valid(pr) and pr.get_colliding_bodies().has(b):
				contacts += 1
		if hub_cols.has(b):
			contacts += 1
		# Strict physical gate: NEVER magnet-pull prizes outside the prongs or with <2 real prong contacts!
		if not in_pocket or contacts < 2:
			_grip_latched_ids.erase(rid)
			continue
		_grip_latched_ids[rid] = float(contacts)
		# Gentle relative-velocity friction damping only (eliminates Jolt 60Hz micro-jitter without pulling through prongs!)
		var rel_v := b.linear_velocity - claw_hub.linear_velocity
		var damp_k := 4.8 if has_rubber else 3.2
		if fever_claw_active:
			damp_k = 7.5
		elif _vr2_switched and not has_vr2_hold:
			damp_k = 1.6
		var damp_f := -rel_v * (damp_k * clampf(b.mass, 0.65, 1.50))
		# Tiny centering friction bias only when all 3 prongs firmly cradle the sphere
		if contacts >= 3 and (claw_state == "ascending" or claw_state == "to_chute"):
			var to_p := pocket_center - b.global_position
			damp_f += Vector3(to_p.x, 0.0, to_p.z) * (3.2 * b.mass)
		b.sleeping = false
		b.apply_central_force(damp_f)
		b.angular_velocity *= maxf(0.0, 1.0 - (4.5 if contacts >= 3 else 2.0) * delta)
func _check_carrying_prize() -> bool:
	if claw_hub == null:
		return false
	var grip_center := claw_hub.global_position + Vector3(0.0, -0.38, 0.0)
	for b: RigidBody3D in prize_boxes:
		if is_instance_valid(b) and b.global_position.distance_to(grip_center) < 0.56:
			return true
	return false
