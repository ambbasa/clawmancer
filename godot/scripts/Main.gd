extends Node3D

const BIN_CX := -2.9

var vp_container: SubViewportContainer
var sub_vp: SubViewport
var pixel_shader_mat: ShaderMaterial
var pixel_shrink := 1 # 1 = Crisp HD-2D (Slotbound style), 3 = Retro 3x, 4 = Retro 4x
var camera: Camera3D
var claw_rig: ClawRig
var battle_board: BattleBoard
var audio: AudioSynth
var hud: HUD

var phase := "claw"
var wave := 1
var shop_hp := 3
var coins := 45
var claw_lv := 1
var mods: Array[String] = []
var relics: Array[String] = []
var special_tags: Array[String] = []
var speed_mult := 1.0
var warranty_used := false

var aim_timer := 18.0
var grabs_left := 3
var bench: Array[Dictionary] = []
var junk_bag: Array[String] = []
var selected_bench_uid := -1
var selected_junk_idx := -1
var shop_offers: Array[Dictionary] = []
var next_uid := 1

# Camera state
var cam_mode := "auto" # auto, all, top
var cam_yaw := 0.0
var cam_pitch := 0.72
var cam_dist := 7.6
var cam_target_x := BIN_CX
var dragging_cam := false

func _ready() -> void:
	_setup_world()
	_setup_nodes()
	_start_new_run()

func _setup_world() -> void:
	# Low-Res SubViewport Container for 3D-to-Pixel-Art (HUD stays crisp high-res on top!)
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = 0
	add_child(bg_layer)

	vp_container = SubViewportContainer.new()
	vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp_container.stretch = true
	vp_container.stretch_shrink = pixel_shrink
	vp_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh := load("res://scripts/pixel_art.gdshader") as Shader
	if sh != null:
		pixel_shader_mat = ShaderMaterial.new()
		pixel_shader_mat.shader = sh
		pixel_shader_mat.set_shader_parameter("enabled", false)
		vp_container.material = pixel_shader_mat
	bg_layer.add_child(vp_container)

	sub_vp = SubViewport.new()
	sub_vp.own_world_3d = true
	sub_vp.handle_input_locally = false
	sub_vp.msaa_3d = Viewport.MSAA_2X
	sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_container.add_child(sub_vp)

	# Warm Night Toy-Shop Lighting (Papertrails aesthetic)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#161224")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#7f94cc")
	e.ambient_light_energy = 0.65
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.fog_enabled = true
	e.fog_light_color = Color("#161224")
	e.fog_density = 0.015
	env.environment = e
	sub_vp.add_child(env)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("#ffe0a8")
	key_light.light_energy = 1.45
	key_light.shadow_enabled = true
	key_light.position = Vector3(4, 11, 7)
	key_light.look_at(Vector3.ZERO)
	sub_vp.add_child(key_light)

	var cab_lamp := OmniLight3D.new()
	cab_lamp.light_color = Color("#ffd27d")
	cab_lamp.light_energy = 2.0
	cab_lamp.omni_range = 8.0
	cab_lamp.position = Vector3(BIN_CX, 3.6, 0.2)
	sub_vp.add_child(cab_lamp)

	# Tabletop
	var table := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(26, 0.5, 16)
	table.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("#261d34")
	tmat.roughness = 0.92
	table.material_override = tmat
	table.position = Vector3(0.8, -0.25, 0)
	sub_vp.add_child(table)

	camera = Camera3D.new()
	camera.fov = 40.0
	sub_vp.add_child(camera)

func _setup_nodes() -> void:
	claw_rig = ClawRig.new()
	claw_rig.position = Vector3(BIN_CX, 0, 0)
	claw_rig.prize_collected.connect(_on_prize_collected)
	claw_rig.grab_attempt_finished.connect(_on_grab_finished)
	claw_rig.caption_requested.connect(func(m): hud.show_caption(m))
	sub_vp.add_child(claw_rig)

	battle_board = BattleBoard.new()
	battle_board.shop_damaged.connect(_on_shop_damaged)
	battle_board.coins_earned.connect(func(a): coins += a; _refresh_hud())
	battle_board.boss_emergency_claw.connect(_start_emergency_claw)
	battle_board.wave_cleared.connect(_on_wave_cleared)
	battle_board.caption_requested.connect(func(m): hud.show_caption(m))
	sub_vp.add_child(battle_board)

	audio = AudioSynth.new()
	add_child(audio)

	hud = HUD.new()
	hud.layer = 1
	hud.shake_pressed.connect(_trigger_shake)
	hud.reroll_pressed.connect(_trigger_reroll)
	hud.skip_claw_pressed.connect(_finish_claw_phase)
	hud.start_battle_pressed.connect(_start_battle_phase)
	hud.cam_mode_pressed.connect(_cycle_cam_mode)
	hud.pixel_mode_pressed.connect(_cycle_pixel_mode)
	hud.speed_pressed.connect(_toggle_speed)
	hud.mute_pressed.connect(_toggle_mute)
	hud.restart_pressed.connect(_start_new_run)
	hud.bench_selected.connect(_on_bench_selected)
	hud.junk_selected.connect(_on_junk_selected)
	hud.shop_buy_pressed.connect(_on_shop_buy)
	hud.shop_next_pressed.connect(_on_shop_next)
	add_child(hud)

