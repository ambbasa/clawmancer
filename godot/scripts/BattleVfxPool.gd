class_name BattleVfxPool
extends Node3D

const DMG_POOL_SIZE := 48
const PARTICLE_POOL_SIZE := 140
const RING_POOL_SIZE := 28
const VFX_POOL_SIZE := 48
const SCORCH_POOL_SIZE := 24
const CONFETTI_POOL_SIZE := 72
const SLASH_POOL_SIZE := 16
const STAR_POOL_SIZE := 28

var _pixel_font: Font
var _shared_particle_mesh: BoxMesh
var shared_ring_mesh: CylinderMesh
var _shared_pillar_mesh: CylinderMesh
var _shared_confetti_mesh: QuadMesh
var _shared_slash_mesh: ArrayMesh
var _shared_star_mesh: ArrayMesh

var _dmg_pool: Array[Dictionary] = []
var _particle_pool: Array[Dictionary] = []
var _ring_pool: Array[Dictionary] = []
var _vfx_pool: Array[Dictionary] = []
var _scorch_pool: Array[Dictionary] = []
var _confetti_pool: Array[Dictionary] = []
var _pillars: Array[Dictionary] = []
var _slash_pool: Array[Dictionary] = []
var _star_pool: Array[Dictionary] = []

func _ready() -> void:
	_pixel_font = load("res://fonts/Galmuri11.ttf") as Font
	_init_pools()

