class_name BattleStage
extends StageBase

## Independent 5x4 Tactical Auto-Battler stage:
## - Clean checkerboard board batched with MultiMeshInstance3D (1 draw call for all 20 tiles!)
## - Rigged 3D heroes & enemies (using battle_rigged/*.glb) with squash-and-stretch attack lunge + hit-stop
## - 4 core synergies (철벽/화염/빙결/번개) + Pusher Elemental Orb start-of-battle bursts
## - 30-second punchy wave resolution + Boss waves (Red Stamp, Shred Roller)

const COLS := 5
const ROWS := 4
const TILE_SIZE := 0.630

var _tiles_mm: MultiMeshInstance3D
var _units_root: Node3D
var _vfx_root: Node3D
var _model_cache: Dictionary = {}

var _actors: Array[Dictionary] = []  # Runtime combat actors
var _field_drops: Array[Dictionary] = []
var _drop_wave_gems: int = 0
var _drop_wave_fragments: int = 0
var _boss_wave_bonus_pending: bool = false
var _drops_root: Node3D
var _in_battle: bool = false
var _battle_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _speed_mult: float = 1.0
const DROP_PICKUP_RADIUS := 0.72
var _prep_phase: bool = false
var _drag_uid: int = -1
var _selected_uid: int = -1
var _press_screen_pos: Vector2 = Vector2.ZERO
var _select_ring: MeshInstance3D
var _drag_plane := Plane(Vector3.UP, 0.0)
const BENCH_DROP_MAX_X := -1.55


func _ready() -> void:
	_build_board()
	_units_root = Node3D.new()
	_units_root.name = "BattleUnits"
	add_child(_units_root)
	_vfx_root = Node3D.new()
	_vfx_root.name = "BattleVFX"
	add_child(_vfx_root)
	_drops_root = Node3D.new()
	_drops_root.name = "BattleFieldDrops"
	add_child(_drops_root)

	EventBus.roster_changed.connect(_on_roster_changed)
	EventBus.wave_changed.connect(func(_w): _refresh_prep_preview())
	EventBus.battle_start_requested.connect(start_battle)
	EventBus.phase_changed.connect(func(p, _prev):
		_prep_phase = stage_active and not _in_battle and p == "PREP"
		_selected_uid = -1
		_update_select_ring()
	)
	EventBus.unit_acquired.connect(func(_uid: String, merged: bool):
		if merged:
			_spawn_vfx_ring(Vector3(0.0, 0.25, 0.0), Color("#ffd859"), 0.4, 4.2, 0.55)
	)
	_refresh_prep_preview()


