class_name ClawRig
extends Node2D

signal prize_collected(spec: Dictionary)
signal grab_attempt_finished(collected_any: bool)
signal caption_requested(msg: String)
signal solenoid_clicked()
signal vr2_dropped()
signal ceiling_thud(intensity: float)
signal prize_impacted(mat_kind: String, strength: float)
signal chute_flashed()

# Logical bin bounds (kept compatible with Main.gd mouse/WASD inputs)
const BIN_HALF_X := 1.05
const BIN_HALF_Z := 1.15

var state := "IDLE"
var claw_state := "idle"
var current_move_ratio := 0.0
var current_winch_ratio := 0.0
var parked := false
var gantry_x := 0.0
var gantry_z := 0.0
var _claw_drop_ratio := 0.0 # 0.0 = raised under rail, 1.0 = bottom of bin
var _state_t := 0.0
var _sway_angle := 0.0
var _sway_vel := 0.0
var _prev_head_x := 0.0
var _clamp_squeeze := 0.0 # 0 = open, 1 = closed
var _chute_flash_t := 0.0
var _shake_t := 0.0

var claw_cfg: Dictionary = {
	"speed": 2.4,
	"grip": 1.0,
	"grab_radius": 44.0,
	"head_id": "standard",
	"fail_bonus": 0.0,
}

# Prize items piled inside the left transparent acrylic bin
var prizes: Array[Dictionary] = []
var grabbed_prize: Dictionary = {}
var _next_prize_id := 1

var _tex_carriage: Texture2D
var _tex_head: Texture2D

var _bin_layer: Node2D
var _glass_layer: Node2D
var _gantry_layer: Node2D

func _ready() -> void:
	_tex_carriage = load("res://assets/stage_2d/claw_carriage.png")
	_tex_head = load("res://assets/stage_2d/claw_head.png")

	_bin_layer = Node2D.new()
	_bin_layer.z_index = 12
	add_child(_bin_layer)

	_glass_layer = Node2D.new()
	_glass_layer.z_index = 18
	_glass_layer.draw.connect(_draw_glass_overlay)
	add_child(_glass_layer)

	_gantry_layer = Node2D.new()
	_gantry_layer.z_index = 90
	_gantry_layer.draw.connect(_draw_gantry_and_claw)
	add_child(_gantry_layer)

func set_claw_config(cfg: Dictionary) -> void:
	for k in cfg.keys():
		claw_cfg[k] = cfg[k]

func set_parked(p: bool) -> void:
	parked = p
	if parked and state == "IDLE":
		gantry_x = -0.35
		gantry_z = -0.65

func reset_claw(keep_position: bool = false) -> void:
	state = "IDLE"
	_state_t = 0.0
	_claw_drop_ratio = 0.0
	_clamp_squeeze = 0.0
	grabbed_prize = {}
	if not keep_position:
		gantry_x = 0.0
		gantry_z = 0.0
	claw_state = "idle"
	current_move_ratio = 0.0
	current_winch_ratio = 0.0
	_gantry_layer.queue_redraw()

func populate_bin(specs: Array[Dictionary], is_reroll: bool = false) -> void:
	prizes.clear()
	grabbed_prize = {}
	for i in range(specs.size()):
		spawn_prize_box(specs[i], i, is_reroll)
	_rebuild_bin_nodes()

func spawn_prize_box(sp: Dictionary, idx: int, high_drop: bool = false) -> void:
	# Distribute neatly inside the left transparent bin trapezoid (u in 0.16..0.84, v in 0.12..0.88)
	var col := idx % 2
	var row := int(idx / 2)
	var u := clampf(0.28 + float(col) * 0.44 + randf_range(-0.12, 0.12), 0.14, 0.86)
	var v := clampf(0.14 + float(row % 6) * 0.14 + randf_range(-0.04, 0.04), 0.10, 0.90)
	var p := {
		"pid": _next_prize_id,
		"spec": sp.duplicate(true),
		"uv": Vector2(u, v),
		"vel": Vector2.ZERO,
		"rot": randf_range(-0.32, 0.32),
		"drop_h": randf_range(50.0, 110.0) if high_drop else randf_range(0.0, 18.0),
		"drop_vy": 0.0,
		"grabbed": false,
		"node": null,
	}
	_next_prize_id += 1
	prizes.append(p)
	_create_prize_node(p)

func spawn_prism_capsule() -> void:
	var sp := {
		"kind": "prism",
		"unit_id": "warrior",
		"rarity": "SSR",
		"label": "프리즘",
	}
	spawn_prize_box(sp, prizes.size(), true)
	caption_requested.emit("프리즘 캡슐이 수납칸에 투하되었습니다!")

