class_name PapercraftStructures
extends RefCounted

static var _pc_tex_cache: Dictionary = {}

static func get_pc_tex(file_name: String) -> Texture2D:
	if _pc_tex_cache.has(file_name):
		return _pc_tex_cache[file_name] as Texture2D
	var path := "res://assets/pc_v2/%s" % file_name
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	if tex == null:
		tex = PixelHeroArt.get_kraft_cardboard_texture(Color("#b98d5e"))
	_pc_tex_cache[file_name] = tex
	return tex

static func get_net_tex(file_name: String) -> Texture2D:
	var key := "nets/" + file_name
	if _pc_tex_cache.has(key):
		return _pc_tex_cache[key] as Texture2D
	var path := "res://assets/pc_v2/nets/%s" % file_name
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	if tex == null:
		tex = PixelHeroArt.get_kraft_cardboard_texture(Color("#d8cdb8"))
	_pc_tex_cache[key] = tex
	return tex

static func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3) -> void:
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p1)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p3)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)

static func _add_quad_uv(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, uv_rect: Rect2) -> void:
	var u0 := uv_rect.position.x
	var v0 := uv_rect.position.y
	var u1 := uv_rect.end.x
	var v1 := uv_rect.end.y
	st.set_normal(n)
	st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
	st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
	st.set_uv(Vector2(u1, v1)); st.add_vertex(p1)
	st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
	st.set_uv(Vector2(u0, v0)); st.add_vertex(p3)
	st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)

static func _net_cell_rect(col: int, row: int) -> Rect2:
	var cw := 1.0 / 3.0
	var ch := 0.5
	var pad := 0.006
	return Rect2(float(col) * cw + pad, float(row) * ch + pad, cw - pad * 2.0, ch - pad * 2.0)

static func make_net_box_mesh(size: Vector3) -> ArrayMesh:
	return make_tapered_net_box_mesh(Vector2(size.x, size.z), Vector2(size.x, size.z), size.y)

static func make_tapered_net_box_mesh(bot_size: Vector2, top_size: Vector2, height: float) -> ArrayMesh:
	var bhx := bot_size.x * 0.5
	var bhz := bot_size.y * 0.5
	var thx := top_size.x * 0.5
	var thz := top_size.y * 0.5
	var hy := height * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (0,0) +Z Front, (1,0) +X Right, (2,0) -Z Back, (0,1) -X Left, (1,1) +Y Top, (2,1) -Y Bottom
	_add_quad_uv(st, Vector3(-bhx, -hy, bhz), Vector3(bhx, -hy, bhz), Vector3(thx, hy, thz), Vector3(-thx, hy, thz), Vector3(0, 0, 1), _net_cell_rect(0, 0))
	_add_quad_uv(st, Vector3(bhx, -hy, bhz), Vector3(bhx, -hy, -bhz), Vector3(thx, hy, -thz), Vector3(thx, hy, thz), Vector3(1, 0, 0), _net_cell_rect(1, 0))
	_add_quad_uv(st, Vector3(bhx, -hy, -bhz), Vector3(-bhx, -hy, -bhz), Vector3(-thx, hy, -thz), Vector3(thx, hy, -thz), Vector3(0, 0, -1), _net_cell_rect(2, 0))
	_add_quad_uv(st, Vector3(-bhx, -hy, -bhz), Vector3(-bhx, -hy, bhz), Vector3(-thx, hy, thz), Vector3(-thx, hy, -thz), Vector3(-1, 0, 0), _net_cell_rect(0, 1))
	_add_quad_uv(st, Vector3(-thx, hy, thz), Vector3(thx, hy, thz), Vector3(thx, hy, -thz), Vector3(-thx, hy, -thz), Vector3(0, 1, 0), _net_cell_rect(1, 1))
	_add_quad_uv(st, Vector3(-bhx, -hy, -bhz), Vector3(bhx, -hy, -bhz), Vector3(bhx, -hy, bhz), Vector3(-bhx, -hy, bhz), Vector3(0, -1, 0), _net_cell_rect(2, 1))
	return st.commit()

