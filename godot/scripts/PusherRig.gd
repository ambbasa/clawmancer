class_name PusherRig
extends Node3D

# Handcrafted @papercraft 3D Jolt Physics Coin/Item Pusher Machine
# Dead matte fibrous cardstock panels, layered kraft walls with brass rivets, striped cream-gold bulldozer bar,
# folded origami skill orbs, and papercraft golden jackpot chests.
# Pusher bar width & stroke scale dynamically with pusher_lv (1..5) via machine upgrades!

signal item_dropped(kind: String, world_pos: Vector3)
signal token_dropped(local_x: float)

const DECK_W := 2.45
const DECK_D := 2.72
const FLOOR_Y := 0.34
const DROP_Z := 1.08          # Local Z past which items tumble over the cliff into the illuminated trough
const KILL_Y := -0.05
const MAX_ITEMS := 54
const MIN_ITEMS := 34
const SHELF_D := 2.60         # Long upper sliding tray extending deep into the rear wall slot!
const SHELF_H := 0.28
const SHELF_BASE_Z := -1.86   # At rest: front lip at z=-0.56; extends deep onto lower deck to drive real cascades!

# Upgradeable Pusher Tray Specs (Lv.1 -> Lv.5) — wide enough to fill the pusher chute cleanly!
const WIDTH_BY_LV: Array[float] = [2.06, 2.12, 2.17, 2.21, 2.24]
const STROKE_BY_LV: Array[float] = [0.74, 0.80, 0.86, 0.92, 0.98]
const PERIOD_BY_LV: Array[float] = [2.35, 2.20, 2.05, 1.90, 1.75]

var pusher_lv: int = 1
var _push_t: float = 0.0
var _nudge_t: float = 0.0
var _current_leak: Color = Color("#7a7066")
var _pusher_body: AnimatableBody3D
var _pusher_col: CollisionShape3D
var _pusher_mesh: MeshInstance3D
var _pusher_trim_mesh: MeshInstance3D
var _orb_outer_mesh: SphereMesh
var _coin_body_mesh: CylinderMesh
var _confetti_quad_mesh: QuadMesh
var _orb_core_mesh: SphereMesh
var _orb_core_mat: StandardMaterial3D
var _trough_glow_mat: StandardMaterial3D
var _trough_flash_t: float = 0.0
var _confetti_nodes: Array[Dictionary] = []
var _flying_loot: Array[Dictionary] = []
var _confetti_mat_gold: StandardMaterial3D
var _confetti_mat_cream: StandardMaterial3D
var _items_root: Node3D
var _active_items: Array[Dictionary] = []

var _mat_deck: Material
var _mat_wall: Material
var _mat_bar: Material
var _mat_brass_card: Material
var _mat_chest: Material
var _mat_fire: Material
var _mat_lightning: Material
var _mat_frost: Material
var _mat_heal: Material
var _mat_token: Material
var _mat_token_rim: Material
var _coin_cap_mesh: ArrayMesh

var _phys_orb: PhysicsMaterial
var _phys_chest: PhysicsMaterial
var _phys_token: PhysicsMaterial

func _ready() -> void:
	_init_materials()
	_build_frame()
	_build_pusher_bar()
	_items_root = Node3D.new()
	_items_root.name = "PusherItems"
	add_child(_items_root)
	set_pusher_level(1)
	populate_initial_pile()

func _make_orb_mat(_tex_name: String, col: Color, _emit_e: float = 0.28) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r * 0.92, col.g * 0.92, col.b * 0.92, 0.78)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.3
	m.metallic = 1.0
	m.clearcoat_enabled = true
	m.clearcoat = 0.85
	m.clearcoat_roughness = 0.08
	m.rim_enabled = true
	m.rim = 0.75
	m.rim_tint = 0.25
	return m

func _build_coin_cap_mesh(radius: float, segs: int = 18) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var x0 := cos(a0)
		var z0 := sin(a0)
		var x1 := cos(a1)
		var z1 := sin(a1)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(0.0, 0.0, 0.0))
		st.set_uv(Vector2(0.5 + x0 * 0.495, 0.5 + z0 * 0.495))
		st.add_vertex(Vector3(x0 * radius, 0.0, z0 * radius))
		st.set_uv(Vector2(0.5 + x1 * 0.495, 0.5 + z1 * 0.495))
		st.add_vertex(Vector3(x1 * radius, 0.0, z1 * radius))
	return st.commit()

