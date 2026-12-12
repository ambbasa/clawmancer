class_name WorkshopDiorama
extends Node3D

# Unified 3-Sided Monumental Stone-Brick Castle Fortress Enclosure wrapping ClawRig + BattleBoard
# Matches final approved concept: zero outer red pillars/cross-rails, tall continuous N/W/E stone walls,
# 4 crenellated corner keep towers, arched East fortress gatehouse, warm glowing wall lanterns, and open South front!

var _paper_mats: Array[ShaderMaterial] = []
var _current_leak: Color = Color("#7a7066")
var _chapter_root: Node3D
var current_chapter: int = 1
var _torch_flames: Array[Node3D] = []
var _torch_t: float = 0.0

func _process(delta: float) -> void:
	if _torch_flames.is_empty():
		return
	_torch_t += delta
	for i in range(_torch_flames.size()):
		var fl: Node3D = _torch_flames[i]
		if not is_instance_valid(fl):
			continue
		var ph: float = _torch_t * 3.2 + float(i) * 1.37
		var sy: float = 1.0 + sin(ph) * 0.065 + sin(ph * 2.1) * 0.03
		var sxz: float = 1.0 - (sy - 1.0) * 0.45
		fl.scale = Vector3(sxz, sy, sxz)
		fl.rotation.z = sin(ph * 0.85) * 0.045

func _ready() -> void:
	_build_fortress_diorama()
	_chapter_root = Node3D.new()
	add_child(_chapter_root)
	set_chapter(1, false)

func _make_mat(col: Color, rough: float = 0.75, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _make_walnut_mat(tint: Color = Color("#6e472a"), rough: float = 0.58) -> StandardMaterial3D:
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for y in range(128):
		var band: float = sin(float(y) * 0.24) * 0.055 + sin(float(y) * 0.73 + 1.4) * 0.030
		for x in range(256):
			var wave: float = sin(float(x) * 0.045 + sin(float(y) * 0.14) * 2.2) * 0.045
			var grain: float = sin(float(y) * 1.9 + float(x) * 0.02) * 0.020
			var k: float = clampf(1.0 + band + wave + grain, 0.78, 1.18)
			img.set_pixel(x, y, Color(
				clampf(tint.r * k, 0.0, 1.0),
				clampf(tint.g * k, 0.0, 1.0),
				clampf(tint.b * k, 0.0, 1.0)
			))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.metallic = 0.04
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.45, 0.45, 0.45)
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

var _lantern_cutout_mat: StandardMaterial3D = null

func _get_lantern_cutout_mat() -> StandardMaterial3D:
	if _lantern_cutout_mat != null:
		return _lantern_cutout_mat
	var m := StandardMaterial3D.new()
	m.albedo_texture = PapercraftStructures.get_pc_tex("castle_lantern_cutout.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.92
	m.metallic = 0.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.emission_enabled = true
	m.emission = Color("#e8a846")
	m.emission_energy_multiplier = 0.28
	_lantern_cutout_mat = m
	return m

var _torch_stone_mat: StandardMaterial3D = null
var _torch_brass_mat: StandardMaterial3D = null
var _torch_wood_mat: StandardMaterial3D = null
var _torch_flame_outer_mat: StandardMaterial3D = null
var _torch_flame_mid_mat: StandardMaterial3D = null
var _torch_flame_core_mat: StandardMaterial3D = null

func _ensure_torch_mats() -> void:
	if _torch_stone_mat != null:
		return
	var wall_tex := PapercraftStructures.get_pc_tex("castle_wall_paper.png")
	_torch_stone_mat = StandardMaterial3D.new()
	_torch_stone_mat.albedo_texture = wall_tex
	_torch_stone_mat.albedo_color = Color("#e8d9be")
	_torch_stone_mat.roughness = 0.94
	_torch_stone_mat.metallic = 0.0
	_torch_stone_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_torch_stone_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_torch_stone_mat.uv1_triplanar = true
	_torch_stone_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)

	_torch_brass_mat = StandardMaterial3D.new()
	_torch_brass_mat.albedo_color = Color("#cfa24a")
	_torch_brass_mat.roughness = 0.86
	_torch_brass_mat.metallic = 0.0
	_torch_brass_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_torch_brass_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_torch_wood_mat = StandardMaterial3D.new()
	_torch_wood_mat.albedo_color = Color("#7d5636")
	_torch_wood_mat.roughness = 0.92
	_torch_wood_mat.metallic = 0.0
	_torch_wood_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_torch_wood_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_torch_flame_outer_mat = StandardMaterial3D.new()
	_torch_flame_outer_mat.albedo_color = Color("#e37b2b")
	_torch_flame_outer_mat.roughness = 0.88
	_torch_flame_outer_mat.metallic = 0.0
	_torch_flame_outer_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_torch_flame_outer_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_torch_flame_outer_mat.emission_enabled = true
	_torch_flame_outer_mat.emission = Color("#e87c24")
	_torch_flame_outer_mat.emission_energy_multiplier = 0.55

	_torch_flame_mid_mat = StandardMaterial3D.new()
	_torch_flame_mid_mat.albedo_color = Color("#f4ae3f")
	_torch_flame_mid_mat.roughness = 0.86
	_torch_flame_mid_mat.metallic = 0.0
	_torch_flame_mid_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_torch_flame_mid_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_torch_flame_mid_mat.emission_enabled = true
	_torch_flame_mid_mat.emission = Color("#f5a938")
	_torch_flame_mid_mat.emission_energy_multiplier = 0.72

	_torch_flame_core_mat = StandardMaterial3D.new()
	_torch_flame_core_mat.albedo_color = Color("#fff1c6")
	_torch_flame_core_mat.roughness = 0.84
	_torch_flame_core_mat.metallic = 0.0
	_torch_flame_core_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_torch_flame_core_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_torch_flame_core_mat.emission_enabled = true
	_torch_flame_core_mat.emission = Color("#ffe39e")
	_torch_flame_core_mat.emission_energy_multiplier = 0.85