func shake_bin() -> void:
	_shake_t = 0.42
	for p in prizes:
		if p["grabbed"]:
			continue
		var uv: Vector2 = p["uv"]
		uv.x = clampf(uv.x + randf_range(-0.18, 0.18), 0.14, 0.86)
		uv.y = clampf(uv.y + randf_range(-0.12, 0.12), 0.10, 0.90)
		p["uv"] = uv
		p["rot"] = randf_range(-0.45, 0.45)
		p["drop_h"] = randf_range(12.0, 28.0)
		p["drop_vy"] = -90.0
	prize_impacted.emit("paper", 0.7)

func _create_prize_node(p: Dictionary) -> void:
	if _bin_layer == null:
		return
	var root := Node2D.new()
	var sp: Dictionary = p["spec"]
	var kind := str(sp.get("kind", "unit"))
	var uid := str(sp.get("unit_id", sp.get("id", "warrior")))
	var rarity := str(sp.get("rarity", "N"))

	# Soft paper contact shadow
	var sh := Polygon2D.new()
	sh.polygon = _ellipse_poly(18.0, 9.0, 14)
	sh.color = Color(0.14, 0.09, 0.06, 0.34)
	sh.position = Vector2(2, 12)
	root.add_child(sh)

	# Rarity backing aura for SR / SSR / prism
	if rarity == "SSR" or kind == "prism":
		var glow := Polygon2D.new()
		glow.polygon = _ellipse_poly(24.0, 22.0, 16)
		glow.color = Color(1.0, 0.84, 0.28, 0.32)
		root.add_child(glow)
	elif rarity == "SR":
		var glow := Polygon2D.new()
		glow.polygon = _ellipse_poly(22.0, 20.0, 16)
		glow.color = Color(0.55, 0.78, 1.0, 0.28)
		root.add_child(glow)

	# Try loading actual 2D hero sprite or draw crisp colorful origami token
	var tex: Texture2D = null
	if kind == "unit" or kind == "hero" or sp.has("unit_id"):
		var frames := PixelHeroArt.get_unit_anim_frames(uid, 1, "idle")
		if frames.size() > 0:
			tex = frames[0]

	if tex != null:
		# White cardstock sticker backing
		var back := Sprite2D.new()
		back.texture = tex
		back.modulate = Color(0.98, 0.96, 0.90, 0.95)
		var ts := tex.get_size()
		var target_px := 46.0
		var sc := target_px / maxf(1.0, maxf(ts.x, ts.y))
		back.scale = Vector2(sc * 1.12, sc * 1.12)
		root.add_child(back)

		var spr := Sprite2D.new()
		spr.texture = tex
		spr.scale = Vector2(sc, sc)
		root.add_child(spr)
	else:
		# Colorful origami jewel/capsule/junk polygon
		var col := Color("#e25c43")
		if kind == "prism":
			col = Color("#f6c744")
		elif kind == "junk" or kind == "tag_hazard":
			col = Color("#8c8378")
		elif kind == "coin" or kind == "gold":
			col = Color("#f0b429")
		else:
			var pal := [Color("#e0533c"), Color("#3e8ed0"), Color("#48a868"), Color("#e8a838"), Color("#9b5de5")]
			col = pal[int(p["pid"]) % pal.size()]

		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(0, -18), Vector2(16, -4), Vector2(11, 14), Vector2(-11, 14), Vector2(-16, -4)
		])
		poly.color = col
		root.add_child(poly)
		var facet := Polygon2D.new()
		facet.polygon = PackedVector2Array([
			Vector2(0, -18), Vector2(16, -4), Vector2(0, 4)
		])
		facet.color = col.lightened(0.24)
		root.add_child(facet)

	_bin_layer.add_child(root)
	p["node"] = root
	_sync_prize_node(p)

func _rebuild_bin_nodes() -> void:
	for c in _bin_layer.get_children():
		c.queue_free()
	for p in prizes:
		_create_prize_node(p)

func _sync_prize_node(p: Dictionary) -> void:
	var node: Node2D = p.get("node")
	if node == null or not is_instance_valid(node):
		return
	var uv: Vector2 = p["uv"]
	var scr := Stage2D.bin_uv_to_screen(uv)
	var dsc := lerpf(0.84, 1.12, uv.y)
	node.position = Vector2(scr.x, scr.y - float(p["drop_h"]))
	node.rotation = float(p["rot"])
	node.scale = Vector2(dsc, dsc)
	node.z_index = int(uv.y * 100.0)

