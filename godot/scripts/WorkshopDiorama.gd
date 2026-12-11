class_name WorkshopDiorama
extends Node3D

# Clean, Tight Open-Top Grand Walnut & Red-Striped Claw Cabinet wrapping ClawRig + BattleBoard
# Zero village strip, zero wasted gaps, clean walnut front rim (NO bottom joystick/buttons deck)

var _paper_mats: Array[ShaderMaterial] = []
var _current_leak: Color = Color("#7a7066")
var _chapter_root: Node3D
var current_chapter: int = 1

func _ready() -> void:
	_build_grand_cabinet_frame()
	_chapter_root = Node3D.new()
	add_child(_chapter_root)
	set_chapter(1, false)

func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _make_walnut_mat(tint: Color = Color("#70492b"), rough: float = 0.58) -> StandardMaterial3D:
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

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _build_grand_cabinet_frame() -> void:
	var frame := Node3D.new()
	frame.name = "GrandCabinetFrame"
	add_child(frame)

	var m_walnut := _make_walnut_mat(Color("#734b2c"), 0.56)
	var m_walnut_dark := _make_walnut_mat(Color("#4e311c"), 0.64)
	var m_brass := _make_mat(Color("#cfa64c"), 0.26, 0.80)
	var m_red := _make_mat(Color("#9e2c26"), 0.72, 0.02)
	var m_red_dark := _make_mat(Color("#7d201c"), 0.76, 0.02)
	var m_cream := _make_mat(Color("#efe2c6"), 0.78, 0.0)

	# Tight outer cabinet footprint snugly wrapping ClawRig (x=-2.70..-0.26) + BattleBoard (x=-0.20..10.80, z=-3.40..3.40)
	var x_min: float = -3.02
	var x_max: float = 11.32
	var z_min: float = -3.88
	var z_max: float = 3.88
	var cx: float = (x_min + x_max) * 0.5
	var cz: float = (z_min + z_max) * 0.5
	var w_tot: float = x_max - x_min
	var d_tot: float = z_max - z_min

	# Solid walnut sub-base floor under the entire cabinet interior
	_add_box(frame, Vector3(w_tot + 0.36, 0.24, d_tot + 0.36), Vector3(cx, 0.12, cz), m_walnut_dark)

	# Substantial walnut perimeter walls tightly framing the castle battlements + claw bin
	var wall_t: float = 0.42
	var back_h: float = 2.85
	var side_h: float = 2.55
	var front_h: float = 1.12

	# Back wall (North) + top brass inlay
	_add_box(frame, Vector3(w_tot + wall_t, back_h, wall_t), Vector3(cx, back_h * 0.5, z_min), m_walnut)
	_add_box(frame, Vector3(w_tot - 0.12, 0.055, 0.075), Vector3(cx, back_h + 0.015, z_min + 0.11), m_brass)
	_add_box(frame, Vector3(w_tot + wall_t + 0.04, 0.12, wall_t + 0.06), Vector3(cx, back_h - 0.04, z_min), m_walnut_dark)

	# Left wall (West, outer side of ClawRig) + top brass inlay
	_add_box(frame, Vector3(wall_t, side_h, d_tot + wall_t), Vector3(x_min, side_h * 0.5, cz), m_walnut)
	_add_box(frame, Vector3(0.075, 0.055, d_tot - 0.12), Vector3(x_min + 0.11, side_h + 0.015, cz), m_brass)

	# Right wall (East, outer side of Fortress Gate) + top brass inlay
	_add_box(frame, Vector3(wall_t, side_h, d_tot + wall_t), Vector3(x_max, side_h * 0.5, cz), m_walnut)
	_add_box(frame, Vector3(0.075, 0.055, d_tot - 0.12), Vector3(x_max - 0.11, side_h + 0.015, cz), m_brass)

	# Front wall (South — clean walnut rim with brass inlay + crimson exterior front panel, ZERO joysticks/buttons)
	_add_box(frame, Vector3(w_tot + wall_t, front_h, 0.48), Vector3(cx, front_h * 0.5, z_max), m_walnut)
	_add_box(frame, Vector3(w_tot - 0.12, 0.05, 0.075), Vector3(cx, front_h + 0.015, z_max - 0.13), m_brass)
	# Subtle crimson recessed front apron panel with brass border (clean decorative cabinet exterior)
	_add_box(frame, Vector3(w_tot - 1.10, front_h * 0.56, 0.06), Vector3(cx, front_h * 0.42, z_max + 0.24), m_red_dark)
	_add_box(frame, Vector3(w_tot - 1.00, 0.045, 0.07), Vector3(cx, front_h * 0.72, z_max + 0.245), m_brass)
	_add_box(frame, Vector3(w_tot - 1.00, 0.045, 0.07), Vector3(cx, front_h * 0.12, z_max + 0.245), m_brass)

	# 4 Sturdy Red-and-Cream Striped Corner Pillars matching ClawRig height (pil_h = 3.55)
	var pil_h: float = 3.55
	var corners: Array[Vector2] = [
		Vector2(x_min, z_min),
		Vector2(x_max, z_min),
		Vector2(x_min, z_max),
		Vector2(x_max, z_max),
	]
	for cpos: Vector2 in corners:
		var pnode := Node3D.new()
		pnode.position = Vector3(cpos.x, 0.0, cpos.y)
		frame.add_child(pnode)
		# Main cream cardstock column core
		_add_box(pnode, Vector3(0.84, pil_h, 0.84), Vector3(0.0, pil_h * 0.5, 0.0), m_cream)
		# Crisp red vertical stripes on all 4 faces
		for sx: float in [-0.25, 0.0, 0.25]:
			_add_box(pnode, Vector3(0.12, pil_h - 0.34, 0.86), Vector3(sx, pil_h * 0.5, 0.0), m_red)
			_add_box(pnode, Vector3(0.86, pil_h - 0.34, 0.12), Vector3(0.0, pil_h * 0.5, sx), m_red)
		# Base plinth & ornate red/brass capital
		_add_box(pnode, Vector3(0.96, 0.28, 0.96), Vector3(0.0, 0.14, 0.0), m_red)
		_add_box(pnode, Vector3(0.92, 0.06, 0.92), Vector3(0.0, 0.30, 0.0), m_brass)
		_add_box(pnode, Vector3(0.98, 0.24, 0.98), Vector3(0.0, pil_h + 0.08, 0.0), m_red)
		_add_box(pnode, Vector3(0.92, 0.065, 0.92), Vector3(0.0, pil_h - 0.06, 0.0), m_brass)
		_add_box(pnode, Vector3(0.88, 0.05, 0.88), Vector3(0.0, pil_h + 0.21, 0.0), m_brass)

	# Overhead Double Brass Side Gantry Rails linking front & back pillars + Red/Brass Slider Blocks
	var rail_y: float = 3.25
	for rx: float in [x_min, x_max]:
		_add_cyl(frame, 0.055, d_tot, Vector3(rx, rail_y + 0.10, cz), m_brass, Vector3(90.0, 0.0, 0.0))
		_add_cyl(frame, 0.055, d_tot, Vector3(rx, rail_y - 0.10, cz), m_brass, Vector3(90.0, 0.0, 0.0))
		# Decorative red-and-brass gantry carriage block seated on each side rail
		_add_box(frame, Vector3(0.46, 0.38, 0.58), Vector3(rx, rail_y, -0.55), m_red)
		_add_box(frame, Vector3(0.50, 0.055, 0.62), Vector3(rx, rail_y + 0.19, -0.55), m_brass)
		_add_box(frame, Vector3(0.50, 0.055, 0.62), Vector3(rx, rail_y - 0.19, -0.55), m_brass)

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