func _get_claw_torque() -> float:
	var base := float(GameData.CLAW_LEVELS[clampi(claw_lv - 1, 0, 4)]["torque"])
	if mods.has("heavy"):
		base *= 1.45
	return base

func _sync_claw_stats() -> void:
	var fric := 2.0 if mods.has("rubber") else 1.40
	var spd := 0.85 if mods.has("heavy") else 1.0
	claw_rig.set_claw_stats(_get_claw_torque(), fric, spd, mods.has("laser"))

func _create_unit(unit_id: String, star: int = 1) -> Dictionary:
	var d := GameData.get_unit(unit_id)
	var mult := 5.0 if star == 3 else (2.2 if star == 2 else 1.0)
	var hp := int(round(float(d["hp"]) * mult))
	return {
		"uid": next_uid, "id": d["id"], "name": d["name"], "star": star,
		"max_hp": hp, "hp": hp, "dps": int(round(float(d["dps"]) * mult)),
		"range": float(d["range"]), "cd": float(d["cd"]), "skill": d["skill"],
		"tags": d["tags"], "armor": 0, "atk_spd": 1.0,
		"col": -1, "row": -1, "x": 0.0, "z": 0.0,
		"atk_t": 0.0, "skill_t": float(d["cd"]) * 0.5,
		"shield": 0, "taunt_t": 0.0, "sealed_t": 0.0, "buff_t": 0.0,
		"pop_angle": -PI * 0.5, "node": null
	}

func _start_new_run() -> void:
	hud.end_overlay.visible = false
	hud.hide_shop()
	wave = 1; shop_hp = 3; coins = 45; claw_lv = 1
	mods.clear(); relics.clear(); bench.clear(); junk_bag.clear()
	battle_board.board_units.clear()
	warranty_used = false
	selected_bench_uid = -1; selected_junk_idx = -1
	next_uid = 1

	var shuf := GameData.SYNERGIES.duplicate()
	shuf.shuffle()
	special_tags = [shuf[0]["tag"], shuf[1]["tag"]]

	var starter := _create_unit("knight", 1)
	next_uid += 1
	starter["col"] = 3; starter["row"] = 1
	battle_board.board_units.append(starter)
	battle_board.rebuild_unit_meshes()
	_start_claw_phase()

func _build_bin_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var commons := GameData.UNITS.filter(func(u): return u["rarity"] == "common")
	var rares := GameData.UNITS.filter(func(u): return u["rarity"] == "rare")
	var epics := GameData.UNITS.filter(func(u): return u["rarity"] == "epic")

	for _i in range(7 if wave <= 2 else 5):
		var u: Dictionary = commons[randi() % commons.size()]
		specs.append({"kind": "unit", "unit_id": u["id"], "rarity": "common", "mass": u["mass"], "friction": 0.46, "is_merge": _count_1star(u["id"]) >= 2})
	for _i in range(4 if wave <= 2 else 5):
		var u: Dictionary = rares[randi() % rares.size()]
		specs.append({"kind": "unit", "unit_id": u["id"], "rarity": "rare", "mass": u["mass"], "friction": 0.44, "is_merge": _count_1star(u["id"]) >= 2})
	for _i in range(2 if wave <= 2 else 3):
		var u: Dictionary = epics[randi() % epics.size()]
		specs.append({"kind": "unit", "unit_id": u["id"], "rarity": "epic", "mass": u["mass"], "friction": 0.40, "is_merge": _count_1star(u["id"]) >= 2})
	for i in range(2):
		var rty := "legendary" if (i == 0 and wave >= 4) else ("epic" if i == 0 else "rare")
		specs.append({"kind": "capsule", "rarity": rty, "mass": 1.35 if rty == "legendary" else 1.1, "friction": 0.42})
	for jk in ["rock", "can", "rubberduck"]:
		var jd: Dictionary = GameData.JUNK_TYPES[jk]
		specs.append({"kind": "junk", "junk_id": jk, "mass": jd["mass"], "friction": jd["friction"]})
	return specs