func _init_pools() -> void:
	_shared_particle_mesh = BoxMesh.new()
	_shared_particle_mesh.size = Vector3(0.085, 0.085, 0.025)

	shared_ring_mesh = CylinderMesh.new()
	shared_ring_mesh.top_radius = 0.42
	shared_ring_mesh.bottom_radius = 0.42
	shared_ring_mesh.height = 0.03
	shared_ring_mesh.radial_segments = 16

	_shared_pillar_mesh = CylinderMesh.new()
	_shared_pillar_mesh.top_radius = 0.50
	_shared_pillar_mesh.bottom_radius = 0.62
	_shared_pillar_mesh.height = 4.2
	_shared_pillar_mesh.radial_segments = 16

	for _i in range(DMG_POOL_SIZE):
		var lbl := Label3D.new()
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.shaded = false
		lbl.font_size = 34
		lbl.outline_size = 8
		lbl.outline_modulate = Color("#120d1d")
		lbl.pixel_size = 0.009
		if _pixel_font != null:
			lbl.font = _pixel_font
		lbl.visible = false
		add_child(lbl)
		_dmg_pool.append({
			"node": lbl, "active": false, "life": 0.0, "max_life": 0.75,
			"vel": Vector3.ZERO, "base_scale": 1.0, "color": Color.WHITE
		})

	for _i in range(PARTICLE_POOL_SIZE):
		var mi := MeshInstance3D.new()
		mi.mesh = _shared_particle_mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_particle_pool.append({
			"node": mi, "mat": mat, "active": false, "life": 0.0, "max_life": 0.5,
			"vel": Vector3.ZERO, "grav": 8.5, "spin": Vector3.ZERO, "color": Color.WHITE
		})

	for _i in range(RING_POOL_SIZE):
		var ri := MeshInstance3D.new()
		ri.mesh = shared_ring_mesh
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ri.material_override = rmat
		ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ri.visible = false
		add_child(ri)
		_ring_pool.append({
			"node": ri, "mat": rmat, "active": false, "life": 0.0, "max_life": 0.35,
			"start_scale": 0.4, "end_scale": 2.2, "color": Color.WHITE, "rise": 0.0
		})

	for _i: int in range(VFX_POOL_SIZE):
		var vsp := Sprite3D.new()
		vsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		vsp.shaded = false
		vsp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		vsp.no_depth_test = false
		vsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vsp.visible = false
		add_child(vsp)
		_vfx_pool.append({
			"node": vsp, "active": false, "life": 0.0, "max_life": 0.30,
			"start_scale": 0.5, "end_scale": 1.3, "spin_z": 0.0, "rise": 0.25, "tint": Color.WHITE,
			"priority": false
		})

	_shared_confetti_mesh = QuadMesh.new()
	_shared_confetti_mesh.size = Vector2(0.115, 0.085)
	for _i: int in range(CONFETTI_POOL_SIZE):
		var cmi := MeshInstance3D.new()
		cmi.mesh = _shared_confetti_mesh
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color("#f6efe2")
		cmat.roughness = 0.88
		cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmi.material_override = cmat
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cmi.visible = false
		add_child(cmi)
		_confetti_pool.append({
			"node": cmi, "mat": cmat, "active": false,
			"vel": Vector3.ZERO, "ang_vel": Vector3.ZERO,
			"life": 0.0, "max_life": 1.4, "flutter_ph": 0.0,
			"color": Color("#f6efe2"), "landed": false
		})

	for _i: int in range(SCORCH_POOL_SIZE):
		var sc_mi := MeshInstance3D.new()
		sc_mi.mesh = shared_ring_mesh
		var sc_mat := StandardMaterial3D.new()
		sc_mat.albedo_color = Color(0.16, 0.11, 0.09, 0.50)
		sc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sc_mi.material_override = sc_mat
		sc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sc_mi.visible = false
		add_child(sc_mi)
		_scorch_pool.append({"node": sc_mi, "mat": sc_mat, "active": false, "life": 0.0, "max_life": 4.2, "color": Color(0.16, 0.11, 0.09, 0.50)})

	# 3D Crescent Slash Arc mesh (curved tapered ribbon in XZ plane)
	var st_sl := SurfaceTool.new()
	st_sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	var arc_span := deg_to_rad(135.0)
	for si in range(segs):
		var u0 := float(si) / float(segs)
		var u1 := float(si + 1) / float(segs)
		var a0 := lerpf(-arc_span * 0.5, arc_span * 0.5, u0)
		var a1 := lerpf(-arc_span * 0.5, arc_span * 0.5, u1)
		var w0 := sin(u0 * PI) * 0.24
		var w1 := sin(u1 * PI) * 0.24
		var r_out := 0.72
		var r0_in := r_out - w0
		var r1_in := r_out - w1
		var p0_o := Vector3(cos(a0) * r_out, 0.0, sin(a0) * r_out)
		var p0_i := Vector3(cos(a0) * r0_in, 0.0, sin(a0) * r0_in)
		var p1_o := Vector3(cos(a1) * r_out, 0.0, sin(a1) * r_out)
		var p1_i := Vector3(cos(a1) * r1_in, 0.0, sin(a1) * r1_in)
		st_sl.add_vertex(p0_o); st_sl.add_vertex(p1_o); st_sl.add_vertex(p1_i)
		st_sl.add_vertex(p0_o); st_sl.add_vertex(p1_i); st_sl.add_vertex(p0_i)
	_shared_slash_mesh = st_sl.commit()

	for _i: int in range(SLASH_POOL_SIZE):
		var sl_mi := MeshInstance3D.new()
		sl_mi.mesh = _shared_slash_mesh
		var sl_mat := StandardMaterial3D.new()
		sl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sl_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sl_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		sl_mi.material_override = sl_mat
		sl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sl_mi.visible = false
		add_child(sl_mi)
		_slash_pool.append({
			"node": sl_mi, "mat": sl_mat, "active": false, "life": 0.0, "max_life": 0.18,
			"base_yaw": 0.0, "sweep": 1.1, "base_scale": 1.0, "color": Color.WHITE
		})

	# 4-Point Starburst Spark mesh (crossed diamond blades)
	var st_st := SurfaceTool.new()
	st_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arm_l := 0.22
	var arm_w := 0.042
	var star_axes := [
		[Vector3(arm_l, 0, 0), Vector3(0, arm_w, 0)],
		[Vector3(0, arm_l, 0), Vector3(arm_w, 0, 0)],
		[Vector3(0, 0, arm_l), Vector3(0, arm_w, 0)],
	]
	for ax in star_axes:
		var a_tip: Vector3 = ax[0]
		var a_side: Vector3 = ax[1]
		st_st.add_vertex(a_tip); st_st.add_vertex(a_side); st_st.add_vertex(-a_side)
		st_st.add_vertex(-a_tip); st_st.add_vertex(-a_side); st_st.add_vertex(a_side)
	_shared_star_mesh = st_st.commit()

	for _i: int in range(STAR_POOL_SIZE):
		var st_mi := MeshInstance3D.new()
		st_mi.mesh = _shared_star_mesh
		var st_mat := StandardMaterial3D.new()
		st_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		st_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		st_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		st_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st_mi.material_override = st_mat
		st_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st_mi.visible = false
		add_child(st_mi)
		_star_pool.append({
			"node": st_mi, "mat": st_mat, "active": false, "life": 0.0, "max_life": 0.26,
			"vel": Vector3.ZERO, "spin": Vector3.ZERO, "base_scale": 1.0, "color": Color("#ffe873")
		})

