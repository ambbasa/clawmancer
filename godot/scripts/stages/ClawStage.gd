class_name ClawStage
extends StageBase

## Clawmancer 2.0 — 100% Authentic Real-World Arcade Claw Machine
## Features:
## - Exact measured cabinet (2.45 x 2.20 x 3.35m) with pedestal, illuminated marquee, 4 glowing LED tubes,
##   retro striped backwall, transparent acrylic chute partition + IR break-beam sensor, and interactive console
## - Dual-axis chrome X/Z crane rails, wheeled trolley with inertia, swinging RigidBody3D claw hub pendulum,
##   and real HingeJoint3D 3-prong (or 4-prong) chrome pincers with rubber grip thimbles
## - Real arcade 2-stage drop ("Press DROP again mid-descent to clamp immediately!"),
##   VR1 Bite -> VR2 Hold solenoid tension drama, and Jolt raycast surface shadow/reticle depth-aiming
## - Batched MultiMesh gachapon capsules (colored lower cup + equatorial snap ring + clear dome = 3 draw calls)

enum ClawState { IDLE, DESCEND, CLOSE, LIFT, TO_CHUTE, RELEASE }

const BIN_W := 2.45
const BIN_D := 2.20
const BIN_H := 2.82
const CEILING_Y := BIN_H - 0.14
const MIN_CABLE_LEN := 0.28
const MAX_CABLE_LEN := 2.13
const CHUTE_POS := Vector3(-0.82, CEILING_Y, 0.70)
const CHUTE_MAX_X := -0.44
const CHUTE_MIN_Z := 0.34

var state: ClawState = ClawState.IDLE
var state_timer: float = 0.0
var _descend_elapsed: float = 0.0
var _slack_timer: float = 0.0
var _vr2_switched: bool = false
var _ceiling_thud_played: bool = false
var _carrying_prize: bool = false

var trolley_pos := Vector3(0.22, CEILING_Y, -0.08)
var trolley_vel := Vector3.ZERO
var cable_len: float = MIN_CABLE_LEN
var input_move := Vector2.ZERO
var _captured_this_turn: bool = false

# Arcade cabinet & crane visual nodes
var _gantry_bar: MeshInstance3D
var _trolley_box: Node3D
var _power_cord_mm: MultiMeshInstance3D
var _interior_light: OmniLight3D
var _console_led_lbl: Label3D
var _push_flap_pivot: Node3D
var _push_flap_t: float = 0.0
var _mod_magnet_ring: MeshInstance3D
var _mod_torque_collar: MeshInstance3D
var _cable_mesh: MeshInstance3D
var _laser_beam: MeshInstance3D
var _reticle_ring: MeshInstance3D
var _drop_shadow_disc: MeshInstance3D
var _clamp_ring: MeshInstance3D
var _clamp_ring_t: float = 0.0
var _console_stick: Node3D
var _console_btn: MeshInstance3D
var _console_btn_mat: StandardMaterial3D
var _chute_led_mat: StandardMaterial3D
var _corner_led_mat: StandardMaterial3D
var _ir_beam_mat: StandardMaterial3D
var _chute_flash_t: float = 0.0
var _motor_sfx_cd: float = 0.0
var _glass_pane: MeshInstance3D

# Dynamic Jolt 3D claw assembly
var claw_hub: RigidBody3D
var prongs: Array[RigidBody3D] = []
var hinges: Array[HingeJoint3D] = []
var tip_meshes: Array[MeshInstance3D] = []
var _stock_tip_mat: StandardMaterial3D
var _rubber_tip_mat: StandardMaterial3D
var _prong_phys_mat: PhysicsMaterial

# MultiMesh batching for capsules (bottom cup + equatorial seam + clear dome = 3 draw calls total)
var _cap_bottom_mm: MultiMeshInstance3D
var _cap_seam_mm: MultiMeshInstance3D
var _cap_top_mm: MultiMeshInstance3D
var _cap_container: Node3D
var _capsules: Array[Dictionary] = []
var _lod_cache: Dictionary = {}


func _ready() -> void:
	_build_cabinet()
	_build_gantry_and_console()
	_build_claw_assembly(3)
	_build_capsule_multimeshes()
	_respawn_bin_capsules()
	EventBus.mods_changed.connect(_sync_claw_mods)
	EventBus.profile_changed.connect(apply_profile)
	apply_profile(ProfileManager.profile)
	_sync_claw_mods()