func request_drop_or_brake() -> bool:
	if state == "IDLE":
		parked = false
		state = "DESCENDING"
		_state_t = 0.0
		_claw_drop_ratio = 0.0
		_clamp_squeeze = 0.0
		solenoid_clicked.emit()
		return true
	elif state == "DESCENDING" and _claw_drop_ratio > 0.25:
		_enter_closing_state()
		return true
	return false

func _enter_closing_state() -> void:
	state = "CLOSING"
	_state_t = 0.0
	solenoid_clicked.emit()
	_try_grab_nearest_prize()

func _try_grab_nearest_prize() -> void:
	grabbed_prize = {}
	var aim_uv := _gantry_to_bin_uv()
	var aim_scr := Stage2D.bin_uv_to_screen(aim_uv)
	var grab_rad := float(claw_cfg.get("grab_radius", 52.0))
	var best_p: Dictionary = {}
	var best_d := grab_rad

	for p in prizes:
		if p["grabbed"]:
			continue
		var p_scr := Stage2D.bin_uv_to_screen(p["uv"])
		var d := p_scr.distance_to(aim_scr)
		if d < best_d:
			best_d = d
			best_p = p

	if not best_p.is_empty():
		var grip := float(claw_cfg.get("grip", 1.0)) + float(claw_cfg.get("fail_bonus", 0.0))
		var hit_prob := clampf(0.88 - (best_d / maxf(1.0, grab_rad)) * 0.25 + (grip - 1.0) * 0.15, 0.55, 0.99)
		if randf() <= hit_prob:
			best_p["grabbed"] = true
			grabbed_prize = best_p
			prize_impacted.emit("paper", 0.85)
		else:
			# Nudge the missed prize slightly for tactile feel
			var uv: Vector2 = best_p["uv"]
			uv.x = clampf(uv.x + randf_range(-0.10, 0.10), 0.14, 0.86)
			best_p["uv"] = uv
			best_p["rot"] = randf_range(-0.5, 0.5)
			prize_impacted.emit("wood", 0.5)

func _gantry_to_bin_uv() -> Vector2:
	var u := clampf((gantry_x + BIN_HALF_X) / (BIN_HALF_X * 2.0), 0.06, 0.94)
	var v := clampf((gantry_z + BIN_HALF_Z) / (BIN_HALF_Z * 2.0), 0.06, 0.94)
	return Vector2(u, v)