func _count_1star(unit_id: String) -> int:
	var n := 0
	for u in battle_board.board_units:
		if u["id"] == unit_id and int(u["star"]) == 1:
			n += 1
	for u in bench:
		if u["id"] == unit_id and int(u["star"]) == 1:
			n += 1
	return n

func _start_claw_phase() -> void:
	phase = "claw"
	if relics.has("piggy") and wave > 1:
		coins += 15
	aim_timer = 18.0 + (3.0 if relics.has("rail") else 0.0) - (2.0 if mods.has("laser") else 0.0)
	grabs_left = 3
	_sync_claw_stats()
	claw_rig.reset_claw()
	claw_rig.populate_bin(_build_bin_specs(), false)
	battle_board.highlight_tiles(false)
	hud.show_caption("웨이브 %d — Jolt 3D 물리 집게로 피규어 박스를 뽑으세요!" % wave)
	_refresh_hud()

func _start_emergency_claw() -> void:
	phase = "emergency_claw"
	aim_timer = 12.0
	grabs_left = 2
	claw_rig.reset_claw()
	for i in range(3):
		claw_rig.spawn_prize_box({"kind": "tag_hazard", "mass": 1.0, "friction": 0.55}, i, true)
	hud.show_caption("⚠️ 보스가 검수 태그 박스를 투척! 피해가며 2회 긴급 뽑기!")
	_refresh_hud()

func _on_prize_collected(sp: Dictionary) -> void:
	if sp["kind"] == "tag_hazard":
		audio.sfx_fail()
		hud.show_caption("⚠️ 검수 태그 획득! 아군 1기 5초 봉인!")
		if not battle_board.board_units.is_empty():
			battle_board.board_units[randi() % battle_board.board_units.size()]["sealed_t"] = 5.0
	elif sp["kind"] == "junk":
		junk_bag.append(sp["junk_id"])
		audio.sfx_coin()
		hud.show_caption("꽝 획득: %s (진열대 영웅에 흡수 가능)" % GameData.JUNK_TYPES[sp["junk_id"]]["name"])
	elif sp["kind"] == "unit":
		_add_to_bench(sp["unit_id"], 1)
		audio.sfx_pop()
		hud.show_caption("📦 %s 피규어 박스 획득! 배치 시 언박싱!" % GameData.get_unit(sp["unit_id"])["name"])
	elif sp["kind"] == "capsule":
		var ch: Dictionary = GameData.UNITS[randi() % GameData.UNITS.size()]
		_add_to_bench(ch["id"], 1)
		audio.sfx_merge()
		hud.show_caption("🎁 보너스 박스! %s 영입!" % ch["name"])
	_refresh_hud()

func _on_grab_finished(collected_any: bool) -> void:
	grabs_left = maxi(0, grabs_left - 1)
	if not collected_any:
		coins += 4
		audio.sfx_fail()
		hud.show_caption("아쉽게 미끄러짐! (+4🪙)")
	if grabs_left <= 0 or aim_timer <= 0.0:
		_finish_claw_phase()
	_refresh_hud()

func _add_to_bench(unit_id: String, star: int) -> void:
	if bench.size() >= 6:
		coins += 8
		hud.show_caption("대기석 만석! +8🪙")
		return
	var u := _create_unit(unit_id, star)
	next_uid += 1
	bench.append(u)
	_check_auto_merge()

func _check_auto_merge() -> void:
	var merged := true
	while merged:
		merged = false
		var all_u: Array[Dictionary] = []
		all_u.append_array(battle_board.board_units)
		all_u.append_array(bench)
		for st in [1, 2]:
			var groups: Dictionary = {}
			for u in all_u:
				if int(u["star"]) != st:
					continue
				if not groups.has(u["id"]):
					groups[u["id"]] = []
				groups[u["id"]].append(u)
			for uid_key in groups.keys():
				var lst: Array = groups[uid_key]
				if lst.size() >= 3:
					var keep: Dictionary = lst[0]
					for sac in [lst[1], lst[2]]:
						battle_board.board_units.erase(sac)
						bench.erase(sac)
					var ns: int = int(st) + 1
					var def := GameData.get_unit(uid_key)
					var m := 5.0 if ns == 3 else 2.2
					keep["star"] = ns
					keep["max_hp"] = int(round(float(def["hp"]) * m))
					keep["hp"] = keep["max_hp"]
					keep["dps"] = int(round(float(def["dps"]) * m))
					keep["pop_angle"] = -PI * 0.5
					audio.sfx_merge()
					hud.show_caption("⭐ %s %d성 금박 팝업 합성!" % [keep["name"], ns])
					battle_board.rebuild_unit_meshes()
					merged = true
					break
			if merged:
				break