func _build_cabinet() -> void:
	var floor_mat := _make_mat(Color("#ffffff"), 0.36, 0.02)
	var cream_alb: Texture2D = load("res://assets/textures/d1_cream_enamel_tile.jpg")
	var cream_nrm: Texture2D = load("res://assets/textures/d1_cream_enamel_tile_normal.jpg")
	if cream_alb != null:
		floor_mat.albedo_texture = cream_alb
		floor_mat.uv1_triplanar = true
		floor_mat.uv1_world_triplanar = true
		floor_mat.uv1_scale = Vector3(1.0, 1.0, 1.0)
	if cream_nrm != null:
		floor_mat.normal_enabled = true
		floor_mat.normal_texture = cream_nrm
		floor_mat.normal_scale = 0.7
	var chute_mat := _make_mat(Color("#1a1412"), 0.78, 0.0)

	# Exact 4-view blueprint cabinet (950x900x1920mm proportions -> ClawStage 1:1 physics space)
	_mount_stage_glb("res://assets/stage_modular/claw_cabinet_blueprint.glb", Vector3.ZERO, Vector3.ONE)
	# Overhead white interior ceiling LED tubes
	var ceil_led := _make_emissive_mat(Color("#fffcf5"), Color("#fff7e0"), 1.8)
	_add_visual_box(self, Vector3(0.0, BIN_H - 0.05, -0.55), Vector3(BIN_W - 0.30, 0.04, 0.06), ceil_led)
	_add_visual_box(self, Vector3(0.0, BIN_H - 0.05, 0.55), Vector3(BIN_W - 0.30, 0.04, 0.06), ceil_led)

	# 4 vertical glowing arcade LED light columns in inner corners (flash gold on capture!)
	_corner_led_mat = _make_emissive_mat(Color("#ffe9b0"), Color("#ffbe55"), 1.45)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0]:
			_add_visual_box(self, Vector3(sx * (BIN_W * 0.5 - 0.07), BIN_H * 0.5, sz * (BIN_D * 0.5 - 0.07)), Vector3(0.036, BIN_H - 0.20, 0.036), _corner_led_mat)

	# Static collision body (Layer 1: Cabinet_Walls)
	var wall_body := StaticBody3D.new()
	wall_body.name = "CabinetWalls"
	wall_body.collision_layer = 1
	wall_body.collision_mask = 2 | 4
	var wall_pm := PhysicsMaterial.new()
	wall_pm.friction = 0.44
	wall_pm.bounce = 0.12
	wall_body.physics_material_override = wall_pm
	add_child(wall_body)

	# Main bin floor (leaving front-left chute opening at X < -0.44, Z > 0.34)
	_add_static_box(wall_body, Vector3(0.39, 0.06, 0.0), Vector3(1.68, 0.12, BIN_D), floor_mat)
	_add_static_box(wall_body, Vector3(-0.84, 0.06, -0.38), Vector3(0.80, 0.12, 1.44), floor_mat)

	# 45° beveled anti-corner-trap floor fillets (real arcade edge ramps)
	_add_static_box(wall_body, Vector3(-BIN_W * 0.5 + 0.05, 0.13, -0.38), Vector3(0.14, 0.14, 1.44), null, Vector3(0.0, 0.0, deg_to_rad(45.0)))
	_add_static_box(wall_body, Vector3(0.0, 0.13, -BIN_D * 0.5 + 0.05), Vector3(BIN_W - 0.10, 0.14, 0.14), null, Vector3(deg_to_rad(-45.0), 0.0, 0.0))
	_add_static_box(wall_body, Vector3(BIN_W * 0.5 - 0.05, 0.13, 0.0), Vector3(0.14, 0.14, BIN_D - 0.10), null, Vector3(0.0, 0.0, deg_to_rad(-45.0)))
	_add_static_box(wall_body, Vector3(0.38, 0.13, BIN_D * 0.5 - 0.05), Vector3(1.64, 0.14, 0.14), null, Vector3(deg_to_rad(45.0), 0.0, 0.0))

	# Transparent acrylic chute partition (like real UFO catchers — see capsules tipping over the lip!)
	var acrylic_mat := StandardMaterial3D.new()
	acrylic_mat.albedo_color = Color(0.85, 0.96, 1.0, 0.32)
	acrylic_mat.roughness = 0.08
	acrylic_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_static_box(wall_body, Vector3(CHUTE_MAX_X, 0.36, 0.72), Vector3(0.045, 0.52, 0.76), acrylic_mat)
	_add_static_box(wall_body, Vector3(-0.84, 0.36, CHUTE_MIN_Z), Vector3(0.80, 0.52, 0.045), acrylic_mat)

	# Thick invisible containment walls (prevents CCD tunneling)
	_add_static_box(wall_body, Vector3(-BIN_W * 0.5 - 0.18, BIN_H * 0.5, 0.0), Vector3(0.36, BIN_H + 0.6, BIN_D + 0.4), null)
	_add_static_box(wall_body, Vector3(BIN_W * 0.5 + 0.18, BIN_H * 0.5, 0.0), Vector3(0.36, BIN_H + 0.6, BIN_D + 0.4), null)
	_add_static_box(wall_body, Vector3(0.0, BIN_H * 0.5, -BIN_D * 0.5 - 0.18), Vector3(BIN_W + 0.4, BIN_H + 0.6, 0.36), null)
	_add_static_box(wall_body, Vector3(0.0, BIN_H * 0.5, BIN_D * 0.5 + 0.18), Vector3(BIN_W + 0.4, BIN_H + 0.6, 0.36), null)

	# Chute catch floor below drop opening (backwall, PUSH door, coin door, and console deck are built into claw_cabinet_blueprint.glb)
	_add_visual_box(self, Vector3(-0.84, -0.26, 0.72), Vector3(0.76, 0.06, 0.74), chute_mat)

	# Glowing chute rim LED strip + red IR optical drop-sensor beam across chute opening
	_chute_led_mat = _make_emissive_mat(Color("#ff4d4d"), Color("#ff3b3b"), 1.55)
	_add_visual_box(self, Vector3(CHUTE_MAX_X, 0.63, 0.72), Vector3(0.055, 0.032, 0.78), _chute_led_mat)
	_add_visual_box(self, Vector3(-0.84, 0.63, CHUTE_MIN_Z), Vector3(0.82, 0.032, 0.055), _chute_led_mat)

	_ir_beam_mat = _make_emissive_mat(Color(1.0, 0.25, 0.25, 0.65), Color("#ff3b3b"), 2.0)
	_ir_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_visual_box(self, Vector3(-0.84, 0.22, 0.72), Vector3(0.74, 0.016, 0.016), _ir_beam_mat)

	# Full-width frameless panoramic front glass (통유리) spanning edge-to-edge with zero front pillars!
	_glass_pane = MeshInstance3D.new()
	_glass_pane.name = "FrontGlass"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.84, 2.86)
	_glass_pane.mesh = qm
	_glass_pane.position = Vector3(0.0, 1.40, 1.335)
	_glass_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass_pane)