static func make_folded_wedge_mesh(size: Vector3) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var a := Vector3(-hx, -hy, -hz)
	var b := Vector3(hx, -hy, -hz)
	var c := Vector3(0.0, hy, -hz)
	var t := Vector3(0.0, -hy * 0.15, hz)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := [
		[b, c, a, Vector2(0.0, 1.0), Vector2(0.5, 0.0), Vector2(1.0, 1.0)],
		[a, b, t, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.5, 0.0)],
		[b, t, c, Vector2(0.0, 1.0), Vector2(1.0, 0.5), Vector2(0.0, 0.0)],
		[c, t, a, Vector2(1.0, 0.0), Vector2(0.0, 0.5), Vector2(1.0, 1.0)],
	]
	for tri in tris:
		var v0: Vector3 = tri[0]
		var v1: Vector3 = tri[1]
		var v2: Vector3 = tri[2]
		var n := (v2 - v0).cross(v1 - v0).normalized()
		st.set_normal(n)
		st.set_uv(tri[3]); st.add_vertex(v0)
		st.set_uv(tri[4]); st.add_vertex(v1)
		st.set_uv(tri[5]); st.add_vertex(v2)
	return st.commit()

static func make_uv_box_mesh(size: Vector3) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# +Z Front, -Z Back, +X Right, -X Left, +Y Top, -Y Bottom (each face 0..1 UV!)
	_add_quad(st, Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(0, 0, 1))
	_add_quad(st, Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(0, 0, -1))
	_add_quad(st, Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(1, 0, 0))
	_add_quad(st, Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-1, 0, 0))
	_add_quad(st, Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(0, 1, 0))
	_add_quad(st, Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3(0, -1, 0))
	return st.commit()