func step_claw(delta: float, move_dir: Vector2, fine: bool, has_mouse_target: bool = false, mouse_local_xz: Vector2 = Vector2.ZERO) -> void:
	_state_t += delta
	if _chute_flash_t > 0.0:
		_chute_flash_t = maxf(0.0, _chute_flash_t - delta)
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)

	# Settle dropped bin prizes with crisp gravity bounce
	for p in prizes:
		if p["grabbed"]:
			continue
		if float(p["drop_h"]) > 0.0 or float(p["drop_vy"]) != 0.0:
			p["drop_vy"] = float(p["drop_vy"]) + 420.0 * delta
			p["drop_h"] = float(p["drop_h"]) - float(p["drop_vy"]) * delta
			if float(p["drop_h"]) <= 0.0:
				p["drop_h"] = 0.0
				if absf(float(p["drop_vy"])) > 55.0:
					p["drop_vy"] = -float(p["drop_vy"]) * 0.28
				else:
					p["drop_vy"] = 0.0
		_sync_prize_node(p)

	var spd := float(claw_cfg.get("speed", 2.4)) * (0.45 if fine else 1.0)
	match state:
		"IDLE":
			if parked:
				gantry_x = lerpf(gantry_x, -0.35, minf(1.0, delta * 5.0))
				gantry_z = lerpf(gantry_z, -0.65, minf(1.0, delta * 5.0))
			else:
				if has_mouse_target:
					gantry_x = lerpf(gantry_x, clampf(mouse_local_xz.x, -BIN_HALF_X, BIN_HALF_X), minf(1.0, delta * 12.0))
					gantry_z = lerpf(gantry_z, clampf(mouse_local_xz.y, -BIN_HALF_Z, BIN_HALF_Z), minf(1.0, delta * 12.0))
				elif move_dir.length_squared() > 0.001:
					gantry_x = clampf(gantry_x + move_dir.x * spd * delta, -BIN_HALF_X, BIN_HALF_X)
					gantry_z = clampf(gantry_z + move_dir.y * spd * delta, -BIN_HALF_Z, BIN_HALF_Z)
			_claw_drop_ratio = lerpf(_claw_drop_ratio, 0.0, minf(1.0, delta * 10.0))
			_clamp_squeeze = lerpf(_clamp_squeeze, 0.0, minf(1.0, delta * 10.0))

		"DESCENDING":
			_claw_drop_ratio = minf(1.0, _claw_drop_ratio + delta * 1.95)
			if _claw_drop_ratio >= 1.0:
				_enter_closing_state()

		"CLOSING":
			_clamp_squeeze = minf(1.0, _state_t / 0.24)
			if _state_t >= 0.30:
				state = "RISING"
				_state_t = 0.0

		"RISING":
			_claw_drop_ratio = maxf(0.0, _claw_drop_ratio - delta * 1.65)
			if _claw_drop_ratio <= 0.0:
				ceiling_thud.emit(0.75)
				state = "RETURNING"
				_state_t = 0.0

		"RETURNING":
			# Glide smoothly toward the front-right drop lip of the bin (above bench/board edge)
			var target_x := 0.72
			var target_z := 0.82
			gantry_x = move_toward(gantry_x, target_x, delta * 3.1)
			gantry_z = move_toward(gantry_z, target_z, delta * 3.1)
			if absf(gantry_x - target_x) < 0.03 and absf(gantry_z - target_z) < 0.03:
				state = "RELEASING"
				_state_t = 0.0
				_clamp_squeeze = 0.0
				vr2_dropped.emit()
				_finish_release()

		"RELEASING":
			_clamp_squeeze = lerpf(_clamp_squeeze, 0.0, minf(1.0, delta * 12.0))
			if _state_t >= 0.28:
				state = "IDLE"
				_state_t = 0.0

	# Sync grabbed prize right inside the brass claw prongs
	var head_pos := _get_claw_head_screen_pos()
	var vx := (head_pos.x - _prev_head_x) / maxf(0.001, delta)
	_prev_head_x = head_pos.x
	_sway_vel += (-vx * 0.0014 - _sway_angle * 28.0 - _sway_vel * 6.5) * delta
	_sway_angle = clampf(_sway_angle + _sway_vel * delta, -0.35, 0.35)

	if not grabbed_prize.is_empty():
		var gnode: Node2D = grabbed_prize.get("node")
		if gnode != null and is_instance_valid(gnode):
			gnode.position = head_pos + Vector2(sin(_sway_angle) * 16.0, 26.0)
			gnode.rotation = _sway_angle * 1.15
			gnode.z_index = 85

	claw_state = state.to_lower()
	current_move_ratio = clampf(absf(vx) / 260.0, 0.0, 1.0)
	current_winch_ratio = 1.0 if (state == "DESCENDING" or state == "RISING") else 0.0
	_gantry_layer.queue_redraw()
	_glass_layer.queue_redraw()

func _finish_release() -> void:
	var got_any := not grabbed_prize.is_empty()
	if got_any:
		var sp: Dictionary = grabbed_prize["spec"]
		var gnode: Node2D = grabbed_prize.get("node")
		if gnode != null and is_instance_valid(gnode):
			gnode.queue_free()
		prizes.erase(grabbed_prize)
		grabbed_prize = {}
		_chute_flash_t = 0.35
		chute_flashed.emit()
		prize_collected.emit(sp)
	grab_attempt_finished.emit(got_any)

func _get_rail_t() -> float:
	var uv := _gantry_to_bin_uv()
	return lerpf(0.14, 0.86, uv.y)

func _get_carriage_screen_pos() -> Vector2:
	var uv := _gantry_to_bin_uv()
	var bin_scr := Stage2D.bin_uv_to_screen(uv)
	var anchors := Stage2D.rail_anchors(_get_rail_t())
	var rail_y := anchors[0].y
	return Vector2(clampf(bin_scr.x, anchors[0].x + 26.0, anchors[1].x - 26.0), rail_y)

func _get_claw_head_screen_pos() -> Vector2:
	var car := _get_carriage_screen_pos()
	var bin_scr := Stage2D.bin_uv_to_screen(_gantry_to_bin_uv())
	var rest_y := car.y + 52.0
	var drop_y := bin_scr.y - 26.0
	return Vector2(car.x, lerpf(rest_y, drop_y, _claw_drop_ratio))

