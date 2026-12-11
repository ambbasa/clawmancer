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
const MAX_ITEMS := 26
const MIN_ITEMS := 16

# Upgradeable Pusher Bar Specs (Lv.1 -> Lv.5)
const WIDTH_BY_LV: Array[float] = [1.18, 1.42, 1.66, 1.90, 2.16]
const STROKE_BY_LV: Array[float] = [0.46, 0.54, 0.62, 0.70, 0.78]
const PERIOD_BY_LV: Array[float] = [2.80, 2.65, 2.50, 2.35, 2.20]

var pusher_lv: int = 1
var _push_t: float = 0.0
var _nudge_t: float = 0.0
var _current_leak: Color = Color("#7a7066")
var _pusher_body: AnimatableBody3D
var _pusher_col: CollisionShape3D
var _pusher_mesh: MeshInstance3D
var _pusher_trim_mesh: MeshInstance3D
var _trough_glow_mat: StandardMaterial3D
var _trough_flash_t: float = 0.0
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

func _make_paper_mat(tex_name: String, fallback_col: Color, tint: Color = Color.WHITE) -> Material:
	var tex := PapercraftStructures.get_pc_tex(tex_name)
	if tex == null:
		tex = PixelHeroArt.get_washi_paper_texture(fallback_col)
	return PapercraftBuilder.make_glb_shader_mat(tex, _current_leak, tint)

func _make_orb_mat(tex_name: String, soft_tint: Color) -> StandardMaterial3D:
	var tex := PapercraftStructures.get_pc_tex(tex_name)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color.WHITE
	m.roughness = 0.94
	m.metallic = 0.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.emission_enabled = true
	m.emission = soft_tint
	m.emission_energy_multiplier = 0.06
	return m