func _build_board() -> void:
	# Artisan Walnut & Brushed Brass Tabletop Diorama Board (4 draws, 852 tris)
	var board_scene: PackedScene = load("res://assets/stage_modular/battle_board_artisan.glb")
	if board_scene != null:
		var bmodel := board_scene.instantiate()
		bmodel.name = "ArtisanBattleBoard"
		add_child(bmodel)
		for child in bmodel.find_children("*", "MeshInstance3D", true, false):
			(child as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
	var oz := (float(gp.y) - float(ROWS - 1) * 0.5) * TILE_SIZE
	return Vector3(ox, 0.0, oz)


func set_speed_multiplier(mult: float) -> void:
	_speed_mult = clampf(mult, 1.0, 2.0)


func _on_roster_changed() -> void:
	if not _in_battle:
		_refresh_prep_preview()


func _clear_actors() -> void:
	for a in _actors:
		var root_node: Node3D = a["node"]
		if is_instance_valid(root_node):
			root_node.queue_free()
	_actors.clear()
	_clear_field_drops()


func _clear_field_drops() -> void:
	for d in _field_drops:
		var n: Node3D = d.get("node")
		if is_instance_valid(n):
			n.queue_free()
	_field_drops.clear()


func get_field_drop_count() -> int:
	return _field_drops.size()


func _refresh_prep_preview(include_bench: bool = true) -> void:
	_clear_actors()
	# Spawn deployed heroes on left side (cols 0-1)
	for u in RunState.get_deployed_units():
		var uid_key: String = u["unit_id"]
		var star: int = int(u["star"])
		var gp: Vector2i = u["grid_pos"]
		var act := _spawn_actor(true, uid_key, star, grid_to_local(gp))
		act["roster_uid"] = int(u["uid"])
	if include_bench:
		# Compact 2-column x 3-row bench rack on left keeps all 6 bench units inside camera frame
		var b := 0
		for u in RunState.get_bench_units():
			var uid_key: String = u["unit_id"]
			var star: int = int(u["star"])
			var b_col := b / 3
			var b_row := b % 3
			var bench_pos := Vector3(-1.92 - float(b_col) * 0.54, 0.0, -0.68 + float(b_row) * 0.68)
			b += 1
			var act_b := _spawn_actor(true, uid_key, star, bench_pos)
			act_b["roster_uid"] = int(u["uid"])
			act_b["bench_preview"] = true
	_update_select_ring()

	# Spawn wave enemies preview on right side (cols 3-4)
	var enemies := GameCatalog.get_wave_enemies(RunState.wave)
	if TutorialManager.tutorial_wave_rules():
		enemies = ["enemy_dust", "enemy_dust"]
	for i in range(enemies.size()):
		var eid: String = enemies[i]
		var col := 4 if i % 2 == 0 else 3
		var row := i % ROWS
		_spawn_actor(false, eid, 1, grid_to_local(Vector2i(col, row)))


func _spawn_actor(is_ally: bool, def_id: String, star: int, pos: Vector3) -> Dictionary:
	var def: Dictionary = GameCatalog.UNITS[def_id] if is_ally else GameCatalog.ENEMIES[def_id]
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = PI * 0.5 if is_ally else -PI * 0.5
	_units_root.add_child(holder)

	# Always use full 3D battle_glb so mobile web_phone allies render with full 3D geometry & textures
	var glb_path: String = String(def["battle_glb"])
	var model := _instantiate_model(glb_path)
	var base_scale := float(def.get("scale", 0.85)) * 0.72 * (1.0 + float(star - 1) * 0.16)
	if model != null:
		model.scale = Vector3.ONE * base_scale
		holder.add_child(model)
	else:
		var fb := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.24
		cm.height = 0.72
		fb.mesh = cm
		fb.position.y = 0.36
		holder.add_child(fb)

	# Gold-framed billboard HP bar (1 draw call via hp_bar_frame.gdshader)
	var is_boss_unit := bool(def.get("is_boss", false))
	var hp_bar := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.76, 0.115) if is_boss_unit else Vector2(0.60, 0.095)
	hp_bar.mesh = qm
	if ResourceLoader.exists("res://scripts/shaders/hp_bar_frame.gdshader"):
		var hsm := ShaderMaterial.new()
		hsm.shader = load("res://scripts/shaders/hp_bar_frame.gdshader")
		hsm.set_shader_parameter("fill_ratio", 1.0)
		hsm.set_shader_parameter("fill_color", Color("#3be274") if is_ally else (Color("#ff3b4a") if is_boss_unit else Color("#e64c4c")))
		hsm.set_shader_parameter("border_color", Color("#ffd859") if (is_boss_unit or star >= 2) else Color("#c99d45"))
		hp_bar.material_override = hsm
	else:
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color("#46e078") if is_ally else Color("#e64c4c")
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hp_bar.material_override = hm
	hp_bar.position = Vector3(0.0, 1.05 * base_scale + 0.20, 0.0)
	hp_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(hp_bar)
	if is_boss_unit or star >= 2:
		var badge := Label3D.new()
		badge.text = "BOSS" if is_boss_unit else ("★★★" if star >= 3 else "★★")
		badge.font_size = 28 if is_boss_unit else 24
		badge.pixel_size = 0.0055
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.modulate = Color("#ff5c5c") if is_boss_unit else Color("#ffe270")
		badge.outline_modulate = Color("#18100c")
		badge.outline_size = 8
		badge.position = hp_bar.position + Vector3(0.0, 0.14, 0.0)
		holder.add_child(badge)

	var star_mult := 1.0 + float(star - 1) * 0.65
	var max_hp := int(roundf(float(def["hp"]) * star_mult))
	var atk := int(roundf(float(def["atk"]) * star_mult))
	var actor := {
		"ally": is_ally,
		"id": def_id,
		"star": star,
		"node": holder,
		"model": model,
		"hp_bar": hp_bar,
		"max_hp": max_hp,
		"hp": max_hp,
		"shield": 0,
		"atk": atk,
		"range": float(def["range"]),
		"aps": float(def["aps"]),
		"cd": randf_range(0.05, 0.25),
		"slow_t": 0.0,
		"gem_slow_t": 0.0,
		"lunge_t": 0.0,
		"is_boss": bool(def.get("is_boss", false)),
		"phase2_triggered": false,
		"telegraph_t": 0.0,
		"alive": true,
	}
	_actors.append(actor)
	return actor


