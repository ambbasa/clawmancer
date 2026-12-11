class_name BattleVfxPool
extends Node2D

var _pixel_font: Font
var _popups: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _vfx_sprites: Array[Dictionary] = []
var _scorches: Array[Dictionary] = []
var _pillars: Array[Dictionary] = []

var _popup_layer: Node2D
var _sprite_layer: Node2D
var _draw_layer: Node2D

func _ready() -> void:
	if ResourceLoader.exists("res://fonts/Galmuri11.ttf"):
		_pixel_font = load("res://fonts/Galmuri11.ttf")
	_draw_layer = Node2D.new()
	_draw_layer.z_index = 45
	_draw_layer.draw.connect(_draw_fx)
	add_child(_draw_layer)

	_sprite_layer = Node2D.new()
	_sprite_layer.z_index = 55
	add_child(_sprite_layer)

	_popup_layer = Node2D.new()
	_popup_layer.z_index = 70
	add_child(_popup_layer)

func reset() -> void:
	for p in _popups:
		if is_instance_valid(p.get("lbl")):
			p["lbl"].queue_free()
	_popups.clear()
	for s in _vfx_sprites:
		if is_instance_valid(s.get("spr")):
			s["spr"].queue_free()
	_vfx_sprites.clear()
	_particles.clear()
	_rings.clear()
	_scorches.clear()
	_pillars.clear()
	if _draw_layer:
		_draw_layer.queue_redraw()

func spawn_damage_popup(pos: Vector3, text: String, col: Color, is_big: bool = false) -> void:
	if _popup_layer == null:
		return
	var scr := Stage2D.board3_to_screen(pos) + Vector2(randf_range(-12.0, 12.0), -18.0)
	var lbl := Label.new()
	lbl.text = text
	if _pixel_font:
		lbl.add_theme_font_override("font", _pixel_font)
	lbl.add_theme_font_size_override("font_size", 18 if is_big else 13)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.04, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = scr - Vector2(36.0, 12.0)
	_popup_layer.add_child(lbl)
	_popups.append({
		"lbl": lbl,
		"pos": scr,
		"vy": -52.0 if is_big else -38.0,
		"life": 0.72 if is_big else 0.56,
		"max_life": 0.72 if is_big else 0.56,
	})

func spawn_particle_burst(pos: Vector3, count: int, col_a: Color, col_b: Color, speed_min: float = 1.3, speed_max: float = 2.8, up_min: float = 1.6, up_max: float = 3.4, life_sec: float = 0.48) -> void:
	var scr := Stage2D.board3_to_screen(pos)
	for i in range(mini(count, 24)):
		var ang := randf() * TAU
		var spd := randf_range(speed_min, speed_max) * 34.0
		_particles.append({
			"pos": scr,
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd * 0.55 - randf_range(up_min, up_max) * 26.0),
			"col": col_a.lerp(col_b, randf()),
			"sz": randf_range(3.0, 6.2),
			"life": life_sec * randf_range(0.75, 1.15),
			"max_life": life_sec,
		})

func spawn_ring_fx(pos: Vector3, col: Color, start_sc: float = 0.4, end_sc: float = 2.1, duration: float = 0.34, _rise_speed: float = 0.0) -> void:
	var scr := Stage2D.board3_to_screen(pos)
	_rings.append({
		"pos": scr,
		"col": col,
		"r0": start_sc * 22.0,
		"r1": end_sc * 24.0,
		"life": duration,
		"max_life": maxf(0.05, duration),
	})

func spawn_paper_vfx(vfx_name: String, pos: Vector3, world_size: float = 0.95, start_sc: float = 0.45, end_sc: float = 1.25, duration: float = 0.28, spin_z: float = 0.0, rise: float = 0.22, tint: Color = Color.WHITE) -> void:
	var tex := PixelHeroArt.get_vfx_asset(vfx_name)
	if tex == null or _sprite_layer == null:
		spawn_ring_fx(pos, tint, start_sc * 0.6, end_sc, duration)
		return
	var scr := Stage2D.board3_to_screen(pos)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.modulate = tint
	spr.position = scr
	var base_sc := (world_size * 52.0) / maxf(32.0, float(tex.get_width()))
	spr.scale = Vector2.ONE * (base_sc * start_sc)
	_sprite_layer.add_child(spr)
	_vfx_sprites.append({
		"spr": spr,
		"base_sc": base_sc,
		"sc0": start_sc,
		"sc1": end_sc,
		"spin": spin_z,
		"rise": rise * 45.0,
		"tint": tint,
		"life": duration,
		"max_life": maxf(0.05, duration),
	})