func _build_gantry_and_console() -> void:
	var rail_mat := _make_mat(Color("#dce4f0"), 0.22, 0.85)
	var gold_mat := _make_mat(Color("#f5b82e"), 0.22, 0.70)
	var red_mat := _make_mat(Color("#e63946"), 0.20, 0.08)

	# Dual fixed Z side rails at ceiling + moving X gantry bridge + wheeled trolley
	for sx in [-1.0, 1.0]:
		_add_visual_box(self, Vector3(sx * (BIN_W * 0.5 - 0.10), CEILING_Y + 0.12, 0.0), Vector3(0.055, 0.055, BIN_D - 0.14), rail_mat)

	_gantry_bar = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(BIN_W - 0.14, 0.065, 0.08)
	_gantry_bar.mesh = gm
	_gantry_bar.material_override = rail_mat
	_gantry_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gantry_bar)

	_trolley_box = Node3D.new()
	_trolley_box.name = "BrassTrolley"
	add_child(_trolley_box)
	var trolley_scn: PackedScene = load("res://assets/stage_modular/claw_trolley_brass.glb")
	if trolley_scn != null:
		var ti := trolley_scn.instantiate()
		for ch in ti.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trolley_box.add_child(ti)
	else:
		_add_visual_box(_trolley_box, Vector3.ZERO, Vector3(0.32, 0.20, 0.26), gold_mat)

	# Live U-shaped drooping power cord from upper-left cabinet corner to trolley (1 draw call MultiMesh!)
	_power_cord_mm = MultiMeshInstance3D.new()
	_power_cord_mm.name = "PowerCordMultiMesh"
	_power_cord_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cord_mesh := CylinderMesh.new()
	cord_mesh.top_radius = 0.014; cord_mesh.bottom_radius = 0.014; cord_mesh.height = 1.0; cord_mesh.radial_segments = 6
	cord_mesh.material = _make_mat(Color("#5a606c"), 0.55, 0.25)
	var cord_mm := MultiMesh.new()
	cord_mm.transform_format = MultiMesh.TRANSFORM_3D
	cord_mm.mesh = cord_mesh
	cord_mm.instance_count = 10
	_power_cord_mm.multimesh = cord_mm
	add_child(_power_cord_mm)

	# Warm showcase ceiling OmniLight (enabled on Steam Forward+, disabled on Web)
	_interior_light = OmniLight3D.new()
	_interior_light.position = Vector3(0.0, BIN_H - 0.35, 0.15)
	_interior_light.light_color = Color("#ffe7ba")
	_interior_light.light_energy = 1.25
	_interior_light.omni_range = 5.2
	_interior_light.shadow_enabled = false
	add_child(_interior_light)

	# Steel cable rod dynamically spanning trolley -> claw_hub
	_cable_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.014; cm.bottom_radius = 0.014; cm.height = 1.0; cm.radial_segments = 8
	_cable_mesh.mesh = cm
	_cable_mesh.material_override = rail_mat
	_cable_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cable_mesh)

	# Raycast-projected soft drop shadow disc on the exact capsule surface below claw!
	_drop_shadow_disc = MeshInstance3D.new()
	var sm_disc := CylinderMesh.new()
	sm_disc.top_radius = 0.22; sm_disc.bottom_radius = 0.22; sm_disc.height = 0.008; sm_disc.radial_segments = 16
	_drop_shadow_disc.mesh = sm_disc
	var shad_mat := StandardMaterial3D.new()
	shad_mat.albedo_color = Color(0.05, 0.03, 0.02, 0.36)
	shad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drop_shadow_disc.material_override = shad_mat
	_drop_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drop_shadow_disc)

	# Precision laser beam + spinning aiming reticle (projected onto raycast hit surface!)
	var laser_mat := StandardMaterial3D.new()
	laser_mat.albedo_color = Color(0.28, 0.90, 1.0, 0.38)
	laser_mat.emission_enabled = true
	laser_mat.emission = Color("#38bdf8")
	laser_mat.emission_energy_multiplier = 1.8
	laser_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_laser_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.009; bm.bottom_radius = 0.009; bm.height = 1.0; bm.radial_segments = 8
	_laser_beam.mesh = bm
	_laser_beam.material_override = laser_mat
	_laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_laser_beam)

	_reticle_ring = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.15; rm.outer_radius = 0.195; rm.rings = 18; rm.ring_segments = 6
	_reticle_ring.mesh = rm
	_reticle_ring.material_override = laser_mat
	_reticle_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_reticle_ring)

	# Solenoid VR1 Clamp Impact Ring VFX (bursts outward when claw bites!)
	_clamp_ring = MeshInstance3D.new()
	var crm := TorusMesh.new()
	crm.inner_radius = 0.14; crm.outer_radius = 0.19; crm.rings = 16; crm.ring_segments = 6
	_clamp_ring.mesh = crm
	_clamp_ring.material_override = _make_emissive_mat(Color("#fde047"), Color("#facc15"), 2.4)
	_clamp_ring.visible = false
	_clamp_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_clamp_ring)

	# Interactive front arcade ball-top joystick & glowing amber DROP button seated on blueprint control deck
	_console_stick = Node3D.new()
	_console_stick.position = Vector3(-0.425, -0.172, 1.582)
	add_child(_console_stick)
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.018; sm.bottom_radius = 0.018; sm.height = 0.20; sm.radial_segments = 10
	shaft.mesh = sm
	shaft.position.y = 0.10
	shaft.material_override = rail_mat
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_console_stick.add_child(shaft)
	var ball := MeshInstance3D.new()
	var sball := SphereMesh.new()
	sball.radius = 0.068; sball.height = 0.136; sball.radial_segments = 14; sball.rings = 8
	ball.mesh = sball
	ball.position.y = 0.22
	ball.material_override = red_mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_console_stick.add_child(ball)

	_console_btn = MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.095; bcm.bottom_radius = 0.105; bcm.height = 0.065; bcm.radial_segments = 16
	_console_btn.mesh = bcm
	_console_btn_mat = _make_emissive_mat(Color("#ffd154"), Color("#f59e0b"), 1.55)
	_console_btn.material_override = _console_btn_mat
	_console_btn.position = Vector3(0.425, -0.142, 1.582)
	_console_btn.rotation.x = deg_to_rad(28.0)
	_console_btn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_console_btn)

	# Live 7-segment credit/grabs counter seated right over the console display window
	var led_bg := MeshInstance3D.new()
	var led_bm := BoxMesh.new()
	led_bm.size = Vector3(0.40, 0.175, 0.016)
	led_bg.mesh = led_bm
	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = Color("#08070a")
	led_mat.roughness = 0.16
	led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	led_bg.material_override = led_mat
	led_bg.position = Vector3(0.0, -0.150, 1.589)
	led_bg.rotation_degrees = Vector3(-62.5, 0.0, 0.0)
	add_child(led_bg)

	_console_led_lbl = Label3D.new()
	_console_led_lbl.text = "%02d" % RunState.grabs_left
	_console_led_lbl.font_size = 64
	_console_led_lbl.pixel_size = 0.0023
	_console_led_lbl.modulate = Color("#ff3b2a")
	_console_led_lbl.outline_size = 8
	_console_led_lbl.outline_modulate = Color("#5a0b07")
	_console_led_lbl.shaded = false
	_console_led_lbl.position = Vector3(0.0, -0.140, 1.597)
	_console_led_lbl.rotation_degrees = Vector3(-62.5, 0.0, 0.0)
	add_child(_console_led_lbl)

	# Hinged PUSH prize flap pivot (swings outward when a capsule drops through the IR chute!)
	_push_flap_pivot = Node3D.new()
	_push_flap_pivot.position = Vector3(-0.74, -0.94, 1.295)
	add_child(_push_flap_pivot)
	var flap_mi := MeshInstance3D.new()
	var flap_bm := BoxMesh.new()
	flap_bm.size = Vector3(0.82, 0.70, 0.025)
	flap_mi.mesh = flap_bm
	flap_mi.position = Vector3(0.0, -0.35, 0.0)
	var flap_mat := StandardMaterial3D.new()
	flap_mat.albedo_color = Color(0.18, 0.20, 0.24, 0.35)
	flap_mat.roughness = 0.16
	flap_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flap_mi.material_override = flap_mat
	flap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_push_flap_pivot.add_child(flap_mi)