static func make_octagonal_prism_mesh(radius: float, length: float, sides: int = 8, horizontal: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hl := length * 0.5
	for i in range(sides):
		var a0 := (float(i) / float(sides)) * TAU + PI / float(sides)
		var a1 := (float(i + 1) / float(sides)) * TAU + PI / float(sides)
		var ca0 := cos(a0) * radius
		var sa0 := sin(a0) * radius
		var ca1 := cos(a1) * radius
		var sa1 := sin(a1) * radius
		var am := (a0 + a1) * 0.5
		if horizontal:
			var p0 := Vector3(-hl, sa0, ca0)
			var p1 := Vector3(hl, sa0, ca0)
			var p2 := Vector3(hl, sa1, ca1)
			var p3 := Vector3(-hl, sa1, ca1)
			_add_quad(st, p0, p1, p2, p3, Vector3(0.0, sin(am), cos(am)))
		else:
			var p0 := Vector3(ca0, 0.0, sa0)
			var p1 := Vector3(ca1, 0.0, sa1)
			var p2 := Vector3(ca1, length, sa1)
			var p3 := Vector3(ca0, length, sa0)
			_add_quad(st, p1, p0, p3, p2, Vector3(cos(am), 0.0, sin(am)))
	return st.commit()

static func build_uv_crate(size: Vector3, tex_name: String, leak: Color) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = make_uv_box_mesh(size)
	mi.material_override = PapercraftBuilder.make_ground_shader_mat(get_pc_tex(tex_name), Vector2.ONE, leak)
	mi.position.y = size.y * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	return root

static func build_octagonal_hab(length: float, radius: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var wall_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_hab_wall.png"), Vector2.ONE, leak)
	var teal_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_teal.png"), Vector2.ONE, leak)
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cargo_crate.png"), Vector2.ONE, leak)
	var orange_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_orange.png"), Vector2.ONE, leak)

	var barrel := MeshInstance3D.new()
	barrel.mesh = make_octagonal_prism_mesh(radius, length, 8, true)
	barrel.material_override = wall_mat
	barrel.position.y = radius * 0.92
	barrel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(barrel)

	# End-cap octagons
	for side: float in [-1.0, 1.0]:
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = radius * 0.96
		cm.bottom_radius = radius * 0.96
		cm.height = 0.08
		cm.radial_segments = 8
		cap.mesh = cm
		cap.material_override = teal_mat
		cap.rotation = Vector3(0.0, 0.0, PI * 0.5)
		cap.position = Vector3(side * length * 0.5, radius * 0.92, 0.0)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(cap)

	# Hooded front airlock door + boarding ramp
	var hood := MeshInstance3D.new()
	hood.mesh = make_uv_box_mesh(Vector3(0.85, 0.95, 0.45))
	hood.material_override = teal_mat
	hood.position = Vector3(0.0, 0.48, radius * 0.92)
	hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(hood)

	var ramp := MeshInstance3D.new()
	ramp.mesh = make_uv_box_mesh(Vector3(0.68, 0.06, 0.65))
	ramp.material_override = kraft_mat
	ramp.position = Vector3(0.0, 0.14, radius * 0.92 + 0.45)
	ramp.rotation.x = 0.42
	ramp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(ramp)

	# Roof solar-fin mast
	var mast := MeshInstance3D.new()
	mast.mesh = make_uv_box_mesh(Vector3(0.14, 0.55, 0.14))
	mast.material_override = kraft_mat
	mast.position = Vector3(-length * 0.18, radius * 1.85 + 0.18, 0.0)
	root.add_child(mast)
	var fin := MeshInstance3D.new()
	fin.mesh = make_uv_box_mesh(Vector3(0.95, 0.36, 0.04))
	fin.material_override = orange_mat
	fin.position = Vector3(-length * 0.18, radius * 1.85 + 0.42, 0.0)
	fin.rotation.z = 0.25
	fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(fin)
	return root

static func build_paper_silo(radius: float, height: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var wall_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_hab_wall.png"), Vector2.ONE, leak)
	var orange_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_orange.png"), Vector2.ONE, leak)
	var teal_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_teal.png"), Vector2.ONE, leak)

	var body := MeshInstance3D.new()
	body.mesh = make_octagonal_prism_mesh(radius, height, 10, false)
	body.material_override = wall_mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)

	var band := MeshInstance3D.new()
	band.mesh = make_octagonal_prism_mesh(radius * 1.03, height * 0.20, 10, false)
	band.material_override = orange_mat
	band.position.y = height * 0.52
	root.add_child(band)

	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = radius * 1.06
	cm.height = radius * 0.85
	cm.radial_segments = 10
	cone.mesh = cm
	cone.material_override = teal_mat
	cone.position.y = height + cm.height * 0.5
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(cone)
	return root

static func build_trestle_walkway(length: float, height: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cargo_crate.png"), Vector2.ONE, leak)
	var orange_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_orange.png"), Vector2.ONE, leak)
	var deck_w := 0.72

	var deck := MeshInstance3D.new()
	deck.mesh = make_uv_box_mesh(Vector3(length, 0.09, deck_w))
	deck.material_override = kraft_mat
	deck.position.y = height
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(deck)

	for side: float in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		rail.mesh = make_uv_box_mesh(Vector3(length, 0.14, 0.04))
		rail.material_override = orange_mat
		rail.position = Vector3(0.0, height + 0.16, side * (deck_w * 0.5 - 0.02))
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(rail)

	var bays := maxi(2, int(round(length / 1.8)))
	for bi in range(bays + 1):
		var bx := -length * 0.45 + (float(bi) / float(bays)) * (length * 0.90)
		for side: float in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			leg.mesh = make_uv_box_mesh(Vector3(0.10, height + 0.18, 0.10))
			leg.material_override = kraft_mat
			leg.position = Vector3(bx, (height + 0.18) * 0.5, side * (deck_w * 0.44))
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(leg)
		var brace := MeshInstance3D.new()
		brace.mesh = make_uv_box_mesh(Vector3(0.06, 0.06, deck_w * 0.92))
		brace.material_override = kraft_mat
		brace.position = Vector3(bx, height * 0.55, 0.0)
		brace.rotation.x = 0.58 if (bi % 2 == 0) else -0.58
		root.add_child(brace)
	return root

static func build_gantry_crane(span_w: float, height: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cargo_crate.png"), Vector2.ONE, leak)
	var orange_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_orange.png"), Vector2.ONE, leak)
	var tw := 0.28
	for side: float in [-1.0, 1.0]:
		var pz: float = side * span_w * 0.5
		for ox: float in [-tw * 0.5, tw * 0.5]:
			for oz: float in [-tw * 0.5, tw * 0.5]:
				var post := MeshInstance3D.new()
				post.mesh = make_uv_box_mesh(Vector3(0.055, height, 0.055))
				post.material_override = kraft_mat
				post.position = Vector3(ox, height * 0.5, pz + oz)
				post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				root.add_child(post)
		var bays := maxi(2, int(round(height / 0.58)))
		var bay_h := height / float(bays)
		for bi in range(bays):
			var by := bay_h * (float(bi) + 0.5)
			for d_dir: float in [-1.0, 1.0]:
				var diag := MeshInstance3D.new()
				diag.mesh = make_uv_box_mesh(Vector3(0.035, 0.035, sqrt(tw * tw + bay_h * bay_h)))
				diag.material_override = kraft_mat
				diag.position = Vector3(0.0, by, pz)
				diag.rotation.x = d_dir * atan2(bay_h, tw)
				root.add_child(diag)

	var beam := MeshInstance3D.new()
	beam.mesh = make_uv_box_mesh(Vector3(0.32, 0.24, span_w + 0.50))
	beam.material_override = orange_mat
	beam.position = Vector3(0.0, height + 0.12, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(beam)

	var lantern := MeshInstance3D.new()
	lantern.mesh = make_uv_box_mesh(Vector3(0.14, 0.15, 0.14))
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#ffcf6e")
	lmat.emission_enabled = true
	lmat.emission = Color("#ff9f2e")
	lmat.emission_energy_multiplier = 1.45
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lantern.material_override = lmat
	lantern.position = Vector3(0.0, height - 0.16, 0.0)
	root.add_child(lantern)
	return root

static func build_paper_rover(leak: Color) -> Node3D:
	var root := Node3D.new()
	var wall_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_hab_wall.png"), Vector2.ONE, leak)
	var teal_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_teal.png"), Vector2.ONE, leak)
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cargo_crate.png"), Vector2.ONE, leak)

	var body := MeshInstance3D.new()
	body.mesh = make_uv_box_mesh(Vector3(0.76, 0.34, 0.52))
	body.material_override = wall_mat
	body.position.y = 0.28
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)

	var cap := MeshInstance3D.new()
	cap.mesh = make_uv_box_mesh(Vector3(0.46, 0.18, 0.44))
	cap.material_override = teal_mat
	cap.position = Vector3(-0.08, 0.52, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(cap)

	for wx: float in [-0.24, 0.24]:
		for wz: float in [-0.28, 0.28]:
			var wh := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.13
			cm.bottom_radius = 0.13
			cm.height = 0.06
			cm.radial_segments = 12
			wh.mesh = cm
			wh.material_override = kraft_mat
			wh.rotation.x = PI * 0.5
			wh.position = Vector3(wx, 0.13, wz)
			wh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(wh)
	return root

static func build_streetlamp(height: float, leak: Color, out_lamps: Array[OmniLight3D]) -> Node3D:
	var root := Node3D.new()
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cargo_crate.png"), Vector2.ONE, leak)
	var post := MeshInstance3D.new()
	post.mesh = make_uv_box_mesh(Vector3(0.08, height, 0.08))
	post.material_override = kraft_mat
	post.position.y = height * 0.5
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(post)

	var arm := MeshInstance3D.new()
	arm.mesh = make_uv_box_mesh(Vector3(0.42, 0.07, 0.08))
	arm.material_override = kraft_mat
	arm.position = Vector3(0.18, height, 0.0)
	root.add_child(arm)

	var hood := MeshInstance3D.new()
	hood.mesh = make_uv_box_mesh(Vector3(0.20, 0.09, 0.16))
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#ffcf6e")
	lmat.emission_enabled = true
	lmat.emission = Color("#ff9e2c")
	lmat.emission_energy_multiplier = 1.85
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hood.material_override = lmat
	hood.position = Vector3(0.32, height - 0.06, 0.0)
	root.add_child(hood)

	var pl := OmniLight3D.new()
	pl.light_color = Color("#ffbd66")
	pl.light_energy = 1.25
	pl.omni_range = 5.2
	pl.omni_attenuation = 1.55
	pl.position = Vector3(0.32, height - 0.15, 0.15)
	root.add_child(pl)
	out_lamps.append(pl)
	return root

static func build_slotted_foliage(tex: Texture2D, height_m: float, leak: Color) -> Node3D:
	var root := PapercraftBuilder.build_slotted_cross(tex, height_m, leak)
	var tab_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#e8dec8")), Vector2.ONE, leak)
	for side: float in [-1.0, 1.0]:
		var tab := MeshInstance3D.new()
		tab.mesh = make_uv_box_mesh(Vector3(0.16, 0.02, 0.12))
		tab.material_override = tab_mat
		tab.position = Vector3(side * 0.10, 0.012, 0.06)
		root.add_child(tab)
	return root