func _apply_rim_shader(node: Node, rim_col: Color, energy: float) -> void:
	if not ResourceLoader.exists("res://scripts/shaders/hero_rim_glow.gdshader"):
		return
	var sh := load("res://scripts/shaders/hero_rim_glow.gdshader") as Shader
	if sh == null:
		return
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("rim_color", rim_col)
	sm.set_shader_parameter("rim_energy", energy)
	for ch in node.find_children("*", "MeshInstance3D", true, false):
		(ch as MeshInstance3D).material_override = sm


func _instantiate_model(path: String) -> Node3D:
	if not _model_cache.has(path):
		_model_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var ps: PackedScene = _model_cache[path]
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	if inst != null and ProfileManager.profile != null and not ProfileManager.profile.enable_shadows:
		_strip_shadows(inst)
	return inst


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
	var marker := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	marker.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffd859")
	mat.emission_enabled = true
	mat.emission = Color("#ffd859")
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = mat
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.position = Vector3(world_pos.x, 0.22, world_pos.z)
	_drops_root.add_child(marker)
	payload["node"] = marker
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
	var marker := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	marker.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffd859")
	mat.emission_enabled = true
	mat.emission = Color("#ffd859")
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = mat
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.position = Vector3(world_pos.x, 0.22, world_pos.z)
	_drops_root.add_child(marker)
	payload["node"] = marker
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
	if is_instance_valid(n):
		n.queue_free()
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