func _init_materials() -> void:
	var deck_m := StandardMaterial3D.new()
	deck_m.albedo_color = Color("#c8d3e0")
	deck_m.roughness = 0.25
	deck_m.metallic = 0.9
	deck_m.clearcoat_enabled = true
	deck_m.clearcoat = 0.88
	deck_m.clearcoat_roughness = 0.10
	_mat_deck = deck_m

	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color("#dc3545")
	wall_m.roughness = 0.20
	wall_m.metallic = 0.06
	wall_m.clearcoat_enabled = true
	wall_m.clearcoat = 0.92
	wall_m.clearcoat_roughness = 0.08
	_mat_wall = wall_m

	var bar_m := StandardMaterial3D.new()
	bar_m.albedo_color = Color("#dce4ee")
	bar_m.roughness = 0.18
	bar_m.metallic = 0.92
	bar_m.clearcoat_enabled = true
	bar_m.clearcoat = 0.90
	_mat_bar = bar_m

	var chest_m := StandardMaterial3D.new()
	chest_m.albedo_color = Color("#f4b942")
	chest_m.roughness = 0.20
	chest_m.metallic = 0.65
	chest_m.clearcoat_enabled = true
	chest_m.clearcoat = 0.85
	chest_m.emission_enabled = true
	chest_m.emission = Color("#ffd166")
	chest_m.emission_energy_multiplier = 0.15
	_mat_chest = chest_m

	var brass_m := StandardMaterial3D.new()
	brass_m.albedo_color = Color("#ffd166")
	brass_m.roughness = 0.18
	brass_m.metallic = 0.85
	brass_m.clearcoat_enabled = true
	brass_m.clearcoat = 0.60
	_mat_brass_card = brass_m

	_mat_fire = _make_orb_mat("orb_fire_paper.png", Color("#dc1f1f"), 0.20)
	_mat_lightning = _make_orb_mat("orb_lightning_paper.png", Color("#f59e0b"), 0.20)
	_mat_frost = _make_orb_mat("orb_frost_paper.png", Color("#0284c7"), 0.20)
	_mat_heal = _make_orb_mat("orb_heal_paper.png", Color("#16a34a"), 0.20)

	var coin_m := StandardMaterial3D.new()
	coin_m.albedo_color = Color("#f5c842")
	coin_m.roughness = 0.28
	coin_m.metallic = 1.0
	coin_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_token = coin_m

	var rim_m := StandardMaterial3D.new()
	rim_m.albedo_color = Color("#e8b22c")
	rim_m.roughness = 0.28
	rim_m.metallic = 1.0
	_mat_token_rim = rim_m
	_coin_cap_mesh = _build_coin_cap_mesh(0.184, 18)

	_phys_orb = PhysicsMaterial.new()
	_phys_orb.friction = 0.34
	_phys_orb.bounce = 0.12
	_phys_chest = PhysicsMaterial.new()
	_phys_chest.friction = 0.36
	_phys_chest.bounce = 0.08
	_phys_token = PhysicsMaterial.new()
	_phys_token.friction = 0.26
	_phys_token.bounce = 0.10