func _finish_claw_phase() -> void:
	if phase == "emergency_claw":
		phase = "battle"
		hud.show_caption("⚔️ 보스전 재개!")
		_refresh_hud()
		return
	phase = "deploy"
	hud.show_caption("배치 페이즈 — 대기석 영웅 클릭 후 3×5 진열대 칸을 클릭하세요!")
	_refresh_hud()

func _get_synergy_counts() -> Dictionary:
	var out: Dictionary = {}
	for s in GameData.SYNERGIES:
		var t: String = s["tag"]
		var seen: Dictionary = {}
		for u in battle_board.board_units:
			if u["tags"].has(t):
				seen[u["id"]] = true
		out[t] = seen.size() + (1 if special_tags.has(t) else 0)
	return out

func _start_battle_phase() -> void:
	if battle_board.board_units.is_empty() and not bench.is_empty():
		var u: Dictionary = bench.pop_front()
		u["col"] = 3; u["row"] = 1
		battle_board.board_units.append(u)
		battle_board.rebuild_unit_meshes()
	phase = "battle"
	selected_bench_uid = -1
	selected_junk_idx = -1
	battle_board.highlight_tiles(false)
	battle_board.start_wave(wave, _get_synergy_counts())
	_refresh_hud()

func _on_shop_damaged(dmg: int) -> void:
	if shop_hp - dmg <= 0 and relics.has("warranty") and not warranty_used:
		warranty_used = true
		hud.show_caption("📜 보증서 발동! 치명타 무효!")
		return
	shop_hp = maxi(0, shop_hp - dmg)
	audio.sfx_fail()
	_refresh_hud()
	if shop_hp <= 0:
		phase = "gameover"
		hud.show_end(false, wave)

func _on_wave_cleared(is_final_boss: bool) -> void:
	if is_final_boss:
		phase = "victory"
		hud.show_end(true, wave)
		return
	coins += 25 + 5 * wave
	audio.sfx_coin()
	_open_shop()

func _open_shop() -> void:
	phase = "shop"
	shop_offers.clear()
	if claw_lv < 5:
		var nl: Dictionary = GameData.CLAW_LEVELS[claw_lv]
		shop_offers.append({"type": "claw", "title": "집게 힘 Lv.%d" % int(nl["lv"]), "desc": "힌지 토크 %.1f로 강화" % float(nl["torque"]), "cost": int(nl["cost"])})
	var am := GameData.CLAW_MODS.filter(func(m): return not mods.has(m["id"]))
	if mods.size() < 2 and not am.is_empty():
		var m: Dictionary = am[randi() % am.size()]
		shop_offers.append({"type": "mod", "id": m["id"], "title": "🔧 " + m["name"], "desc": m["desc"], "cost": int(m["cost"])})
	var ar := GameData.RELICS.filter(func(r): return not relics.has(r["id"]))
	if not ar.is_empty():
		var r: Dictionary = ar[randi() % ar.size()]
		shop_offers.append({"type": "relic", "id": r["id"], "title": "✨ " + r["name"], "desc": r["desc"], "cost": int(r["cost"])})
	var uo: Dictionary = GameData.UNITS[randi() % GameData.UNITS.size()]
	shop_offers.append({"type": "unit", "id": uo["id"], "title": "📖 특가 영웅: " + uo["name"], "desc": "즉시 대기석 영입", "cost": 18})
	hud.show_shop(coins, shop_offers)
	_refresh_hud()

func _on_shop_buy(idx: int) -> void:
	if idx < 0 or idx >= shop_offers.size():
		return
	var o: Dictionary = shop_offers[idx]
	if coins < int(o["cost"]):
		return
	coins -= int(o["cost"])
	match o["type"]:
		"claw": claw_lv += 1; audio.sfx_merge()
		"mod": mods.append(o["id"]); audio.sfx_coin()
		"relic": relics.append(o["id"]); audio.sfx_coin()
		"unit": _add_to_bench(o["id"], 1); audio.sfx_pop()
	_open_shop()