func _add_sconce(parent: Node3D, pos: Vector3, facing_offset: Vector3, _m_iron: Material, _m_glow: Material) -> void:
	# Approved Option 3: Sculpted Sandstone Corbel + Brass Ring + Kraft Handle + 3-Layer Faceted Origami Paper Flame
	_ensure_torch_mats()
	var sconce := Node3D.new()
	sconce.position = pos
	if facing_offset.x > 0.5:
		sconce.rotation.y = PI * 0.5
	elif facing_offset.x < -0.5:
		sconce.rotation.y = -PI * 0.5
	elif facing_offset.z < -0.5:
		sconce.rotation.y = PI
	parent.add_child(sconce)

	# 1) Stepped Sandstone Wall Corbel (blends seamlessly into castle_wall_paper.png!)
	_add_box(sconce, Vector3(0.24, 0.34, 0.11), Vector3(0.0, -0.06, 0.055), _torch_stone_mat, Vector3.ZERO, true)
	_add_box(sconce, Vector3(0.28, 0.11, 0.17), Vector3(0.0, 0.08, 0.085), _torch_stone_mat, Vector3.ZERO, true)
	_add_box(sconce, Vector3(0.18, 0.12, 0.09), Vector3(0.0, -0.25, 0.045), _torch_stone_mat, Vector3.ZERO, false)

	# 2) Tilted Kraft Wood Torch Handle + Matte Brass Paper Collar Rings
	var holder := Node3D.new()
	holder.position = Vector3(0.0, 0.04, 0.19)
	holder.rotation.x = deg_to_rad(18.0)
	sconce.add_child(holder)

	var handle := MeshInstance3D.new()
	var hcm := CylinderMesh.new()
	hcm.top_radius = 0.065
	hcm.bottom_radius = 0.036
	hcm.height = 0.44
	hcm.radial_segments = 6
	handle.mesh = hcm
	handle.material_override = _torch_wood_mat
	handle.position = Vector3(0.0, 0.02, 0.0)
	handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(handle)

	# Upper & lower brass paper clamp rings
	for ry: float in [0.19, -0.04]:
		var ring := MeshInstance3D.new()
		var rcm := CylinderMesh.new()
		rcm.top_radius = 0.082 if ry > 0.0 else 0.062
		rcm.bottom_radius = 0.076 if ry > 0.0 else 0.056
		rcm.height = 0.052
		rcm.radial_segments = 6
		ring.mesh = rcm
		ring.material_override = _torch_brass_mat
		ring.position = Vector3(0.0, ry, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ring)

	# 3) 3-Layer Faceted Origami Paper Flame (outer amber, mid tangerine, inner cream)
	var flame_root := Node3D.new()
	flame_root.position = Vector3(0.0, 0.23, 0.0)
	holder.add_child(flame_root)
	_torch_flames.append(flame_root)

	var layers := [
		[0.105, 0.28, 0.13, 0.0, _torch_flame_outer_mat],
		[0.078, 0.22, 0.11, PI * 0.25, _torch_flame_mid_mat],
		[0.048, 0.14, 0.08, 0.0, _torch_flame_core_mat],
	]
	for ly in layers:
		var fm := MeshInstance3D.new()
		var fcm := CylinderMesh.new()
		fcm.top_radius = 0.004
		fcm.bottom_radius = float(ly[0])
		fcm.height = float(ly[1])
		fcm.radial_segments = 4
		fm.mesh = fcm
		fm.material_override = ly[4]
		fm.position = Vector3(0.0, float(ly[2]), 0.0)
		fm.rotation.y = float(ly[3])
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame_root.add_child(fm)

	# Small origami flame base fold (inverted 4-sided cup sitting in the brass collar)
	var fbase := MeshInstance3D.new()
	var fbcm := CylinderMesh.new()
	fbcm.top_radius = 0.102
	fbcm.bottom_radius = 0.055
	fbcm.height = 0.07
	fbcm.radial_segments = 4
	fbase.mesh = fbcm
	fbase.material_override = _torch_flame_outer_mat
	fbase.position = Vector3(0.0, 0.025, 0.0)
	fbase.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame_root.add_child(fbase)