func _add_static_card(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, has_col: bool = true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	if rot_deg != Vector3.ZERO:
		sb.rotation_degrees = rot_deg
	sb.collision_layer = 2
	sb.collision_mask = 0
	var mi := MeshInstance3D.new()
	mi.mesh = PapercraftStructures.make_uv_box_mesh(sz)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sb.add_child(mi)
	if has_col:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
	parent.add_child(sb)
	return sb

func _build_frame() -> void:
	var frame := Node3D.new()
	frame.name = "PapercraftPusherFrame"
	add_child(frame)

	# Unit 2: Sleek Candy-Red Enamel & Brushed Gold Arcade Coin Chute (zero sandstone/cardboard!)
	_trough_glow_mat = StandardMaterial3D.new()
	_trough_glow_mat.albedo_color = Color("#4a1820")
	_trough_glow_mat.roughness = 0.35
	_trough_glow_mat.metallic = 0.18
	_trough_glow_mat.clearcoat_enabled = true
	_trough_glow_mat.clearcoat = 0.45
	_trough_glow_mat.emission_enabled = true
	_trough_glow_mat.emission = Color("#b83333")
	_trough_glow_mat.emission_energy_multiplier = 0.14

	var m_hopper_trim := StandardMaterial3D.new()
	m_hopper_trim.albedo_color = Color("#f2c44e")
	m_hopper_trim.roughness = 0.22
	m_hopper_trim.metallic = 0.48
	m_hopper_trim.clearcoat_enabled = true
	m_hopper_trim.clearcoat = 0.65

	# Apply baked brushed stainless silver texture to pusher deck & bar
	var silver_tex := load(AssetPaths.resolve("stage_3d/pusher_brushed_silver.png")) as Texture2D
	if silver_tex != null:
		if _mat_deck != null:
			_mat_deck.albedo_texture = silver_tex
			_mat_deck.albedo_color = Color("#e8eff6")
			_mat_deck.clearcoat_enabled = true
			_mat_deck.clearcoat = 0.55
			_mat_deck.uv1_scale = Vector3(2.0, 2.0, 1.0)
		if _mat_bar != null:
			_mat_bar.albedo_texture = silver_tex
			_mat_bar.albedo_color = Color("#f0f5fa")
			_mat_bar.metallic = 0.46
			_mat_bar.roughness = 0.20
			_mat_bar.clearcoat_enabled = true
			_mat_bar.clearcoat = 0.60

	_confetti_mat_gold = StandardMaterial3D.new()
	_confetti_mat_gold.albedo_color = Color("#e8b948")
	_confetti_mat_gold.roughness = 0.88
	_confetti_mat_gold.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_confetti_mat_gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	_confetti_mat_cream = StandardMaterial3D.new()
	_confetti_mat_cream.albedo_color = Color("#f7ecd2")
	_confetti_mat_cream.roughness = 0.90
	_confetti_mat_cream.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_confetti_mat_cream.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Main gently tilted printed cardstock deck (ends at z = DROP_Z so items tumble over the cliff!)
	var shelf_d: float = 2.22
	var shelf_cz: float = DROP_Z - shelf_d * 0.5
	_add_static_card(frame, Vector3(DECK_W - 0.16, 0.18, shelf_d), Vector3(0.0, FLOOR_Y - 0.09, shelf_cz), _mat_deck, Vector3(2.6, 0.0, 0.0), true)
	# Brushed stainless silver lower deck visual plate sitting cleanly on top of housing base
	_add_static_card(frame, Vector3(DECK_W - 0.18, 0.03, shelf_d + 0.08), Vector3(0.0, FLOOR_Y + 0.035, shelf_cz + 0.04), _mat_deck, Vector3(1.2, 0.0, 0.0), false)
	# Crisp sandstone bevel sill along the front cliff edge so the drop reads like a sculpted masonry lip
	_add_static_card(frame, Vector3(DECK_W - 0.14, 0.055, 0.08), Vector3(0.0, FLOOR_Y - 0.03, DROP_Z + 0.01), m_hopper_trim, Vector3.ZERO, false)

	# Recessed crimson-carpet & die-cut brass diamond lattice hopper bed (extended forward & gently angled toward camera so it reads clearly!)
	_add_static_card(frame, Vector3(DECK_W - 0.20, 0.08, 0.44), Vector3(0.0, 0.18, DROP_Z + 0.20), _trough_glow_mat, Vector3(-4.0, 0.0, 0.0), false)
	# Sculpted Rounded-Bevel Candy-Red & Gold Coin Pusher Housing GLB (replaces sandstone battlements & cardboard walls!)
	var ph_mat := StandardMaterial3D.new()
	ph_mat.vertex_color_use_as_albedo = true
	ph_mat.roughness = 0.22
	ph_mat.metallic = 0.18
	ph_mat.clearcoat_enabled = true
	ph_mat.clearcoat = 0.85
	ph_mat.clearcoat_roughness = 0.12
	var ph_inst := AssetPaths.instantiate_stage("stage_3d/pusher_housing.glb", ph_mat)
	if ph_inst != null:
		frame.add_child(ph_inst)

	if not OS.has_feature("web"):
		var pusher_probe := ReflectionProbe.new()
		pusher_probe.update_mode = ReflectionProbe.UPDATE_ONCE
		pusher_probe.box_projection = true
		pusher_probe.interior = true
		pusher_probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		pusher_probe.ambient_color = Color("#fff0c8")
		pusher_probe.ambient_color_energy = 1.8
		pusher_probe.intensity = 1.6
		pusher_probe.size = Vector3(DECK_W + 1.4, 3.0, DECK_D + 2.0)
		pusher_probe.position = Vector3(0.0, FLOOR_Y + 1.15, -0.25)
		frame.add_child(pusher_probe)

	var pusher_light := OmniLight3D.new()
	pusher_light.light_color = Color("#fff3cf")
	pusher_light.light_energy = 1.8
	pusher_light.omni_range = 5.5
	pusher_light.omni_attenuation = 0.85
	pusher_light.shadow_enabled = false
	pusher_light.position = Vector3(0.35, FLOOR_Y + 2.1, -1.15)
	frame.add_child(pusher_light)

	# Seamless upper rear deck extension bridging PusherRig flush against ClawRig's front pedestal (world z = -0.46, zero gap!)
	var ext_d: float = 1.12
	var ext_cz: float = -1.10 - ext_d * 0.5
	_add_static_card(frame, Vector3(DECK_W - 0.16, 0.18, ext_d), Vector3(0.0, FLOOR_Y - 0.09, ext_cz), _mat_deck, Vector3.ZERO, true)
	# Dark recessed wall slot opening at z = -2.18 where the long upper pusher tray slides in & out!
	var slot_mat := StandardMaterial3D.new()
	slot_mat.albedo_color = Color("#4a3320")
	slot_mat.roughness = 1.0
	slot_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_add_static_card(frame, Vector3(DECK_W - 0.14, SHELF_H + 0.06, 0.06), Vector3(0.0, FLOOR_Y + 0.17, -2.17), slot_mat, Vector3.ZERO, false)
	# Fixed upper scraper/retaining wall right ABOVE the sliding tray (bottom at y = FLOOR_Y + 0.34, 4cm above tray top!)
	# Sliding tray passes freely underneath while items piled ON TOP of the tray get scraped forward off the tray onto the lower deck!
	_add_static_card(frame, Vector3(DECK_W + 0.14, 0.44, 0.22), Vector3(0.0, FLOOR_Y + 0.56, -2.08), _mat_wall, Vector3.ZERO, true)
	_add_static_card(frame, Vector3(DECK_W + 0.08, 0.06, 0.09), Vector3(0.0, FLOOR_Y + 0.80, -2.08), _mat_brass_card, Vector3.ZERO, false)

	# Invisible Jolt Physics Side Containment Walls (visuals handled by sculpted pusher_housing.glb!)
	var wall_full_d: float = DECK_D + 0.94
	var wall_cz: float = -0.41
	for sx: float in [-1.0, 1.0]:
		var gx: float = sx * (DECK_W * 0.5 - 0.02)
		var sb := StaticBody3D.new()
		sb.collision_layer = 2
		sb.collision_mask = 2
		sb.position = Vector3(gx, FLOOR_Y + 0.18, wall_cz)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.14, 0.62, wall_full_d)
		cs.shape = bx
		sb.add_child(cs)
		frame.add_child(sb)

func _build_pusher_bar() -> void:
	_pusher_body = AnimatableBody3D.new()
	_pusher_body.name = "ReciprocatingPusherBar"
	_pusher_body.sync_to_physics = true
	_pusher_body.collision_layer = 2
	_pusher_body.collision_mask = 0
	_pusher_body.position = Vector3(0.0, FLOOR_Y + SHELF_H * 0.5 + 0.02, SHELF_BASE_Z)
	add_child(_pusher_body)

	_pusher_mesh = MeshInstance3D.new()
	_pusher_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(WIDTH_BY_LV[0], SHELF_H, SHELF_D))
	_pusher_mesh.material_override = _mat_bar
	_pusher_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pusher_body.add_child(_pusher_mesh)

	# Front printed brass-card bumper lip at the leading edge of the long sliding tray
	_pusher_trim_mesh = MeshInstance3D.new()
	_pusher_trim_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(WIDTH_BY_LV[0] + 0.05, SHELF_H + 0.02, 0.09))
	_pusher_trim_mesh.material_override = _mat_bar
	_pusher_trim_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pusher_trim_mesh.position = Vector3(0.0, 0.01, SHELF_D * 0.5 - 0.02)
	_pusher_body.add_child(_pusher_trim_mesh)

	_pusher_col = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(WIDTH_BY_LV[0], SHELF_H + 0.02, SHELF_D + 0.04)
	_pusher_col.shape = sh
	_pusher_body.add_child(_pusher_col)

func set_pusher_level(lv: int) -> void:
	pusher_lv = clampi(lv, 1, 5)
	var w: float = WIDTH_BY_LV[pusher_lv - 1]
	if _pusher_mesh != null:
		_pusher_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(w, SHELF_H, SHELF_D))
	if _pusher_trim_mesh != null:
		_pusher_trim_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(w + 0.05, SHELF_H + 0.02, 0.09))
	if _pusher_col != null and _pusher_col.shape is BoxShape3D:
		(_pusher_col.shape as BoxShape3D).size = Vector3(w, SHELF_H + 0.02, SHELF_D + 0.04)

func get_pusher_width_ratio() -> int:
	return int(round((WIDTH_BY_LV[pusher_lv - 1] / WIDTH_BY_LV[4]) * 100.0))