func _init_materials() -> void:
	_mat_deck = _make_paper_mat("pusher_deck_card.png", Color.WHITE)
	_mat_wall = _make_paper_mat("pusher_wall_kraft.png", Color.WHITE)
	_mat_bar = _make_paper_mat("pusher_bar_card.png", Color.WHITE)
	_mat_chest = _make_paper_mat("pusher_chest_card.png", Color.WHITE)
	_mat_brass_card = PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#cbb38c")), _current_leak, Color.WHITE)

	_mat_fire = _make_orb_mat("orb_fire_paper.png", Color("#c25b42"))
	_mat_lightning = _make_orb_mat("orb_lightning_paper.png", Color("#567494"))
	_mat_frost = _make_orb_mat("orb_frost_paper.png", Color("#7ea6ad"))
	_mat_heal = _make_orb_mat("orb_heal_paper.png", Color("#8ca374"))
	_mat_token = _make_paper_mat("coin_brass_paper.png", Color("#e2be76"))

	_phys_orb = PhysicsMaterial.new()
	_phys_orb.friction = 0.72
	_phys_orb.bounce = 0.08
	_phys_chest = PhysicsMaterial.new()
	_phys_chest.friction = 0.68
	_phys_chest.bounce = 0.06
	_phys_token = PhysicsMaterial.new()
	_phys_token.friction = 0.56
	_phys_token.bounce = 0.08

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

	_trough_glow_mat = StandardMaterial3D.new()
	_trough_glow_mat.albedo_color = Color("#c8a978")
	_trough_glow_mat.roughness = 0.94
	_trough_glow_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_trough_glow_mat.emission_enabled = true
	_trough_glow_mat.emission = Color("#d9a44e")
	_trough_glow_mat.emission_energy_multiplier = 0.18

	# Main gently tilted printed cardstock deck (ends at z = DROP_Z so items tumble over the cliff!)
	var shelf_d: float = 2.22
	var shelf_cz: float = DROP_Z - shelf_d * 0.5
	_add_static_card(frame, Vector3(DECK_W - 0.16, 0.18, shelf_d), Vector3(0.0, FLOOR_Y - 0.09, shelf_cz), _mat_deck, Vector3(1.1, 0.0, 0.0), true)

	# Warm golden paper drop-off trough at the front (+Z)
	_add_static_card(frame, Vector3(DECK_W - 0.16, 0.12, 0.56), Vector3(0.0, 0.08, DROP_Z + 0.24), _trough_glow_mat, Vector3.ZERO, false)
	# Front kraft outer lip with brass paper trim
	_add_static_card(frame, Vector3(DECK_W + 0.14, 0.34, 0.16), Vector3(0.0, 0.17, DECK_D * 0.5 + 0.04), _mat_wall, Vector3.ZERO, false)
	_add_static_card(frame, Vector3(DECK_W + 0.08, 0.055, 0.07), Vector3(0.0, 0.35, DECK_D * 0.5 + 0.02), _mat_brass_card, Vector3.ZERO, false)

	# Seamless upper rear deck extension bridging PusherRig flush against ClawRig's front pedestal (world z = -0.46, zero gap!)
	var ext_d: float = 1.12
	var ext_cz: float = -1.10 - ext_d * 0.5
	_add_static_card(frame, Vector3(DECK_W - 0.16, 0.18, ext_d), Vector3(0.0, FLOOR_Y - 0.07, ext_cz), _mat_deck, Vector3.ZERO, false)
	# Invisible physics backstop behind pusher bar (keeps existing Jolt PusherRig containment intact!)
	var back_col := StaticBody3D.new()
	back_col.position = Vector3(0.0, FLOOR_Y + 0.16, -DECK_D * 0.5 - 0.02)
	back_col.collision_layer = 2
	back_col.collision_mask = 0
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new(); bsh.size = Vector3(DECK_W + 0.14, 0.48, 0.18)
	bcs.shape = bsh
	back_col.add_child(bcs)
	frame.add_child(back_col)
	# Visual back wall flush with ClawRig front pedestal
	_add_static_card(frame, Vector3(DECK_W + 0.14, 0.48, 0.18), Vector3(0.0, FLOOR_Y + 0.16, -2.18), _mat_wall, Vector3.ZERO, false)
	_add_static_card(frame, Vector3(DECK_W + 0.08, 0.06, 0.08), Vector3(0.0, FLOOR_Y + 0.42, -2.18), _mat_brass_card, Vector3.ZERO, false)

	# Left & Right Concept 2 Sandstone Battlement Walls + Die-Cut Crenellation Cutout Strips (extended flush to ClawRig!)
	var pcut_tex := PapercraftStructures.get_pc_tex("pusher_wall_cutout.png")
	var pcut_mat := StandardMaterial3D.new()
	pcut_mat.albedo_texture = pcut_tex
	pcut_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	pcut_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pcut_mat.alpha_scissor_threshold = 0.5
	pcut_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pcut_mat.roughness = 0.94
	pcut_mat.metallic = 0.0
	pcut_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	pcut_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var wall_full_d: float = DECK_D + 0.94
	var wall_cz: float = -0.41
	for sx: float in [-1.0, 1.0]:
		var gx: float = sx * (DECK_W * 0.5 - 0.02)
		_add_static_card(frame, Vector3(0.14, 0.62, wall_full_d), Vector3(gx, FLOOR_Y + 0.18, wall_cz), _mat_wall, Vector3.ZERO, true)
		var wcut := MeshInstance3D.new()
		var wq := QuadMesh.new()
		wq.size = Vector2(wall_full_d + 0.06, 0.96)
		wcut.mesh = wq
		wcut.material_override = pcut_mat
		wcut.position = Vector3(gx + sx * 0.08, FLOOR_Y + 0.34, wall_cz)
		wcut.rotation_degrees.y = 90.0
		frame.add_child(wcut)