func spawn_scorch_decal(pos_xz: Vector2, scale_r: float = 1.15, col: Color = Color(0.18, 0.12, 0.09, 0.48)) -> void:
	var scr := Stage2D.board_to_screen(pos_xz)
	_scorches.append({
		"pos": scr,
		"rx": scale_r * 22.0,
		"ry": scale_r * 13.0,
		"col": col,
		"life": 3.5,
		"max_life": 3.5,
	})
	if _scorches.size() > 16:
		_scorches.pop_front()

func spawn_pillar(cx: float, cz: float) -> void:
	var scr := Stage2D.board_to_screen(Vector2(cx, cz))
	_pillars.append({
		"pos": scr,
		"life": 0.45,
		"max_life": 0.45,
	})

func step(real_dt: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["life"] = float(p["life"]) - real_dt
		var lbl: Label = p["lbl"]
		if not is_instance_valid(lbl) or float(p["life"]) <= 0.0:
			if is_instance_valid(lbl):
				lbl.queue_free()
			_popups.remove_at(i)
			continue
		p["pos"] = (p["pos"] as Vector2) + Vector2(0.0, float(p["vy"]) * real_dt)
		p["vy"] = float(p["vy"]) * (1.0 - minf(1.0, real_dt * 3.5))
		lbl.position = (p["pos"] as Vector2) - Vector2(36.0, 12.0)
		lbl.modulate.a = clampf(float(p["life"]) / float(p["max_life"]) * 1.4, 0.0, 1.0)

	for i in range(_vfx_sprites.size() - 1, -1, -1):
		var s: Dictionary = _vfx_sprites[i]
		s["life"] = float(s["life"]) - real_dt
		var spr: Sprite2D = s["spr"]
		if not is_instance_valid(spr) or float(s["life"]) <= 0.0:
			if is_instance_valid(spr):
				spr.queue_free()
			_vfx_sprites.remove_at(i)
			continue
		var prog := 1.0 - float(s["life"]) / float(s["max_life"])
		var sc := float(s["base_sc"]) * lerpf(float(s["sc0"]), float(s["sc1"]), prog)
		spr.scale = Vector2(sc, sc)
		spr.rotation += float(s["spin"]) * real_dt
		spr.position.y -= float(s["rise"]) * real_dt
		var tint: Color = s["tint"]
		spr.modulate = Color(tint.r, tint.g, tint.b, tint.a * clampf(1.0 - prog, 0.0, 1.0))

	for i in range(_particles.size() - 1, -1, -1):
		var pt: Dictionary = _particles[i]
		pt["life"] = float(pt["life"]) - real_dt
		if float(pt["life"]) <= 0.0:
			_particles.remove_at(i)
			continue
		var vel: Vector2 = pt["vel"]
		vel.y += 280.0 * real_dt
		pt["vel"] = vel
		pt["pos"] = (pt["pos"] as Vector2) + vel * real_dt

	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["life"] = float(r["life"]) - real_dt
		if float(r["life"]) <= 0.0:
			_rings.remove_at(i)

	for i in range(_scorches.size() - 1, -1, -1):
		var sc: Dictionary = _scorches[i]
		sc["life"] = float(sc["life"]) - real_dt
		if float(sc["life"]) <= 0.0:
			_scorches.remove_at(i)

	for i in range(_pillars.size() - 1, -1, -1):
		var pl: Dictionary = _pillars[i]
		pl["life"] = float(pl["life"]) - real_dt
		if float(pl["life"]) <= 0.0:
			_pillars.remove_at(i)

	if _draw_layer:
		_draw_layer.queue_redraw()

func _draw_fx() -> void:
	for sc in _scorches:
		var a := clampf(float(sc["life"]) / float(sc["max_life"]), 0.0, 1.0)
		var col: Color = sc["col"]
		col.a *= a
		_draw_ellipse(_draw_layer, sc["pos"], float(sc["rx"]), float(sc["ry"]), col)

	for pl in _pillars:
		var a := clampf(float(pl["life"]) / float(pl["max_life"]), 0.0, 1.0)
		var pos: Vector2 = pl["pos"]
		_draw_layer.draw_rect(Rect2(pos.x - 16.0 * a, pos.y - 160.0, 32.0 * a, 160.0), Color(1.0, 0.85, 0.35, a * 0.55), true)

	for r in _rings:
		var prog := 1.0 - float(r["life"]) / float(r["max_life"])
		var rad := lerpf(float(r["r0"]), float(r["r1"]), prog)
		var col: Color = r["col"]
		col.a *= (1.0 - prog)
		_draw_layer.draw_arc(r["pos"], rad, 0.0, TAU, 24, col, 3.0 * (1.0 - prog * 0.5), true)

	for pt in _particles:
		var a := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		var col: Color = pt["col"]
		col.a *= a
		var sz := float(pt["sz"]) * (0.4 + 0.6 * a)
		var pos: Vector2 = pt["pos"]
		_draw_layer.draw_rect(Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col, true)

static func _draw_ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(18):
		var a := float(i) / 18.0 * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, col)