func _build_claw_assembly(prong_count: int) -> void:
	for h in hinges:
		if is_instance_valid(h):
			h.queue_free()
	hinges.clear()
	for pr in prongs:
		if is_instance_valid(pr):
			unregister_body(pr)
			pr.queue_free()
	prongs.clear()
	tip_meshes.clear()
	if is_instance_valid(claw_hub):
		unregister_body(claw_hub)
		claw_hub.queue_free()

	claw_hub = RigidBody3D.new()
	claw_hub.name = "ClawHub"
	claw_hub.mass = 1.8
	claw_hub.continuous_cd = true
	claw_hub.can_sleep = false
	claw_hub.linear_damp = 0.35
	claw_hub.angular_damp = 5.5
	claw_hub.axis_lock_angular_y = true
	claw_hub.contact_monitor = true
	claw_hub.max_contacts_reported = 4
	claw_hub.collision_layer = 4
	claw_hub.collision_mask = 1 | 2
	claw_hub.position = trolley_pos - Vector3(0.0, cable_len + 0.12, 0.0)

	var hub_col := CollisionShape3D.new()
	var hub_sh := CylinderShape3D.new()
	hub_sh.radius = 0.125; hub_sh.height = 0.16
	hub_col.shape = hub_sh
	claw_hub.add_child(hub_col)

	var chrome_mat := _make_mat(Color("#eef4ff"), 0.18, 0.94)
	var red_cap_mat := _make_mat(Color("#e63946"), 0.16, 0.08)
	_stock_tip_mat = _make_mat(Color("#1e2026"), 0.72, 0.05)
	_rubber_tip_mat = _make_mat(Color("#ff4757"), 0.32, 0.04)

	var hub_mi := MeshInstance3D.new()
	var hub_m := CylinderMesh.new()
	hub_m.top_radius = 0.12; hub_m.bottom_radius = 0.145; hub_m.height = 0.16; hub_m.radial_segments = 16
	hub_mi.mesh = hub_m
	hub_mi.material_override = chrome_mat
	hub_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	claw_hub.add_child(hub_mi)

	var brass_hub_mat := _make_mat(Color("#c89d4c"), 0.30, 0.84)
	var spring_mat := _make_mat(Color("#252830"), 0.45, 0.60)
	hub_mi.material_override = brass_hub_mat
	var cap_mi := MeshInstance3D.new()
	var cap_m := CylinderMesh.new()
	cap_m.top_radius = 0.095; cap_m.bottom_radius = 0.115; cap_m.height = 0.14; cap_m.radial_segments = 14
	cap_mi.mesh = cap_m
	cap_mi.position = Vector3(0.0, 0.08, 0.0)
	cap_mi.material_override = brass_hub_mat
	cap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	claw_hub.add_child(cap_mi)
	# Helical coil spring sleeve right above brass solenoid hub
	var spr_mi := MeshInstance3D.new()
	var spr_m := CylinderMesh.new()
	spr_m.top_radius = 0.042; spr_m.bottom_radius = 0.042; spr_m.height = 0.24; spr_m.radial_segments = 10
	spr_mi.mesh = spr_m
	spr_mi.position = Vector3(0.0, 0.25, 0.0)
	spr_mi.material_override = spring_mat
	spr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	claw_hub.add_child(spr_mi)
	# 3D Claw Mod: Magnet Coil glowing cyan electromagnetic ring
	_mod_magnet_ring = MeshInstance3D.new()
	var mrm := TorusMesh.new()
	mrm.inner_radius = 0.125; mrm.outer_radius = 0.165; mrm.rings = 16; mrm.ring_segments = 6
	_mod_magnet_ring.mesh = mrm
	_mod_magnet_ring.position = Vector3(0.0, -0.02, 0.0)
	_mod_magnet_ring.material_override = _make_emissive_mat(Color("#7dd3fc"), Color("#38bdf8"), 2.2)
	_mod_magnet_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mod_magnet_ring.visible = RunState.get_mod_level("magnet_coil") >= 1
	claw_hub.add_child(_mod_magnet_ring)
	# 3D Claw Mod: Heavy Torque / Power Grip reinforced brass collar
	_mod_torque_collar = MeshInstance3D.new()
	var tcm := CylinderMesh.new()
	tcm.top_radius = 0.145; tcm.bottom_radius = 0.145; tcm.height = 0.07; tcm.radial_segments = 14
	_mod_torque_collar.mesh = tcm
	_mod_torque_collar.position = Vector3(0.0, 0.15, 0.0)
	_mod_torque_collar.material_override = _make_emissive_mat(Color("#e8be66"), Color("#d97706"), 0.55)
	_mod_torque_collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mod_torque_collar.visible = RunState.get_mod_level("power_grip") >= 1
	claw_hub.add_child(_mod_torque_collar)

	add_child(claw_hub)
	register_body(claw_hub)

	_prong_phys_mat = PhysicsMaterial.new()
	_prong_phys_mat.friction = 0.95
	_prong_phys_mat.rough = true
	_prong_phys_mat.bounce = 0.03

	var upper_cm := CylinderMesh.new()
	upper_cm.top_radius = 0.028; upper_cm.bottom_radius = 0.032; upper_cm.height = 0.36; upper_cm.radial_segments = 12
	var elbow_sm := SphereMesh.new()
	elbow_sm.radius = 0.036; elbow_sm.height = 0.072; elbow_sm.radial_segments = 10; elbow_sm.rings = 6
	var lower_cm := CylinderMesh.new()
	lower_cm.top_radius = 0.028; lower_cm.bottom_radius = 0.022; lower_cm.height = 0.30; lower_cm.radial_segments = 12
	var tip_sm := SphereMesh.new()
	tip_sm.radius = 0.042; tip_sm.height = 0.084; tip_sm.radial_segments = 10; tip_sm.rings = 6

	var hub_pos := claw_hub.position
	for i in range(prong_count):
		var yaw := (float(i) / float(prong_count)) * TAU + 0.3
		var radial := Vector3(cos(yaw), 0.0, sin(yaw))

		var prong := RigidBody3D.new()
		prong.name = "Prong_%d" % i
		prong.mass = 0.26
		prong.continuous_cd = true
		prong.can_sleep = false
		prong.linear_damp = 0.45
		prong.angular_damp = 1.4
		prong.contact_monitor = true
		prong.max_contacts_reported = 4
		prong.collision_layer = 4
		prong.collision_mask = 1 | 2
		prong.physics_material_override = _prong_phys_mat
		prong.position = hub_pos + radial * 0.13 + Vector3(0.0, -0.06, 0.0)
		prong.rotation = Vector3(0.0, -yaw, deg_to_rad(24.0))

		var upper_col := CollisionShape3D.new()
		var upper_sh := BoxShape3D.new()
		upper_sh.size = Vector3(0.052, 0.36, 0.058)
		upper_col.shape = upper_sh
		upper_col.position = Vector3(0.125, -0.15, 0.0)
		upper_col.rotation.z = deg_to_rad(38.0)
		prong.add_child(upper_col)

		var lower_col := CollisionShape3D.new()
		var lower_sh := BoxShape3D.new()
		lower_sh.size = Vector3(0.048, 0.30, 0.052)
		lower_col.shape = lower_sh
		lower_col.position = Vector3(0.165, -0.41, 0.0)
		lower_col.rotation.z = deg_to_rad(-28.0)
		prong.add_child(lower_col)

		var arch_scn: PackedScene = load("res://assets/stage_modular/claw_prong_arch.glb")
		if arch_scn != null:
			var arch_inst := arch_scn.instantiate()
			for ch in arch_inst.find_children("*", "GeometryInstance3D", true, false):
				ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			prong.add_child(arch_inst)
		else:
			var upper_mi := MeshInstance3D.new()
			upper_mi.mesh = upper_cm; upper_mi.material_override = chrome_mat; upper_mi.transform = upper_col.transform
			prong.add_child(upper_mi)

		var tip_col := CollisionShape3D.new()
		var tip_sh := SphereShape3D.new()
		tip_sh.radius = 0.042
		tip_col.shape = tip_sh
		tip_col.position = Vector3(0.10, -0.56, 0.0)
		prong.add_child(tip_col)

		var tip_mi := MeshInstance3D.new()
		tip_mi.mesh = tip_sm; tip_mi.position = tip_col.position; tip_mi.material_override = _stock_tip_mat
		tip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prong.add_child(tip_mi)
		tip_meshes.append(tip_mi)

		add_child(prong)
		register_body(prong)
		prongs.append(prong)

		var hinge := HingeJoint3D.new()
		hinge.position = prong.position
		hinge.rotation = Vector3(0.0, -yaw, 0.0)
		hinge.node_a = claw_hub.get_path()
		hinge.node_b = prong.get_path()
		hinge.exclude_nodes_from_collision = true
		hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(6.0))
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(34.0))
		hinge.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, -2.4)
		hinge.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, 1.4)
		add_child(hinge)
		hinges.append(hinge)


func _build_capsule_multimeshes() -> void:
	_cap_container = Node3D.new()
	_cap_container.name = "Capsules"
	add_child(_cap_container)

	_cap_bottom_mm = MultiMeshInstance3D.new()
	_cap_bottom_mm.name = "CapsuleBottomMultiMesh"
	_cap_bottom_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cap_bottom_mm)

	_cap_seam_mm = MultiMeshInstance3D.new()
	_cap_seam_mm.name = "CapsuleSeamMultiMesh"
	_cap_seam_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cap_seam_mm)

	_cap_top_mm = MultiMeshInstance3D.new()
	_cap_top_mm.name = "CapsuleTopMultiMesh"
	_cap_top_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cap_top_mm)

	var prof := ProfileManager.profile
	var rad_seg := prof.capsule_radial_segments if prof != null else 14
	var rings := prof.capsule_rings if prof != null else 7
	var max_n := prof.max_capsules if prof != null else 24

	var bot_mesh := SphereMesh.new()
	bot_mesh.radius = 1.0; bot_mesh.height = 1.0; bot_mesh.is_hemisphere = true
	bot_mesh.radial_segments = rad_seg; bot_mesh.rings = rings
	var bot_mat := StandardMaterial3D.new()
	bot_mat.vertex_color_use_as_albedo = true
	bot_mat.roughness = 0.22
	bot_mesh.material = bot_mat

	var mm_bot := MultiMesh.new()
	mm_bot.transform_format = MultiMesh.TRANSFORM_3D
	mm_bot.use_colors = true
	mm_bot.mesh = bot_mesh
	mm_bot.instance_count = max_n
	_cap_bottom_mm.multimesh = mm_bot

	var seam_mesh := TorusMesh.new()
	seam_mesh.inner_radius = 0.94; seam_mesh.outer_radius = 1.04
	seam_mesh.rings = rad_seg; seam_mesh.ring_segments = 6
	var seam_mat := StandardMaterial3D.new()
	seam_mat.albedo_color = Color("#fff8ec")
	seam_mat.roughness = 0.16
	seam_mesh.material = seam_mat

	var mm_seam := MultiMesh.new()
	mm_seam.transform_format = MultiMesh.TRANSFORM_3D
	mm_seam.mesh = seam_mesh
	mm_seam.instance_count = max_n
	_cap_seam_mm.multimesh = mm_seam

	var top_mesh := SphereMesh.new()
	top_mesh.radius = 1.01; top_mesh.height = 1.01; top_mesh.is_hemisphere = true
	top_mesh.radial_segments = rad_seg; top_mesh.rings = rings
	var top_mat := StandardMaterial3D.new()
	top_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.24)
	top_mat.roughness = 0.05
	top_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	top_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	top_mesh.material = top_mat

	var mm_top := MultiMesh.new()
	mm_top.transform_format = MultiMesh.TRANSFORM_3D
	mm_top.mesh = top_mesh
	mm_top.instance_count = max_n
	_cap_top_mm.multimesh = mm_top


func _respawn_bin_capsules() -> void:
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if is_instance_valid(rb):
			unregister_body(rb)
			rb.queue_free()
	_capsules.clear()

	var prof := ProfileManager.profile
	var total := prof.max_capsules if prof != null else 18
	var hero_ids := GameCatalog.get_hero_ids()
	var phys_keys := ["sphere_common", "sphere_common", "box_rare", "tumbler_eccentric", "metal_epic"]
	var cap_palette := [
		Color("#a78bfa"), Color("#34d399"), Color("#38bdf8"),
		Color("#fb7185"), Color("#facc15"), Color("#fb923c"),
	]

	for i in range(total):
		var hid: String = hero_ids[i % hero_ids.size()]
		var pkey: String = phys_keys[i % phys_keys.size()]
		var pdef: Dictionary = GameCatalog.CAPSULE_PHYSICS[pkey]
		var udef: Dictionary = GameCatalog.UNITS[hid]

		var cap_r := 0.185
		if pkey == "box_rare":
			cap_r = 0.195
		elif pkey == "metal_epic" or pkey == "tumbler_eccentric":
			cap_r = 0.205

		var rb := RigidBody3D.new()
		rb.name = "Cap_%d" % i
		rb.collision_layer = 2
		rb.collision_mask = 1 | 2 | 4
		rb.mass = float(pdef["mass"])
		rb.linear_damp = 0.26
		rb.angular_damp = 0.42
		rb.continuous_cd = true
		rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		rb.center_of_mass = Vector3(0.0, -cap_r * 0.24, 0.0) + (pdef["com_offset"] as Vector3) * 0.5

		var pm := PhysicsMaterial.new()
		pm.friction = float(pdef["friction"])
		pm.bounce = float(pdef["bounce"])
		rb.physics_material_override = pm

		var cs := CollisionShape3D.new()
		var ss := SphereShape3D.new()
		ss.radius = cap_r
		cs.shape = ss
		rb.add_child(cs)

		var col := i % 5
		var row := (i / 5) % 4
		var layer := i / 20
		var sx := -0.82 + float(col) * 0.42 + randf_range(-0.04, 0.04)
		var sz := -0.78 + float(row) * 0.45 + randf_range(-0.04, 0.04)
		if sx < CHUTE_MAX_X + 0.20 and sz > CHUTE_MIN_Z - 0.20:
			sx = 0.72 + randf_range(-0.12, 0.12)
		rb.position = Vector3(sx, 0.24 + float(layer) * 0.36 + randf_range(0.0, 0.06), sz)
		_cap_container.add_child(rb)
		register_body(rb)

		var lod_node := _spawn_lod_figurine(String(udef["lod_glb"]))
		if lod_node != null:
			lod_node.scale = Vector3.ONE * (cap_r * 1.18)
			lod_node.position = Vector3(0.0, -cap_r * 0.46, 0.0)
			rb.add_child(lod_node)

		var cup_col: Color = Color("#fbbf24") if pkey == "metal_epic" else cap_palette[i % cap_palette.size()]
		_capsules.append({
			"rb": rb,
			"unit_id": hid,
			"phys_key": pkey,
			"radius": cap_r,
			"color": cup_col,
			"magnetic": bool(pdef["magnetic"]),
			"coins": int(pdef["coins"]),
		})


func _spawn_lod_figurine(path: String) -> Node3D:
	if not _lod_cache.has(path):
		_lod_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _lod_cache[path]
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst != null:
		_disable_shadows_and_apply_vcol(inst)
	return inst


func _disable_shadows_and_apply_vcol(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.44
		mi.material_override = m
	for c in node.get_children():
		_disable_shadows_and_apply_vcol(c)


func _sync_claw_mods() -> void:
	var want_prongs := 4 if RunState.get_mod_level("chaos_shockwave") >= 1 else 3
	if prongs.size() != want_prongs:
		_build_claw_assembly(want_prongs)
	var grip_lv := RunState.get_mod_level("power_grip")
	var rubber_lv := RunState.get_mod_level("rubber_tip")
	if _prong_phys_mat != null:
		_prong_phys_mat.friction = 0.95 + float(grip_lv) * 0.25 + float(rubber_lv) * 0.30
	for tm in tip_meshes:
		if is_instance_valid(tm):
			tm.material_override = _rubber_tip_mat if (grip_lv >= 1 or rubber_lv >= 1) else _stock_tip_mat
	if is_instance_valid(_mod_magnet_ring):
		_mod_magnet_ring.visible = RunState.get_mod_level("magnet_coil") >= 1
	if is_instance_valid(_mod_torque_collar):
		_mod_torque_collar.visible = grip_lv >= 1
	var wide := RunState.get_mod_level("chaos_shockwave") >= 2
	for h in hinges:
		if is_instance_valid(h):
			h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(-2.0 if wide else 6.0))
			h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(34.0))


func apply_profile(profile: RenderProfile) -> void:
	if profile == null or _glass_pane == null:
		return
	if _capsules.size() > profile.max_capsules:
		while _capsules.size() > profile.max_capsules:
			var entry: Dictionary = _capsules.pop_back()
			var rb: RigidBody3D = entry["rb"]
			if is_instance_valid(rb):
				unregister_body(rb)
				rb.queue_free()
	if profile.enable_custom_glass_shader and ResourceLoader.exists("res://scripts/shaders/glass_fresnel.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/shaders/glass_fresnel.gdshader")
		_glass_pane.material_override = sm
	else:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.96, 1.0, 0.08)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_glass_pane.material_override = m