func _build_fortress_diorama() -> void:
	var root := Node3D.new()
	root.name = "CastleFortressDiorama"
	add_child(root)

	var m_walnut := _make_walnut_mat(Color("#d9b382"), 0.36)
	m_walnut.clearcoat_enabled = true
	m_walnut.clearcoat = 0.35
	var m_walnut_dark := _make_walnut_mat(Color("#b88a56"), 0.38)
	m_walnut_dark.clearcoat_enabled = true
	m_walnut_dark.clearcoat = 0.35
	var wall_paper_tex := PapercraftStructures.get_pc_tex("castle_wall_paper.png")
	var m_brick := StandardMaterial3D.new()
	m_brick.albedo_texture = wall_paper_tex
	m_brick.albedo_color = Color("#e5d2b5")
	m_brick.roughness = 0.48
	m_brick.metallic = 0.02
	m_brick.clearcoat_enabled = true
	m_brick.clearcoat = 0.18
	m_brick.uv1_triplanar = true
	m_brick.uv1_scale = Vector3(0.36, 0.36, 0.36)
	var m_brick_trim := StandardMaterial3D.new()
	m_brick_trim.albedo_texture = wall_paper_tex
	m_brick_trim.albedo_color = Color("#c8d6e6")
	m_brick_trim.roughness = 0.40
	m_brick_trim.metallic = 0.04
	m_brick_trim.clearcoat_enabled = true
	m_brick_trim.clearcoat = 0.28
	m_brick_trim.uv1_triplanar = true
	m_brick_trim.uv1_scale = Vector3(0.42, 0.42, 0.42)
	var m_slit := StandardMaterial3D.new()
	m_slit.albedo_color = Color("#3b4c66")
	m_slit.roughness = 0.32
	m_slit.metallic = 0.15
	var m_iron := _make_mat(Color("#4f5d75"), 0.28, 0.65)
	var m_red_dark := _make_mat(Color("#e03444"), 0.20, 0.06)
	m_red_dark.clearcoat_enabled = true
	m_red_dark.clearcoat = 0.90
	var m_brass := _make_mat(Color("#ffd166"), 0.20, 0.84)
	m_brass.clearcoat_enabled = true
	m_brass.clearcoat = 0.60
	var m_glow := StandardMaterial3D.new()
	m_glow.albedo_color = Color("#f2cf85")
	m_glow.emission_enabled = true
	m_glow.emission = Color("#e8a846")
	m_glow.emission_energy_multiplier = 1.05
	m_glow.roughness = 0.90
	m_glow.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	# Outer fortress footprint tightly enclosing ClawRig (x=-2.70..-0.26) + BattleBoard (x=-0.20..10.80, z=-3.40..3.40)
	var x_min: float = -3.12
	var x_max: float = 11.24
	var z_min: float = -3.72
	var z_max: float = 3.68
	var cx: float = (x_min + x_max) * 0.5
	var cz: float = (z_min + z_max) * 0.5
	var w_tot: float = x_max - x_min
	var d_tot: float = z_max - z_min
	var floor_y: float = 0.24

	# Solid walnut tabletop base + clean flush front walnut rim (ZERO south wall, ZERO joystick/buttons!)
	_add_box(root, Vector3(w_tot + 0.96, 0.26, d_tot + 0.96), Vector3(cx, 0.13, cz + 0.08), m_walnut)
	_add_box(root, Vector3(w_tot + 0.70, 0.06, 0.58), Vector3(cx, 0.24, z_max + 0.22), m_walnut_dark)
	# Subtle crimson & gold tabletop apron visible along the very bottom outer edge
	_add_box(root, Vector3(w_tot + 0.80, 0.16, 0.06), Vector3(cx, 0.08, z_max + 0.56), m_red_dark, Vector3.ZERO, false)
	_add_box(root, Vector3(w_tot + 0.82, 0.035, 0.07), Vector3(cx, 0.16, z_max + 0.565), m_brass, Vector3.ZERO, false)

	# Monumental 3-Sided Outer Stone-Brick Castle Walls (Height matches ClawRig top brass gantry rim: 3.35m)
	var wall_h: float = 3.35
	var wall_t: float = 0.62

	# 1. NORTH (BACK) OUTER CASTLE WALL — spans full width behind both ClawRig and BattleBoard
	_add_box(root, Vector3(w_tot, wall_h, wall_t), Vector3(cx, floor_y + wall_h * 0.5, z_min), m_brick)
	_add_box(root, Vector3(w_tot + 0.10, 0.22, wall_t + 0.10), Vector3(cx, floor_y + 0.11, z_min), m_brick_trim)
	_add_box(root, Vector3(w_tot + 0.12, 0.12, wall_t + 0.14), Vector3(cx, floor_y + wall_h + 0.04, z_min), m_brick_trim)
	# North crenellation merlons
	var n_merlons: int = 24
	for i in range(n_merlons):
		var u: float = (float(i) + 0.5) / float(n_merlons)
		var mx: float = lerpf(x_min + 0.45, x_max - 0.45, u)
		_add_box(root, Vector3(0.34, 0.28, wall_t + 0.04), Vector3(mx, floor_y + wall_h + 0.22, z_min), m_brick)
	# North stone buttresses, double-row arrow slits, and warm glowing wall lanterns
	var buttress_xs: Array[float] = [-1.45, 0.25, 2.05, 3.85, 5.65, 7.45, 9.25]
	for bx: float in buttress_xs:
		_add_box(root, Vector3(0.36, wall_h - 0.12, 0.22), Vector3(bx, floor_y + (wall_h - 0.12) * 0.5, z_min + wall_t * 0.5 + 0.08), m_brick_trim)
	for i in range(buttress_xs.size() - 1):
		var mid_x: float = (buttress_xs[i] + buttress_xs[i + 1]) * 0.5
		# Upper & lower arrow-slit windows
		for ox: float in [-0.40, 0.40]:
			_add_box(root, Vector3(0.11, 0.34, 0.08), Vector3(mid_x + ox, floor_y + 2.35, z_min + wall_t * 0.5 + 0.02), m_slit, Vector3.ZERO, false)
			_add_box(root, Vector3(0.11, 0.30, 0.08), Vector3(mid_x + ox, floor_y + 1.15, z_min + wall_t * 0.5 + 0.02), m_slit, Vector3.ZERO, false)
		# Origami flame wall torch centered in every battlefield bay (skip x < 0.0 behind Claw Machine glass!)
		if mid_x > 0.2:
			_add_sconce(root, Vector3(mid_x, floor_y + 1.76, z_min + wall_t * 0.5 + 0.02), Vector3(0.0, 0.0, 1.0), m_iron, m_glow)

	# 2. WEST (LEFT) OUTER CASTLE WALL — full tall height running all the way forward beside ClawRig
	_add_box(root, Vector3(wall_t, wall_h, d_tot), Vector3(x_min, floor_y + wall_h * 0.5, cz), m_brick)
	_add_box(root, Vector3(wall_t + 0.10, 0.22, d_tot + 0.10), Vector3(x_min, floor_y + 0.11, cz), m_brick_trim)
	_add_box(root, Vector3(wall_t + 0.14, 0.12, d_tot + 0.12), Vector3(x_min, floor_y + wall_h + 0.04, cz), m_brick_trim)
	var side_merlons: int = 12
	for i in range(side_merlons):
		var u: float = (float(i) + 0.5) / float(side_merlons)
		var mz: float = lerpf(z_min + 0.55, z_max - 0.55, u)
		_add_box(root, Vector3(wall_t + 0.04, 0.28, 0.34), Vector3(x_min, floor_y + wall_h + 0.22, mz), m_brick)
	for wz: float in [-1.85, 0.0, 1.85]:
		_add_box(root, Vector3(0.20, wall_h - 0.12, 0.34), Vector3(x_min + wall_t * 0.5 + 0.06, floor_y + (wall_h - 0.12) * 0.5, wz), m_brick_trim)
	# Single clean origami flame torch on West wall beside Pusher (skip behind Claw Machine glass)
	_add_sconce(root, Vector3(x_min + wall_t * 0.5 + 0.02, floor_y + 1.85, 1.25), Vector3(1.0, 0.0, 0.0), m_iron, m_glow)

	# 3. EAST (RIGHT) OUTER CASTLE WALL — full tall height + Grand Arched Stone Fortress Gatehouse
	_add_box(root, Vector3(wall_t, wall_h, d_tot), Vector3(x_max, floor_y + wall_h * 0.5, cz), m_brick)
	_add_box(root, Vector3(wall_t + 0.10, 0.22, d_tot + 0.10), Vector3(x_max, floor_y + 0.11, cz), m_brick_trim)
	_add_box(root, Vector3(wall_t + 0.14, 0.12, d_tot + 0.12), Vector3(x_max, floor_y + wall_h + 0.04, cz), m_brick_trim)
	for i in range(side_merlons):
		var u: float = (float(i) + 0.5) / float(side_merlons)
		var mz: float = lerpf(z_min + 0.55, z_max - 0.55, u)
		_add_box(root, Vector3(wall_t + 0.04, 0.28, 0.34), Vector3(x_max, floor_y + wall_h + 0.22, mz), m_brick)
	for ez: float in [-2.25, 2.25]:
		_add_box(root, Vector3(0.22, wall_h - 0.12, 0.36), Vector3(x_max - wall_t * 0.5 - 0.08, floor_y + (wall_h - 0.12) * 0.5, ez), m_brick_trim)
		_add_box(root, Vector3(0.08, 0.34, 0.11), Vector3(x_max - wall_t * 0.5 - 0.02, floor_y + 2.35, ez + (0.55 if ez < 0.0 else -0.55)), m_slit, Vector3.ZERO, false)
	for ez_l: float in [-2.75, 2.75]:
		_add_sconce(root, Vector3(x_max - wall_t * 0.5 - 0.04, floor_y + 1.72, ez_l), Vector3(-1.0, 0.0, 0.0), m_iron, m_glow)

	# Protruding Arched Stone Fortress Gatehouse centered on the East wall (x = 10.88, z = 0.0)
	var gate := Node3D.new()
	gate.name = "EastFortressGatehouse"
	gate.position = Vector3(10.86, floor_y, 0.0)
	root.add_child(gate)
	for gz_side: float in [-1.02, 1.02]:
		_add_box(gate, Vector3(0.76, 2.55, 0.62), Vector3(0.0, 1.275, gz_side), m_brick)
	_add_box(gate, Vector3(0.72, 0.92, 2.66), Vector3(0.0, 2.18, 0.0), m_brick)
	_add_box(gate, Vector3(0.80, 0.11, 2.76), Vector3(0.0, 2.66, 0.0), m_brick_trim)
	for gmz: float in [-1.10, -0.55, 0.0, 0.55, 1.10]:
		_add_box(gate, Vector3(0.74, 0.24, 0.30), Vector3(0.0, 2.82, gmz), m_brick)
	# Recessed dark arched portal doorway
	_add_box(gate, Vector3(0.56, 1.66, 1.42), Vector3(0.06, 0.83, 0.0), m_slit, Vector3.ZERO, false)
	for astep in [[0.58, 1.64], [-0.58, 1.64], [0.42, 1.78], [-0.42, 1.78]]:
		_add_box(gate, Vector3(0.78, 0.22, 0.28), Vector3(0.0, float(astep[1]), float(astep[0])), m_brick_trim)

	# 4. FOUR CRENELLATED CORNER KEEP TOWERS (NW & NE tall rear keeps; SW & SE sturdy front bastions)
	var corner_towers := [
		[Vector2(x_min, z_min), 4.35, Vector2(1.0, 1.0)],
		[Vector2(x_max, z_min), 4.35, Vector2(-1.0, 1.0)],
		[Vector2(x_min, z_max), 3.55, Vector2(1.0, -1.0)],
		[Vector2(x_max, z_max), 3.55, Vector2(-1.0, -1.0)],
	]
	for ct in corner_towers:
		var cpos: Vector2 = ct[0]
		var th: float = float(ct[1])
		var inward: Vector2 = ct[2]
		var tnode := Node3D.new()
		tnode.position = Vector3(cpos.x, floor_y, cpos.y)
		root.add_child(tnode)
		# Main square stone tower shaft
		_add_box(tnode, Vector3(1.16, th, 1.16), Vector3(0.0, th * 0.5, 0.0), m_brick)
		_add_box(tnode, Vector3(1.28, 0.24, 1.28), Vector3(0.0, 0.12, 0.0), m_brick_trim)
		# Corbelled upper parapet collar
		_add_box(tnode, Vector3(1.32, 0.18, 1.32), Vector3(0.0, th + 0.06, 0.0), m_brick_trim)
		# 8 crenellation merlons around the top of each corner tower
		for tx: float in [-0.48, 0.0, 0.48]:
			for tz: float in [-0.48, 0.0, 0.48]:
				if tx == 0.0 and tz == 0.0:
					continue
				_add_box(tnode, Vector3(0.30, 0.30, 0.30), Vector3(tx, th + 0.28, tz), m_brick)
		# Arrow-slit windows & glowing lantern sconce on the inward-facing wall
		_add_box(tnode, Vector3(0.12, 0.38, 0.08), Vector3(0.0, th - 0.65, inward.y * 0.59), m_slit, Vector3.ZERO, false)
		_add_box(tnode, Vector3(0.08, 0.38, 0.12), Vector3(inward.x * 0.59, th - 0.65, 0.0), m_slit, Vector3.ZERO, false)
		if cpos.x > 0.0:
			_add_sconce(tnode, Vector3(inward.x * 0.59, th - 1.38, 0.0), Vector3(inward.x, 0.0, 0.0), m_iron, m_glow)
			if cpos.y < 0.0:
				_add_sconce(tnode, Vector3(0.0, th - 1.38, inward.y * 0.59), Vector3(0.0, 0.0, inward.y), m_iron, m_glow)

	# Warm walnut kraft workbench tabletop extending beneath the entire diorama (eliminates empty corner void)
	var m_table := StandardMaterial3D.new()
	m_table.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color("#6b4f35"))
	m_table.roughness = 0.94
	m_table.metallic = 0.0
	m_table.uv1_triplanar = true
	var table_mi := _add_box(root, Vector3(44.0, 0.20, 32.0), Vector3(4.0, floor_y - 0.18, 0.0), m_table, Vector3.ZERO, false)
	table_mi.name = "WorkbenchOuterTable"

	# Concept 2 Elevated Sandstone Balcony Unit Staging Queue (EXACT ClawRig exit height = 0.88m!)
	var bench_root := Node3D.new()
	bench_root.name = "PapercraftUnitBenchBalcony"
	bench_root.position = Vector3(0.16, floor_y, 0.0)
	root.add_child(bench_root)
	var bw: float = 0.80
	var bd: float = 6.76
	var bh: float = 0.88
	# Unified castle-wall sandstone masonry for the entire unit staging bench (matches surrounding castle walls)
	_add_box(bench_root, Vector3(bw, bh - 0.06, bd), Vector3(0.0, (bh - 0.06) * 0.5, 0.0), m_brick)
	_add_box(bench_root, Vector3(bw + 0.06, 0.06, bd + 0.06), Vector3(0.0, bh - 0.03, 0.0), m_brick_trim)
	# Crisp 3D Folded-Cardstock Sandstone Parapet Rail & Merlon Battlements along East (+X) and North/South rims
	_add_box(bench_root, Vector3(0.09, 0.12, bd + 0.06), Vector3(bw * 0.5, bh + 0.05, 0.0), m_brick)
	for mz_b in range(-6, 7):
		_add_box(bench_root, Vector3(0.13, 0.19, 0.27), Vector3(bw * 0.5, bh + 0.19, float(mz_b) * 0.52), m_brick_trim)
	for sz_b: float in [-1.0, 1.0]:
		_add_box(bench_root, Vector3(bw + 0.06, 0.12, 0.09), Vector3(0.0, bh + 0.05, sz_b * (bd * 0.5)), m_brick)
		for mx_b: float in [-0.24, 0.24]:
			_add_box(bench_root, Vector3(0.22, 0.14, 0.11), Vector3(mx_b, bh + 0.17, sz_b * (bd * 0.5)), m_brick_trim)

	# Pure uninterrupted sandstone castle wall top (white stencil slots & chute ramp sign removed per user request)

	# Solid Sandstone Front Curb Lip along the bottom front edge of the battle mat (closes dark strip cleanly)
	_add_box(root, Vector3(10.56, 0.24, 0.26), Vector3(5.72, floor_y + 0.12, 3.68), m_brick)
	_add_box(root, Vector3(10.62, 0.06, 0.30), Vector3(5.72, floor_y + 0.25, 3.68), m_brick_trim)

	# --- @papercraft Grounded Contact-Darkening Strips (every wall & bench visibly touches the parchment ground) ---
	var m_contact := StandardMaterial3D.new()
	m_contact.albedo_color = Color(0.24, 0.16, 0.10, 0.24)
	m_contact.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_contact.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_contact.cull_mode = BaseMaterial3D.CULL_DISABLED
	var contact_y: float = floor_y + 0.044
	# North wall base contact strip along battle mat
	_add_box(root, Vector3(10.20, 0.004, 0.24), Vector3(5.70, contact_y, z_min + wall_t * 0.5 + 0.18), m_contact, Vector3.ZERO, false)
	# Unit bench East edge contact strip
	_add_box(root, Vector3(0.24, 0.004, 6.76), Vector3(0.68, contact_y, 0.0), m_contact, Vector3.ZERO, false)
	# East wall base contact strip
	_add_box(root, Vector3(0.24, 0.004, 6.76), Vector3(x_max - wall_t * 0.5 - 0.18, contact_y, 0.0), m_contact, Vector3.ZERO, false)
	# South curb inner contact strip
	_add_box(root, Vector3(10.20, 0.004, 0.18), Vector3(5.72, contact_y, 3.48), m_contact, Vector3.ZERO, false)

	# --- @papercraft Anchored Non-Repeating Medieval Workshop Prop Clusters (tucked against outer corners, clear of lanes) ---
	_build_workshop_prop_clusters(root, floor_y + 0.042, m_brick_trim, m_brass, m_red_dark)

