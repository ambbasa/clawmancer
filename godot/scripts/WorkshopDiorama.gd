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
	var oak_alb := load(AssetPaths.resolve("stage_3d/desk_oak_albedo.png")) as Texture2D
	var oak_nrm := load(AssetPaths.resolve("stage_3d/desk_oak_normal.png")) as Texture2D
	var oak_rgh := load(AssetPaths.resolve("stage_3d/desk_oak_rough.png")) as Texture2D
	if oak_alb != null:
		m_oak_desk.albedo_texture = oak_alb
		m_oak_desk.albedo_color = Color("#e8d5c0")
	else:
		m_oak_desk.albedo_color = Color("#8b5e3c")
	if oak_nrm != null:
		m_oak_desk.normal_enabled = true
		m_oak_desk.normal_texture = oak_nrm
		m_oak_desk.normal_scale = 0.22
	if oak_rgh != null:
		m_oak_desk.roughness_texture = oak_rgh
		m_oak_desk.roughness = 0.68
	else:
		m_oak_desk.roughness = 0.68
	m_oak_desk.metallic = 0.02
	m_oak_desk.clearcoat_enabled = true
	m_oak_desk.clearcoat = 0.14
	m_oak_desk.clearcoat_roughness = 0.36
	m_oak_desk.uv1_scale = Vector3(2.2, 1.5, 1.0)
	m_oak_desk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var m_walnut_shelf := _make_oak_wood_mat(Color("#7d502e"), Color("#4d2d16"), 0.48, 4, 0.22)
	var m_shelf_back := _make_pbr_mat(Color("#422918"), 0.88, 0.0)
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
	var rack_sph_mesh := SphereMesh.new()
	rack_sph_mesh.radius = 0.24
	rack_sph_mesh.height = 0.48
	rack_sph_mesh.radial_segments = 14
	rack_sph_mesh.rings = 8
	var rack_mats: Array[StandardMaterial3D] = []
	for tc: Color in toy_cols:
		rack_mats.append(_make_pbr_mat(tc, 0.12, 0.04, 1.0))
	for row in range(3):
		for col_i in range(4):
			var sph := MeshInstance3D.new()
			sph.mesh = rack_sph_mesh
			sph.material_override = rack_mats[(row * 4 + col_i) % rack_mats.size()]
			sph.position = Vector3(rack_x - 0.9 + float(col_i) * 0.60, rack_y + 0.30 + float(row) * 0.52, rack_z)
			sph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(sph)

	# Helper to spawn real toy_2mv GLB display figurines on the collector shelf!
	var spawn_shelf_fig := func(glb_name: String, pos: Vector3, yaw_deg: float, sc: float) -> void:
		var ps := load(AssetPaths.resolve_static_figurine(glb_name)) as PackedScene
		if ps == null:
			return
		var inst := ps.instantiate() as Node3D
		inst.position = pos
		inst.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
		inst.scale = Vector3(sc, sc, sc)
		# Freeze decorative shelf figurine pose & disable shadow casting for WebGL2/CPU speed
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is MeshInstance3D:
				var smi := cur as MeshInstance3D
				smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if smi.mesh != null:
					for si in range(smi.mesh.get_surface_count()):
						var sm := smi.mesh.surface_get_material(si) as BaseMaterial3D
						if sm != null and sm.albedo_texture == null:
							sm.vertex_color_use_as_albedo = true
							sm.roughness = 0.42
			elif cur is AnimationPlayer:
				var ap := cur as AnimationPlayer
				if ap.has_animation("idle"):
					ap.play("idle")
					ap.seek(0.0, true)
					ap.advance(0.0)
					ap.pause()
				else:
					ap.stop()
				ap.active = false
				ap.process_mode = Node.PROCESS_MODE_DISABLED
			stack.append_array(cur.get_children())
		root.add_child(inst)

	# Glass Cloche Figurine Domes with REAL Toy Figurines inside!
	var dome_specs := [
		{"pos": Vector3(7.2, 2.34, shelf_z + 0.10), "glb": "hero_mage", "yaw": -18.0, "sc": 0.62},
		{"pos": Vector3(-1.5, 2.34, shelf_z + 0.10), "glb": "hero_cavalry", "yaw": 14.0, "sc": 0.62},
		{"pos": Vector3(2.8, 4.44, shelf_z + 0.10), "glb": "hero_duelist", "yaw": -10.0, "sc": 0.62},
	]
	var cloche_cap_mesh := SphereMesh.new()
	cloche_cap_mesh.radius = 0.48
	cloche_cap_mesh.height = 0.48
	cloche_cap_mesh.is_hemisphere = true
	for ds: Dictionary in dome_specs:
		var dp: Vector3 = ds["pos"]
		_add_cyl(root, 0.54, 0.58, 0.12, dp + Vector3(0, 0.06, 0), m_walnut_shelf, 20, false)
		_add_cyl(root, 0.55, 0.56, 0.03, dp + Vector3(0, 0.12, 0), m_gold, 20, false)
		spawn_shelf_fig.call(str(ds["glb"]), dp + Vector3(0, 0.56, 0), float(ds["yaw"]), float(ds["sc"]))
		_add_cyl(root, 0.48, 0.48, 1.05, dp + Vector3(0, 0.64, 0), m_glass, 20, false)
		var cap := MeshInstance3D.new()
		cap.mesh = cloche_cap_mesh
		cap.material_override = m_glass
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cap.position = dp + Vector3(0, 1.16, 0)
		root.add_child(cap)

	# Muted vintage collector hobby books with gold spine trim (replacing neon cubes!)
	var book_pal := [
		Color("#2c3e50"), Color("#7b2d26"), Color("#2d5a3c"),
		Color("#8c5e2a"), Color("#4a3b5c"), Color("#c9b99b"), Color("#364f6b")
	]
	var book_xs := [-5.6, -5.28, -4.96, -4.64, 1.35, 1.68, 2.01, 5.35, 5.68]
	for bi in range(book_xs.size()):
		var bcol: Color = book_pal[bi % book_pal.size()]
		var bh := 0.92 + fmod(float(bi) * 0.21, 0.38)
		var bx: float = book_xs[bi]
		var by: float = 2.34 + bh * 0.5
		_add_box(root, Vector3(0.26, bh, 0.80), Vector3(bx, by, shelf_z + 0.05), _make_pbr_mat(bcol, 0.52, 0.0, 0.18), Vector3.ZERO, false)
		# Gold spine band on front of book
		_add_box(root, Vector3(0.27, 0.05, 0.04), Vector3(bx, by + bh * 0.28, shelf_z + 0.45), m_gold, Vector3.ZERO, false)
		_add_box(root, Vector3(0.27, 0.04, 0.04), Vector3(bx, by - bh * 0.30, shelf_z + 0.45), m_gold, Vector3.ZERO, false)

	# Row of real mini Toy Figurines on left display shelf!
	var left_figs := ["hero_spearman", "enemy_screw", "enemy_vac"]
	for fi in range(left_figs.size()):
		var fx := -6.2 + float(fi) * 0.85
		var fy := 0.24
		_add_cyl(root, 0.26, 0.29, 0.06, Vector3(fx, fy + 0.03, shelf_z + 0.16), m_gold, 16, false)
		spawn_shelf_fig.call(left_figs[fi], Vector3(fx, fy + 0.44, shelf_z + 0.16), 18.0 - float(fi) * 14.0, 0.52)

func set_chapter(ch: int, _animate: bool = false) -> void:
	current_chapter = ch

func trigger_popup_choreography() -> void:
	pass

func apply_mood(_preset: Dictionary) -> void:
	pass
