class_name WorkshopDiorama
extends Node3D

# Toy & Figurine Arcade Collector's Desk & Bookshelf Environment
# Matches concept art: warm oiled oak wood tabletop, cozy wooden display shelves
# with glass figurine cloches, acrylic gacha capsule racks, and ZERO stone castle walls.

var _chapter_root: Node3D
var current_chapter: int = 1

func _ready() -> void:
	_build_hobby_desk_diorama()
	_chapter_root = Node3D.new()
	add_child(_chapter_root)
	set_chapter(1, false)

func _make_pbr_mat(col: Color, rough: float = 0.35, metal: float = 0.0, coat: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if coat > 0.01:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.14
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

# Procedural oak/walnut wood grain inspired by 3d-wood-material (growth rings, pores, plank seams, satin oil finish)
func _make_oak_wood_mat(pale: Color, dark: Color, rough: float = 0.44, planks: int = 6, coat: float = 0.20) -> StandardMaterial3D:
	var w := 512
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var plank_h := float(h) / float(maxi(1, planks))
	for y in range(h):
		var plank_idx := int(floor(float(y) / plank_h))
		var local_y := fmod(float(y), plank_h)
		var seam := 1.0
		if local_y < 2.0 or local_y > plank_h - 2.0:
			seam = 0.58
		var seed_off := float(plank_idx) * 37.3
		var plank_tint := 0.94 + fmod(float(plank_idx) * 0.19, 0.12)
		for x in range(w):
			var fx := float(x) * 0.018 + seed_off
			var fy := (local_y / plank_h) * 6.5 + sin(fx * 0.7) * 0.65
			# Cathedral growth rings + fine pore streaks
			var ring_v := sin(fy * 4.2 + sin(fx * 1.4 + seed_off) * 1.6) * 0.5 + 0.5
			var late := smoothstep(0.68, 0.92, ring_v)
			var pores := sin(float(y) * 1.9 + sin(float(x) * 0.09 + seed_off) * 2.5) * 0.06
			var broad := sin(fx * 0.35 + fy * 0.25) * 0.08
			var t := clampf(0.18 + late * 0.52 + pores + broad, 0.0, 1.0)
			var c := pale.lerp(dark, t) * seam * plank_tint
			img.set_pixel(x, y, Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = rough
	m.metallic = 0.02
	m.clearcoat_enabled = true
	m.clearcoat = coat
	m.clearcoat_roughness = 0.28
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.18, 0.18, 0.18)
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

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 18, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_hobby_desk_diorama() -> void:
	var root := Node3D.new()
	root.name = "ToyCollectorDeskDiorama"
	add_child(root)

	# 1. Warm Sunlit Oiled Oak Tabletop (expansive hobby desk surface)
	var m_oak_desk := StandardMaterial3D.new()
	var oak_alb := load("res://assets/pc_v2/stage_3d/desk_oak_albedo.png") as Texture2D
	var oak_nrm := load("res://assets/pc_v2/stage_3d/desk_oak_normal.png") as Texture2D
	var oak_rgh := load("res://assets/pc_v2/stage_3d/desk_oak_rough.png") as Texture2D
	if oak_alb != null:
		m_oak_desk.albedo_texture = oak_alb
		m_oak_desk.albedo_color = Color("#f0d8be")
	else:
		m_oak_desk.albedo_color = Color("#9a6034")
	if oak_nrm != null:
		m_oak_desk.normal_enabled = true
		m_oak_desk.normal_texture = oak_nrm
		m_oak_desk.normal_scale = 0.72
	if oak_rgh != null:
		m_oak_desk.roughness_texture = oak_rgh
		m_oak_desk.roughness = 0.88
	else:
		m_oak_desk.roughness = 0.36
	m_oak_desk.metallic = 0.04
	m_oak_desk.clearcoat_enabled = true
	m_oak_desk.clearcoat = 0.42
	m_oak_desk.clearcoat_roughness = 0.22
	m_oak_desk.uv1_scale = Vector3(4.5, 2.8, 1.0)
	m_oak_desk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var m_walnut_shelf := _make_oak_wood_mat(Color("#6b4122"), Color("#3e2210"), 0.44, 4, 0.28)
	var m_shelf_back := _make_pbr_mat(Color("#23140b"), 0.86, 0.0)
	var m_glass := _make_pbr_mat(Color(0.92, 0.97, 1.0, 1.0), 0.06, 0.05, 1.0, 0.24)
	var m_cream_wall := _make_pbr_mat(Color("#d4bfa2"), 0.82, 0.0)
	var m_gold := _make_pbr_mat(Color("#ffd166"), 0.18, 0.88, 0.55)

	# Main expansive oak desk slab
	_add_box(root, Vector3(36.0, 0.40, 22.0), Vector3(4.0, -0.20, 0.5), m_oak_desk, Vector3.ZERO, false)

	# Cozy room backdrop wall behind the shelf (warm sunlit cream plaster)
	_add_box(root, Vector3(36.0, 14.0, 0.4), Vector3(4.0, 6.5, -7.2), m_cream_wall, Vector3.ZERO, false)

	# 2. Collector's Wooden Display Bookshelf along the back (Z = -5.6 to -4.6)
	var shelf_z := -5.4
	var shelf_w := 24.0
	var shelf_d := 1.45
	# Back panel & outer uprights
	_add_box(root, Vector3(shelf_w, 6.8, 0.14), Vector3(4.0, 3.4, shelf_z - shelf_d * 0.5), m_shelf_back, Vector3.ZERO, false)
	for sy: float in [0.15, 2.25, 4.35, 6.45]:
		_add_box(root, Vector3(shelf_w, 0.18, shelf_d), Vector3(4.0, sy, shelf_z), m_walnut_shelf, Vector3.ZERO, true)
	for sx: float in [-7.8, -3.6, 0.6, 4.8, 9.0, 13.2, 15.8]:
		_add_box(root, Vector3(0.20, 6.45, shelf_d), Vector3(sx, 3.3, shelf_z), m_walnut_shelf, Vector3.ZERO, true)

	# 3. Shelf Props: Glass Cloche Figurine Domes, Acrylic Gacha Capsule Racks, Hobby Books & Mini Figurines
	var toy_cols := [
		Color("#ef4444"), Color("#3b82f6"), Color("#22c55e"),
		Color("#f59e0b"), Color("#a855f7"), Color("#ec4899"), Color("#06b6d4")
	]

	# Acrylic Gacha Capsule Display Rack (right-upper shelf, matching concept art!)
	var rack_x := 11.1
	var rack_y := 2.34
	var rack_z := shelf_z + 0.12
	_add_box(root, Vector3(2.8, 1.75, 0.92), Vector3(rack_x, rack_y + 0.88, rack_z), m_glass, Vector3.ZERO, false)
	for row in range(3):
		for col_i in range(4):
			var c_col: Color = toy_cols[(row * 4 + col_i) % toy_cols.size()]
			var cm := _make_pbr_mat(c_col, 0.12, 0.04, 1.0)
			var sph := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.24
			sm.height = 0.48
			sm.radial_segments = 14
			sm.rings = 8
			sph.mesh = sm
			sph.material_override = cm
			sph.position = Vector3(rack_x - 0.9 + float(col_i) * 0.60, rack_y + 0.30 + float(row) * 0.52, rack_z)
			sph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(sph)

	# Glass Cloche Figurine Domes on shelves
	var dome_spots := [
		Vector3(7.2, 2.34, shelf_z + 0.08),
		Vector3(-1.5, 2.34, shelf_z + 0.08),
		Vector3(2.8, 4.44, shelf_z + 0.08),
	]
	for di in range(dome_spots.size()):
		var dp: Vector3 = dome_spots[di]
		_add_cyl(root, 0.52, 0.56, 0.12, dp + Vector3(0, 0.06, 0), m_walnut_shelf, 18, false)
		# Mini glossy figurine silhouette inside dome
		var f_mat := _make_pbr_mat(toy_cols[(di * 2 + 1) % toy_cols.size()], 0.22, 0.05, 0.85)
		_add_cyl(root, 0.18, 0.22, 0.42, dp + Vector3(0, 0.33, 0), f_mat, 14, false)
		var head_m := MeshInstance3D.new()
		var hsm := SphereMesh.new()
		hsm.radius = 0.22
		hsm.height = 0.44
		head_m.mesh = hsm
		head_m.material_override = _make_pbr_mat(Color("#fde2c4"), 0.28, 0.0, 0.6)
		head_m.position = dp + Vector3(0, 0.72, 0)
		root.add_child(head_m)
		# Glass cloche cylinder + dome cap
		_add_cyl(root, 0.46, 0.46, 0.95, dp + Vector3(0, 0.58, 0), m_glass, 18, false)
		var cap := MeshInstance3D.new()
		var csm := SphereMesh.new()
		csm.radius = 0.46
		csm.height = 0.46
		csm.is_hemisphere = true
		cap.mesh = csm
		cap.material_override = m_glass
		cap.position = dp + Vector3(0, 1.05, 0)
		root.add_child(cap)

	# Colorful stacked hobby books & collectible boxes on upper-left/mid shelves
	var book_xs := [-5.6, -5.25, -4.9, -4.55, 1.4, 1.75, 2.1, 5.4, 5.75]
	for bi in range(book_xs.size()):
		var bcol: Color = toy_cols[bi % toy_cols.size()].darkened(0.12)
		var bh := 0.95 + fmod(float(bi) * 0.23, 0.45)
		_add_box(root, Vector3(0.28, bh, 0.82), Vector3(book_xs[bi], 2.34 + bh * 0.5, shelf_z + 0.05), _make_pbr_mat(bcol, 0.45, 0.0, 0.25), Vector3.ZERO, false)

	# Small row of mini display figurines on left shelf (matching concept art!)
	for fi in range(3):
		var fx := -6.2 + float(fi) * 0.72
		var fy := 0.24
		_add_cyl(root, 0.20, 0.22, 0.06, Vector3(fx, fy + 0.03, shelf_z + 0.15), m_gold, 14, false)
		_add_cyl(root, 0.14, 0.16, 0.34, Vector3(fx, fy + 0.23, shelf_z + 0.15), _make_pbr_mat(toy_cols[(fi + 3) % toy_cols.size()], 0.24, 0.05, 0.8), 12, false)
		var fh := MeshInstance3D.new()
		var fh_s := SphereMesh.new()
		fh_s.radius = 0.17
		fh_s.height = 0.34
		fh.mesh = fh_s
		fh.material_override = _make_pbr_mat(Color("#fde2c4"), 0.28, 0.0, 0.5)
		fh.position = Vector3(fx, fy + 0.52, shelf_z + 0.15)
		root.add_child(fh)

func set_chapter(ch: int, _animate: bool = false) -> void:
	current_chapter = ch

func trigger_popup_choreography() -> void:
	pass

func apply_mood(_preset: Dictionary) -> void:
	pass
