class_name PusherRig
extends Node3D

# 3D Jolt Physics Walnut & Brass Coin/Item Pusher Machine ("Sweet Land" style)
# Sits directly in front of ClawRig in the lower-left wing.
# Pusher bar width & stroke scale dynamically with pusher_lv (1..5) via machine upgrades!

signal item_dropped(kind: String, world_pos: Vector3)
signal token_dropped(local_x: float)

const DECK_W := 2.45
const DECK_D := 2.72
const FLOOR_Y := 0.34
const DROP_Z := 1.06          # Local Z past which items tumble over the cliff into the illuminated trough
const KILL_Y := -0.05
const MAX_ITEMS := 24
const MIN_ITEMS := 15

# Upgradeable Pusher Bar Specs (Lv.1 -> Lv.5)
const WIDTH_BY_LV: Array[float] = [1.18, 1.42, 1.66, 1.90, 2.16]
const STROKE_BY_LV: Array[float] = [0.46, 0.54, 0.62, 0.70, 0.78]
const PERIOD_BY_LV: Array[float] = [2.70, 2.55, 2.40, 2.25, 2.10]

var pusher_lv: int = 1
var _push_t: float = 0.0
var _pusher_body: AnimatableBody3D
var _pusher_col: CollisionShape3D
var _pusher_mesh: MeshInstance3D
var _pusher_trim_mesh: MeshInstance3D
var _trough_glow_mat: StandardMaterial3D
var _trough_flash_t: float = 0.0
var _items_root: Node3D
var _active_items: Array[Dictionary] = []

var _mat_fire: StandardMaterial3D
var _mat_lightning: StandardMaterial3D
var _mat_frost: StandardMaterial3D
var _mat_heal: StandardMaterial3D
var _mat_gold_chest: StandardMaterial3D
var _mat_chest_trim: StandardMaterial3D
var _mat_token: StandardMaterial3D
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