func start_battle() -> void:
	_selected_uid = -1
	_refresh_prep_preview(false)
	_in_battle = true
	_battle_timer = 0.0
	_hitstop_timer = 0.0
	_drop_wave_gems = 0
	_drop_wave_fragments = 0
	_boss_wave_bonus_pending = PusherItemsBalance.is_drop_boss_wave(RunState.wave)

	# Apply 4 core synergies
	var syn := RunState.compute_active_synergies()
	var iron_lv: int = int(syn.get("iron", 0))
	var volt_lv: int = int(syn.get("volt", 0))
	for a in _actors:
		if a["ally"]:
			if iron_lv >= 2:
				a["max_hp"] = int(roundf(float(a["max_hp"]) * (1.25 if iron_lv < 4 else 1.55)))
				a["hp"] = a["max_hp"]
			if volt_lv >= 2:
				a["aps"] = float(a["aps"]) * (1.20 if volt_lv < 4 else 1.45)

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

	# Trigger Pusher Elemental Orb Start-of-Battle Bursts!
	var orbs := RunState.consume_pending_orbs()
	var fire_n := int(orbs.get("fire", 0))
	var frost_n := int(orbs.get("frost", 0))
	var volt_n := int(orbs.get("volt", 0))
	var heal_n := int(orbs.get("heal", 0))
	# Balanced enemy wave scaling across Waves 1..5
	var enemy_scale := 1.0 + float(maxi(0, RunState.wave - 1)) * 0.08
	for a in _actors:
		if not a["ally"]:
			a["max_hp"] = int(roundf(float(a["max_hp"]) * enemy_scale))
			a["hp"] = a["max_hp"]
			a["atk"] = int(roundf(float(a["atk"]) * (1.0 + float(maxi(0, RunState.wave - 1)) * 0.05)))
	if TutorialManager.tutorial_wave_rules():
		for a in _actors:
			if not a["ally"]:
				a["max_hp"] = maxi(24, int(float(a["max_hp"]) * 0.22))
				a["hp"] = a["max_hp"]
				a["atk"] = maxi(3, int(float(a["atk"]) * 0.28))

	if fire_n + frost_n + volt_n + heal_n > 0:
		var fire_def: Dictionary = PusherItemsBalance.ORB_TYPES["fire"]
		var frost_def: Dictionary = PusherItemsBalance.ORB_TYPES["frost"]
		var volt_def: Dictionary = PusherItemsBalance.ORB_TYPES["volt"]
		var heal_def: Dictionary = PusherItemsBalance.ORB_TYPES["heal"]
		for a in _actors:
			if a["ally"]:
				if volt_n > 0:
					a["aps"] = float(a["aps"]) * (1.0 + float(volt_def["value_per_gem"]) * float(volt_n))
				if heal_n > 0:
					var sh: int = int(roundf(float(a["max_hp"]) * float(heal_def["value_per_gem"]) * float(heal_n)))
					a["shield"] = int(a["shield"]) + sh
			else:
				if fire_n > 0:
					_damage_actor(a, int(roundf(float(a["max_hp"]) * float(fire_def["value_per_gem"]) * float(fire_n))))
				if frost_n > 0:
					a["gem_slow_t"] = float(frost_def["duration_s_per_gem"]) * float(frost_n)
		if fire_n > 0: _spawn_vfx_ring(Vector3(0.0, 0.18, 0.0), Color("#ff6b35"), 0.5, 5.2, 0.52)
		if frost_n > 0: _spawn_vfx_ring(Vector3(0.0, 0.22, 0.0), Color("#60d8ff"), 0.5, 5.2, 0.56)
		if volt_n > 0: _spawn_vfx_ring(Vector3(0.0, 0.26, 0.0), Color("#ffd93d"), 0.5, 5.2, 0.48)
		if heal_n > 0: _spawn_vfx_ring(Vector3(0.0, 0.30, 0.0), Color("#4ade80"), 0.5, 5.2, 0.52)
		EventBus.camera_shake_requested.emit(0.32)
		AudioManager.play_sfx("crit", 1.0)
		EventBus.toast_requested.emit("푸셔 원소 오브 버프 발동! (화%d/빙%d/번%d/치%d)" % [fire_n, frost_n, volt_n, heal_n], Color("#ff9840"))
		TutorialManager.notify_orb_used_in_battle()

	AudioManager.play_bgm("bgm_boss" if RunState.wave in [3, 5] else "bgm_workshop")
	EventBus.pending_orbs_changed.emit()