func reset() -> void:
	for d in _dmg_pool:
		d["active"] = false
		(d["node"] as Label3D).visible = false
	for p in _particle_pool:
		p["active"] = false
		(p["node"] as MeshInstance3D).visible = false
	for r in _ring_pool:
		r["active"] = false
		(r["node"] as MeshInstance3D).visible = false
	for v in _vfx_pool:
		v["active"] = false
		v["priority"] = false
		(v["node"] as Sprite3D).visible = false
	for cf in _confetti_pool:
		cf["active"] = false
		(cf["node"] as MeshInstance3D).visible = false
	for sc in _scorch_pool:
		sc["active"] = false
		(sc["node"] as MeshInstance3D).visible = false
	for pil in _pillars:
		if is_instance_valid(pil.get("node")):
			(pil["node"] as Node3D).queue_free()
	_pillars.clear()
	for sl in _slash_pool:
		sl["active"] = false
		(sl["node"] as MeshInstance3D).visible = false
	for st in _star_pool:
		st["active"] = false
		(st["node"] as MeshInstance3D).visible = false

func spawn_damage_popup(pos: Vector3, text: String, col: Color, is_big: bool = false) -> void:
	if _dmg_pool.is_empty():
		return
	var slot: Dictionary = {}
	for d in _dmg_pool:
		if not bool(d["active"]):
			slot = d
			break
	if slot.is_empty():
		slot = _dmg_pool[0]
	var lbl: Label3D = slot["node"]
	lbl.text = text
	lbl.modulate = col
	lbl.font_size = 46 if is_big else 32
	lbl.position = pos + Vector3(randf_range(-0.22, 0.22), 0.72, randf_range(-0.14, 0.14))
	var base_sc := 1.25 if is_big else 0.95
	lbl.scale = Vector3.ONE * (base_sc * 1.45)
	lbl.visible = true
	slot["active"] = true
	slot["max_life"] = 0.95 if is_big else 0.68
	slot["life"] = slot["max_life"]
	slot["vel"] = Vector3(randf_range(-0.45, 0.45), 2.15 if is_big else 1.75, randf_range(-0.25, 0.25))
	slot["base_scale"] = base_sc
	slot["color"] = col

func spawn_particle_burst(pos: Vector3, count: int, col_a: Color, col_b: Color, speed_min: float = 1.3, speed_max: float = 2.8, up_min: float = 1.6, up_max: float = 3.4, life_sec: float = 0.48) -> void:
	var spawned := 0
	for p in _particle_pool:
		if bool(p["active"]):
			continue
		var mi: MeshInstance3D = p["node"]
		var mat: StandardMaterial3D = p["mat"]
		var c := col_a if (spawned % 2 == 0) else col_b
		mat.albedo_color = c
		mi.position = pos
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		mi.scale = Vector3.ONE * randf_range(0.75, 1.35)
		mi.visible = true
		var ang := (float(spawned) / maxf(1.0, float(count))) * TAU + randf_range(-0.35, 0.35)
		var spd := randf_range(speed_min, speed_max)
		p["active"] = true
		p["max_life"] = life_sec * randf_range(0.82, 1.18)
		p["life"] = p["max_life"]
		p["vel"] = Vector3(cos(ang) * spd, randf_range(up_min, up_max), sin(ang) * spd)
		p["grav"] = 8.8
		p["spin"] = Vector3(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))
		p["color"] = c
		spawned += 1
		if spawned >= count:
			break