func _make_mat(col: Color, rough: float = 0.65, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

func _init_materials() -> void:
	_mat_fire = _make_mat(Color("#e84b2c"), 0.36, 0.08, Color("#ff5b2e"), 1.35)
	_mat_lightning = _make_mat(Color("#2d7ef7"), 0.34, 0.12, Color("#4da3ff"), 1.45)
	_mat_frost = _make_mat(Color("#5ad2f4"), 0.32, 0.10, Color("#7ce8ff"), 1.30)
	_mat_heal = _make_mat(Color("#38b86d"), 0.36, 0.08, Color("#4be889"), 1.25)
	_mat_gold_chest = _make_mat(Color("#d99f26"), 0.32, 0.62, Color("#ffb833"), 0.45)
	_mat_chest_trim = _make_mat(Color("#5c3619"), 0.72, 0.05)
	_mat_token = _make_mat(Color("#e3bd57"), 0.25, 0.85, Color("#ffd970"), 0.30)

	_phys_orb = PhysicsMaterial.new()
	_phys_orb.friction = 0.42
	_phys_orb.bounce = 0.18
	_phys_chest = PhysicsMaterial.new()
	_phys_chest.friction = 0.52
	_phys_chest.bounce = 0.10
	_phys_token = PhysicsMaterial.new()
	_phys_token.friction = 0.46
	_phys_token.bounce = 0.12

func _add_static(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, has_col: bool = true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	if rot_deg != Vector3.ZERO:
		sb.rotation_degrees = rot_deg
	sb.collision_layer = 2
	sb.collision_mask = 0
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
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
	frame.name = "PusherCabinetFrame"
	add_child(frame)

	var m_walnut := _make_mat(Color("#6b4426"), 0.60, 0.04)
	var m_walnut_dark := _make_mat(Color("#472c18"), 0.68, 0.04)
	var m_deck := _make_mat(Color("#7f5432"), 0.54, 0.04)
	var m_brass := _make_mat(Color("#cfa64c"), 0.26, 0.82)
	_trough_glow_mat = _make_mat(Color("#f7d57c"), 0.42, 0.35, Color("#ffca58"), 1.0)

	# Main tilted wooden shelf deck (ends at z = DROP_Z so items tumble cleanly over the cliff!)
	var shelf_d: float = 2.18
	var shelf_cz: float = DROP_Z - shelf_d * 0.5
	_add_static(frame, Vector3(DECK_W - 0.16, 0.18, shelf_d), Vector3(0.0, FLOOR_Y - 0.09, shelf_cz), m_deck, Vector3(2.8, 0.0, 0.0), true)

	# Illuminated golden drop-off trough at the front (+Z)
	_add_static(frame, Vector3(DECK_W - 0.16, 0.12, 0.56), Vector3(0.0, 0.08, DROP_Z + 0.24), _trough_glow_mat, Vector3.ZERO, false)
	# Front lip outer rim
	_add_static(frame, Vector3(DECK_W + 0.12, 0.34, 0.16), Vector3(0.0, 0.17, DECK_D * 0.5 + 0.04), m_walnut_dark, Vector3.ZERO, false)
	_add_static(frame, Vector3(DECK_W + 0.04, 0.05, 0.06), Vector3(0.0, 0.35, DECK_D * 0.5 + 0.02), m_brass, Vector3.ZERO, false)

	# Back wall behind the pusher bar
	_add_static(frame, Vector3(DECK_W + 0.12, 0.72, 0.18), Vector3(0.0, FLOOR_Y + 0.28, -DECK_D * 0.5 - 0.02), m_walnut, Vector3.ZERO, true)
	_add_static(frame, Vector3(DECK_W + 0.06, 0.06, 0.08), Vector3(0.0, FLOOR_Y + 0.65, -DECK_D * 0.5 - 0.02), m_brass, Vector3.ZERO, false)

	# Left & Right raised walnut + brass side guardrails (keeps items from falling out sideways!)
	for sx: float in [-1.0, 1.0]:
		var gx: float = sx * (DECK_W * 0.5 - 0.02)
		_add_static(frame, Vector3(0.16, 0.70, DECK_D + 0.12), Vector3(gx, FLOOR_Y + 0.22, 0.0), m_walnut, Vector3.ZERO, true)
		# Brass rail rod perched on top of each side wall
		var rail := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.036
		cm.bottom_radius = 0.036
		cm.height = DECK_D
		rail.mesh = cm
		rail.material_override = m_brass
		rail.position = Vector3(gx, FLOOR_Y + 0.62, 0.0)
		rail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		frame.add_child(rail)
		# Front & back brass finial posts
		for fz: float in [-DECK_D * 0.5 + 0.06, DECK_D * 0.5 - 0.04]:
			var post := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.065
			post.mesh = sp
			post.material_override = m_brass
			post.position = Vector3(gx, FLOOR_Y + 0.64, fz)
			frame.add_child(post)

	# Subtle brass track guide strips on the back floor (shows full expandable pusher range)
	for tx: float in [-0.72, 0.0, 0.72]:
		_add_static(frame, Vector3(0.045, 0.02, 1.15), Vector3(tx, FLOOR_Y + 0.015, -0.58), m_brass, Vector3(2.8, 0.0, 0.0), false)

func _build_pusher_bar() -> void:
	_pusher_body = AnimatableBody3D.new()
	_pusher_body.name = "ReciprocatingPusherBar"
	_pusher_body.sync_to_physics = true
	_pusher_body.collision_layer = 2
	_pusher_body.collision_mask = 0
	_pusher_body.position = Vector3(0.0, FLOOR_Y + 0.15, -0.96)
	add_child(_pusher_body)

	var m_bar := _make_mat(Color("#5a371d"), 0.56, 0.08)
	var m_brass := _make_mat(Color("#deb654"), 0.24, 0.85, Color("#e8b948"), 0.18)

	_pusher_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(WIDTH_BY_LV[0], 0.26, 0.52)
	_pusher_mesh.mesh = bm
	_pusher_mesh.material_override = m_bar
	_pusher_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pusher_body.add_child(_pusher_mesh)

	# Front shining brass bulldozer bumper edge
	_pusher_trim_mesh = MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(WIDTH_BY_LV[0] + 0.04, 0.28, 0.08)
	_pusher_trim_mesh.mesh = tbm
	_pusher_trim_mesh.material_override = m_brass
	_pusher_trim_mesh.position = Vector3(0.0, 0.01, 0.25)
	_pusher_body.add_child(_pusher_trim_mesh)

	_pusher_col = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(WIDTH_BY_LV[0], 0.30, 0.56)
	_pusher_col.shape = sh
	_pusher_body.add_child(_pusher_col)

func set_pusher_level(lv: int) -> void:
	pusher_lv = clampi(lv, 1, 5)
	var w: float = WIDTH_BY_LV[pusher_lv - 1]
	if _pusher_mesh != null and _pusher_mesh.mesh is BoxMesh:
		(_pusher_mesh.mesh as BoxMesh).size = Vector3(w, 0.26, 0.52)
	if _pusher_trim_mesh != null and _pusher_trim_mesh.mesh is BoxMesh:
		(_pusher_trim_mesh.mesh as BoxMesh).size = Vector3(w + 0.04, 0.28, 0.08)
	if _pusher_col != null and _pusher_col.shape is BoxShape3D:
		(_pusher_col.shape as BoxShape3D).size = Vector3(w, 0.30, 0.56)

func get_pusher_width_ratio() -> int:
	return int(round((WIDTH_BY_LV[pusher_lv - 1] / WIDTH_BY_LV[4]) * 100.0))

func populate_initial_pile() -> void:
	clear_items()
	# Spawn 2 shimmering golden jackpot chests near the front edge
	_spawn_collectible("jackpot_gear", Vector3(-0.46, FLOOR_Y + 0.22, 0.72))
	_spawn_collectible("jackpot_gear", Vector3(0.46, FLOOR_Y + 0.22, 0.74))
	# Fill the deck with 16 glowing origami skill orbs (fire, lightning, frost, heal)
	var kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	for i in range(16):
		var row: int = i / 4
		var col: int = i % 4
		var lx: float = -0.78 + float(col) * 0.52 + randf_range(-0.08, 0.08)
		var lz: float = -0.32 + float(row) * 0.34 + randf_range(-0.05, 0.05)
		var k: String = kinds[(i + randi() % 2) % kinds.size()]
		_spawn_collectible(k, Vector3(lx, FLOOR_Y + 0.24 + randf_range(0.0, 0.14), lz))

func refill_if_low() -> void:
	var chest_cnt := 0
	for it in _active_items:
		if String(it["kind"]) == "jackpot_gear":
			chest_cnt += 1
	if chest_cnt < 2 and _active_items.size() < MAX_ITEMS:
		_spawn_collectible("jackpot_gear", Vector3(randf_range(-0.68, 0.68), FLOOR_Y + 0.95, -0.35))
	var kinds: Array[String] = ["fire", "lightning", "frost", "heal"]
	var safety := 0
	while _active_items.size() < MIN_ITEMS and safety < 10:
		safety += 1
		var k: String = kinds[randi() % kinds.size()]
		_spawn_collectible(k, Vector3(randf_range(-0.82, 0.82), FLOOR_Y + 0.90 + float(safety) * 0.08, randf_range(-0.48, -0.18)))

func clear_items() -> void:
	for it in _active_items:
		var rb: RigidBody3D = it["rb"]
		if is_instance_valid(rb):
			rb.queue_free()
	_active_items.clear()

func drop_pusher_token(local_x: float, count: int = 1) -> void:
	var cx: float = clampf(local_x, -0.92, 0.92)
	for i in range(count):
		var ox: float = cx + (float(i) - float(count - 1) * 0.5) * 0.16
		_spawn_collectible("coin_weight", Vector3(clampf(ox, -0.94, 0.94), FLOOR_Y + 1.15 + float(i) * 0.18, -0.52))
	token_dropped.emit(cx)

func _spawn_collectible(kind: String, local_pos: Vector3) -> void:
	if _active_items.size() >= MAX_ITEMS:
		# Recycle oldest non-chest coin_weight first if full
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
	rb.linear_damp = 0.45
	rb.angular_damp = 0.65

	if kind == "jackpot_gear":
		rb.mass = 1.65
		rb.physics_material_override = _phys_chest
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.32, 0.24, 0.26)
		cs.shape = sh
		rb.add_child(cs)
		var body_m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.32, 0.22, 0.26)
		body_m.mesh = bm
		body_m.material_override = _mat_gold_chest
		body_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(body_m)
		var band_m := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(0.34, 0.05, 0.28)
		band_m.mesh = bbm
		band_m.material_override = _mat_chest_trim
		rb.add_child(band_m)
	elif kind == "coin_weight":
		rb.mass = 2.40
		rb.physics_material_override = _phys_token
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.17
		sh.height = 0.11
		cs.shape = sh
		rb.add_child(cs)
		var cm := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.17
		mesh.bottom_radius = 0.17
		mesh.height = 0.11
		mesh.radial_segments = 12
		cm.mesh = mesh
		cm.material_override = _mat_token
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(cm)
	else:
		# Glowing origami polyhedral battle skill orb (fire, lightning, frost, heal)
		rb.mass = 1.05
		rb.physics_material_override = _phys_orb
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.165
		cs.shape = sh
		rb.add_child(cs)
		var om := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.168
		sm.height = 0.336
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

