class_name WorkshopStage
extends StageBase

## TRUE Layout 09 90-degree L-corner workshop backdrop (workshop_room.glb — 5 draw calls).
## 2-wall L-corner cutaway (Z=-4.80 & X=+4.80), ZERO bunting flags, corner brass pendant lamp.

var _edison_lights: Array[OmniLight3D] = []
var _sconce_mats: Array[ShaderMaterial] = []
var _dust_mm: MultiMeshInstance3D = null
var _dust_seeds: Array[Vector4] = []
var _dust_t: float = 0.0
const DUST_MOTE_COUNT := 28
var _boss_enrage_blend: float = 0.0
var _boss_enrage_target: float = 0.0
var _boss_enrage_t: float = 0.0
var _active_act_id: int = 1
var _act_base_light_col: Color = Color("#ffcf86")
const ACT_LIGHT_PALETTES := {
	1: {"light": Color("#ffcf86"), "sconce_core": Color(1.0, 0.74, 0.28, 1.0), "sconce_mid": Color(0.90, 0.54, 0.16, 1.0), "dust": Color(1.0, 0.92, 0.68, 0.52), "energy_mult": 1.02},
	2: {"light": Color("#6de8d4"), "sconce_core": Color(0.42, 0.96, 0.86, 1.0), "sconce_mid": Color(0.14, 0.64, 0.62, 1.0), "dust": Color(0.66, 0.98, 0.88, 0.50), "energy_mult": 0.98},
	3: {"light": Color("#ff7a48"), "sconce_core": Color(1.0, 0.48, 0.20, 1.0), "sconce_mid": Color(0.84, 0.24, 0.12, 1.0), "dust": Color(1.0, 0.62, 0.36, 0.56), "energy_mult": 1.10},
	4: {"light": Color("#a8bcff"), "sconce_core": Color(0.76, 0.84, 1.0, 1.0), "sconce_mid": Color(0.38, 0.46, 0.86, 1.0), "dust": Color(0.84, 0.88, 1.0, 0.54), "energy_mult": 1.04},
}


func _ready() -> void:
	_build_workshop()
	_build_dust_motes()
	EventBus.profile_changed.connect(apply_profile)
	EventBus.boss_phase2_lighting_changed.connect(set_boss_phase2_lighting)
	EventBus.wave_changed.connect(func(_w): apply_act_palette(RunState.current_act))
	EventBus.phase_changed.connect(func(_n, _p): apply_act_palette(RunState.current_act))
	apply_profile(ProfileManager.profile)
	apply_act_palette(RunState.current_act)


func _build_dust_motes() -> void:
	var qm := QuadMesh.new()
	qm.size = Vector2(0.052, 0.052)
	var dimg := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for dy in range(32):
		for dx in range(32):
			var nx := (float(dx) - 15.5) / 15.5
			var ny := (float(dy) - 15.5) / 15.5
			var r := sqrt(nx * nx + ny * ny)
			var a := pow(clampf(1.0 - r, 0.0, 1.0), 2.1)
			dimg.set_pixel(dx, dy, Color(1.0, 1.0, 1.0, a))
	var dmat := StandardMaterial3D.new()
	dmat.albedo_texture = ImageTexture.create_from_image(dimg)
	dmat.albedo_color = Color(1.0, 0.92, 0.70, 0.52)
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dmat.no_depth_test = false
	dmat.vertex_color_use_as_albedo = true
	qm.material = dmat
	_dust_mm = MultiMeshInstance3D.new()
	_dust_mm.name = "GoldenHourDustMotesMM"
	_dust_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = qm
	mm.instance_count = DUST_MOTE_COUNT
	_dust_seeds.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220
	for i in range(DUST_MOTE_COUNT):
		var p := Vector3(rng.randf_range(-3.4, 3.6), rng.randf_range(0.45, 3.15), rng.randf_range(-3.4, 3.2))
		var ph := rng.randf_range(0.0, TAU)
		_dust_seeds.append(Vector4(p.x, p.y, p.z, ph))
		var sc := rng.randf_range(0.65, 1.45)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), p))
		mm.set_instance_color(i, Color(1.0, 0.92, 0.68, rng.randf_range(0.28, 0.62)))
	_dust_mm.multimesh = mm
	add_child(_dust_mm)


func set_boss_phase2_lighting(active: bool) -> void:
	_boss_enrage_target = 1.0 if active else 0.0


func get_boss_enrage_blend() -> float:
	return _boss_enrage_blend


func _process(delta: float) -> void:
	if absf(_boss_enrage_blend - _boss_enrage_target) > 0.001 or _boss_enrage_blend > 0.001:
		_boss_enrage_blend = move_toward(_boss_enrage_blend, _boss_enrage_target, delta * 2.2)
		_boss_enrage_t += delta
		var warm_col := _act_base_light_col
		var alert_col := Color("#ff4b36")
		var pulse := 0.0 if SaveManager.get_reduce_flashing() else (0.10 * sin(_boss_enrage_t * 3.0) * _boss_enrage_blend)
		var final_col := warm_col.lerp(alert_col, clampf(_boss_enrage_blend + pulse, 0.0, 1.0))
		for l in _edison_lights:
			if is_instance_valid(l):
				l.light_color = final_col
	if _dust_mm == null or not _dust_mm.visible or _dust_mm.multimesh == null:
		return
	_dust_t += delta
	var mm := _dust_mm.multimesh
	for i in range(_dust_seeds.size()):
		var s := _dust_seeds[i]
		var ph := s.w
		var px := s.x + sin(_dust_t * 0.38 + ph) * 0.14
		var py := s.y + sin(_dust_t * 0.27 + ph * 1.7) * 0.18
		var pz := s.z + cos(_dust_t * 0.31 + ph * 0.9) * 0.14
		var pulse := 0.72 + 0.36 * (0.5 + 0.5 * sin(_dust_t * 1.4 + ph * 2.1))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * pulse), Vector3(px, py, pz)))


