class_name ImpactParticlePool
extends Node3D

## Single-draw-call MultiMeshInstance3D impact particle pool (WebGL2 60fps, zero runtime alloc).
## Renders up to 160 simultaneous glowing directional sparks, rising embers, celebration confetti,
## poise-shatter shards, and ground-skimming shock rings in 1 draw call.

const MAX_PARTICLES := 160

var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _particles: Array[Dictionary] = []
var _cursor: int = 0
var _active_count: int = 0


func _init() -> void:
	name = "ImpactParticlePool"


func _ready() -> void:
	_ensure_pool()


func _ensure_pool() -> void:
	if _mmi != null:
		return
	var mesh := _build_diamond_shard_mesh()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mesh.surface_set_material(0, mat)

	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = mesh
	_mm.instance_count = MAX_PARTICLES

	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "ImpactParticlesMMI"
	_mmi.multimesh = _mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.extra_cull_margin = 12.0
	add_child(_mmi)

	var zero_xf := Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0, -100, 0))
	_particles.clear()
	for i in range(MAX_PARTICLES):
		_mm.set_instance_transform(i, zero_xf)
		_mm.set_instance_color(i, Color(1, 1, 1, 0))
		_particles.append({
			"active": false,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"age": 0.0,
			"dur": 0.3,
			"gravity": 9.0,
			"drag": 2.4,
			"scale": Vector3(0.05, 0.05, 0.16),
			"col": Color.WHITE,
			"spin": Vector3.ZERO,
			"rot": Vector3.ZERO,
			"align_vel": true,
		})


func _build_diamond_shard_mesh() -> ArrayMesh:
	# Crossed 2-plane glowing diamond needle so it reads crisp from every 3D camera angle.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 0.5
	var hl := 0.5
	var pts_a := [Vector3(0, 0, hl), Vector3(hw, 0, 0), Vector3(0, 0, -hl), Vector3(-hw, 0, 0)]
	var pts_b := [Vector3(0, 0, hl), Vector3(0, hw, 0), Vector3(0, 0, -hl), Vector3(0, -hw, 0)]
	for pts in [pts_a, pts_b]:
		st.set_color(Color.WHITE)
		st.add_vertex(pts[0]); st.add_vertex(pts[1]); st.add_vertex(pts[2])
		st.add_vertex(pts[0]); st.add_vertex(pts[2]); st.add_vertex(pts[3])
	return st.commit()


func _alloc_slot() -> int:
	_ensure_pool()
	for _k in range(MAX_PARTICLES):
		var idx := _cursor
		_cursor = (_cursor + 1) % MAX_PARTICLES
		if not bool(_particles[idx]["active"]):
			return idx
	var fallback := _cursor
	_cursor = (_cursor + 1) % MAX_PARTICLES
	return fallback


func _spawn_one(pos: Vector3, vel: Vector3, col: Color, dur: float, scale_v: Vector3, gravity: float, drag: float, align_vel: bool, spin: Vector3 = Vector3.ZERO) -> void:
	var idx := _alloc_slot()
	var p: Dictionary = _particles[idx]
	if not bool(p["active"]):
		_active_count += 1
	p["active"] = true
	p["pos"] = pos
	p["vel"] = vel
	p["age"] = 0.0
	p["dur"] = maxf(0.06, dur)
	p["gravity"] = gravity
	p["drag"] = drag
	p["scale"] = scale_v
	p["col"] = col
	p["align_vel"] = align_vel
	p["spin"] = spin
	p["rot"] = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)


func burst_sparks(pos: Vector3, hit_dir: Vector3, col: Color, count: int = 10, speed: float = 3.8, dur: float = 0.28) -> void:
	var base_dir := hit_dir.normalized() if hit_dir.length_squared() > 0.001 else Vector3.UP
	var bright := col.lightened(0.35)
	for i in range(count):
		var spread := Vector3(randf_range(-1.0, 1.0), randf_range(-0.3, 1.15), randf_range(-1.0, 1.0)).normalized()
		var dir := (base_dir * 0.55 + spread * 0.85).normalized()
		var spd := speed * randf_range(0.55, 1.35)
		var c := bright if (i % 3 == 0) else col
		_spawn_one(pos, dir * spd, c, dur * randf_range(0.75, 1.25), Vector3(0.035, 0.035, randf_range(0.16, 0.30)), 8.5, 3.2, true)


func burst_embers(pos: Vector3, col: Color, count: int = 14, radius: float = 0.55, dur: float = 0.62) -> void:
	for i in range(count):
		var ang := randf() * TAU
		var r := randf_range(0.08, radius)
		var p0 := pos + Vector3(cos(ang) * r, randf_range(0.05, 0.35), sin(ang) * r)
		var vel := Vector3(cos(ang) * randf_range(0.3, 1.1), randf_range(1.4, 3.2), sin(ang) * randf_range(0.3, 1.1))
		var c := col.lightened(0.45) if (i % 2 == 0) else col
		_spawn_one(p0, vel, c, dur * randf_range(0.7, 1.3), Vector3(0.055, 0.055, 0.095), -0.9, 1.3, false, Vector3(4.0, 5.5, 3.0))