func _physics_process(delta: float) -> void:
	# Reciprocate the brass pusher bar smoothly along Z
	var period: float = PERIOD_BY_LV[pusher_lv - 1]
	var stroke: float = STROKE_BY_LV[pusher_lv - 1]
	_push_t += delta
	var phase_01: float = 0.5 - 0.5 * cos((_push_t / period) * TAU)
	var base_z: float = -0.96
	_pusher_body.position = Vector3(0.0, FLOOR_Y + 0.15, base_z + phase_01 * stroke)

	if _trough_flash_t > 0.0:
		_trough_flash_t = maxf(0.0, _trough_flash_t - delta * 2.8)
		_trough_glow_mat.emission_energy_multiplier = 1.0 + _trough_flash_t * 2.6

	# Check dropped items tumbling past the front drop cliff
	for i in range(_active_items.size() - 1, -1, -1):
		var it: Dictionary = _active_items[i]
		var rb: RigidBody3D = it["rb"]
		if not is_instance_valid(rb):
			_active_items.remove_at(i)
			continue
		it["age"] = float(it["age"]) + delta
		var p: Vector3 = rb.position
		if p.z > DROP_Z + 0.12 or p.y < KILL_Y:
			var kind: String = String(it["kind"])
			var wpos: Vector3 = rb.global_position
			rb.queue_free()
			_active_items.remove_at(i)
			if kind != "coin_weight":
				_trough_flash_t = 1.0
				item_dropped.emit(kind, wpos)
			else:
				# Coin weight tumbling off refunds 1G or triggers subtle flash
				_trough_flash_t = 0.4
		elif absf(p.x) > DECK_W * 0.55:
			# Safety cleanup if an orb somehow escaped sideways
			rb.queue_free()
			_active_items.remove_at(i)