func _on_shop_next() -> void:
	hud.hide_shop()
	wave += 1
	_start_claw_phase()

func _trigger_shake() -> void:
	if coins < 10 or phase != "claw":
		return
	coins -= 10
	audio.sfx_shake()
	claw_rig.shake_bin()
	_refresh_hud()

func _trigger_reroll() -> void:
	if coins < 20 or phase != "claw":
		return
	coins -= 20
	audio.sfx_pop()
	claw_rig.populate_bin(_build_bin_specs(), true)
	_refresh_hud()

func _on_bench_selected(uid: int) -> void:
	selected_junk_idx = -1
	selected_bench_uid = -1 if selected_bench_uid == uid else uid
	battle_board.highlight_tiles(phase == "deploy" and selected_bench_uid != -1)
	_refresh_hud()

func _on_junk_selected(idx: int) -> void:
	selected_bench_uid = -1
	selected_junk_idx = -1 if selected_junk_idx == idx else idx
	battle_board.highlight_tiles(false)
	_refresh_hud()

func _cycle_cam_mode() -> void:
	var modes := ["auto", "all", "top"]
	var labels := {"auto": "🎥 자동 포커스", "all": "🎥 전체 디오라마", "top": "🎥 뽑기 탑뷰"}
	cam_mode = modes[(modes.find(cam_mode) + 1) % modes.size()]
	hud.btn_cam.text = labels[cam_mode]
	cam_pitch = 1.12 if cam_mode == "top" else 0.72
	if cam_mode == "top":
		cam_yaw = 0.0

func _cycle_pixel_mode() -> void:
	if pixel_shrink == 3:
		pixel_shrink = 4
		hud.btn_pixel.text = "🎨 도트 4×"
	elif pixel_shrink == 4:
		pixel_shrink = 1
		hud.btn_pixel.text = "🎨 HD-2D"
	else:
		pixel_shrink = 3
		hud.btn_pixel.text = "🎨 도트 3×"
	vp_container.stretch_shrink = pixel_shrink
	if pixel_shader_mat != null:
		pixel_shader_mat.set_shader_parameter("enabled", pixel_shrink > 1)

func _toggle_speed() -> void:
	speed_mult = 2.0 if speed_mult == 1.0 else 1.0
	hud.btn_speed.text = "%d× 배속" % int(speed_mult)

func _toggle_mute() -> void:
	audio.muted = not audio.muted
	hud.btn_mute.text = "🔇 음소거" if audio.muted else "🔊 소리"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_trigger_shake()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist - 0.45, 5.2, 13.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist + 0.45, 5.2, 13.0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			dragging_cam = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and phase == "deploy":
			_try_raycast_deploy(event.position)
	elif event is InputEventMouseMotion and dragging_cam:
		cam_yaw = clampf(cam_yaw - event.relative.x * 0.006, -0.85, 0.85)
		cam_pitch = clampf(cam_pitch + event.relative.y * 0.005, 0.35, 1.20)

func _try_raycast_deploy(screen_pos: Vector2) -> void:
	var vp_pos := screen_pos / float(pixel_shrink)
	var from := camera.project_ray_origin(vp_pos)
	var to := from + camera.project_ray_normal(vp_pos) * 40.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 8) # Layer 8: 3x5 tiles
	var res := sub_vp.world_3d.direct_space_state.intersect_ray(q)
	if res.is_empty():
		return
	var col := int(res["collider"].get_meta("col"))
	var row := int(res["collider"].get_meta("row"))
	var existing: Dictionary = {}
	for u in battle_board.board_units:
		if int(u["col"]) == col and int(u["row"]) == row:
			existing = u
			break

	if selected_junk_idx != -1 and not existing.is_empty():
		var jk: String = junk_bag.pop_at(selected_junk_idx)
		selected_junk_idx = -1
		match jk:
			"rock": existing["max_hp"] = int(existing["max_hp"]) + 55; existing["hp"] = existing["max_hp"]
			"can": existing["armor"] = int(existing["armor"]) + 4
			"rubberduck": existing["atk_spd"] = float(existing["atk_spd"]) + 0.06
		existing["pop_angle"] = -0.6
		audio.sfx_pop()
		hud.show_caption("냠! %s에게 %s!" % [existing["name"], GameData.JUNK_TYPES[jk]["stat_text"]])
		_refresh_hud()
		return

	if selected_bench_uid != -1:
		var bidx := -1
		for i in range(bench.size()):
			if int(bench[i]["uid"]) == selected_bench_uid:
				bidx = i
				break
		if bidx == -1:
			return
		var max_board := 10 if relics.has("shelf") else 8
		if existing.is_empty() and battle_board.board_units.size() >= max_board:
			hud.show_caption("최대 배치 도달!")
			return
		var u: Dictionary = bench.pop_at(bidx)
		if not existing.is_empty():
			battle_board.board_units.erase(existing)
			bench.append(existing)
		u["col"] = col; u["row"] = row; u["pop_angle"] = -PI * 0.5
		battle_board.board_units.append(u)
		selected_bench_uid = -1
		battle_board.highlight_tiles(false)
		audio.sfx_pop()
		battle_board.spawn_unbox_burst(col, row)
		hud.show_caption("📦✨ %s 언박싱! 도트 영웅 팝업!" % u["name"])
		_check_auto_merge()
		battle_board.rebuild_unit_meshes()
		_refresh_hud()

