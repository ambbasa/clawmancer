class_name WorkshopDiorama
extends Node3D

# Unified 3-Sided Monumental Stone-Brick Castle Fortress Enclosure wrapping ClawRig + BattleBoard
# Matches final approved concept: zero outer red pillars/cross-rails, tall continuous N/W/E stone walls,
# 4 crenellated corner keep towers, arched East fortress gatehouse, warm glowing wall lanterns, and open South front!

var _paper_mats: Array[ShaderMaterial] = []
var _current_leak: Color = Color("#7a7066")
var _chapter_root: Node3D
var current_chapter: int = 1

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

func _make_stone_brick_mat(base_col: Color = Color("#cfc1a9"), mortar_col: Color = Color("#8f806b")) -> StandardMaterial3D:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var rows: int = 8
	var cols: int = 4
	var row_h: int = 256 / rows
	var col_w: int = 256 / cols
	for y in range(256):
		var r: int = y / row_h
		var ly: int = y % row_h
		var x_off: int = (col_w / 2) if (r % 2 == 1) else 0
		for x in range(256):
			var sx: int = (x + x_off) % 256
			var c: int = sx / col_w
			var lx: int = sx % col_w
			if ly <= 2 or lx <= 2:
				img.set_pixel(x, y, mortar_col)
			else:
				var hsh: float = fmod(sin(float(r * 37 + c * 91)) * 43758.5453, 1.0)
				var tone: float = 0.91 + absf(hsh) * 0.16
				var paper: float = sin(float(x) * 0.35 + float(y) * 0.27) * 0.018
				var k: float = clampf(tone + paper, 0.84, 1.12)
				img.set_pixel(x, y, Color(
					clampf(base_col.r * k, 0.0, 1.0),
					clampf(base_col.g * k, 0.0, 1.0),
					clampf(base_col.b * k, 0.0, 1.0)
				))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.88
	m.metallic = 0.0
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.85, 0.85, 0.85)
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

func _add_sconce(parent: Node3D, pos: Vector3, facing_offset: Vector3, _m_iron: Material, _m_glow: Material) -> void:
	# Real die-cut @papercraft iron & honey-amber vellum lantern cutout from approved Sheet 4!
	var lp := pos + facing_offset * 0.12
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.52)
	mi.mesh = q
	mi.material_override = _get_lantern_cutout_mat()
	mi.position = lp
	if absf(facing_offset.x) > 0.5:
		mi.rotation_degrees.y = 90.0
	parent.add_child(mi)

