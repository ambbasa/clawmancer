class_name WorkshopDiorama
extends Node3D

# Open-Top Grand Walnut & Red-Striped Claw Cabinet wrapping ClawRig + BattleBoard
# Clean front walnut rim (NO bottom joystick/buttons deck) + North Chapter 1 Mini Diorama Strip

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

	var m_walnut := _make_mat(Color("#6b462b"), 0.62, 0.04)
	var m_walnut_dark := _make_mat(Color("#4c301c"), 0.68, 0.04)
	var m_brass := _make_mat(Color("#c9a24b"), 0.28, 0.78)
	var m_red := _make_mat(Color("#9e2c26"), 0.76, 0.0)
	var m_cream := _make_mat(Color("#efe2c6"), 0.80, 0.0)
	var m_stone := _make_mat(Color("#c8bba6"), 0.86, 0.0)
	var m_stone_dark := _make_mat(Color("#8c7f6d"), 0.88, 0.0)

	# Cabinet outer footprint tightly framing ClawRig (x=-2.7..-0.25) + BattleBoard (x=-0.2..10.8, z=-3.4..3.4)
	var x_min: float = -3.15
	var x_max: float = 11.35
	var z_min: float = -4.55 # Leaves a narrow north ledge (-4.35..-3.55) for mini chapter diorama strip
	var z_max: float = 3.85  # Clean walnut front rim with ZERO joystick/buttons deck
	var cx: float = (x_min + x_max) * 0.5
	var cz: float = (z_min + z_max) * 0.5
	var w_tot: float = x_max - x_min
	var d_tot: float = z_max - z_min

	# Solid walnut sub-base floor under the entire cabinet interior
	_add_box(frame, Vector3(w_tot, 0.24, d_tot), Vector3(cx, 0.12, cz), m_walnut_dark)

	# Four clean walnut perimeter walls + inner brass inlay trim
	var wall_h: float = 1.05
	var wall_t: float = 0.36
	# Back wall (North)
	_add_box(frame, Vector3(w_tot + wall_t, wall_h, wall_t), Vector3(cx, wall_h * 0.5, z_min), m_walnut)
	_add_box(frame, Vector3(w_tot - 0.1, 0.05, 0.06), Vector3(cx, wall_h + 0.01, z_min + 0.12), m_brass)
	# Front wall (South — completely clean walnut rim, NO joystick/buttons)
	_add_box(frame, Vector3(w_tot + wall_t, 0.62, 0.42), Vector3(cx, 0.31, z_max), m_walnut)
	_add_box(frame, Vector3(w_tot - 0.1, 0.045, 0.06), Vector3(cx, 0.63, z_max - 0.14), m_brass)
	# Left wall (West, outer side of ClawRig)
	_add_box(frame, Vector3(wall_t, wall_h, d_tot + wall_t), Vector3(x_min, wall_h * 0.5, cz), m_walnut)
	_add_box(frame, Vector3(0.06, 0.05, d_tot - 0.1), Vector3(x_min + 0.12, wall_h + 0.01, cz), m_brass)
	# Right wall (East, outer side of Enemy Gate)
	_add_box(frame, Vector3(wall_t, wall_h, d_tot + wall_t), Vector3(x_max, wall_h * 0.5, cz), m_walnut)
	_add_box(frame, Vector3(0.06, 0.05, d_tot - 0.1), Vector3(x_max - 0.12, wall_h + 0.01, cz), m_brass)

	# 4 Red-and-Cream Striped Papercraft Corner Pillars (open-top arcade cabinet look)
	var pil_h: float = 4.65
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
		_add_box(pnode, Vector3(0.74, pil_h, 0.74), Vector3(0.0, pil_h * 0.5, 0.0), m_cream)
		# Crisp red vertical stripes on all 4 faces
		for sx: float in [-0.22, 0.0, 0.22]:
			_add_box(pnode, Vector3(0.11, pil_h - 0.30, 0.76), Vector3(sx, pil_h * 0.5, 0.0), m_red)
			_add_box(pnode, Vector3(0.76, pil_h - 0.30, 0.11), Vector3(0.0, pil_h * 0.5, sx), m_red)
		# Base plinth & top red cap with brass trim
		_add_box(pnode, Vector3(0.86, 0.26, 0.86), Vector3(0.0, 0.13, 0.0), m_red)
		_add_box(pnode, Vector3(0.90, 0.22, 0.90), Vector3(0.0, pil_h + 0.08, 0.0), m_red)
		_add_box(pnode, Vector3(0.84, 0.06, 0.84), Vector3(0.0, pil_h - 0.05, 0.0), m_brass)

	# Overhead Double Brass Side Gantry Rails linking front & back pillars (unobstructed center!)
	var rail_y: float = 4.25
	for rx: float in [x_min, x_max]:
		_add_cyl(frame, 0.055, d_tot, Vector3(rx, rail_y + 0.10, cz), m_brass, Vector3(90.0, 0.0, 0.0))
		_add_cyl(frame, 0.055, d_tot, Vector3(rx, rail_y - 0.10, cz), m_brass, Vector3(90.0, 0.0, 0.0))

	# East Enemy Fortress Gate centered on the right wall of the 8x5 battle board (x = 10.88, z = 0.0)
	var gate := Node3D.new()
	gate.position = Vector3(10.88, 0.25, 0.0)
	frame.add_child(gate)
	# Twin gate towers
	_add_box(gate, Vector3(0.54, 1.45, 0.56), Vector3(0.0, 0.725, -0.95), m_stone)
	_add_box(gate, Vector3(0.54, 1.45, 0.56), Vector3(0.0, 0.725, 0.95), m_stone)
	# Arch lintel & crenellations
	_add_box(gate, Vector3(0.50, 0.42, 2.35), Vector3(0.0, 1.38, 0.0), m_stone)
	_add_box(gate, Vector3(0.32, 1.15, 1.32), Vector3(0.14, 0.58, 0.0), m_stone_dark)
	for gz: float in [-1.02, -0.51, 0.0, 0.51, 1.02]:
		_add_box(gate, Vector3(0.54, 0.18, 0.24), Vector3(0.0, 1.66, gz), m_stone)