func _process(delta: float) -> void:
	if not stage_active or not _in_battle:
		return
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return
	var dt := delta * _speed_mult
	_battle_timer += dt

	var allies_alive := 0
	var enemies_alive := 0
	var syn := RunState.compute_active_synergies()

	for a in _actors:
		if not bool(a["alive"]) or bool(a.get("bench_preview", false)):
			continue
		if a["ally"]:
			allies_alive += 1
		else:
			enemies_alive += 1

		# Squash-and-stretch lunge recovery (game-feel)
		if float(a["lunge_t"]) > 0.0:
			a["lunge_t"] = maxf(0.0, float(a["lunge_t"]) - dt * 5.0)
			var n: Node3D = a["node"]
			var s := 1.0 + sin(float(a["lunge_t"]) * PI) * 0.16
			n.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s))
		else:
			(a["node"] as Node3D).scale = Vector3.ONE

		if float(a["slow_t"]) > 0.0:
			a["slow_t"] = maxf(0.0, float(a["slow_t"]) - dt)
		if float(a.get("gem_slow_t", 0.0)) > 0.0:
			a["gem_slow_t"] = maxf(0.0, float(a["gem_slow_t"]) - dt)

		# Boss-design: Idempotent Phase 2 Enrage at <= 50% HP with 0.65s telegraph -> Shockwave Slam
		if not a["ally"] and bool(a.get("is_boss", false)):
			if not bool(a.get("phase2_triggered", false)) and int(a["hp"]) <= int(a["max_hp"]) / 2:
				a["phase2_triggered"] = true
				a["telegraph_t"] = 0.65
				a["aps"] = float(a["aps"]) * 1.22
				_spawn_vfx_ring((a["node"] as Node3D).position + Vector3(0.0, 0.14, 0.0), Color("#ef4444"), 0.35, 3.6, 0.65)
				AudioManager.play_sfx("tilt_alarm", 1.18)
				EventBus.toast_requested.emit("[경고] 보스 2페이즈 광폭화! 충격파 준비!", Color("#ef4444"))
			elif float(a.get("telegraph_t", 0.0)) > 0.0:
				a["telegraph_t"] = maxf(0.0, float(a["telegraph_t"]) - dt)
				if float(a["telegraph_t"]) <= 0.0:
					_spawn_vfx_ring((a["node"] as Node3D).position + Vector3(0.0, 0.18, 0.0), Color("#ff6b35"), 0.4, 5.4, 0.42)
					for ally in _actors:
						if ally["ally"] and bool(ally["alive"]):
							_damage_actor(ally, 18)
					_hitstop_timer = maxf(_hitstop_timer, 0.07)
					EventBus.camera_shake_requested.emit(0.42)
					AudioManager.play_sfx("crit", 0.78)

		var target := _find_nearest_enemy(a)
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

		if dist > float(a["range"]):
			my_node.position += diff.normalized() * 1.45 * slow_factor * dt
			my_node.rotation.y = atan2(diff.x, diff.z)
		else:
			my_node.rotation.y = atan2(diff.x, diff.z)
			a["cd"] = float(a["cd"]) - dt * float(a["aps"]) * slow_factor
			if float(a["cd"]) <= 0.0:
				a["cd"] = 1.0
				a["lunge_t"] = 1.0
				var dmg := int(a["atk"])
				var fire_lv := int(syn.get("fire", 0))
				var frost_lv := int(syn.get("frost", 0))
				if a["ally"] and fire_lv >= 2:
					dmg += (26 if fire_lv >= 4 else 12)
				if a["ally"] and frost_lv >= 2:
					target["slow_t"] = maxf(float(target["slow_t"]), 3.0 if frost_lv >= 4 else 1.8)
					target["slow_mult"] = 0.42 if frost_lv >= 4 else 0.55
				_damage_actor(target, dmg)
				if a["ally"] and fire_lv >= 4:
					var tp := (target["node"] as Node3D).position
					for other in _actors:
						if not other["ally"] and bool(other["alive"]) and other != target:
							if (other["node"] as Node3D).position.distance_to(tp) <= 1.25:
								_damage_actor(other, 12)
				AudioManager.play_sfx("crit" if dmg >= 36 else "hit", randf_range(0.92, 1.12))
				if dmg >= 40:
					_hitstop_timer = 0.035
					EventBus.camera_shake_requested.emit(0.14)

	_try_auto_pickup_field_drops()

	var timed_out := _battle_timer >= 32.0 and not TutorialManager.tutorial_wave_rules()
	if enemies_alive == 0 or allies_alive == 0 or timed_out:
		_in_battle = false
		if _boss_wave_bonus_pending and enemies_alive == 0:
			_boss_wave_bonus_pending = false
			_spawn_boss_wave_bonus_drop(Vector3(0.0, 0.18, 0.0))
		_collect_all_field_drops_for_pusher()
		var victory := enemies_alive == 0 and allies_alive > 0
		if not victory:
			var reason := "timeout" if timed_out else "wiped"
			EventBus.battle_defeat_reason.emit(reason)
			TutorialManager.notify_defeat(reason)
		EventBus.battle_finished.emit(victory, 0)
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


