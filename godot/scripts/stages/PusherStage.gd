class_name PusherStage
extends StageBase

## Independent 2-Tier Coin Pusher stage:
## - AnimatableBody3D oscillating top pusher shelf
## - MultiMeshInstance3D batching for ALL coins (1 draw call) and ALL elemental orbs (1 draw call)
## - Golden Fever mode (2x speed + coin cascade)
## - Strictly freezes all RigidBody3Ds when inactive (zero Jolt cost during Claw/Battle)

const MAX_ORBS := 16
const SHELF_MIN_Z := -0.82
const SHELF_MAX_Z := -0.22

var _pusher_slab: AnimatableBody3D
var _phase_t: float = 0.0
var _fever_timer: float = 0.0

var _coin_mm: MultiMeshInstance3D
var _orb_mm: MultiMeshInstance3D
var _coins: Array[RigidBody3D] = []
var _orbs: Array[Dictionary] = []  # {rb, orb_type, color}
var _items_root: Node3D
var _led_mat: StandardMaterial3D
var _vfx_root: Node3D


func _ready() -> void:
	_build_housing()
	_build_multimeshes()
	_spawn_initial_bed()
	EventBus.pusher_drop_requested.connect(_on_drop_requested)
	EventBus.pusher_fever_changed.connect(_on_fever_changed)