func _physics_process(delta: float) -> void:
	if phase == "claw" or phase == "emergency_claw":
		if claw_rig.claw_state == "idle":
			aim_timer = maxf(0.0, aim_timer - delta)
			if aim_timer <= 0.0:
				_finish_claw_phase()
		var mx := (1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0) - (1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0)
		var mz := (1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0) - (1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0)
		var fine := Input.is_key_pressed(KEY_SHIFT)
		var drop_held := Input.is_key_pressed(KEY_SPACE)
		claw_rig.step_claw(delta, Vector2(mx, mz), fine, drop_held, grabs_left > 0)
		hud.lbl_timer.text = "%.1fs" % aim_timer
	elif phase == "battle":
		battle_board.step_battle(delta, _get_synergy_counts(), speed_mult)
		hud.lbl_timer.text = "%ds" % int(battle_board.battle_timer)
		if not battle_board.boss.is_empty() and int(battle_board.boss["hp"]) > 0:
			hud.lbl_boss.visible = true
			hud.lbl_boss.text = "🚨 %s  HP %d / %d" % [battle_board.boss["name"], int(battle_board.boss["hp"]), int(battle_board.boss["max_hp"])]
		else:
			hud.lbl_boss.visible = false
	else:
		hud.lbl_timer.text = "배치"

func _process(delta: float) -> void:
	battle_board.step_visuals(delta)
	if Input.is_key_pressed(KEY_Q):
		cam_yaw = maxf(-0.85, cam_yaw - 1.3 * delta)
	if Input.is_key_pressed(KEY_E):
		cam_yaw = minf(0.85, cam_yaw + 1.3 * delta)

	var want_x := 0.2
	var want_dist := 10.6
	if cam_mode == "top":
		want_x = BIN_CX; want_dist = 6.6
	elif cam_mode == "all":
		want_x = 0.4; want_dist = 11.2
	elif phase == "claw" or phase == "emergency_claw":
		want_x = BIN_CX + 0.55; want_dist = 7.6
	else:
		want_x = 1.65; want_dist = 8.4

	cam_target_x = lerpf(cam_target_x, want_x, clampf(4.5 * delta, 0.0, 1.0))
	if cam_mode == "auto":
		cam_dist = lerpf(cam_dist, want_dist, clampf(4.0 * delta, 0.0, 1.0))

	camera.position = Vector3(
		cam_target_x + sin(cam_yaw) * cos(cam_pitch) * cam_dist,
		1.0 + sin(cam_pitch) * cam_dist,
		cos(cam_yaw) * cos(cam_pitch) * cam_dist
	)
	camera.look_at(Vector3(cam_target_x, 1.0, 0.0))

func _refresh_hud() -> void:
	var ups: Array[String] = []
	for m in mods:
		ups.append("🔧" + m)
	for r in relics:
		ups.append("✨" + r)
	hud.refresh({
		"wave": wave, "phase": phase, "shop_hp": shop_hp, "coins": coins,
		"claw_lv": claw_lv, "torque": _get_claw_torque(), "grabs_left": grabs_left,
		"bench": bench, "junk_bag": junk_bag,
		"selected_bench_uid": selected_bench_uid, "selected_junk_idx": selected_junk_idx,
		"syn_counts": _get_synergy_counts(), "upgrades": ups
	})