func _spawn_vfx_ring(pos: Vector3, col: Color, start_s: float, end_s: float, dur: float) -> void:
	if _vfx_root == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.30
	tm.rings = 14
	tm.ring_segments = 6
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = pos
	ring.scale = Vector3(start_s, 1.0, start_s)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_root.add_child(ring)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(end_s, 1.0, end_s), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(ring.queue_free)


func _damage_actor(target: Dictionary, amount: int) -> void:
	if not bool(target["alive"]):
		return
	var tn: Node3D = target["node"]
	if is_instance_valid(tn):
		_spawn_vfx_ring(tn.position + Vector3(0.0, 0.35, 0.0), Color("#fff2b2") if bool(target["ally"]) else Color("#ff8a5b"), 0.35, 1.65, 0.22)
		var htw := create_tween()
		htw.tween_property(tn, "scale", Vector3(1.18, 0.84, 1.18), 0.05)
		htw.tween_property(tn, "scale", Vector3.ONE, 0.10)
	var rem := amount
	if int(target["shield"]) > 0:
		var absorbed := mini(int(target["shield"]), rem)
		target["shield"] = int(target["shield"]) - absorbed
		rem -= absorbed
	target["hp"] = maxi(0, int(target["hp"]) - rem)
	var ratio := clampf(float(target["hp"]) / maxf(1.0, float(target["max_hp"])), 0.0, 1.0)
	var bar: MeshInstance3D = target["hp_bar"]
	if is_instance_valid(bar):
		if bar.material_override is ShaderMaterial:
			(bar.material_override as ShaderMaterial).set_shader_parameter("fill_ratio", ratio)
		else:
			bar.scale.x = maxf(0.02, ratio)
	if int(target["hp"]) <= 0:
		target["alive"] = false
		var n: Node3D = target["node"]
		if is_instance_valid(n):
			if not bool(target["ally"]) and _in_battle:
				_spawn_field_drop(n.position, bool(target.get("is_boss", false)))
			n.visible = false


func local_to_grid(local: Vector3) -> Vector2i:
	var col := int(roundf(local.x / TILE_SIZE + float(COLS - 1) * 0.5))
	var row := int(roundf(local.z / TILE_SIZE + float(ROWS - 1) * 0.5))
	return Vector2i(clampi(col, 0, COLS - 1), clampi(row, 0, ROWS - 1))


func _find_roster_entry(roster_uid: int) -> Dictionary:
	for u in RunState.roster:
		if int(u["uid"]) == roster_uid:
			return u
	return {}


func _update_select_ring() -> void:
	if _vfx_root == null:
		return
	if _select_ring == null or not is_instance_valid(_select_ring):
		_select_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.25
		tm.outer_radius = 0.32
		tm.rings = 16
		tm.ring_segments = 6
		_select_ring.mesh = tm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#ffd859")
		mat.emission_enabled = true
		mat.emission = Color("#ffd859")
		mat.emission_energy_multiplier = 2.0
		_select_ring.material_override = mat
		_select_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vfx_root.add_child(_select_ring)
	if not _prep_phase or _selected_uid < 0:
		_select_ring.visible = false
		return
	for a in _actors:
		if a["ally"] and int(a.get("roster_uid", -1)) == _selected_uid:
			var n: Node3D = a["node"]
			if is_instance_valid(n):
				_select_ring.position = Vector3(n.position.x, 0.04, n.position.z)
				_select_ring.visible = true
				return
	_select_ring.visible = false