func populate_initial_pile() -> void:
	clear_items()
	var is_web := OS.has_feature("web")
	# --- LOWER DECK (packed right to the cliff lip so incoming coins trigger immediate cascades!) ---
	_spawn_collectible("jackpot_gear", Vector3(-0.56, FLOOR_Y + 0.16, 0.80))
	_spawn_collectible("jackpot_gear", Vector3(0.56, FLOOR_Y + 0.16, 0.80))
	# Front-lip coins teetering near DROP_Z = 1.08
	for cx_lip: float in ([-0.84, -0.18, 0.22, 0.84] if not is_web else [-0.80, 0.0, 0.80]):
		_spawn_collectible("coin_weight", Vector3(cx_lip, FLOOR_Y + 0.07, 0.84 + randf_range(-0.04, 0.04)))
	# Mid-front coins
	for cx_c: float in ([-0.82, -0.46, -0.10, 0.26, 0.62, 0.88] if not is_web else [-0.74, -0.25, 0.25, 0.74]):
		_spawn_collectible("coin_weight", Vector3(cx_c, FLOOR_Y + 0.07, 0.48 + randf_range(-0.04, 0.04)))
	# Back-mid coins right in front of the reciprocating pusher bar
	for cx_c2: float in ([-0.76, -0.38, 0.0, 0.38, 0.76] if not is_web else [-0.64, 0.0, 0.64]):
		_spawn_collectible("coin_weight", Vector3(cx_c2, FLOOR_Y + 0.07, 0.16 + randf_range(-0.04, 0.04)))
	# Vivid skill orbs on lower deck ready to be shoved forward
	var kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	var low_orbs := 4 if is_web else 6
	for i in range(low_orbs):
		var lx: float = -0.78 + float(i) * (1.56 / float(maxi(1, low_orbs - 1))) + randf_range(-0.03, 0.03)
		var lz: float = -0.16 + float(i % 2) * 0.26
		_spawn_collectible(kinds[i % kinds.size()], Vector3(lx, FLOOR_Y + 0.16, lz))
	# --- UPPER MOVING PUSHER TRAY (scraped forward onto lower deck!) ---
	var tray_y: float = FLOOR_Y + SHELF_H + 0.10
	var up_coins := 4 if is_web else 8
	for i in range(up_coins):
		var row: int = i / 4
		var col: int = i % 4
		var ux: float = -0.68 + float(col) * 0.45 + randf_range(-0.03, 0.03)
		var uz: float = -1.42 + float(row) * 0.42 + randf_range(-0.03, 0.03)
		_spawn_collectible("coin_weight", Vector3(ux, tray_y, uz))
	var up_orbs := 4 if is_web else 6
	for i in range(up_orbs):
		var ux2: float = -0.70 + float(i) * (1.40 / float(maxi(1, up_orbs - 1)))
		var uz2: float = -1.24 + float(i % 2) * 0.34
		_spawn_collectible(kinds[(i + 1) % kinds.size()], Vector3(ux2, tray_y + 0.10, uz2))

func refill_if_low() -> void:
	var chest_cnt := 0
	for it in _active_items:
		if String(it["kind"]) == "jackpot_gear":
			chest_cnt += 1
	var tray_drop_y: float = FLOOR_Y + SHELF_H + 0.62
	if chest_cnt < 2 and _active_items.size() < MAX_ITEMS:
		_spawn_collectible("jackpot_gear", Vector3(randf_range(-0.52, 0.52), tray_drop_y, randf_range(-1.42, -1.02)))
	var kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	var safety := 0
	while _active_items.size() < MIN_ITEMS and safety < 10:
		safety += 1
		var k: String = kinds[randi() % kinds.size()]
		_spawn_collectible(k, Vector3(randf_range(-0.60, 0.60), tray_drop_y + float(safety) * 0.07, randf_range(-1.68, -1.04)))

func clear_items() -> void:
	for it in _active_items:
		var rb: RigidBody3D = it["rb"]
		if is_instance_valid(rb):
			rb.queue_free()
	_active_items.clear()
	for fl in _flying_loot:
		var fn: Node3D = fl["node"]
		if is_instance_valid(fn):
			fn.queue_free()
	_flying_loot.clear()

func drop_pusher_token(local_x: float, count: int = 1) -> void:
	var cx: float = clampf(local_x, -0.68, 0.68)
	for i in range(count):
		var ox: float = cx + (float(i) - float(count - 1) * 0.5) * 0.16
		_spawn_collectible("coin_weight", Vector3(clampf(ox, -0.70, 0.70), FLOOR_Y + SHELF_H + 0.72 + float(i) * 0.16, -1.28))
	token_dropped.emit(cx)

func feed_from_left_chute(kind_hint: String = "coin_weight") -> void:
	# Physically drops items arriving from ClawRig's unified front-right ramp ONTO the upper moving pusher tray!
	var drop_x: float = randf_range(0.28, 0.62)
	_spawn_collectible("coin_weight", Vector3(drop_x, FLOOR_Y + SHELF_H + 0.82, -1.24))
	var skill_kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	var bonus_k: String = kind_hint if skill_kinds.has(kind_hint) else skill_kinds[randi() % skill_kinds.size()]
	_spawn_collectible(bonus_k, Vector3(clampf(drop_x - 0.14, -0.65, 0.65), FLOOR_Y + SHELF_H + 1.04, -1.42))
	token_dropped.emit(drop_x)

func spawn_item_from_chute(kind: String = "coin_weight") -> void:
	var drop_x: float = randf_range(-0.74, 0.74)
	var drop_z: float = randf_range(-1.32, -0.82)
	var rb := _spawn_collectible(kind, Vector3(drop_x, FLOOR_Y + SHELF_H + 0.68, drop_z))
	if rb != null:
		rb.linear_velocity = Vector3(randf_range(-0.3, 0.3), -1.1, randf_range(0.25, 0.75))
	token_dropped.emit(drop_x)

func _build_flying_visual(kind: String) -> Node3D:
	var root := Node3D.new()
	if kind == "jackpot_gear":
		var bm := MeshInstance3D.new()
		bm.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.32, 0.22, 0.26))
		bm.material_override = _mat_chest
		root.add_child(bm)
	elif kind == "coin_weight":
		if _coin_body_mesh == null:
			_coin_body_mesh = CylinderMesh.new()
			_coin_body_mesh.top_radius = 0.185; _coin_body_mesh.bottom_radius = 0.185; _coin_body_mesh.height = 0.096; _coin_body_mesh.radial_segments = 18
		var cm := MeshInstance3D.new()
		cm.mesh = _coin_body_mesh
		cm.material_override = _mat_token_rim
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cm)
		var cap := MeshInstance3D.new()
		cap.mesh = _coin_cap_mesh
		cap.position = Vector3(0.0, 0.049, 0.0)
		cap.material_override = _mat_token
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cap)
	else:
		if _orb_outer_mesh == null:
			_orb_outer_mesh = SphereMesh.new()
			_orb_outer_mesh.radius = 0.175; _orb_outer_mesh.height = 0.350; _orb_outer_mesh.radial_segments = 24; _orb_outer_mesh.rings = 12
		if _orb_core_mesh == null:
			_orb_core_mesh = SphereMesh.new()
			_orb_core_mesh.radius = 0.068; _orb_core_mesh.height = 0.136; _orb_core_mesh.radial_segments = 12; _orb_core_mesh.rings = 6
		if _orb_core_mat == null:
			_orb_core_mat = StandardMaterial3D.new()
			_orb_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_orb_core_mat.albedo_color = Color("#ffffff")
		var om := MeshInstance3D.new()
		om.mesh = _orb_outer_mesh
		om.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		match kind:
			"fire": om.material_override = _mat_fire
			"lightning": om.material_override = _mat_lightning
			"frost": om.material_override = _mat_frost
			_: om.material_override = _mat_heal
		var core_mi := MeshInstance3D.new()
		core_mi.mesh = _orb_core_mesh
		core_mi.material_override = _orb_core_mat
		core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		om.add_child(core_mi)
		root.add_child(om)
	return root

func launch_loot_from_world(world_pos: Vector3, kind: String = "coin_weight") -> void:
	var target_local := Vector3(randf_range(-0.74, 0.74), FLOOR_Y + SHELF_H + 0.34, randf_range(-1.32, -0.78))
	if _flying_loot.size() >= 28:
		var rb := _spawn_collectible(kind, target_local + Vector3(0.0, 0.24, 0.0))
		if rb != null:
			rb.linear_velocity = Vector3(randf_range(-0.2, 0.2), -1.2, 0.65)
		return
	var start_local := to_local(world_pos) + Vector3(randf_range(-0.18, 0.18), 0.48, randf_range(-0.18, 0.18))
	var vis := _build_flying_visual(kind)
	vis.position = start_local
	add_child(vis)
	_flying_loot.append({
		"node": vis,
		"kind": kind,
		"start": start_local,
		"target": target_local,
		"arc_h": randf_range(2.6, 3.5),
		"t": 0.0,
		"dur": randf_range(0.46, 0.62),
	})