func spawn_ring_fx(pos: Vector3, col: Color, start_sc: float = 0.4, end_sc: float = 2.1, duration: float = 0.34, rise_speed: float = 0.0) -> void:
	for r in _ring_pool:
		if bool(r["active"]):
			continue
		var ri: MeshInstance3D = r["node"]
		var mat: StandardMaterial3D = r["mat"]
		mat.albedo_color = col
		ri.position = pos
		ri.scale = Vector3(start_sc, 1.0, start_sc)
		ri.visible = true
		r["active"] = true
		r["max_life"] = duration
		r["life"] = duration
		r["start_scale"] = start_sc
		r["end_scale"] = end_sc
		r["color"] = col
		r["rise"] = rise_speed
		return

func spawn_paper_vfx(vfx_name: String, pos: Vector3, world_size: float = 0.95, start_sc: float = 0.45, end_sc: float = 1.25, duration: float = 0.28, spin_z: float = 0.0, rise: float = 0.22, tint: Color = Color.WHITE, is_priority: bool = false) -> void:
	if _vfx_pool.is_empty():
		return
	var tex := PixelHeroArt.get_vfx_asset(vfx_name)
	if tex == null:
		return
	var slot: Dictionary = {}
	for v: Dictionary in _vfx_pool:
		if not bool(v["active"]):
			slot = v
			break
	if slot.is_empty():
		var best_life := 999.0
		for v: Dictionary in _vfx_pool:
			if not bool(v.get("priority", false)) and float(v["life"]) < best_life:
				best_life = float(v["life"])
				slot = v
	if slot.is_empty():
		if not is_priority:
			return
		slot = _vfx_pool[0]
	var sp: Sprite3D = slot["node"]
	sp.texture = tex
	sp.pixel_size = world_size / maxf(64.0, float(tex.get_height()))
	sp.position = pos
	sp.rotation = Vector3(0.0, 0.0, randf_range(-0.35, 0.35))
	sp.scale = Vector3.ONE * start_sc
	sp.modulate = tint
	sp.visible = true
	slot["active"] = true
	slot["priority"] = is_priority
	slot["life"] = duration
	slot["max_life"] = duration
	slot["start_scale"] = start_sc
	slot["end_scale"] = end_sc
	slot["spin_z"] = spin_z
	slot["rise"] = rise
	slot["tint"] = tint

func spawn_paper_confetti(pos: Vector3, count: int, palette: Array[Color], spread: float = 2.4, up_min: float = 2.2, up_max: float = 4.4, life_sec: float = 1.5) -> void:
	if _confetti_pool.is_empty() or palette.is_empty():
		return
	var spawned := 0
	for cf: Dictionary in _confetti_pool:
		if spawned >= count:
			break
		if bool(cf["active"]):
			continue
		var cmi: MeshInstance3D = cf["node"]
		var cmat: StandardMaterial3D = cf["mat"]
		var col: Color = palette[spawned % palette.size()]
		col.a = 1.0
		cmat.albedo_color = col
		cmi.position = pos + Vector3(randf_range(-0.18, 0.18), randf_range(0.05, 0.28), randf_range(-0.18, 0.18))
		cmi.rotation = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), randf_range(0.0, TAU))
		var sc := randf_range(0.72, 1.32)
		cmi.scale = Vector3(sc, sc * randf_range(0.75, 1.25), 1.0)
		cmi.visible = true
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(spread * 0.35, spread)
		cf["active"] = true
		cf["landed"] = false
		cf["vel"] = Vector3(cos(ang) * spd, randf_range(up_min, up_max), sin(ang) * spd)
		cf["ang_vel"] = Vector3(randf_range(-9.0, 9.0), randf_range(-7.0, 7.0), randf_range(-9.0, 9.0))
		cf["life"] = life_sec * randf_range(0.82, 1.18)
		cf["max_life"] = float(cf["life"])
		cf["flutter_ph"] = randf_range(0.0, TAU)
		cf["color"] = col
		spawned += 1