func prep_place_unit(roster_uid: int, grid: Vector2i) -> bool:
	if _in_battle or not _prep_phase:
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
	if grid.x < 0 or grid.x > 1:
		return false
	if not TutorialManager.allowed_grid_pos(grid):
		return false
	RunState.move_unit_to_grid(roster_uid, grid)
	TutorialManager.on_placement_committed()
	EventBus.tutorial_placement_done.emit()
	_refresh_prep_preview()
	return true


func _unhandled_input(event: InputEvent) -> void:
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
		else:
			var moved: float = mb.position.distance_to(_press_screen_pos)
			var hit: Variant = _drag_plane.intersects_ray(from, dir)
			if _drag_uid >= 0 and moved >= 18.0:
				_selected_uid = -1
				if hit is Vector3:
					var lp := to_local(hit as Vector3)
					var gp := Vector2i(-1, -1) if lp.x < BENCH_DROP_MAX_X else local_to_grid(lp)
					if not prep_place_unit(_drag_uid, gp):
						_refresh_prep_preview()
						if TutorialManager.is_run_active():
							EventBus.toast_requested.emit("노란 칸으로 끌어 놓아 봐!", Color("#ffd859"))
				else:
					_refresh_prep_preview()
			elif moved < 18.0:
				# Tap-to-select & tap-to-place/swap (mobile-friendly fallback)
				if _drag_uid >= 0:
					if _selected_uid == -1:
						_selected_uid = _drag_uid
						var entry := _find_roster_entry(_selected_uid)
						var udef: Dictionary = GameCatalog.UNITS.get(String(entry.get("unit_id", "")), {})
						EventBus.toast_requested.emit("[%s ★%d] 이동할 보드 칸이나 대기석을 탭하세요" % [String(udef.get("name", "영웅")), int(entry.get("star", 1))], Color("#ffd859"))
						_update_select_ring()
					elif _selected_uid == _drag_uid:
						_selected_uid = -1
						_update_select_ring()
					else:
						var tgt_entry := _find_roster_entry(_drag_uid)
						var tgt_gp: Vector2i = tgt_entry.get("grid_pos", Vector2i(-1, -1))
						var ok_swap := prep_place_unit(_selected_uid, tgt_gp)
						_selected_uid = -1 if ok_swap else _drag_uid
						_update_select_ring()
				elif _selected_uid >= 0 and hit is Vector3:
					var lp2 := to_local(hit as Vector3)
					var gp2 := Vector2i(-1, -1) if lp2.x < BENCH_DROP_MAX_X else local_to_grid(lp2)
					prep_place_unit(_selected_uid, gp2)
					_selected_uid = -1
					_update_select_ring()
			_drag_uid = -1
	elif event is InputEventMouseMotion and _drag_uid >= 0:
		var cam2 := get_viewport().get_camera_3d()
		if cam2 == null:
			return
		var hit2: Variant = _drag_plane.intersects_ray(cam2.project_ray_origin(event.position), cam2.project_ray_normal(event.position))
		if hit2 is Vector3:
			_move_preview_unit(_drag_uid, to_local(hit2 as Vector3))


func _pick_roster_uid_ray(from: Vector3, dir: Vector3) -> int:
	var best_uid := -1
	var best_d := 0.85
	for a in _actors:
		if not a["ally"] or int(a.get("roster_uid", -1)) < 0:
			continue
		var node: Node3D = a["node"]
		var local_hit: Variant = _drag_plane.intersects_ray(from, dir)
		if not local_hit is Vector3:
			continue
		var lp := to_local(local_hit as Vector3)
		var ap := node.position
		var d := Vector2(lp.x, lp.z).distance_to(Vector2(ap.x, ap.z))
		if d < best_d:
			best_d = d
			best_uid = int(a["roster_uid"])
	return best_uid


func _move_preview_unit(roster_uid: int, local_pos: Vector3) -> void:
	for a in _actors:
		if a["ally"] and int(a.get("roster_uid", -1)) == roster_uid:
			var node: Node3D = a["node"]
			node.position = Vector3(local_pos.x, node.position.y, local_pos.z)
			break