func _add_col_only(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	parent.add_child(cs)


func _build_housing() -> void:
	# Mount Blueprint Crimson & Brushed Brass 2-Tier Pusher GLB (7 draws, 716 tris)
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
	_vfx_root = Node3D.new()
	_vfx_root.name = "PusherVFX"
	add_child(_vfx_root)

	var brass_slab_mat := StandardMaterial3D.new()
	brass_slab_mat.albedo_color = Color("#d4ab56")
	brass_slab_mat.roughness = 0.28
	brass_slab_mat.metallic = 0.82

	var walls := StaticBody3D.new()
	walls.name = "PusherHousing"
	walls.collision_layer = 1
	walls.collision_mask = 8  # Layer 4: Pusher_Coins
	var pm := PhysicsMaterial.new()
	pm.friction = 0.24
	pm.bounce = 0.08
	walls.physics_material_override = pm
	add_child(walls)

	# Invisible exact Jolt collision walls matching pusher_cabinet_blueprint.glb
	_add_col_only(walls, Vector3(0.0, -0.06, 0.12), Vector3(2.20, 0.12, 1.64))
	_add_col_only(walls, Vector3(0.0, 0.20, -0.62), Vector3(2.20, 0.40, 0.68))
	_add_col_only(walls, Vector3(-1.14, 0.35, 0.0), Vector3(0.10, 0.90, 1.90))
	_add_col_only(walls, Vector3(1.14, 0.35, 0.0), Vector3(0.10, 0.90, 1.90))
	_add_col_only(walls, Vector3(0.0, 0.45, -0.96), Vector3(2.38, 1.10, 0.10))

	# Moving brushed-brass pusher slab (AnimatableBody3D)
	_pusher_slab = AnimatableBody3D.new()
	_pusher_slab.name = "PusherSlab"
	_pusher_slab.sync_to_physics = false
	_pusher_slab.collision_layer = 1
	_pusher_slab.collision_mask = 8
	_pusher_slab.position = Vector3(0.0, 0.12, SHELF_MIN_Z)
	add_child(_pusher_slab)
	_add_box(_pusher_slab, Vector3.ZERO, Vector3(2.14, 0.24, 0.80), brass_slab_mat)


func _build_multimeshes() -> void:
	_items_root = Node3D.new()
	_items_root.name = "PusherItems"
	add_child(_items_root)

	var max_coins := ProfileManager.profile.max_pusher_coins if ProfileManager.profile != null else 30

	# 1 draw call for all coins
	var coin_mesh := CylinderMesh.new()
	coin_mesh.top_radius = 0.118
	coin_mesh.bottom_radius = 0.118
	coin_mesh.height = 0.028
	coin_mesh.radial_segments = 16
	var coin_mat := StandardMaterial3D.new()
	coin_mat.albedo_color = Color("#f6c94d")
	coin_mat.metallic = 0.88
	coin_mat.roughness = 0.22
	coin_mesh.material = coin_mat

	_coin_mm = MultiMeshInstance3D.new()
	_coin_mm.name = "CoinsMultiMesh"
	_coin_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm_c := MultiMesh.new()
	mm_c.transform_format = MultiMesh.TRANSFORM_3D
	mm_c.mesh = coin_mesh
	mm_c.instance_count = max_coins + 16
	_coin_mm.multimesh = mm_c
	add_child(_coin_mm)

	# 1 draw call for all elemental orbs (colored per instance)
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.115
	orb_mesh.height = 0.23
	orb_mesh.radial_segments = 12
	orb_mesh.rings = 6
	var orb_mat := StandardMaterial3D.new()
	orb_mat.vertex_color_use_as_albedo = true
	orb_mat.roughness = 0.18
	orb_mat.emission_enabled = true
	orb_mat.emission = Color("#ffffff")
	orb_mat.emission_energy_multiplier = 0.35
	orb_mesh.material = orb_mat

	_orb_mm = MultiMeshInstance3D.new()
	_orb_mm.name = "OrbsMultiMesh"
	_orb_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm_o := MultiMesh.new()
	mm_o.transform_format = MultiMesh.TRANSFORM_3D
	mm_o.use_colors = true
	mm_o.mesh = orb_mesh
	mm_o.instance_count = MAX_ORBS
	_orb_mm.multimesh = mm_o
	add_child(_orb_mm)


func _spawn_initial_bed() -> void:
	var target_n := ProfileManager.profile.max_pusher_coins if ProfileManager.profile != null else 34
	var lower_n := mini(target_n, 24)
	for i in range(lower_n):
		var layer := i / 12
		var idx := i % 12
		var col := idx % 6
		var row := idx / 6
		var x := -0.80 + float(col) * 0.31 + (0.09 if layer == 1 else 0.0) + randf_range(-0.03, 0.03)
		var z := 0.02 + float(row) * 0.32 + (0.14 if layer == 1 else 0.0) + randf_range(-0.03, 0.03)
		_spawn_coin(Vector3(clampf(x, -0.92, 0.92), 0.025 + float(layer) * 0.034, clampf(z, -0.10, 0.80)))
	var upper_n := maxi(0, target_n - lower_n)
	for j in range(upper_n):
		var ucol := j % 6
		var urow := j / 6
		var ux := -0.78 + float(ucol) * 0.31 + randf_range(-0.03, 0.03)
		var uz := -0.68 + float(urow) * 0.22 + randf_range(-0.02, 0.02)
		_spawn_coin(Vector3(clampf(ux, -0.90, 0.90), 0.43, clampf(uz, -0.78, -0.34)))
	for orb_t in ["fire", "frost", "volt", "heal"]:
		_spawn_orb(orb_t, Vector3(randf_range(-0.75, 0.75), 0.18, randf_range(0.15, 0.65)))


func _spawn_coin(pos: Vector3) -> void:
	if _coins.size() >= _coin_mm.multimesh.instance_count:
		return
	var rb := RigidBody3D.new()
	rb.collision_layer = 8  # Layer 4: Pusher_Coins
	rb.collision_mask = 1 | 8
	rb.mass = 0.35
	rb.linear_damp = 0.35
	rb.angular_damp = 0.55
	var pm := PhysicsMaterial.new()
	pm.friction = 0.26
	pm.bounce = 0.06
	rb.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.118
	cyl.height = 0.028
	cs.shape = cyl
	rb.add_child(cs)
	rb.position = pos
	_items_root.add_child(rb)
	register_body(rb)
	_coins.append(rb)


func _spawn_orb(orb_type: String, pos: Vector3) -> void:
	if _orbs.size() >= MAX_ORBS:
		return
	var def: Dictionary = GameCatalog.ORB_TYPES.get(orb_type, GameCatalog.ORB_TYPES["fire"])
	var rb := RigidBody3D.new()
	rb.collision_layer = 8
	rb.collision_mask = 1 | 8
	rb.mass = 0.42
	rb.linear_damp = 0.30
	rb.angular_damp = 0.45
	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = 0.115
	cs.shape = ss
	rb.add_child(cs)
	rb.position = pos
	_items_root.add_child(rb)
	register_body(rb)
	_orbs.append({"rb": rb, "orb_type": orb_type, "color": def["color"]})


func _on_drop_requested(coin_count: int, orb_types: Array) -> void:
	for i in range(coin_count):
		_spawn_coin(Vector3(randf_range(-0.75, 0.75), 0.72 + float(i) * 0.08, randf_range(-0.48, -0.26)))
	for ot in orb_types:
		_spawn_orb(String(ot), Vector3(randf_range(-0.65, 0.65), 0.85, randf_range(-0.42, -0.22)))


func _on_fever_changed(active: bool, _gauge: float) -> void:
	if active:
		_fever_timer = 8.0
		_on_drop_requested(6, ["fire", "volt"])
		EventBus.toast_requested.emit("★ 골든 피버 발동! 푸셔 2배 가속 & 코인 폭포!", Color("#ffe040"))


func drop_manual_coin() -> void:
	if not stage_active or RunState.gold < 2:
		return
	RunState.add_gold(-2)
	_spawn_coin(Vector3(randf_range(-0.68, 0.68), 0.68, -0.34))
	AudioManager.play_sfx("hit", 1.25)


func _physics_process(delta: float) -> void:
	if not stage_active:
		return
	var speed := 2.4
	if _fever_timer > 0.0:
		_fever_timer = maxf(0.0, _fever_timer - delta)
		speed = 4.6
		if _fever_timer <= 0.0:
			RunState.fever_active = false
			RunState.fever_gauge = 0.0
			EventBus.pusher_fever_changed.emit(false, 0.0)

	_phase_t += delta * speed
	var z := lerpf(SHELF_MIN_Z, SHELF_MAX_Z, (sin(_phase_t) + 1.0) * 0.5)
	_pusher_slab.position.z = z

	# Check scored coins
	for i in range(_coins.size() - 1, -1, -1):
		var rb: RigidBody3D = _coins[i]
		if not is_instance_valid(rb):
			_coins.remove_at(i)
			continue
		if rb.position.y < -0.22 or rb.position.z > 1.05:
			var reward := 5 if _fever_timer > 0.0 else 3
			RunState.add_gold(reward)
			_spawn_drop_spark(Vector3(clampf(rb.position.x, -0.95, 0.95), -0.02, 0.96), Color("#ffd859"))
			AudioManager.play_sfx("hit", 1.35)
			EventBus.pusher_coin_scored.emit(reward)
			# Recycle coin back to upper ledge if fever or low count
			if _coins.size() <= 14:
				rb.position = Vector3(randf_range(-0.72, 0.72), 0.62, -0.36)
				rb.linear_velocity = Vector3.ZERO
			else:
				unregister_body(rb)
				rb.queue_free()
				_coins.remove_at(i)

	# Check scored elemental orbs
	for i in range(_orbs.size() - 1, -1, -1):
		var entry: Dictionary = _orbs[i]
		var rb: RigidBody3D = entry["rb"]
		if not is_instance_valid(rb):
			_orbs.remove_at(i)
			continue
		if rb.position.y < -0.22 or rb.position.z > 1.05:
			var ot: String = entry["orb_type"]
			RunState.add_orb_buff(ot)
			AudioManager.play_sfx("jackpot", 1.15)
			EventBus.pusher_orb_scored.emit(ot)
			_spawn_drop_spark(Vector3(clampf(rb.position.x, -0.95, 0.95), 0.02, 0.96), entry["color"])
			var oname: String = GameCatalog.ORB_TYPES[ot]["name"]
			EventBus.toast_requested.emit("%s 획득! 다음 전투 시작 시 자동 발동" % oname, entry["color"])
			unregister_body(rb)
			rb.queue_free()
			_orbs.remove_at(i)


func _spawn_drop_spark(pos: Vector3, col: Color) -> void:
	if _vfx_root == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.08
	tm.outer_radius = 0.14
	tm.rings = 10
	tm.ring_segments = 6
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = pos
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_root.add_child(ring)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(3.4, 3.4, 3.4), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.30)
	tw.chain().tween_callback(ring.queue_free)


func _process(_delta: float) -> void:
	if _led_mat != null:
		if _fever_timer > 0.0:
			_led_mat.emission = Color("#ffe066")
			_led_mat.emission_energy_multiplier = 1.8 + 1.2 * absf(sin(_phase_t * 5.0))
		else:
			_led_mat.emission = Color("#ffae33")
			_led_mat.emission_energy_multiplier = 0.9 + 0.65 * absf(sin(_phase_t))
	if not visible:
		return
	var hide_xf := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -50, 0))
	var mm_c := _coin_mm.multimesh
	for i in range(mm_c.instance_count):
		if i < _coins.size() and is_instance_valid(_coins[i]):
			mm_c.set_instance_transform(i, _coins[i].transform)
		else:
			mm_c.set_instance_transform(i, hide_xf)

	var mm_o := _orb_mm.multimesh
	for i in range(mm_o.instance_count):
		if i < _orbs.size() and is_instance_valid(_orbs[i]["rb"]):
			mm_o.set_instance_transform(i, (_orbs[i]["rb"] as RigidBody3D).transform)
			mm_o.set_instance_color(i, _orbs[i]["color"])
		else:
			mm_o.set_instance_transform(i, hide_xf)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = pos
	parent.add_child(cs)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