func spawn_scorch_decal(pos_xz: Vector2, scale_r: float = 1.15, col: Color = Color(0.18, 0.12, 0.09, 0.48)) -> void:
	if _scorch_pool.is_empty():
		return
	var slot: Dictionary = {}
	for sc: Dictionary in _scorch_pool:
		if not bool(sc["active"]):
			slot = sc
			break
	if slot.is_empty():
		slot = _scorch_pool[0]
	var mi: MeshInstance3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	mi.position = Vector3(pos_xz.x, 0.273, pos_xz.y)
	mi.scale = Vector3(scale_r, 0.25, scale_r)
	mat.albedo_color = col
	mi.visible = true
	slot["active"] = true
	slot["life"] = 4.2
	slot["max_life"] = 4.2
	slot["color"] = col

func spawn_slash_arc(pos: Vector3, yaw: float, col: Color, scale_mult: float = 1.0, is_crit: bool = false) -> void:
	for sl in _slash_pool:
		if bool(sl["active"]):
			continue
		var mi: MeshInstance3D = sl["node"]
		var mat: StandardMaterial3D = sl["mat"]
		mat.albedo_color = col
		mi.position = pos + Vector3(0.0, 0.14, 0.0)
		mi.rotation = Vector3(randf_range(-0.24, 0.24), yaw - 0.55, randf_range(-0.35, 0.35))
		var sc := scale_mult * (1.35 if is_crit else 0.92)
		mi.scale = Vector3.ONE * (sc * 0.55)
		mi.visible = true
		sl["active"] = true
		sl["max_life"] = 0.20 if is_crit else 0.14
		sl["life"] = sl["max_life"]
		sl["base_yaw"] = yaw
		sl["sweep"] = 1.35 if is_crit else 1.05
		sl["base_scale"] = sc
		sl["color"] = col
		return

func spawn_star_sparks(pos: Vector3, count: int, col_a: Color, col_b: Color, radius: float = 0.55) -> void:
	var spawned := 0
	for st in _star_pool:
		if bool(st["active"]):
			continue
		var mi: MeshInstance3D = st["node"]
		var mat: StandardMaterial3D = st["mat"]
		var c := col_a if (spawned % 2 == 0) else col_b
		mat.albedo_color = c
		var ang := (float(spawned) / maxf(1.0, float(count))) * TAU + randf_range(-0.3, 0.3)
		var off := Vector3(cos(ang) * randf_range(0.06, radius * 0.45), randf_range(0.05, 0.38), sin(ang) * randf_range(0.06, radius * 0.45))
		mi.position = pos + off
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var sc := randf_range(0.85, 1.45)
		mi.scale = Vector3.ONE * 0.05
		mi.visible = true
		st["active"] = true
		st["max_life"] = randf_range(0.20, 0.32)
		st["life"] = st["max_life"]
		st["vel"] = Vector3(cos(ang) * randf_range(1.1, 2.4), randf_range(0.9, 2.2), sin(ang) * randf_range(1.1, 2.4))
		st["spin"] = Vector3(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
		st["base_scale"] = sc
		st["color"] = c
		spawned += 1
		if spawned >= count:
			break

func spawn_pillar(cx: float, cz: float) -> void:
	var pil := MeshInstance3D.new()
	pil.mesh = _shared_pillar_mesh
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.88, 0.28, 0.62)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pil.material_override = pmat
	pil.position = Vector3(cx, 2.3, cz)
	pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pil)
	_pillars.append({"node": pil, "mat": pmat, "life": 0.72, "max_life": 0.72})