func _build_pusher_bar() -> void:
	_pusher_body = AnimatableBody3D.new()
	_pusher_body.name = "ReciprocatingPusherBar"
	_pusher_body.sync_to_physics = true
	_pusher_body.collision_layer = 2
	_pusher_body.collision_mask = 0
	_pusher_body.position = Vector3(0.0, FLOOR_Y + 0.16, -0.96)
	add_child(_pusher_body)

	_pusher_mesh = MeshInstance3D.new()
	_pusher_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(WIDTH_BY_LV[0], 0.28, 0.52))
	_pusher_mesh.material_override = _mat_bar
	_pusher_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pusher_body.add_child(_pusher_mesh)

	# Front printed brass-card bumper lip
	_pusher_trim_mesh = MeshInstance3D.new()
	_pusher_trim_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(WIDTH_BY_LV[0] + 0.05, 0.30, 0.09))
	_pusher_trim_mesh.material_override = _mat_brass_card
	_pusher_trim_mesh.position = Vector3(0.0, 0.01, 0.25)
	_pusher_body.add_child(_pusher_trim_mesh)

	_pusher_col = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(WIDTH_BY_LV[0], 0.32, 0.58)
	_pusher_col.shape = sh
	_pusher_body.add_child(_pusher_col)

func set_pusher_level(lv: int) -> void:
	pusher_lv = clampi(lv, 1, 5)
	var w: float = WIDTH_BY_LV[pusher_lv - 1]
	if _pusher_mesh != null:
		_pusher_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(w, 0.28, 0.52))
	if _pusher_trim_mesh != null:
		_pusher_trim_mesh.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(w + 0.05, 0.30, 0.09))
	if _pusher_col != null and _pusher_col.shape is BoxShape3D:
		(_pusher_col.shape as BoxShape3D).size = Vector3(w, 0.32, 0.58)

func get_pusher_width_ratio() -> int:
	return int(round((WIDTH_BY_LV[pusher_lv - 1] / WIDTH_BY_LV[4]) * 100.0))

func populate_initial_pile() -> void:
	clear_items()
	# 2 handcrafted papercraft oak-and-brass treasure chests clearly showcased near the front cliff
	_spawn_collectible("jackpot_gear", Vector3(-0.54, FLOOR_Y + 0.15, 0.72))
	_spawn_collectible("jackpot_gear", Vector3(0.54, FLOOR_Y + 0.15, 0.72))
	# 4 die-cut brass paper coins spaced cleanly around the mid-front deck
	for cx_c: float in [-0.78, -0.18, 0.18, 0.78]:
		_spawn_collectible("coin_weight", Vector3(cx_c, FLOOR_Y + 0.10, 0.42 + randf_range(-0.05, 0.05)))
	# 10 cleanly spaced folded-origami skill orbs across the mid/back shelf (zero burying!)
	var kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	for i in range(10):
		var row: int = i / 5
		var col: int = i % 5
		var lx: float = -0.80 + float(col) * 0.40 + randf_range(-0.04, 0.04)
		var lz: float = -0.32 + float(row) * 0.36 + randf_range(-0.04, 0.04)
		var k: String = kinds[(i + row) % kinds.size()]
		_spawn_collectible(k, Vector3(lx, FLOOR_Y + 0.18 + randf_range(0.0, 0.06), lz))

func refill_if_low() -> void:
	var chest_cnt := 0
	for it in _active_items:
		if String(it["kind"]) == "jackpot_gear":
			chest_cnt += 1
	if chest_cnt < 2 and _active_items.size() < MAX_ITEMS:
		_spawn_collectible("jackpot_gear", Vector3(randf_range(-0.62, 0.62), FLOOR_Y + 0.85, -0.32))
	var kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	var safety := 0
	while _active_items.size() < MIN_ITEMS and safety < 10:
		safety += 1
		var k: String = kinds[randi() % kinds.size()]
		_spawn_collectible(k, Vector3(randf_range(-0.78, 0.78), FLOOR_Y + 0.82 + float(safety) * 0.08, randf_range(-0.44, -0.16)))

func clear_items() -> void:
	for it in _active_items:
		var rb: RigidBody3D = it["rb"]
		if is_instance_valid(rb):
			rb.queue_free()
	_active_items.clear()

func drop_pusher_token(local_x: float, count: int = 1) -> void:
	var cx: float = clampf(local_x, -0.88, 0.88)
	for i in range(count):
		var ox: float = cx + (float(i) - float(count - 1) * 0.5) * 0.16
		_spawn_collectible("coin_weight", Vector3(clampf(ox, -0.90, 0.90), FLOOR_Y + 1.05 + float(i) * 0.18, -0.50))
	token_dropped.emit(cx)

func feed_from_left_chute(kind_hint: String = "coin_weight") -> void:
	# Physically drops items arriving from ClawRig's unified front-right ramp onto the back-right of the pusher deck!
	var drop_x: float = randf_range(0.42, 0.78)
	_spawn_collectible("coin_weight", Vector3(drop_x, FLOOR_Y + 1.25, -0.58))
	var skill_kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	var bonus_k: String = kind_hint if skill_kinds.has(kind_hint) else skill_kinds[randi() % skill_kinds.size()]
	_spawn_collectible(bonus_k, Vector3(drop_x + 0.18, FLOOR_Y + 1.48, -0.46))
	token_dropped.emit(drop_x)

func _spawn_collectible(kind: String, local_pos: Vector3) -> void:
	if _active_items.size() >= MAX_ITEMS:
		for i in range(_active_items.size()):
			if String(_active_items[i]["kind"]) == "coin_weight":
				var old_rb: RigidBody3D = _active_items[i]["rb"]
				if is_instance_valid(old_rb):
					old_rb.queue_free()
				_active_items.remove_at(i)
				break
	if _active_items.size() >= MAX_ITEMS:
		return

	var rb := RigidBody3D.new()
	rb.position = local_pos
	rb.collision_layer = 4
	rb.collision_mask = 2 | 4
	rb.linear_damp = 0.72
	rb.angular_damp = 1.45

	if kind == "jackpot_gear":
		rb.mass = 1.75
		rb.physics_material_override = _phys_chest
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.34, 0.26, 0.28)
		cs.shape = sh
		rb.add_child(cs)
		var body_m := MeshInstance3D.new()
		body_m.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.34, 0.26, 0.28))
		body_m.material_override = _mat_chest
		body_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(body_m)
	elif kind == "coin_weight":
		rb.mass = 2.65
		rb.physics_material_override = _phys_token
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.148
		sh.height = 0.08
		cs.shape = sh
		rb.add_child(cs)
		var cm := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.148
		mesh.bottom_radius = 0.148
		mesh.height = 0.08
		mesh.radial_segments = 10
		cm.mesh = mesh
		cm.material_override = _mat_token
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(cm)
	else:
		# Folded origami polyhedral battle skill orb (fire, lightning, frost, heal)
		rb.mass = 1.10
		rb.physics_material_override = _phys_orb
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.23, 0.23, 0.23)
		cs.shape = sh
		rb.add_child(cs)
		var om := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.146
		sm.height = 0.292
		sm.radial_segments = 6
		sm.rings = 3
		om.mesh = sm
		match kind:
			"fire": om.material_override = _mat_fire
			"lightning": om.material_override = _mat_lightning
			"frost": om.material_override = _mat_frost
			_: om.material_override = _mat_heal
		om.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(om)

	_items_root.add_child(rb)
	_active_items.append({"rb": rb, "kind": kind, "age": 0.0})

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
	var base_z: float = -0.96
	_pusher_body.position = Vector3(0.0, FLOOR_Y + 0.16, base_z + phase_01 * stroke + nudge_extra)

	if _trough_flash_t > 0.0:
		_trough_flash_t = maxf(0.0, _trough_flash_t - delta * 2.8)
		_trough_glow_mat.emission_energy_multiplier = 0.75 + _trough_flash_t * 2.4

	for i in range(_active_items.size() - 1, -1, -1):
		var it: Dictionary = _active_items[i]
		var rb: RigidBody3D = it["rb"]
		if not is_instance_valid(rb):
			_active_items.remove_at(i)
			continue
		it["age"] = float(it["age"]) + delta
		var p: Vector3 = rb.position
		if p.z > DROP_Z + 0.14 or p.y < KILL_Y:
			var kind: String = String(it["kind"])
			var wpos: Vector3 = rb.global_position
			rb.queue_free()
			_active_items.remove_at(i)
			if kind != "coin_weight":
				_trough_flash_t = 1.0
				item_dropped.emit(kind, wpos)
			else:
				_trough_flash_t = 0.35
		elif absf(p.x) > DECK_W * 0.56:
			rb.queue_free()
			_active_items.remove_at(i)