func _draw_glass_overlay() -> void:
	# Subtle glossy acrylic pane sheen over the left bin
	var poly := PackedVector2Array([
		Stage2D.BIN_TL + Vector2(-8, -24),
		Stage2D.BIN_TR + Vector2(8, -24),
		Stage2D.BIN_BR + Vector2(8, 8),
		Stage2D.BIN_BL + Vector2(-12, 8),
	])
	_glass_layer.draw_colored_polygon(poly, Color(0.95, 0.98, 1.0, 0.06))
	# Crisp specular glass edge highlight
	_glass_layer.draw_line(poly[1], poly[2], Color(1.0, 1.0, 1.0, 0.32), 2.0, true)
	_glass_layer.draw_line(poly[0], poly[1], Color(1.0, 1.0, 1.0, 0.24), 1.5, true)

	# Aiming laser target ring on bin floor when active
	if not parked and state == "IDLE":
		var aim_scr := Stage2D.bin_uv_to_screen(_gantry_to_bin_uv())
		_glass_layer.draw_arc(aim_scr, 22.0, 0.0, TAU, 28, Color(1.0, 0.82, 0.25, 0.85), 2.5, true)
		_glass_layer.draw_circle(aim_scr, 4.0, Color(1.0, 0.35, 0.22, 0.9))

	if _chute_flash_t > 0.0:
		var a := _chute_flash_t / 0.35
		var drop_scr := Stage2D.bin_uv_to_screen(Vector2(0.84, 0.88))
		_glass_layer.draw_circle(drop_scr, 38.0 * (1.2 - a * 0.4), Color(1.0, 0.92, 0.45, a * 0.55))

func _draw_gantry_and_claw() -> void:
	var t := _get_rail_t()
	var anchors := Stage2D.rail_anchors(t)
	var lp := anchors[0]
	var rp := anchors[1]
	var car := _get_carriage_screen_pos()
	var head := _get_claw_head_screen_pos()
	var rail_sc := lerpf(0.82, 1.08, t)

	# Overhead horizontal double brass gantry rods spanning left-to-right side rails
	var shadow_col := Color(0.12, 0.08, 0.04, 0.28)
	var brass_dark := Color("#7a5a26")
	var brass_mid := Color("#c69c4b")
	var brass_hi := Color("#f0d78c")

	# Subtle drop shadow below the bar
	_gantry_layer.draw_line(lp + Vector2(0, 10), rp + Vector2(0, 10), shadow_col, 7.0 * rail_sc, true)
	# Upper & lower brass rods
	for dy in [-6.0, 6.0]:
		var p1 := lp + Vector2(0, dy * rail_sc)
		var p2 := rp + Vector2(0, dy * rail_sc)
		_gantry_layer.draw_line(p1, p2, brass_dark, 6.0 * rail_sc, true)
		_gantry_layer.draw_line(p1, p2, brass_mid, 3.6 * rail_sc, true)
		_gantry_layer.draw_line(p1 + Vector2(0, -1.0), p2 + Vector2(0, -1.0), brass_hi, 1.3 * rail_sc, true)

	# Red-and-cream rail end-cap sliders on both side rails
	for ep in [lp, rp]:
		var cap_sz := Vector2(28.0, 22.0) * rail_sc
		var rect := Rect2(ep - cap_sz * 0.5, cap_sz)
		_gantry_layer.draw_rect(rect, Color("#9e2c26"), true)
		_gantry_layer.draw_rect(rect, Color("#f2e3c6"), false, 2.0)

	# Dual steel suspension cables from carriage down to claw head
	var cable_off := 8.0 * rail_sc
	var swayed_head := head + Vector2(sin(_sway_angle) * 14.0, 0.0)
	_gantry_layer.draw_line(car + Vector2(-cable_off, 14.0), swayed_head + Vector2(-cable_off * 0.5, -22.0), Color("#3a342c"), 2.2, true)
	_gantry_layer.draw_line(car + Vector2(cable_off, 14.0), swayed_head + Vector2(cable_off * 0.5, -22.0), Color("#5c5246"), 2.0, true)

	# Museum-grade brass claw head sprite (squeezes inward when grabbing!)
	if _tex_head != null:
		var h_sz := _tex_head.get_size() * (0.44 * rail_sc)
		var squeeze_x := lerpf(1.0, 0.72, _clamp_squeeze)
		var draw_sz := Vector2(h_sz.x * squeeze_x, h_sz.y * lerpf(1.0, 1.06, _clamp_squeeze))
		_gantry_layer.draw_set_transform(swayed_head, _sway_angle, Vector2.ONE)
		_gantry_layer.draw_texture_rect(_tex_head, Rect2(-draw_sz * Vector2(0.5, 0.34), draw_sz), false)
		_gantry_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Museum-grade brass carriage box sitting cleanly on the horizontal rods
	if _tex_carriage != null:
		var c_sz := _tex_carriage.get_size() * (0.46 * rail_sc)
		_gantry_layer.draw_texture_rect(_tex_carriage, Rect2(car - c_sz * 0.5, c_sz), false)

static func _ellipse_poly(rx: float, ry: float, segs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts
