class_name BattleBoard
extends Node3D

signal shop_damaged(amount: int)
signal coins_earned(amount: int)
signal boss_emergency_claw()
signal wave_cleared(is_final_boss: bool)
signal caption_requested(msg: String)

const BOARD_X0 := 0.15
const BOARD_Z0 := -1.0
const CELL_W := 0.92
const CELL_D := 1.0

var tile_bodies: Array[StaticBody3D] = []
var units_root: Node3D
var enemies_root: Node3D
var fx_root: Node3D

var board_units: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var boss: Dictionary = {}
var projectiles: Array[Dictionary] = []
var confetti: Array[Dictionary] = []

var spawn_queue: Array[Dictionary] = []
var spawn_timer := 0.0
var battle_timer := 0.0
var sudden_death := false
var current_wave := 1
var next_uid := 1

func _ready() -> void:
	_build_shelf()
	units_root = Node3D.new()
	enemies_root = Node3D.new()
	fx_root = Node3D.new()
	add_child(units_root)
	add_child(enemies_root)
	add_child(fx_root)

func _build_shelf() -> void:
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.6, 0.22, 3.3)
	base.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#3b2a4a")
	bmat.roughness = 0.88
	base.material_override = bmat
	base.position = Vector3(2.35, 0.11, 0)
	add_child(base)

	# Defense glass barrier beside the claw machine
	var barrier := MeshInstance3D.new()
	var bar_m := BoxMesh.new()
	bar_m.size = Vector3(0.10, 0.55, 3.1)
	barrier.mesh = bar_m
	var bar_mat := StandardMaterial3D.new()
	bar_mat.albedo_color = Color(0.30, 0.80, 0.77, 0.65)
	bar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bar_mat.emission_enabled = true
	bar_mat.emission = Color("#164a4d")
	barrier.material_override = bar_mat
	barrier.position = Vector3(-0.45, 0.35, 0)
	add_child(barrier)

	# Clickable 3x5 Grid Tiles (Layer 8 for Raycast!)
	for r in range(3):
		for c in range(5):
			var sb := StaticBody3D.new()
			sb.collision_layer = 8
			sb.collision_mask = 0
			sb.position = Vector3(BOARD_X0 + c * CELL_W, 0.25, BOARD_Z0 + r * CELL_D)
			sb.set_meta("col", c)
			sb.set_meta("row", r)
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(CELL_W - 0.06, 0.06, CELL_D - 0.06)
			cs.shape = sh
			sb.add_child(cs)
			var mi := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = sh.size
			mi.mesh = tm
			var tmat := StandardMaterial3D.new()
			var base_col := Color("#4b3860") if (r + c) % 2 == 0 else Color("#56416e")
			tmat.albedo_color = base_col
			tmat.roughness = 0.85
			mi.material_override = tmat
			sb.set_meta("mesh", mi)
			sb.set_meta("base_color", base_col)
			sb.add_child(mi)
			add_child(sb)
			tile_bodies.append(sb)

func highlight_tiles(active: bool) -> void:
	for sb in tile_bodies:
		var mi: MeshInstance3D = sb.get_meta("mesh")
		var mat: StandardMaterial3D = mi.material_override
		mat.albedo_color = Color("#745896") if active else sb.get_meta("base_color")

func create_standee_node(tex: Texture2D, scale_val: float = 1.0) -> Node3D:
	var root := Node3D.new()
	# Subtle dark RPG ground shadow disc (Slotbound / HD-2D style, no wood block!)
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.32
	cm.bottom_radius = 0.32
	cm.height = 0.01
	sh.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.06, 0.04, 0.10, 0.45)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.position.y = 0.01
	root.add_child(sh)

	# Crisp Unshaded 2D Pixel-Art Cutout Character (Slotbound / HD-2D look!)
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = 0.0155
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = false
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.position.y = 0.46
	hinge.add_child(sp)
	root.add_child(hinge)
	root.scale = Vector3.ONE * scale_val
	return root

func spawn_unbox_burst(col: int, row: int) -> void:
	var cx := BOARD_X0 + col * CELL_W
	var cz := BOARD_Z0 + row * CELL_D
	for i in range(10):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.09, 0.02)
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#ffd93d") if i % 2 == 0 else Color("#f6efe2")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		mi.position = Vector3(cx, 0.36, cz)
		fx_root.add_child(mi)
		var ang := (float(i) / 10.0) * TAU + randf() * 0.4
		confetti.append({
			"mesh": mi,
			"vel": Vector3(cos(ang) * randf_range(1.2, 2.3), randf_range(2.2, 3.6), sin(ang) * randf_range(1.2, 2.3)),
			"life": 0.55
		})

func rebuild_unit_meshes() -> void:
	for c in units_root.get_children():
		c.queue_free()
	for u in board_units:
		var sc := 1.18 if u["star"] == 3 else (1.02 if u["star"] == 2 else 0.88)
		var node := create_standee_node(PixelHeroArt.get_standee_texture(u["id"], u["star"]), sc)
		u["x"] = BOARD_X0 + int(u["col"]) * CELL_W
		u["z"] = BOARD_Z0 + int(u["row"]) * CELL_D
		node.position = Vector3(u["x"], 0.28, u["z"])
		var hinge: Node3D = node.get_node("Hinge")
		hinge.rotation.x = float(u["pop_angle"])
		units_root.add_child(node)
		u["node"] = node

func start_wave(wave_num: int, syn_counts: Dictionary) -> void:
	current_wave = wave_num
	enemies.clear()
	boss = {}
	projectiles.clear()
	sudden_death = false
	for c in enemies_root.get_children():
		c.queue_free()
	for c in fx_root.get_children():
		c.queue_free()
	confetti.clear()

	var wdef: Dictionary = GameData.WAVES[clampi(wave_num - 1, 0, GameData.WAVES.size() - 1)]
	battle_timer = float(wdef["time"])
	var hp_mult := 1.40 if syn_counts.get("수호", 0) >= 4 else (1.26 if syn_counts.get("수호", 0) >= 3 else (1.14 if syn_counts.get("수호", 0) >= 2 else 1.0))

	for u in board_units:
		u["hp"] = int(round(float(u["max_hp"]) * hp_mult))
		u["shield"] = 0
		u["taunt_t"] = 0.0
		u["sealed_t"] = 0.0
		u["buff_t"] = 5.0 if syn_counts.get("성광", 0) >= 4 else 0.0
		u["atk_t"] = 0.2
		if is_instance_valid(u.get("node")):
			u["node"].visible = true

	spawn_queue.clear()
	var types: Array = wdef["types"]
	for i in range(int(wdef["count"])):
		spawn_queue.append({"type": types[i % types.size()], "delay": 0.5 if i == 0 else 1.15})
	spawn_timer = 0.4

	if bool(wdef["boss"]):
		var bnode := create_standee_node(PixelHeroArt.get_enemy_texture("boss", true), 1.55)
		bnode.position = Vector3(4.9, 0.28, 0.0)
		enemies_root.add_child(bnode)
		boss = {
			"name": "검수관 픽셀", "max_hp": 2400, "hp": 2400,
			"x": 4.9, "z": 0.0, "row": 1, "spd": 0.25,
			"ec_done": false, "skill_t": 4.5, "node": bnode
		}
		caption_requested.emit("🚨 보스 출현: 「검수관 픽셀」 (HP 60% 시 통 간섭!)")

func step_visuals(delta: float) -> void:
	for u in board_units:
		var node: Node3D = u.get("node")
		if is_instance_valid(node):
			u["pop_angle"] = lerpf(float(u["pop_angle"]), 0.0, clampf(11.0 * delta, 0.0, 1.0))
			var hinge: Node3D = node.get_node("Hinge")
			hinge.rotation.x = float(u["pop_angle"])
			hinge.rotation.z = lerpf(hinge.rotation.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))

	for i in range(confetti.size() - 1, -1, -1):
		var p: Dictionary = confetti[i]
		p["life"] -= delta
		p["vel"].y -= 8.5 * delta
		var mi: MeshInstance3D = p["mesh"]
		if is_instance_valid(mi):
			mi.position += p["vel"] * delta
			mi.rotation += Vector3(7.0, 5.0, 4.0) * delta
		if p["life"] <= 0.0:
			if is_instance_valid(mi):
				mi.queue_free()
			confetti.remove_at(i)