func _build_workshop() -> void:
	position = Vector3.ZERO

	var room_scn: PackedScene = load("res://assets/stage_modular/workshop_room.glb")
	var wall_mat_shared: Material = null
	if room_scn != null:
		var inst := room_scn.instantiate()
		inst.name = "WorkshopRoomGLB"
		var sconce_sh: Shader = load("res://scripts/shaders/sconce_glass_candle.gdshader") if ResourceLoader.exists("res://scripts/shaders/sconce_glass_candle.gdshader") else null
		for ch in inst.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if sconce_sh != null and ch is MeshInstance3D and ch.name.find("D1SconceGlow") != -1:
				var sm := ShaderMaterial.new()
				sm.shader = sconce_sh
				(ch as MeshInstance3D).material_override = sm
				_sconce_mats.append(sm)
			elif wall_mat_shared == null and ch is MeshInstance3D and (ch.name.find("Wall") != -1 or ch.name.find("Panel") != -1):
				var mi := ch as MeshInstance3D
				if mi.mesh != null and mi.mesh.get_surface_count() > 0:
					var m0 := mi.get_active_material(0)
					if m0 is BaseMaterial3D:
						var dup := m0.duplicate() as BaseMaterial3D
						dup.cull_mode = BaseMaterial3D.CULL_BACK
						dup.uv1_scale = Vector3(2.0, 1.0, 1.0)
						wall_mat_shared = dup
		add_child(inst)

	# One-way (cull_back) D1 Guild Parchment & Wainscoting Left Wall (visible inside CLAW view, transparent from cutaway diorama!)
	var left_wall := MeshInstance3D.new()
	left_wall.name = "LeftWallBackdrop"
	var qm := QuadMesh.new()
	qm.size = Vector2(10.20, 7.80)
	left_wall.mesh = qm
	if wall_mat_shared != null:
		left_wall.material_override = wall_mat_shared
	else:
		var fallback_wm := StandardMaterial3D.new()
		fallback_wm.albedo_color = Color("#d8c8ae")
		fallback_wm.roughness = 0.85
		left_wall.material_override = fallback_wm
	left_wall.position = Vector3(-5.10, 1.62, 0.0)
	left_wall.rotation.y = PI * 0.5
	left_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(left_wall)

	# Warm Edison pendant light in the 90° corner + subtle tabletop fill (Steam Forward+ only)
	var specs := [
		{"pos": Vector3(2.65, 3.10, -2.65), "energy": 1.65, "range": 10.5},
		{"pos": Vector3(-1.45, 2.30, 2.35), "energy": 0.90, "range": 7.5},
	]
	for sp in specs:
		var l := OmniLight3D.new()
		l.position = sp["pos"]
		l.light_color = Color("#ffcf86")
		l.light_energy = float(sp["energy"])
		l.omni_range = float(sp["range"])
		l.shadow_enabled = false
		add_child(l)
		_edison_lights.append(l)


func apply_profile(profile: RenderProfile) -> void:
	if profile == null:
		return
	visible = profile.show_workshop_backdrop
	process_mode = Node.PROCESS_MODE_INHERIT if profile.show_workshop_backdrop else Node.PROCESS_MODE_DISABLED
	if _dust_mm != null and is_instance_valid(_dust_mm):
		_dust_mm.visible = profile.show_workshop_backdrop
	for idx in range(_edison_lights.size()):
		var l := _edison_lights[idx]
		if is_instance_valid(l):
			l.visible = profile.enable_postfx or (idx == 0 and profile.show_workshop_backdrop)


func apply_act_palette(act_id: int) -> void:
	var clamped := clampi(act_id, 1, 4)
	if clamped == _active_act_id and _act_base_light_col != Color("#ffcf86"):
		return
	_active_act_id = clamped
	var pal: Dictionary = ACT_LIGHT_PALETTES.get(clamped, ACT_LIGHT_PALETTES[1])
	_act_base_light_col = pal["light"] as Color
	var emult := float(pal.get("energy_mult", 1.0))
	var base_energies := [1.65, 0.90]
	for i in range(_edison_lights.size()):
		var l := _edison_lights[i]
		if is_instance_valid(l):
			if _boss_enrage_blend <= 0.01:
				l.light_color = _act_base_light_col
			l.light_energy = float(base_energies[i] if i < base_energies.size() else 1.0) * emult
	var sc_core: Color = pal.get("sconce_core", Color(1.0, 0.74, 0.28, 1.0)) as Color
	var sc_mid: Color = pal.get("sconce_mid", Color(0.90, 0.54, 0.16, 1.0)) as Color
	for sm in _sconce_mats:
		if sm != null:
			sm.set_shader_parameter("core_color", sc_core)
			sm.set_shader_parameter("mid_color", sc_mid)
	if _dust_mm != null and is_instance_valid(_dust_mm) and _dust_mm.multimesh != null:
		var dcol: Color = pal["dust"] as Color
		var mm := _dust_mm.multimesh
		for i in range(mm.instance_count):
			mm.set_instance_color(i, Color(dcol.r, dcol.g, dcol.b, clampf(dcol.a * (0.7 + 0.5 * fmod(float(i) * 0.37, 1.0)), 0.22, 0.68)))