func _build_fortress_diorama() -> void:
	var root := Node3D.new()
	root.name = "CastleFortressDiorama"
	add_child(root)

	var m_walnut := _make_walnut_mat(Color("#6f482a"), 0.56)
	var m_walnut_dark := _make_walnut_mat(Color("#4c301c"), 0.64)
	var wall_paper_tex := PapercraftStructures.get_pc_tex("castle_wall_paper.png")
	var m_brick := StandardMaterial3D.new()
	m_brick.albedo_texture = wall_paper_tex
	m_brick.albedo_color = Color("#f5eee2")
	m_brick.roughness = 0.94
	m_brick.metallic = 0.0
	m_brick.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m_brick.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m_brick.uv1_triplanar = true
	m_brick.uv1_scale = Vector3(0.36, 0.36, 0.36)
	var m_brick_trim := StandardMaterial3D.new()
	m_brick_trim.albedo_texture = wall_paper_tex
	m_brick_trim.albedo_color = Color("#dfd1b8")
	m_brick_trim.roughness = 0.95
	m_brick_trim.metallic = 0.0
	m_brick_trim.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m_brick_trim.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m_brick_trim.uv1_triplanar = true
	m_brick_trim.uv1_scale = Vector3(0.42, 0.42, 0.42)
	var slit_tex := PapercraftStructures.get_pc_tex("castle_arrow_slit.png")
	var m_slit := StandardMaterial3D.new()
	m_slit.albedo_texture = slit_tex
	m_slit.albedo_color = Color("#e8dcc6")
	m_slit.roughness = 0.94
	m_slit.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var m_iron := _make_mat(Color("#47413c"), 0.88, 0.05)
	var m_red_dark := _make_mat(Color("#8c3730"), 0.92, 0.0)
	var m_brass := _make_mat(Color("#c99f54"), 0.86, 0.08)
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
		# Warm wall lantern sconce centered in every bay
		_add_sconce(root, Vector3(mid_x, floor_y + 1.72, z_min + wall_t * 0.5 + 0.04), Vector3(0.0, 0.0, 1.0), m_iron, m_glow)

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
	for wz_l: float in [-2.55, 2.55]:
		_add_sconce(root, Vector3(x_min + wall_t * 0.5 + 0.04, floor_y + 1.75, wz_l), Vector3(1.0, 0.0, 0.0), m_iron, m_glow)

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
		_add_sconce(tnode, Vector3(inward.x * 0.60, th - 1.35, 0.0), Vector3(inward.x, 0.0, 0.0), m_iron, m_glow)
		if cpos.y < 0.0:
			_add_sconce(tnode, Vector3(0.0, th - 1.35, inward.y * 0.60), Vector3(0.0, 0.0, inward.y), m_iron, m_glow)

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
	var bench_floor_tex := PapercraftStructures.get_pc_tex("bench_tray_card.png")
	var bench_wall_tex := PapercraftStructures.get_pc_tex("pusher_wall_kraft.png")
	var bench_bat_tex := PapercraftStructures.get_pc_tex("claw_battlement_top.png")
	var m_bench_floor: Material = PapercraftBuilder.make_glb_shader_mat(bench_floor_tex if bench_floor_tex != null else PixelHeroArt.get_washi_paper_texture(Color("#a8845c")), _current_leak, Color("#c6b6a0"))
	var m_bench_wall: Material = PapercraftBuilder.make_glb_shader_mat(bench_wall_tex if bench_wall_tex != null else PixelHeroArt.get_washi_paper_texture(Color("#cbb38c")), _current_leak, Color.WHITE)
	var m_bench_bat := StandardMaterial3D.new()
	m_bench_bat.albedo_texture = bench_bat_tex
	m_bench_bat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m_bench_bat.alpha_scissor_threshold = 0.5
	m_bench_bat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_bench_bat.roughness = 0.94
	m_bench_bat.metallic = 0.0
	m_bench_bat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m_bench_bat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var bw: float = 0.80
	var bd: float = 6.76
	var bh: float = 0.88
	# Solid sandstone masonry pedestal rising to y = 0.88m (exact ClawRig exit floor level!)
	_add_box(bench_root, Vector3(bw, bh - 0.06, bd), Vector3(0.0, (bh - 0.06) * 0.5, 0.0), m_bench_wall)
	# Top recessed oak-plank & sandstone balcony floor at y = 0.88m
	_add_box(bench_root, Vector3(bw + 0.06, 0.06, bd + 0.06), Vector3(0.0, bh - 0.03, 0.0), m_bench_floor)
	# Crisp 3D Folded-Cardstock Sandstone Parapet Rail & Merlon Battlements along East (+X) and North/South rims
	_add_box(bench_root, Vector3(0.09, 0.12, bd + 0.06), Vector3(bw * 0.5, bh + 0.05, 0.0), m_brick)
	for mz_b in range(-6, 7):
		_add_box(bench_root, Vector3(0.13, 0.19, 0.27), Vector3(bw * 0.5, bh + 0.19, float(mz_b) * 0.52), m_brick_trim)
	for sz_b: float in [-1.0, 1.0]:
		_add_box(bench_root, Vector3(bw + 0.06, 0.12, 0.09), Vector3(0.0, bh + 0.05, sz_b * (bd * 0.5)), m_brick)
		for mx_b: float in [-0.24, 0.24]:
			_add_box(bench_root, Vector3(0.22, 0.14, 0.11), Vector3(mx_b, bh + 0.17, sz_b * (bd * 0.5)), m_brick_trim)

	# 6 Crisp Paper-Stencil Unit Staging Slot Marks on the 0.88m Balcony (clear empty-state affordance!)
	var m_slot_frame := StandardMaterial3D.new()
	m_slot_frame.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color("#9a7d58"))
	m_slot_frame.roughness = 0.94
	m_slot_frame.metallic = 0.0
	var m_slot_in := StandardMaterial3D.new()
	m_slot_in.albedo_texture = PixelHeroArt.get_washi_paper_texture(Color("#dfd0b4"))
	m_slot_in.roughness = 0.94
	m_slot_in.metallic = 0.0
	var slots_root := Node3D.new()
	slots_root.name = "BalconyStencilSlots"
	bench_root.add_child(slots_root)
	for si in range(6):
		var sz_slot := -2.05 + float(si) * 0.82
		_add_box(slots_root, Vector3(0.54, 0.008, 0.54), Vector3(-0.02, bh + 0.004, sz_slot), m_slot_frame, Vector3.ZERO, false)
		_add_box(slots_root, Vector3(0.46, 0.010, 0.46), Vector3(-0.02, bh + 0.006, sz_slot), m_slot_in, Vector3.ZERO, false)

	# Right-Exit Threshold Signposting Ramp connecting ClawRig right chute (+X) onto the 0.88m Balcony
	var chute_tex := PapercraftStructures.get_pc_tex("claw_chute_ramp_card.png")
	var m_chute_sign: Material = PapercraftBuilder.make_glb_shader_mat(chute_tex if chute_tex != null else PixelHeroArt.get_washi_paper_texture(Color("#a88254")), _current_leak, Color.WHITE)
	_add_box(bench_root, Vector3(0.42, 0.03, 0.56), Vector3(-0.46, bh + 0.015, -0.92), m_chute_sign, Vector3(0.0, -PI * 0.5, 0.0), false)

	# Solid Sandstone Front Curb Lip along the bottom front edge of the battle mat (closes dark strip cleanly)
	_add_box(root, Vector3(10.56, 0.24, 0.26), Vector3(5.72, floor_y + 0.12, 3.68), m_brick)
	_add_box(root, Vector3(10.62, 0.06, 0.30), Vector3(5.72, floor_y + 0.25, 3.68), m_brick_trim)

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