func step_battle(delta: float, syn: Dictionary, speed_mult: float) -> void:
	var dt := delta * speed_mult
	battle_timer = maxf(0.0, battle_timer - dt)
	if battle_timer <= 0.0 and not sudden_death:
		sudden_death = true
		caption_requested.emit("⏰ 서든데스! 수거반 가속!")

	if not spawn_queue.is_empty():
		spawn_timer -= dt
		if spawn_timer <= 0.0:
			var nxt: Dictionary = spawn_queue.pop_front()
			var ed: Dictionary = GameData.ENEMY_DEFS[nxt["type"]]
			var wdef: Dictionary = GameData.WAVES[clampi(current_wave - 1, 0, GameData.WAVES.size() - 1)]
			var row := 1 if current_wave == 1 else randi() % 3
			var ez := BOARD_Z0 + row * CELL_D
			var enode := create_standee_node(PixelHeroArt.get_enemy_texture(nxt["type"], false), 0.85)
			enode.position = Vector3(5.1, 0.28, ez)
			enemies_root.add_child(enode)
			var ehp := int(round(float(wdef["hp"]) * float(ed["hp_mult"])))
			enemies.append({
				"type": nxt["type"], "max_hp": ehp, "hp": ehp,
				"spd": float(ed["spd"]), "dmg": int(ed["dmg"]), "range": float(ed["range"]),
				"skill": ed["skill"], "row": row, "x": 5.1, "z": ez,
				"atk_t": 0.6, "wobble": randf() * TAU, "node": enode
			})
			spawn_timer = float(nxt["delay"])

	var atk_syn := 1.36 if syn.get("민첩", 0) >= 4 else (1.24 if syn.get("민첩", 0) >= 3 else (1.12 if syn.get("민첩", 0) >= 2 else 1.0))
	var arm_syn := 0.36 if syn.get("강철", 0) >= 4 else (0.24 if syn.get("강철", 0) >= 3 else (0.12 if syn.get("강철", 0) >= 2 else 0.0))
	var mag_syn := 1.50 if syn.get("마법", 0) >= 4 else (1.32 if syn.get("마법", 0) >= 3 else (1.16 if syn.get("마법", 0) >= 2 else 1.0))

	var alive: Array[Dictionary] = []
	for u in board_units:
		if int(u["hp"]) > 0:
			alive.append(u)

	var targets: Array[Dictionary] = []
	for e in enemies:
		if int(e["hp"]) > 0:
			targets.append(e)
	if not boss.is_empty() and int(boss["hp"]) > 0:
		targets.append(boss)

	for u in alive:
		if float(u["sealed_t"]) > 0.0:
			u["sealed_t"] -= dt
			if is_instance_valid(u.get("node")):
				u["node"].get_node("Hinge").rotation.x = -0.6
			continue
		if float(u["taunt_t"]) > 0.0:
			u["taunt_t"] -= dt
		if float(u["buff_t"]) > 0.0:
			u["buff_t"] -= dt

		var tgt: Dictionary = {}
		var best := 999.0
		for e in targets:
			if int(e["hp"]) <= 0:
				continue
			var d := Vector2(float(e["x"]) - float(u["x"]), float(e["z"]) - float(u["z"])).length()
			if d <= float(u["range"]) + 0.45:
				var sc := d + (0.0 if int(e["row"]) == int(u["row"]) else 1.5)
				if sc < best:
					best = sc
					tgt = e

		u["atk_t"] -= dt * float(u["atk_spd"]) * atk_syn * (1.25 if float(u["buff_t"]) > 0.0 else 1.0)
		if not tgt.is_empty() and float(u["atk_t"]) <= 0.0:
			u["atk_t"] = 0.85
			if is_instance_valid(u.get("node")):
				u["node"].get_node("Hinge").rotation.z = -0.24
			var dmg := int(round(float(u["dps"]) * (mag_syn if u["skill"] == "aoe" else 1.0)))
			if float(u["range"]) <= 1.8:
				tgt["hp"] = int(tgt["hp"]) - dmg
			else:
				_spawn_projectile(float(u["x"]) + 0.2, 0.75, float(u["z"]), float(tgt["x"]), float(tgt["z"]), dmg, 1 if u["skill"] == "pierce" else 0, 1.1 if u["skill"] == "aoe" else 0.0)

		u["skill_t"] -= dt
		if float(u["skill_t"]) <= 0.0:
			u["skill_t"] = float(u["cd"]) * (0.78 if syn.get("성광", 0) >= 3 else (0.88 if syn.get("성광", 0) >= 2 else 1.0))
			match u["skill"]:
				"shield": u["shield"] = int(u["shield"]) + 90 * int(u["star"])
				"taunt": u["taunt_t"] = 2.5
				"buff":
					for a in alive:
						a["buff_t"] = 3.5
				"knockback":
					if not tgt.is_empty() and tgt != boss:
						tgt["x"] = minf(5.0, float(tgt["x"]) + 0.9)

	var rush := (2.0 if alive.is_empty() else 1.0) * (1.5 if sudden_death else 1.0)
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if int(e["hp"]) <= 0:
			if is_instance_valid(e.get("node")):
				e["node"].queue_free()
			enemies.remove_at(i)
			coins_earned.emit(2)
			continue
		var tgt_u: Dictionary = {}
		var min_d := 999.0
		for u in alive:
			var d := Vector2(float(u["x"]) - float(e["x"]), float(u["z"]) - float(e["z"])).length()
			if d <= float(e["range"]) + 0.3 and (int(u["row"]) == int(e["row"]) or float(u["taunt_t"]) > 0.0) and d < min_d:
				min_d = d
				tgt_u = u
		if not tgt_u.is_empty():
			e["atk_t"] -= dt * rush
			if float(e["atk_t"]) <= 0.0:
				e["atk_t"] = 1.25
				var mdmg := maxi(2, int(round(float(e["dmg"]) * (1.0 - arm_syn) - float(tgt_u["armor"]))))
				_damage_unit(tgt_u, mdmg)
				if e["skill"] == "grab":
					tgt_u["sealed_t"] = 2.0
		else:
			e["x"] = float(e["x"]) - float(e["spd"]) * rush * dt
			e["wobble"] = float(e["wobble"]) + dt * 8.0
			if is_instance_valid(e.get("node")):
				e["node"].position.x = float(e["x"])
				e["node"].get_node("Hinge").rotation.z = sin(float(e["wobble"])) * 0.1
			if float(e["x"]) < -0.45:
				if is_instance_valid(e.get("node")):
					e["node"].queue_free()
				enemies.remove_at(i)
				shop_damaged.emit(1)

	if not boss.is_empty() and int(boss["hp"]) > 0:
		if float(boss["hp"]) / float(boss["max_hp"]) <= 0.60 and not bool(boss["ec_done"]):
			boss["ec_done"] = true
			boss_emergency_claw.emit()
			return
		if float(boss["x"]) > 4.2:
			boss["x"] = float(boss["x"]) - float(boss["spd"]) * dt
			if is_instance_valid(boss.get("node")):
				boss["node"].position.x = float(boss["x"])
		boss["skill_t"] = float(boss["skill_t"]) - dt
		if float(boss["skill_t"]) <= 0.0 and not alive.is_empty():
			var victim: Dictionary = alive[randi() % alive.size()]
			victim["sealed_t"] = 4.0
			_damage_unit(victim, 35)
			boss["skill_t"] = 5.5
			caption_requested.emit("⚠️ 보스 도장 봉인!")

	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["x"] = float(p["x"]) + float(p["vx"]) * dt
		p["z"] = float(p["z"]) + float(p["vz"]) * dt
		if is_instance_valid(p.get("mesh")):
			p["mesh"].position = Vector3(float(p["x"]), float(p["y"]), float(p["z"]))
		var rm := float(p["x"]) > 6.0 or float(p["x"]) < -1.0
		for e in targets:
			if int(e["hp"]) <= 0:
				continue
			if Vector2(float(e["x"]) - float(p["x"]), float(e["z"]) - float(p["z"])).length() < 0.48:
				if float(p["aoe"]) > 0.0:
					for o in targets:
						if int(o["hp"]) > 0 and Vector2(float(o["x"]) - float(p["x"]), float(o["z"]) - float(p["z"])).length() <= float(p["aoe"]):
							o["hp"] = int(o["hp"]) - int(p["dmg"])
					rm = true
				else:
					e["hp"] = int(e["hp"]) - int(p["dmg"])
					if int(p["pierce"]) > 0:
						p["pierce"] = int(p["pierce"]) - 1
					else:
						rm = true
				break
		if rm:
			if is_instance_valid(p.get("mesh")):
				p["mesh"].queue_free()
			projectiles.remove_at(i)

	var boss_dead := boss.is_empty() or int(boss["hp"]) <= 0
	if spawn_queue.is_empty() and enemies.is_empty() and boss_dead:
		wave_cleared.emit(not boss.is_empty())

func _spawn_projectile(x: float, y: float, z: float, tx: float, tz: float, dmg: int, pierce: int, aoe: float) -> void:
	var ang := atan2(tz - z, tx - x)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ff9f1c") if aoe > 0.0 else Color("#ffe66d")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.position = Vector3(x, y, z)
	fx_root.add_child(mi)
	projectiles.append({
		"x": x, "y": y, "z": z,
		"vx": cos(ang) * 6.5, "vz": sin(ang) * 6.5,
		"dmg": dmg, "pierce": pierce, "aoe": aoe, "mesh": mi
	})

func _damage_unit(u: Dictionary, dmg: int) -> void:
	var rem := dmg
	if int(u["shield"]) > 0:
		var ab := mini(int(u["shield"]), rem)
		u["shield"] = int(u["shield"]) - ab
		rem -= ab
	u["hp"] = maxi(0, int(u["hp"]) - rem)
	if int(u["hp"]) <= 0 and is_instance_valid(u.get("node")):
		u["node"].visible = false