func _spawn_collectible(kind: String, local_pos: Vector3) -> RigidBody3D:
	if _active_items.size() >= MAX_ITEMS:
		for i in range(_active_items.size()):
			if String(_active_items[i]["kind"]) == "coin_weight":
				var old_rb: RigidBody3D = _active_items[i]["rb"]
				if is_instance_valid(old_rb):
					old_rb.queue_free()
				_active_items.remove_at(i)
				break
	if _active_items.size() >= MAX_ITEMS:
		return null

	var rb := RigidBody3D.new()
	rb.position = local_pos
	rb.collision_layer = 4
	rb.collision_mask = 2 | 4
	rb.linear_damp = 0.24
	rb.angular_damp = 0.85

	if kind == "jackpot_gear":
		rb.mass = 1.75
		rb.physics_material_override = _phys_chest
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.38, 0.30, 0.32)
		cs.shape = sh
		rb.add_child(cs)
		# Handcrafted papercraft treasure chest: lower kraft/brass box + faceted arched paper lid
		var body_m := MeshInstance3D.new()
		body_m.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.38, 0.20, 0.30))
		body_m.position = Vector3(0.0, -0.05, 0.0)
		body_m.material_override = _mat_chest
		body_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(body_m)
		var lid_m := MeshInstance3D.new()
		var lcm := CylinderMesh.new()
		lcm.top_radius = 0.15
		lcm.bottom_radius = 0.15
		lcm.height = 0.382
		lcm.radial_segments = 10
		lid_m.mesh = lcm
		lid_m.rotation.z = PI * 0.5
		lid_m.position = Vector3(0.0, 0.045, 0.0)
		lid_m.scale = Vector3(0.68, 1.0, 1.0)
		lid_m.material_override = _mat_chest
		lid_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(lid_m)
	elif kind == "coin_weight":
		rb.mass = 2.65
		rb.physics_material_override = _phys_token
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.185
		sh.height = 0.10
		cs.shape = sh
		rb.add_child(cs)
		if _coin_body_mesh == null:
			_coin_body_mesh = CylinderMesh.new()
			_coin_body_mesh.top_radius = 0.185
			_coin_body_mesh.bottom_radius = 0.185
			_coin_body_mesh.height = 0.096
			_coin_body_mesh.radial_segments = 18
		var cm := MeshInstance3D.new()
		cm.mesh = _coin_body_mesh
		cm.material_override = _mat_token_rim
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(cm)
		# Crisp planar UV top & bottom medallion faces displaying full gear + compass star coin art
		var top_cap := MeshInstance3D.new()
		top_cap.mesh = _coin_cap_mesh
		top_cap.position = Vector3(0.0, 0.049, 0.0)
		top_cap.material_override = _mat_token
		top_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(top_cap)
		var bot_cap := MeshInstance3D.new()
		bot_cap.mesh = _coin_cap_mesh
		bot_cap.position = Vector3(0.0, -0.049, 0.0)
		bot_cap.rotation.x = PI
		bot_cap.material_override = _mat_token
		bot_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(bot_cap)
	else:
		# Folded origami polyhedral battle skill orb (fire, lightning, frost, heal)
		rb.mass = 1.10
		rb.physics_material_override = _phys_orb
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.26, 0.26, 0.26)
		cs.shape = sh
		rb.add_child(cs)
		if _orb_outer_mesh == null:
			_orb_outer_mesh = SphereMesh.new()
			_orb_outer_mesh.radius = 0.175
			_orb_outer_mesh.height = 0.350
			_orb_outer_mesh.radial_segments = 24
			_orb_outer_mesh.rings = 12
		if _orb_core_mesh == null:
			_orb_core_mesh = SphereMesh.new()
			_orb_core_mesh.radius = 0.068
			_orb_core_mesh.height = 0.136
			_orb_core_mesh.radial_segments = 12
			_orb_core_mesh.rings = 6
		if _orb_core_mat == null:
			_orb_core_mat = StandardMaterial3D.new()
			_orb_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_orb_core_mat.albedo_color = Color("#ffffff")
		var om := MeshInstance3D.new()
		om.mesh = _orb_outer_mesh
		match kind:
			"fire": om.material_override = _mat_fire
			"lightning": om.material_override = _mat_lightning
			"frost": om.material_override = _mat_frost
			_: om.material_override = _mat_heal
		var core_mi := MeshInstance3D.new()
		core_mi.mesh = _orb_core_mesh
		core_mi.material_override = _orb_core_mat
		core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		om.add_child(core_mi)
		om.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(om)

	_items_root.add_child(rb)
	rb.reset_physics_interpolation()
	_active_items.append({"rb": rb, "kind": kind, "age": 0.0})
	return rb

func trigger_manual_nudge() -> void:
	_nudge_t = 1.15
	_trough_flash_t = 0.85