## Real-world 2-stage arcade button:
## 1st press in IDLE -> start descending
## 2nd press in DESCEND (after 0.25s) -> instant mid-air STOP & CLAMP ("더블클릭 멈춤!")
func trigger_drop() -> void:
	if not stage_active:
		return
	var brake_delay := 0.10 if RunState.get_mod_level("drop_brake") >= 1 else 0.22
	if state == ClawState.DESCEND and _descend_elapsed >= brake_delay:
		_enter_close_state(true)
		return
	if state != ClawState.IDLE:
		return
	if RunState.grabs_left <= 0:
		EventBus.toast_requested.emit("이번 라운드 뽑기 완료! 배치/전투로 이동하세요.", Color("#f0c438"))
		return
	RunState.grabs_left -= 1
	_captured_this_turn = false
	_descend_elapsed = 0.0
	_slack_timer = 0.0
	_vr2_switched = false
	_ceiling_thud_played = false
	_carrying_prize = false
	state = ClawState.DESCEND
	state_timer = 0.0
	AudioManager.play_sfx("cable_drop", 1.0)
	EventBus.claw_drop_started.emit()


func _enter_close_state(manual_brake: bool) -> void:
	var dist := claw_hub.position.distance_to(trolley_pos)
	cable_len = clampf(dist + 0.02, MIN_CABLE_LEN, MAX_CABLE_LEN)
	_apply_chaos_shockwave()
	state = ClawState.CLOSE
	state_timer = 0.0
	# Solenoid VR1 bite feedback: loud CLACK + expanding gold clamp ring + micro camera punch!
	_clamp_ring_t = 0.38
	_clamp_ring.position = claw_hub.position + Vector3(0.0, -0.44, 0.0)
	_clamp_ring.visible = true
	AudioManager.play_sfx("clamp", 1.22 if manual_brake else 1.12)
	EventBus.camera_shake_requested.emit(0.18 if manual_brake else 0.12)
	if manual_brake:
		EventBus.toast_requested.emit("⚡ 정밀 멈춤 클램프!", Color("#38bdf8"))


func set_virtual_move(vec: Vector2) -> void:
	input_move = vec


func _set_hinge_motor(vel: float, impulse: float) -> void:
	for h in hinges:
		if is_instance_valid(h):
			h.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, vel)
			h.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, impulse)


func _physics_process(delta: float) -> void:
	if not stage_active:
		return
	_step_claw_state(delta)
	_apply_cable_pendulum(delta)
	_step_cradle_grip(delta)
	_check_chute_captures()


func _process(delta: float) -> void:
	if not visible:
		return
	_sync_gantry_and_aim(delta)
	_sync_capsule_multimeshes()


func _step_claw_state(delta: float) -> void:
	var move := input_move
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y += 1.0
	if move.length() > 1.0:
		move = move.normalized()

	# Animate arcade console joystick & illuminated button
	if _console_stick != null:
		_console_stick.rotation.z = lerpf(_console_stick.rotation.z, -move.x * 0.38, clampf(14.0 * delta, 0.0, 1.0))
		_console_stick.rotation.x = lerpf(_console_stick.rotation.x, move.y * 0.38, clampf(14.0 * delta, 0.0, 1.0))
	if _console_btn != null:
		var pressed := (state == ClawState.DESCEND or state == ClawState.CLOSE)
		_console_btn.position.y = lerpf(_console_btn.position.y, -0.168 if pressed else -0.142, clampf(16.0 * delta, 0.0, 1.0))
		_console_btn_mat.emission_energy_multiplier = 2.2 if state == ClawState.DESCEND else (1.3 if state == ClawState.IDLE else 0.4)

	var max_spd := 1.82 + float(RunState.get_mod_level("precision_laser")) * 0.25
	var grip_lv := RunState.get_mod_level("power_grip")
	var vr2_lv := RunState.get_mod_level("vr2_hold")
	var brake_lv := RunState.get_mod_level("drop_brake")
	var vr1_torque := 2.6 + float(grip_lv) * 0.95 + float(brake_lv) * 0.35
	# Authentic 2-stage arcade solenoid: VR2 hold torque boosted by vr2_hold or power_grip
	var vr2_ratio := minf(1.0, (0.78 if grip_lv == 0 else (0.90 if grip_lv == 1 else 1.0)) + float(vr2_lv) * 0.10)
	var vr2_torque := vr1_torque * vr2_ratio
	_motor_sfx_cd = maxf(0.0, _motor_sfx_cd - delta)
	state_timer += delta
	var prev_trolley := trolley_pos

	match state:
		ClawState.IDLE:
			# Real arcade gantry motor acceleration & crisp brake inertia
			var target_vel := Vector3(move.x * max_spd, 0.0, move.y * max_spd)
			trolley_vel = trolley_vel.lerp(target_vel, clampf(11.0 * delta, 0.0, 1.0))
			trolley_pos.x = clampf(trolley_pos.x + trolley_vel.x * delta, -BIN_W * 0.5 + 0.26, BIN_W * 0.5 - 0.26)
			trolley_pos.z = clampf(trolley_pos.z + trolley_vel.z * delta, -BIN_D * 0.5 + 0.26, BIN_D * 0.5 - 0.26)
			if move.length() > 0.15 and _motor_sfx_cd <= 0.0:
				AudioManager.play_sfx("motor_hum", randf_range(0.95, 1.05))
				_motor_sfx_cd = 0.14
			cable_len = lerpf(cable_len, MIN_CABLE_LEN, clampf(8.0 * delta, 0.0, 1.0))
			_set_hinge_motor(-2.6, 1.6)

		ClawState.DESCEND:
			trolley_vel = Vector3.ZERO
			_descend_elapsed += delta
			cable_len = minf(MAX_CABLE_LEN, cable_len + 1.92 * delta)
			_set_hinge_motor(-3.0, 1.8)
			_apply_magnet_pull(delta)
			var dist := claw_hub.position.distance_to(trolley_pos)
			if cable_len - dist > 0.16 and _descend_elapsed > 0.36:
				_slack_timer += delta
			else:
				_slack_timer = 0.0
			if cable_len >= MAX_CABLE_LEN - 0.02 or _slack_timer >= 0.15 or _descend_elapsed >= 1.75:
				_enter_close_state(false)

		ClawState.CLOSE:
			trolley_vel = Vector3.ZERO
			_set_hinge_motor(3.5, vr1_torque)
			_apply_magnet_pull(delta)
			if state_timer >= 0.65:
				state = ClawState.LIFT
				state_timer = 0.0

		ClawState.LIFT:
			trolley_vel = Vector3.ZERO
			cable_len = maxf(MIN_CABLE_LEN, cable_len - 1.48 * delta)
			if not _vr2_switched and cable_len < 1.35:
				_vr2_switched = true
			_set_hinge_motor(2.8, vr2_torque if _vr2_switched else vr1_torque)
			if cable_len <= MIN_CABLE_LEN + 0.02:
				if not _ceiling_thud_played:
					_ceiling_thud_played = true
					var damp := 0.20 if RunState.get_mod_level("stopper") >= 1 else 1.0
					AudioManager.play_sfx("ceiling_thud", 1.15 if damp < 0.5 else 0.95)
					EventBus.camera_shake_requested.emit(0.10 * damp)
				state = ClawState.TO_CHUTE
				state_timer = 0.0

		ClawState.TO_CHUTE:
			var diff := Vector2(CHUTE_POS.x - trolley_pos.x, CHUTE_POS.z - trolley_pos.z)
			_set_hinge_motor(2.6, vr2_torque)
			if diff.length() <= 0.04:
				trolley_pos.x = CHUTE_POS.x
				trolley_pos.z = CHUTE_POS.z
				trolley_vel = Vector3.ZERO
				state = ClawState.RELEASE
				state_timer = 0.0
				AudioManager.play_sfx("clamp", 0.85)
			else:
				var step := diff.normalized() * minf(diff.length(), 1.82 * delta)
				trolley_pos.x += step.x
				trolley_pos.z += step.y
				trolley_vel = (trolley_pos - prev_trolley) / maxf(delta, 0.0001)

		ClawState.RELEASE:
			trolley_vel = Vector3.ZERO
			_set_hinge_motor(-3.4, 2.4)
			if state_timer >= 0.90:
				state = ClawState.IDLE
				state_timer = 0.0
				EventBus.claw_turn_finished.emit(_captured_this_turn)