func step(real_dt: float) -> void:
	for d in _dmg_pool:
		if not bool(d["active"]):
			continue
		d["life"] = float(d["life"]) - real_dt
		var lbl: Label3D = d["node"]
		if float(d["life"]) <= 0.0:
			d["active"] = false
			lbl.visible = false
			continue
		var vel: Vector3 = d["vel"]
		vel.y -= 3.8 * real_dt
		d["vel"] = vel
		lbl.position += vel * real_dt
		var t := 1.0 - (float(d["life"]) / maxf(0.01, float(d["max_life"])))
		var base_sc := float(d["base_scale"])
		lbl.scale = Vector3.ONE * lerpf(base_sc * 1.4, base_sc, clampf(t * 4.5, 0.0, 1.0))
		var col: Color = d["color"]
		col.a = clampf((1.0 - t) * 2.2, 0.0, 1.0)
		lbl.modulate = col

	for p in _particle_pool:
		if not bool(p["active"]):
			continue
		p["life"] = float(p["life"]) - real_dt
		var mi: MeshInstance3D = p["node"]
		if float(p["life"]) <= 0.0:
			p["active"] = false
			mi.visible = false
			continue
		var vel: Vector3 = p["vel"]
		vel.y -= float(p["grav"]) * real_dt
		p["vel"] = vel
		mi.position += vel * real_dt
		mi.rotation += (p["spin"] as Vector3) * real_dt
		var ratio := clampf(float(p["life"]) / maxf(0.01, float(p["max_life"])), 0.0, 1.0)
		var mat: StandardMaterial3D = p["mat"]
		var col: Color = p["color"]
		col.a = ratio
		mat.albedo_color = col

	for r in _ring_pool:
		if not bool(r["active"]):
			continue
		r["life"] = float(r["life"]) - real_dt
		var ri: MeshInstance3D = r["node"]
		if float(r["life"]) <= 0.0:
			r["active"] = false
			ri.visible = false
			continue
		var t := 1.0 - clampf(float(r["life"]) / maxf(0.01, float(r["max_life"])), 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var sc := lerpf(float(r["start_scale"]), float(r["end_scale"]), ease_t)
		ri.scale = Vector3(sc, 1.0, sc)
		ri.position.y += float(r["rise"]) * real_dt
		var mat: StandardMaterial3D = r["mat"]
		var col: Color = r["color"]
		col.a = (1.0 - t) * 0.85
		mat.albedo_color = col

	for v: Dictionary in _vfx_pool:
		if not bool(v["active"]):
			continue
		v["life"] = float(v["life"]) - real_dt
		var sp: Sprite3D = v["node"]
		if float(v["life"]) <= 0.0:
			v["active"] = false
			sp.visible = false
			continue
		var t := 1.0 - clampf(float(v["life"]) / maxf(0.01, float(v["max_life"])), 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var sc := lerpf(float(v["start_scale"]), float(v["end_scale"]), ease_t)
		sp.scale = Vector3.ONE * sc
		sp.position.y += float(v["rise"]) * real_dt
		sp.rotation.z += float(v["spin_z"]) * real_dt
		var tc: Color = v["tint"]
		tc.a = clampf((1.0 - t) * 1.9, 0.0, 1.0)
		sp.modulate = tc

	for sc: Dictionary in _scorch_pool:
		if not bool(sc["active"]):
			continue
		sc["life"] = float(sc["life"]) - real_dt
		var smi: MeshInstance3D = sc["node"]
		if float(sc["life"]) <= 0.0:
			sc["active"] = false
			smi.visible = false
			continue
		var ratio := clampf(float(sc["life"]) / maxf(0.01, float(sc["max_life"])), 0.0, 1.0)
		var smat: StandardMaterial3D = sc["mat"]
		var scol: Color = sc["color"]
		scol.a *= ratio
		smat.albedo_color = scol

	for i in range(_pillars.size() - 1, -1, -1):
		var pil: Dictionary = _pillars[i]
		pil["life"] = float(pil["life"]) - real_dt
		var node: MeshInstance3D = pil["node"]
		if float(pil["life"]) <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_pillars.remove_at(i)
			continue
		var ratio := clampf(float(pil["life"]) / maxf(0.01, float(pil["max_life"])), 0.0, 1.0)
		node.scale = Vector3(0.4 + ratio * 0.9, 1.0, 0.4 + ratio * 0.9)
		var pmat: StandardMaterial3D = pil["mat"]
		pmat.albedo_color = Color(1.0, 0.90, 0.32, ratio * 0.65)

	var drag := exp(-2.2 * real_dt)
	for cf: Dictionary in _confetti_pool:
		if not bool(cf["active"]):
			continue
		cf["life"] = float(cf["life"]) - real_dt
		var cmi: MeshInstance3D = cf["node"]
		if float(cf["life"]) <= 0.0:
			cf["active"] = false
			cmi.visible = false
			continue
		if not bool(cf["landed"]):
			var vel: Vector3 = cf["vel"]
			vel.y -= 6.8 * real_dt
			vel.x *= drag
			vel.z *= drag
			var ph := float(cf["flutter_ph"]) + real_dt * 9.5
			cf["flutter_ph"] = ph
			var flutter := Vector3(sin(ph) * 0.85, 0.0, cos(ph * 0.8) * 0.85)
			cmi.position += (vel + flutter) * real_dt
			var av: Vector3 = cf["ang_vel"]
			cmi.rotation += av * real_dt
			cf["vel"] = vel
			if cmi.position.y <= 0.285:
				cmi.position.y = 0.285 + randf_range(0.0, 0.008)
				cmi.rotation = Vector3(-PI * 0.5, cmi.rotation.y, 0.0)
				cf["landed"] = true
		var rem := float(cf["life"])
		var cmat: StandardMaterial3D = cf["mat"]
		var ccol: Color = cf["color"]
		ccol.a = clampf(rem / 0.38, 0.0, 1.0)
		cmat.albedo_color = ccol

	for sl in _slash_pool:
		if not bool(sl["active"]):
			continue
		sl["life"] = float(sl["life"]) - real_dt
		var mi: MeshInstance3D = sl["node"]
		if float(sl["life"]) <= 0.0:
			sl["active"] = false
			mi.visible = false
			continue
		var t := 1.0 - clampf(float(sl["life"]) / maxf(0.01, float(sl["max_life"])), 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - t, 3.0)
		mi.rotation.y = float(sl["base_yaw"]) + lerpf(-0.65, float(sl["sweep"]), ease_out)
		var bsc := float(sl["base_scale"])
		mi.scale = Vector3.ONE * lerpf(bsc * 0.55, bsc * 1.18, ease_out)
		var smat: StandardMaterial3D = sl["mat"]
		var scol: Color = sl["color"]
		scol.a = clampf((1.0 - t) * 1.45, 0.0, 1.0)
		smat.albedo_color = scol

	for st in _star_pool:
		if not bool(st["active"]):
			continue
		st["life"] = float(st["life"]) - real_dt
		var mi: MeshInstance3D = st["node"]
		if float(st["life"]) <= 0.0:
			st["active"] = false
			mi.visible = false
			continue
		var t := 1.0 - clampf(float(st["life"]) / maxf(0.01, float(st["max_life"])), 0.0, 1.0)
		var vel: Vector3 = st["vel"]
		vel *= exp(-4.8 * real_dt)
		st["vel"] = vel
		mi.position += vel * real_dt
		mi.rotation += (st["spin"] as Vector3) * real_dt
		# Back-ease overshoot pop then shrink cleanly
		var pop := sin(minf(t * 2.4, 1.0) * PI * 0.65) * 1.25 if t < 0.35 else lerpf(1.12, 0.0, (t - 0.35) / 0.65)
		mi.scale = Vector3.ONE * maxf(0.01, float(st["base_scale"]) * pop)
		var stmat: StandardMaterial3D = st["mat"]
		var stcol: Color = st["color"]
		stcol.a = clampf((1.0 - t) * 1.6, 0.0, 1.0)
		stmat.albedo_color = stcol