func set_chapter(ch: int, _animate: bool = false) -> void:
	current_chapter = clampi(ch, 1, 3)
	for c in _chapter_root.get_children():
		c.queue_free()
	_paper_mats.clear()
	_build_north_mini_diorama_strip()

func _build_north_mini_diorama_strip() -> void:
	# Charming narrow miniature Chapter 1 autumn workshop diorama tucked behind the north battlement
	# Footprint: x = 0.0..10.6, z = -4.32..-3.52 (never intrudes on the 8x5 battle board!)
	var strip := Node3D.new()
	strip.name = "NorthMiniDioramaStrip"
	_chapter_root.add_child(strip)

	# Warm raised earthen shelf bed
	var m_earth := _make_mat(Color("#c49a6c"), 0.88, 0.0)
	_add_box(strip, Vector3(10.65, 0.28, 0.86), Vector3(5.30, 0.14, -3.94), m_earth)

	# Slim slate-teal folded-paper canal strip running horizontally along the front of the shelf
	var river_tex := PapercraftStructures.get_pc_tex("paper_river_strip.png")
	if river_tex != null:
		var r_mesh := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(10.45, 0.44)
		r_mesh.mesh = pm
		var r_mat := PapercraftBuilder.make_ground_shader_mat(river_tex, Vector2(6.5, 1.0), _current_leak, Color.WHITE)
		_paper_mats.append(r_mat)
		r_mesh.material_override = r_mat
		r_mesh.position = Vector3(5.30, 0.295, -3.76)
		r_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.add_child(r_mesh)

	# Miniature arched wooden footbridge over the slim canal
	var m_wood := _make_mat(Color("#8c5e3c"), 0.82, 0.0)
	for i: int in range(5):
		var u: float = float(i) / 4.0
		var bx: float = 3.85 + u * 0.56
		var by: float = 0.34 + sin(u * PI) * 0.11
		_add_box(strip, Vector3(0.11, 0.03, 0.52), Vector3(bx, by, -3.76), m_wood)

	# Miniature front-facing papercraft landmarks tucked cleanly inside the back shelf
	_place_mini_prop(strip, "waterwheel_mill.png", Vector3(2.55, 0.28, -4.08), 1.25)
	_place_mini_prop(strip, "clockwork_gear_tower.png", Vector3(6.65, 0.28, -4.10), 1.48)
	_place_mini_prop(strip, "cottage_shop_front.png", Vector3(8.55, 0.28, -4.08), 1.15)

	# Miniature autumn paper trees framing the diorama strip
	var tree_xs: Array[float] = [0.65, 1.35, 4.95, 5.55, 7.65, 9.65, 10.20]
	for i: int in range(tree_xs.size()):
		var tx: float = tree_xs[i]
		var th: float = 0.78 if (i % 2 == 0) else 0.64
		_place_mini_prop(strip, "tree_autumn.png", Vector3(tx, 0.28, -4.14), th)

func _place_mini_prop(parent: Node3D, prop_file: String, pos: Vector3, h_m: float) -> void:
	var tex := PapercraftStructures.get_prop_tex(prop_file)
	if tex == null:
		return
	var asp: float = float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var w_m: float = h_m * asp
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w_m, h_m)
	mi.mesh = qm
	var mat := PapercraftBuilder.make_card_shader_mat(tex, _current_leak, Color.WHITE)
	_paper_mats.append(mat)
	mi.material_override = mat
	mi.position = Vector3(pos.x, pos.y + h_m * 0.5, pos.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)

func trigger_popup_choreography() -> void:
	pass

func apply_mood(preset: Dictionary) -> void:
	_current_leak = preset.get("leak", Color("#7a7066"))
	var lv := Vector3(_current_leak.r, _current_leak.g, _current_leak.b)
	for m: ShaderMaterial in _paper_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("leak_color", lv)