func burst_confetti(pos: Vector3, count: int = 24, scale_mult: float = 1.0, dur: float = 0.88) -> void:
	var palette := [Color("#ffd86b"), Color("#ffeeb0"), Color("#4ce0ff"), Color("#ff9d5c"), Color("#ffffff")]
	for i in range(count):
		var ang := randf() * TAU
		var spd := randf_range(1.4, 3.8) * scale_mult
		var vel := Vector3(cos(ang) * spd, randf_range(2.6, 5.2) * scale_mult, sin(ang) * spd)
		var c: Color = palette[i % palette.size()]
		var sc := randf_range(0.075, 0.13) * scale_mult
		_spawn_one(pos + Vector3(0, 0.15, 0), vel, c, dur * randf_range(0.75, 1.25), Vector3(sc, sc * 0.25, sc * 1.1), 6.2, 1.9, false, Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)))


func burst_shatter(pos: Vector3, col: Color, count: int = 18, speed: float = 4.6, dur: float = 0.45) -> void:
	for i in range(count):
		var ang := (TAU / float(maxi(1, count))) * float(i) + randf_range(-0.18, 0.18)
		var vel := Vector3(cos(ang) * speed * randf_range(0.7, 1.25), randf_range(1.2, 3.4), sin(ang) * speed * randf_range(0.7, 1.25))
		var c := Color.WHITE if (i % 4 == 0) else col
		_spawn_one(pos + Vector3(0, 0.25, 0), vel, c, dur * randf_range(0.8, 1.2), Vector3(0.075, 0.045, 0.22), 9.5, 2.2, true)


func burst_ring_sparks(pos: Vector3, col: Color, count: int = 14, speed: float = 3.4, dur: float = 0.34) -> void:
	for i in range(count):
		var ang := (TAU / float(maxi(1, count))) * float(i) + randf_range(-0.1, 0.1)
		var vel := Vector3(cos(ang) * speed, randf_range(0.25, 0.75), sin(ang) * speed)
		_spawn_one(pos + Vector3(0, 0.08, 0), vel, col, dur * randf_range(0.85, 1.15), Vector3(0.045, 0.045, 0.24), 3.0, 3.6, true)


func update_particles(dt: float) -> void:
	if _mmi == null or _active_count <= 0:
		return
	var zero_xf := Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0, -100, 0))
	for i in range(MAX_PARTICLES):
		var p: Dictionary = _particles[i]
		if not bool(p["active"]):
			continue
		var age := float(p["age"]) + dt
		var dur := float(p["dur"])
		if age >= dur:
			p["active"] = false
			_active_count = maxi(0, _active_count - 1)
			_mm.set_instance_transform(i, zero_xf)
			_mm.set_instance_color(i, Color(1, 1, 1, 0))
			continue
		p["age"] = age
		var t := clampf(age / dur, 0.0, 1.0)
		var vel := p["vel"] as Vector3
		var drag_f := maxf(0.0, 1.0 - float(p["drag"]) * dt)
		vel *= drag_f
		vel.y -= float(p["gravity"]) * dt
		p["vel"] = vel
		var pos := (p["pos"] as Vector3) + vel * dt
		p["pos"] = pos

		var sc := (p["scale"] as Vector3) * (1.0 - t * 0.72)
		var b: Basis
		if bool(p["align_vel"]) and vel.length_squared() > 0.01:
			var fwd := vel.normalized()
			var up := Vector3.UP if absf(fwd.y) < 0.94 else Vector3.RIGHT
			b = Basis.looking_at(fwd, up).scaled(sc)
		else:
			var rot := (p["rot"] as Vector3) + (p["spin"] as Vector3) * dt
			p["rot"] = rot
			b = Basis.from_euler(rot).scaled(sc)

		_mm.set_instance_transform(i, Transform3D(b, pos))
		var col := p["col"] as Color
		col.a = clampf((1.0 - t) * (1.0 - t * 0.35), 0.0, 1.0)
		_mm.set_instance_color(i, col)


func clear_all() -> void:
	if _mmi == null:
		return
	var zero_xf := Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0, -100, 0))
	for i in range(MAX_PARTICLES):
		_particles[i]["active"] = false
		_mm.set_instance_transform(i, zero_xf)
		_mm.set_instance_color(i, Color(1, 1, 1, 0))
	_active_count = 0


func get_active_count() -> int:
	var c := 0
	for s in _particles:
		if bool(s["active"]):
			c += 1
	return c