func _apply_cable_pendulum(delta: float) -> void:
	if claw_hub == null:
		return
	var anchor := to_global(trolley_pos)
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

	var has_damper := RunState.get_mod_level("precision_laser") >= 1
	var sway_damp := (12.0 if has_damper else 7.4) if cable_len < 0.45 else (8.0 if has_damper else 4.8)
	var k_sway := clampf(sway_damp * delta, 0.0, 0.45)
	claw_hub.linear_velocity.x -= (claw_hub.linear_velocity.x - trolley_vel.x) * k_sway
	claw_hub.linear_velocity.z -= (claw_hub.linear_velocity.z - trolley_vel.z) * k_sway

	var tilt_axis := claw_hub.global_transform.basis.y.cross(Vector3.UP)
	if tilt_axis.length_squared() > 0.000001:
		claw_hub.apply_torque(tilt_axis * (claw_hub.mass * 26.0))
	claw_hub.angular_velocity.x *= maxf(0.0, 1.0 - 6.5 * delta)
	claw_hub.angular_velocity.y = 0.0
	claw_hub.angular_velocity.z *= maxf(0.0, 1.0 - 6.5 * delta)
	claw_hub.rotation.y = 0.0
	var max_tilt := deg_to_rad(22.0)
	if absf(claw_hub.rotation.x) > max_tilt or absf(claw_hub.rotation.z) > max_tilt:
		claw_hub.rotation.x = clampf(claw_hub.rotation.x, -max_tilt, max_tilt)
		claw_hub.rotation.z = clampf(claw_hub.rotation.z, -max_tilt, max_tilt)
		claw_hub.angular_velocity.x *= 0.2
		claw_hub.angular_velocity.z *= 0.2

	var spd := claw_hub.linear_velocity.length()
	if spd > 8.5:
		claw_hub.linear_velocity = claw_hub.linear_velocity * (8.5 / spd)
	claw_hub.position.x = clampf(claw_hub.position.x, -BIN_W * 0.5 + 0.18, BIN_W * 0.5 - 0.18)
	claw_hub.position.z = clampf(claw_hub.position.z, -BIN_D * 0.5 + 0.18, BIN_D * 0.5 - 0.18)
	claw_hub.position.y = clampf(claw_hub.position.y, 0.28, CEILING_Y - 0.08)


func _step_cradle_grip(delta: float) -> void:
	if claw_hub == null or not (state in [ClawState.CLOSE, ClawState.LIFT, ClawState.TO_CHUTE]):
		_carrying_prize = false
		return
	var pocket_center := claw_hub.global_position + Vector3(0.0, -0.44, 0.0)
	var hub_cols := claw_hub.get_colliding_bodies()
	var grip_lv := RunState.get_mod_level("power_grip")
	var any_carried := false

	for entry in _capsules:
		var b: RigidBody3D = entry["rb"]
		if not is_instance_valid(b):
			continue
		var rel_p := b.global_position - claw_hub.global_position
		var xz_dist := Vector2(rel_p.x, rel_p.z).length()
		if xz_dist > 0.24 or rel_p.y > -0.20 or rel_p.y < -0.68:
			continue
		var contacts := 0
		for pr in prongs:
			if is_instance_valid(pr) and pr.get_colliding_bodies().has(b):
				contacts += 1
		if hub_cols.has(b):
			contacts += 1
		if contacts < 2:
			continue
		any_carried = true
		var rel_v := b.linear_velocity - claw_hub.linear_velocity
		var base_damp := (2.6 if (_vr2_switched and grip_lv == 0) else 3.8) + float(grip_lv) * 1.4
		var damp_f := -rel_v * (base_damp * clampf(b.mass, 0.65, 1.55))
		if contacts >= 3 and (state == ClawState.LIFT or state == ClawState.TO_CHUTE):
			var to_p := pocket_center - b.global_position
			damp_f += Vector3(to_p.x, 0.0, to_p.z) * (3.4 * b.mass)
		b.sleeping = false
		b.apply_central_force(damp_f)
		b.angular_velocity *= maxf(0.0, 1.0 - (4.5 if contacts >= 3 else 2.0) * delta)
	_carrying_prize = any_carried


func _apply_magnet_pull(delta: float) -> void:
	var mag_lv := RunState.get_mod_level("magnet_coil")
	if mag_lv <= 0 or claw_hub == null:
		return
	var pocket := claw_hub.global_position + Vector3(0.0, -0.40, 0.0)
	var radius := 0.56 + float(mag_lv) * 0.16
	var force_mag := 16.0 + float(mag_lv) * 8.0
	for entry in _capsules:
		if not bool(entry["magnetic"]) and mag_lv < 3:
			continue
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		var d := pocket - rb.global_position
		var dist := d.length()
		if dist > 0.06 and dist < radius:
			rb.sleeping = false
			rb.apply_central_force(d.normalized() * force_mag * delta * 60.0)


func _apply_chaos_shockwave() -> void:
	var chaos_lv := RunState.get_mod_level("chaos_shockwave")
	if chaos_lv <= 0 or claw_hub == null:
		return
	var origin := claw_hub.global_position + Vector3(0.0, -0.42, 0.0)
	var chute_dir := to_global(Vector3(-0.84, 0.45, 0.72)) - origin
	for entry in _capsules:
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			continue
		if rb.global_position.distance_to(origin) < 0.88:
			rb.sleeping = false
			rb.apply_central_impulse(chute_dir.normalized() * (1.2 + float(chaos_lv) * 0.65))
	EventBus.camera_shake_requested.emit(0.28)


func _check_chute_captures() -> void:
	for i in range(_capsules.size() - 1, -1, -1):
		var entry: Dictionary = _capsules[i]
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			_capsules.remove_at(i)
			continue
		if rb.position.y < -0.05 and rb.position.x <= CHUTE_MAX_X + 0.06 and rb.position.z >= CHUTE_MIN_Z - 0.06:
			_captured_this_turn = true
			_chute_flash_t = 1.6
			_push_flap_t = 1.1
			var unit_id: String = entry["unit_id"]
			var bonus_coins: int = int(entry["coins"]) + RunState.get_mod_level("chaos_shockwave") * 2
			unregister_body(rb)
			rb.queue_free()
			_capsules.remove_at(i)

			var merged := RunState.add_unit(unit_id)
			SaveManager.meta["total_grabs"] = int(SaveManager.meta.get("total_grabs", 0)) + 1
			AudioManager.play_sfx("jackpot", 1.08 if merged else 1.0)
			EventBus.camera_shake_requested.emit(0.38)
			EventBus.prize_captured.emit({"unit_id": unit_id, "merged": merged, "coins": bonus_coins})
			var orb_pool := ["fire", "frost", "volt", "heal"]
			var orb_pick: String = orb_pool[RunState.rng.randi() % orb_pool.size()]
			EventBus.pusher_drop_requested.emit(bonus_coins, [orb_pick])
			var uname: String = GameCatalog.UNITS[unit_id]["name"]
			var msg := "★ %s 2성/3성 합성!" % uname if merged else "🎉 %s 뽑기 성공! (+코인 %d & 오브 투하)" % [uname, bonus_coins]
			EventBus.toast_requested.emit(msg, Color("#fde047"))