func _physics_process(delta: float) -> void:
	var period: float = PERIOD_BY_LV[pusher_lv - 1]
	var stroke: float = STROKE_BY_LV[pusher_lv - 1]
	var nudge_extra := 0.0
	if _nudge_t > 0.0:
		_nudge_t = maxf(0.0, _nudge_t - delta)
		var np := 1.0 - (_nudge_t / 1.15)
		nudge_extra = sin(np * PI) * 0.24
		_push_t += delta * 2.1
	else:
		_push_t += delta
	var phase_01: float = 0.5 - 0.5 * cos((_push_t / period) * TAU)
	_pusher_body.position = Vector3(0.0, FLOOR_Y + SHELF_H * 0.5 + 0.02, SHELF_BASE_Z + phase_01 * stroke + nudge_extra)

	if _trough_flash_t > 0.0:
		_trough_flash_t = maxf(0.0, _trough_flash_t - delta * 2.6)
		_trough_glow_mat.emission_energy_multiplier = 0.12 + _trough_flash_t * 0.95
	else:
		_trough_glow_mat.emission_energy_multiplier = 0.12

	for ci in range(_confetti_nodes.size() - 1, -1, -1):
		var c: Dictionary = _confetti_nodes[ci]
		var mn: MeshInstance3D = c["node"]
		if not is_instance_valid(mn):
			_confetti_nodes.remove_at(ci)
			continue
		c["t"] = float(c["t"]) + delta
		var dur: float = float(c["dur"])
		if float(c["t"]) >= dur:
			mn.queue_free()
			_confetti_nodes.remove_at(ci)
			continue
		var vel: Vector3 = c["vel"]
		vel.y -= 5.2 * delta
		c["vel"] = vel
		mn.position += vel * delta
		mn.rotation += Vector3(6.5, 9.0, 5.0) * delta
		var s: float = clampf(1.0 - (float(c["t"]) / dur), 0.05, 1.0)
		mn.scale = Vector3.ONE * s

	for fi in range(_flying_loot.size() - 1, -1, -1):
		var fl: Dictionary = _flying_loot[fi]
		var fn: Node3D = fl["node"]
		if not is_instance_valid(fn):
			_flying_loot.remove_at(fi)
			continue
		fl["t"] = float(fl["t"]) + delta
		var dur: float = float(fl["dur"])
		var u: float = clampf(float(fl["t"]) / dur, 0.0, 1.0)
		var s_pos: Vector3 = fl["start"]
		var t_pos: Vector3 = fl["target"]
		var pos_now: Vector3 = s_pos.lerp(t_pos, u)
		pos_now.y += sin(u * PI) * float(fl["arc_h"])
		fn.position = pos_now
		fn.rotation += Vector3(7.0, 10.5, 4.5) * delta
		if u >= 1.0:
			var lk: String = String(fl["kind"])
			fn.queue_free()
			_flying_loot.remove_at(fi)
			var rb_new := _spawn_collectible(lk, t_pos + Vector3(0.0, 0.16, 0.0))
			if rb_new != null:
				rb_new.linear_velocity = Vector3(randf_range(-0.25, 0.25), -1.35, randf_range(0.35, 0.85))
			_spawn_hopper_confetti(t_pos + Vector3(0.0, 0.08, 0.0), 2)

	for i in range(_active_items.size() - 1, -1, -1):
		var it: Dictionary = _active_items[i]
		var rb: RigidBody3D = it["rb"]
		if not is_instance_valid(rb):
			_active_items.remove_at(i)
			continue
		it["age"] = float(it["age"]) + delta
		var p: Vector3 = rb.position
		if p.z > DROP_Z + 0.08 or p.y < KILL_Y:
			var kind: String = String(it["kind"])
			var wpos: Vector3 = rb.global_position
			rb.queue_free()
			_active_items.remove_at(i)
			if kind != "coin_weight":
				_trough_flash_t = 1.0
				_spawn_hopper_confetti(Vector3(clampf(p.x, -0.92, 0.92), 0.24, DROP_Z + 0.24), 8)
			else:
				_trough_flash_t = 0.55
				_spawn_hopper_confetti(Vector3(clampf(p.x, -0.92, 0.92), 0.22, DROP_Z + 0.24), 4)
			item_dropped.emit(kind, wpos)
		elif absf(p.x) > DECK_W * 0.56:
			rb.queue_free()
			_active_items.remove_at(i)

func _spawn_hopper_confetti(local_pos: Vector3, count: int) -> void:
	if _confetti_nodes.size() > 28:
		return
	if _confetti_quad_mesh == null:
		_confetti_quad_mesh = QuadMesh.new()
		_confetti_quad_mesh.size = Vector2(0.075, 0.055)
	for i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = _confetti_quad_mesh
		mi.material_override = _confetti_mat_gold if (i % 2 == 0) else _confetti_mat_cream
		mi.position = local_pos + Vector3(randf_range(-0.14, 0.14), randf_range(0.0, 0.06), randf_range(-0.08, 0.08))
		mi.rotation = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), randf_range(0.0, TAU))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_confetti_nodes.append({
			"node": mi,
			"vel": Vector3(randf_range(-0.85, 0.85), randf_range(1.65, 2.55), randf_range(-0.45, 0.65)),
			"t": 0.0,
			"dur": randf_range(0.45, 0.72),
		})

func get_cliff_ready_count() -> int:
	var n := 0
	for it: Dictionary in _active_items:
		var rb: RigidBody3D = it["rb"]
		if is_instance_valid(rb) and rb.position.z >= DROP_Z - 0.34 and rb.position.y < 1.15:
			n += 1
	return n