func _build_workshop_prop_clusters(root: Node3D, ground_y: float, m_stone: Material, m_brass: Material, m_ribbon: Material) -> void:
	var crate_tex := load("res://assets/claw/box_side_kraft.png") as Texture2D
	var m_crate := StandardMaterial3D.new()
	m_crate.albedo_texture = crate_tex
	m_crate.albedo_color = Color("#f2e4cc")
	m_crate.roughness = 0.93
	m_crate.metallic = 0.0
	m_crate.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m_crate.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var m_scroll := StandardMaterial3D.new()
	m_scroll.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color("#f3e6cc"))
	m_scroll.roughness = 0.94
	m_scroll.metallic = 0.0
	m_scroll.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m_scroll.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var m_barrel := StandardMaterial3D.new()
	m_barrel.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color("#8c623d"))
	m_barrel.roughness = 0.93
	m_barrel.metallic = 0.0
	m_barrel.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m_barrel.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	# Cluster A (North-West Bench Alcove: x=1.08..1.62, z=-3.05): stacked kraft supply crates + tied parchment scroll
	var ca := Node3D.new()
	ca.name = "PropCluster_NW_Crates"
	ca.position = Vector3(1.12, ground_y, -3.02)
	root.add_child(ca)
	var sh_a := PapercraftStructures.make_soft_contact_shadow(0.55)
	sh_a.position = Vector3(0.08, 0.005, 0.02)
	ca.add_child(sh_a)
	var b1 := MeshInstance3D.new()
	b1.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.42, 0.36, 0.40))
	b1.material_override = m_crate
	b1.position = Vector3(0.0, 0.18, 0.0)
	b1.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	ca.add_child(b1)
	var b2 := MeshInstance3D.new()
	b2.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.28, 0.24, 0.28))
	b2.material_override = m_crate
	b2.position = Vector3(-0.04, 0.48, -0.02)
	b2.rotation_degrees = Vector3(0.0, -19.0, 0.0)
	ca.add_child(b2)
	# Rolled parchment blueprint scroll tied with crimson ribbon resting beside the crate
	for si in range(2):
		var sc := MeshInstance3D.new()
		var scm := CylinderMesh.new()
		scm.top_radius = 0.055
		scm.bottom_radius = 0.055
		scm.height = 0.46
		scm.radial_segments = 8
		sc.mesh = scm
		sc.material_override = m_scroll
		sc.position = Vector3(0.36 + float(si) * 0.12, 0.055, 0.08 - float(si) * 0.05)
		sc.rotation_degrees = Vector3(90.0, 22.0 - float(si) * 14.0, 0.0)
		ca.add_child(sc)
		var rib := MeshInstance3D.new()
		var rcm := CylinderMesh.new()
		rcm.top_radius = 0.059
		rcm.bottom_radius = 0.059
		rcm.height = 0.05
		rcm.radial_segments = 8
		rib.mesh = rcm
		rib.material_override = m_ribbon
		rib.position = sc.position
		rib.rotation_degrees = sc.rotation_degrees
		ca.add_child(rib)

	# Cluster B (North-East Castle Corner: x=9.88..10.35, z=-3.00): folded origami barrel + sandstone plinth + standing scroll
	var cb := Node3D.new()
	cb.name = "PropCluster_NE_Workshop"
	cb.position = Vector3(10.08, ground_y, -2.98)
	root.add_child(cb)
	var sh_b := PapercraftStructures.make_soft_contact_shadow(0.58)
	sh_b.position = Vector3(0.0, 0.005, 0.02)
	cb.add_child(sh_b)
	_add_box(cb, Vector3(0.46, 0.14, 0.46), Vector3(0.14, 0.07, -0.06), m_stone, Vector3(0.0, -8.0, 0.0), true)
	var bar := MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.18
	bcm.bottom_radius = 0.20
	bcm.height = 0.46
	bcm.radial_segments = 8
	bar.mesh = bcm
	bar.material_override = m_barrel
	bar.position = Vector3(-0.22, 0.23, 0.04)
	cb.add_child(bar)
	for hy: float in [0.11, 0.35]:
		var hoop := MeshInstance3D.new()
		var hcm := CylinderMesh.new()
		hcm.top_radius = 0.204
		hcm.bottom_radius = 0.204
		hcm.height = 0.036
		hcm.radial_segments = 8
		hoop.mesh = hcm
		hoop.material_override = m_brass
		hoop.position = Vector3(-0.22, hy, 0.04)
		cb.add_child(hoop)
	var b3 := MeshInstance3D.new()
	b3.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.32, 0.30, 0.32))
	b3.material_override = m_crate
	b3.position = Vector3(0.14, 0.29, -0.06)
	b3.rotation_degrees = Vector3(0.0, 16.0, 0.0)
	cb.add_child(b3)

	# Cluster C (South-East Gatehouse Flank: x=10.15, z=2.98): stepped kraft crate + folded parchment stack + brass gear prop
	var cc := Node3D.new()
	cc.name = "PropCluster_SE_Supplies"
	cc.position = Vector3(10.16, ground_y, 2.98)
	root.add_child(cc)
	var sh_c := PapercraftStructures.make_soft_contact_shadow(0.52)
	sh_c.position = Vector3(0.0, 0.005, 0.0)
	cc.add_child(sh_c)
	var c1 := MeshInstance3D.new()
	c1.mesh = PapercraftStructures.make_uv_box_mesh(Vector3(0.40, 0.30, 0.36))
	c1.material_override = m_crate
	c1.position = Vector3(0.08, 0.15, 0.02)
	c1.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	cc.add_child(c1)
	# Folded cardstock stack beside crate
	for pi in range(3):
		_add_box(cc, Vector3(0.28, 0.032, 0.22), Vector3(-0.28, 0.018 + float(pi) * 0.034, 0.06), m_scroll, Vector3(0.0, 8.0 + float(pi) * 7.0, 0.0), true)
	# Leaning octagonal brass gear wheel against the crate
	var gear := MeshInstance3D.new()
	var gcm := CylinderMesh.new()
	gcm.top_radius = 0.16
	gcm.bottom_radius = 0.16
	gcm.height = 0.045
	gcm.radial_segments = 8
	gear.mesh = gcm
	gear.material_override = m_brass
	gear.position = Vector3(-0.14, 0.15, -0.14)
	gear.rotation_degrees = Vector3(74.0, 25.0, 0.0)
	cc.add_child(gear)

func set_chapter(ch: int, _animate: bool = false) -> void:
	current_chapter = clampi(ch, 1, 3)
	for c in _chapter_root.get_children():
		c.queue_free()
	_paper_mats.clear()

func trigger_popup_choreography() -> void:
	pass

func apply_mood(preset: Dictionary) -> void:
	_current_leak = preset.get("leak", Color("#7a7066"))
	var lv := Vector3(_current_leak.r, _current_leak.g, _current_leak.b)
	for m: ShaderMaterial in _paper_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("leak_color", lv)