func _sync_gantry_and_aim(delta: float) -> void:
	_gantry_bar.position = Vector3(0.0, CEILING_Y + 0.08, trolley_pos.z)
	_trolley_box.position = trolley_pos + Vector3(0.0, 0.04, 0.0)
	if _power_cord_mm != null and _power_cord_mm.multimesh != null:
		var cord_a := Vector3(-BIN_W * 0.5 + 0.08, CEILING_Y + 0.04, -0.32)
		var cord_b := Vector3(trolley_pos.x - 0.14, CEILING_Y + 0.02, trolley_pos.z)
		var sag := clampf(0.76 - cord_a.distance_to(cord_b) * 0.14, 0.28, 0.70)
		var mm := _power_cord_mm.multimesh
		var n_seg := mm.instance_count
		for si in range(n_seg):
			var t0 := float(si) / float(n_seg)
			var t1 := float(si + 1) / float(n_seg)
			var p0 := cord_a.lerp(cord_b, t0) - Vector3(0.0, 4.0 * sag * t0 * (1.0 - t0), 0.0)
			var p1 := cord_a.lerp(cord_b, t1) - Vector3(0.0, 4.0 * sag * t1 * (1.0 - t1), 0.0)
			var seg_v := p1 - p0
			var seg_l := maxf(seg_v.length(), 0.01)
			var up_dir := seg_v / seg_l
			var ref_v := Vector3.FORWARD if absf(up_dir.y) > 0.9 else Vector3.UP
			var x_dir := up_dir.cross(ref_v).normalized()
			var z_dir := x_dir.cross(up_dir).normalized()
			var b_seg := Basis(x_dir, up_dir * seg_l, z_dir)
			mm.set_instance_transform(si, Transform3D(b_seg, (p0 + p1) * 0.5))

	if claw_hub != null:
		var a := trolley_pos
		var b := claw_hub.position + Vector3(0.0, 0.14, 0.0)
		var diff := b - a
		var length := maxf(0.05, diff.length())
		_cable_mesh.position = (a + b) * 0.5
		_cable_mesh.scale = Vector3(1.0, length, 1.0)
		if length > 0.01:
			var up_dir := diff.normalized()
			var axis := Vector3.UP.cross(up_dir)
			if axis.length_squared() > 0.0001:
				_cable_mesh.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up_dir))
			else:
				_cable_mesh.basis = Basis()

		# Jolt Raycast downward from claw_hub onto capsule pile / floor for true depth-aiming!
		var surface_y := 0.14
		var space := get_world_3d().direct_space_state
		if space != null:
			var ray_from := claw_hub.global_position + Vector3(0.0, -0.45, 0.0)
			var ray_to := ray_from + Vector3(0.0, -3.2, 0.0)
			var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to, 1 | 2)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				surface_y = to_local(hit["position"]).y + 0.015

		var beam_h := maxf(0.08, claw_hub.position.y - 0.12 - surface_y)
		_laser_beam.position = Vector3(claw_hub.position.x, surface_y + beam_h * 0.5, claw_hub.position.z)
		_laser_beam.scale = Vector3(1.0, beam_h, 1.0)
		_laser_beam.visible = (state == ClawState.IDLE or state == ClawState.DESCEND)

		_drop_shadow_disc.position = Vector3(claw_hub.position.x, surface_y, claw_hub.position.z)
		_reticle_ring.position = Vector3(claw_hub.position.x, surface_y + 0.01, claw_hub.position.z)
		_reticle_ring.rotation.y += delta * 2.1
		_reticle_ring.visible = (state == ClawState.IDLE or state == ClawState.DESCEND)

	if _clamp_ring_t > 0.0:
		_clamp_ring_t = maxf(0.0, _clamp_ring_t - delta)
		var p := 1.0 - (_clamp_ring_t / 0.38)
		_clamp_ring.scale = Vector3.ONE * lerpf(0.85, 2.35, p)
		_clamp_ring.visible = (_clamp_ring_t > 0.0)

	# Live console 7-segment counter & hinged PUSH flap bounce animation
	if _console_led_lbl != null:
		_console_led_lbl.text = "%02d" % max(0, RunState.grabs_left)
	if _push_flap_pivot != null:
		if _push_flap_t > 0.0:
			_push_flap_t = maxf(0.0, _push_flap_t - delta)
			var swing := sin(_push_flap_t * 14.0) * _push_flap_t * 0.65
			_push_flap_pivot.rotation.x = -absf(swing)
		else:
			_push_flap_pivot.rotation.x = lerpf(_push_flap_pivot.rotation.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))

	# Arcade cabinet LED show: warm gold idle, cyan tension while carrying, jackpot rainbow strobe on capture!
	if _chute_flash_t > 0.0:
		_chute_flash_t = maxf(0.0, _chute_flash_t - delta)
		var strobe := Color("#fde047") if int(_chute_flash_t * 14.0) % 2 == 0 else Color("#34d399")
		_chute_led_mat.albedo_color = strobe
		_chute_led_mat.emission = strobe
		_corner_led_mat.albedo_color = strobe
		_corner_led_mat.emission = strobe
		_ir_beam_mat.emission = Color("#fde047")
	elif _carrying_prize:
		var pulse := Color("#38bdf8")
		_corner_led_mat.albedo_color = pulse
		_corner_led_mat.emission = pulse
	else:
		_chute_led_mat.albedo_color = Color("#34d399")
		_chute_led_mat.emission = Color("#34d399")
		_corner_led_mat.albedo_color = Color("#ffe9b0")
		_corner_led_mat.emission = Color("#ffbe55")
		_ir_beam_mat.emission = Color("#ff3b3b")


func _sync_capsule_multimeshes() -> void:
	var mm_bot := _cap_bottom_mm.multimesh
	var mm_seam := _cap_seam_mm.multimesh
	var mm_top := _cap_top_mm.multimesh
	if mm_bot == null or mm_seam == null or mm_top == null:
		return
	var cap_count := mini(_capsules.size(), mm_bot.instance_count)
	var flip_bot := Basis(Vector3.RIGHT, PI)
	var hide_xf := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

	for i in range(mm_bot.instance_count):
		if i < cap_count:
			var rb: RigidBody3D = _capsules[i]["rb"]
			if is_instance_valid(rb):
				var r: float = float(_capsules[i]["radius"])
				var scaled_basis := rb.transform.basis.scaled(Vector3.ONE * r)
				var xf := Transform3D(scaled_basis, rb.transform.origin)
				mm_top.set_instance_transform(i, xf)
				mm_seam.set_instance_transform(i, xf)
				mm_bot.set_instance_transform(i, Transform3D(scaled_basis * flip_bot, rb.transform.origin))
				mm_bot.set_instance_color(i, _capsules[i]["color"])
				continue
		mm_top.set_instance_transform(i, hide_xf)
		mm_seam.set_instance_transform(i, hide_xf)
		mm_bot.set_instance_transform(i, hide_xf)


func _mount_stage_glb(path: String, pos: Vector3, scl: Vector3) -> void:
	if not ResourceLoader.exists(path):
		return
	var ps := load(path) as PackedScene
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return
	inst.position = pos
	inst.scale = scl
	_strip_glb_shadows(inst)
	add_child(inst)


func _strip_glb_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_strip_glb_shadows(c)


func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _make_emissive_mat(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = energy
	m.roughness = 0.2
	return m


func _add_static_box(parent: StaticBody3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	cs.rotation = rot
	parent.add_child(cs)
	if mat != null:
		_add_visual_box(parent, pos, sz, mat, rot)


func _add_visual_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
