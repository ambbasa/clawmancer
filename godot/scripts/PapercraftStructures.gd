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

static func get_prop_tex(file_name: String) -> Texture2D:
	var key := "props/" + file_name
	if _pc_tex_cache.has(key):
		return _pc_tex_cache[key] as Texture2D
	var path := "res://assets/pc_v2/props/%s" % file_name
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	if tex == null:
		tex = PixelHeroArt.get_kraft_cardboard_texture(Color("#c9a574"))
	_pc_tex_cache[key] = tex
	return tex

static func make_soft_contact_shadow(radius: float) -> MeshInstance3D:
	var sh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	sh.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = get_prop_tex("soft_contact_shadow.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh.material_override = mat
	sh.position.y = 0.006
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sh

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

static func build_uv_crate(size: Vector3, tex_name: String, leak: Color) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = make_uv_box_mesh(size)
	mi.material_override = PapercraftBuilder.make_ground_shader_mat(get_pc_tex(tex_name), Vector2.ONE, leak)
	mi.position.y = size.y * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	return root

static func build_trestle_walkway(length: float, height: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var plank_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_timber_bridge.png"), Vector2(4.0, 1.0), leak)
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cargo_crate.png"), Vector2.ONE, leak)
	var orange_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_container_orange.png"), Vector2.ONE, leak)
	var deck_w := 0.72

	var deck := MeshInstance3D.new()
	deck.mesh = make_uv_box_mesh(Vector3(length, 0.09, deck_w))
	deck.material_override = plank_mat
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

static func build_paper_cottage(w: float, d: float, h: float, leak: Color, out_lamps: Array[OmniLight3D]) -> Node3D:
	var root := Node3D.new()
	var wall_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cottage_wall.png"), Vector2(1.0, 1.0), leak)
	var roof_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cottage_roof.png"), Vector2(2.0, 1.0), leak)
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cargo_crate.png"), Vector2.ONE, leak)

	var body := MeshInstance3D.new()
	body.mesh = make_uv_box_mesh(Vector3(w, h, d))
	body.material_override = wall_mat
	body.position.y = h * 0.5
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)

	var roof_h := h * 0.68
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(d + 0.34, roof_h, w + 0.32)
	roof.mesh = pm
	roof.material_override = roof_mat
	roof.position.y = h + roof_h * 0.5 - 0.02
	roof.rotation.y = PI * 0.5
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(roof)

	var chim := MeshInstance3D.new()
	chim.mesh = make_uv_box_mesh(Vector3(0.28, roof_h * 0.85, 0.28))
	chim.material_override = kraft_mat
	chim.position = Vector3(w * 0.26, h + roof_h * 0.55, -d * 0.14)
	chim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(chim)

	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color("#ffc45a")
	win_mat.emission_enabled = true
	win_mat.emission = Color("#ffb347")
	win_mat.emission_energy_multiplier = 0.85
	win_mat.roughness = 0.9
	win_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	for wx: float in [-w * 0.24, w * 0.24]:
		var pane := MeshInstance3D.new()
		pane.mesh = make_uv_box_mesh(Vector3(w * 0.20, h * 0.26, 0.04))
		pane.material_override = win_mat
		pane.position = Vector3(wx, h * 0.52, d * 0.5 + 0.01)
		root.add_child(pane)

	var pl := OmniLight3D.new()
	pl.light_color = Color("#ffc468")
	pl.light_energy = 0.85
	pl.omni_range = 3.4
	pl.omni_attenuation = 1.6
	pl.position = Vector3(0.0, h * 0.45, d * 0.5 + 0.45)
	root.add_child(pl)
	out_lamps.append(pl)

	root.add_child(make_soft_contact_shadow(maxf(w, d) * 0.72))
	return root

static func build_crossed_tree(tex_name: String, height_m: float, leak: Color) -> Node3D:
	var tex := get_prop_tex(tex_name)
	var root := PapercraftBuilder.build_slotted_cross(tex, height_m, leak)
	root.rotation.y = deg_to_rad(24.0)
	root.add_child(make_soft_contact_shadow(height_m * 0.34))
	return root

static func build_paper_cutout_prop(tex_name: String, width_m: float, height_m: float, leak: Color, lean_deg: float = 2.0) -> Node3D:
	var root := Node3D.new()
	var tex := get_prop_tex(tex_name)
	var qm := QuadMesh.new()
	qm.size = Vector2(width_m, height_m)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.material_override = PapercraftBuilder.make_card_shader_mat(tex, leak, Color.WHITE)
	mi.position.y = height_m * 0.5
	mi.rotation.x = deg_to_rad(lean_deg)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	root.add_child(make_soft_contact_shadow(maxf(width_m, height_m) * 0.42))
	return root

static func build_nested_hills(scale_val: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var specs := [
		["hill_sail_back.png", 3.6, 1.95, -0.34],
		["hill_sail_mid.png", 3.1, 1.50, -0.17],
		["hill_sail_front.png", 2.5, 1.05, 0.0],
	]
	for sp in specs:
		var qm := QuadMesh.new()
		qm.size = Vector2(float(sp[1]) * scale_val, float(sp[2]) * scale_val)
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = PapercraftBuilder.make_card_shader_mat(get_prop_tex(str(sp[0])), leak, Color.WHITE)
		mi.position = Vector3(0.0, float(sp[2]) * scale_val * 0.48, float(sp[3]) * scale_val)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mi)
	return root

static func build_paper_lantern_post(height: float, leak: Color, out_lamps: Array[OmniLight3D]) -> Node3D:
	var root := Node3D.new()
	var kraft_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_timber_bridge.png"), Vector2.ONE, leak)
	var post := MeshInstance3D.new()
	post.mesh = make_uv_box_mesh(Vector3(0.09, height, 0.09))
	post.material_override = kraft_mat
	post.position.y = height * 0.5
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(post)

	var arm := MeshInstance3D.new()
	arm.mesh = make_uv_box_mesh(Vector3(0.42, 0.08, 0.08))
	arm.material_override = kraft_mat
	arm.position = Vector3(0.18, height - 0.04, 0.0)
	root.add_child(arm)

	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#ffc45a")
	lmat.emission_enabled = true
	lmat.emission = Color("#ffb347")
	lmat.emission_energy_multiplier = 0.95
	lmat.roughness = 0.92
	lmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var lantern := MeshInstance3D.new()
	lantern.mesh = make_uv_box_mesh(Vector3(0.18, 0.22, 0.18))
	lantern.material_override = lmat
	lantern.position = Vector3(0.32, height - 0.20, 0.0)
	root.add_child(lantern)

	var pl := OmniLight3D.new()
	pl.light_color = Color("#ffc468")
	pl.light_energy = 0.85
	pl.omni_range = 3.2
	pl.omni_attenuation = 1.6
	pl.position = Vector3(0.32, height - 0.25, 0.15)
	root.add_child(pl)
	out_lamps.append(pl)
	root.add_child(make_soft_contact_shadow(0.28))
	return root

static func _add_faceted_tri(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2) -> void:
	var n := (v2 - v0).cross(v1 - v0).normalized()
	if n.length_squared() < 0.0001:
		return
	st.set_normal(n)
	st.set_uv(uv0); st.add_vertex(v0)
	st.set_uv(uv1); st.add_vertex(v1)
	st.set_uv(uv2); st.add_vertex(v2)

static func _add_faceted_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv_rect: Rect2) -> void:
	var u0 := uv_rect.position.x
	var v0 := uv_rect.position.y
	var u1 := uv_rect.end.x
	var v1 := uv_rect.end.y
	_add_faceted_tri(st, p0, p2, p1, Vector2(u0, v1), Vector2(u1, v0), Vector2(u1, v1))
	_add_faceted_tri(st, p0, p3, p2, Vector2(u0, v1), Vector2(u0, v0), Vector2(u1, v0))

static func _build_ring_stack_mesh(rings: Array[Array], sides: int = 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_count := maxi(1, rings.size() - 1)
	var front_segs: Array[int] = []
	var back_segs: Array[int] = []
	var side_segs: Array[int] = []
	for si in range(sides):
		var ang := (float(si) + 0.5) / float(sides) * TAU
		if sin(ang) >= 0.25:
			front_segs.append(si)
		elif sin(ang) <= -0.35:
			back_segs.append(si)
		else:
			side_segs.append(si)
	for ri in range(ring_count):
		var r0: Array = rings[ri]
		var r1: Array = rings[ri + 1]
		var t_bot := float(ri) / float(ring_count)
		var t_top := float(ri + 1) / float(ring_count)
		for si in range(sides):
			var ns := (si + 1) % sides
			var p0: Vector3 = r0[si]
			var p1: Vector3 = r0[ns]
			var p2: Vector3 = r1[ns]
			var p3: Vector3 = r1[si]
			var col := 1
			var bucket := side_segs
			if front_segs.has(si):
				col = 0
				bucket = front_segs
			elif back_segs.has(si):
				col = 2
				bucket = back_segs
			var idx := maxi(0, bucket.find(si))
			var bcount := maxi(1, bucket.size())
			var cell_r := _net_cell_rect(col, 0)
			var u0 := lerpf(cell_r.position.x, cell_r.end.x, float(idx) / float(bcount))
			var u1 := lerpf(cell_r.position.x, cell_r.end.x, float(idx + 1) / float(bcount))
			var v_bot := lerpf(cell_r.end.y, cell_r.position.y, t_bot)
			var v_top := lerpf(cell_r.end.y, cell_r.position.y, t_top)
			_add_faceted_tri(st, p0, p2, p1, Vector2(u0, v_bot), Vector2(u1, v_top), Vector2(u1, v_bot))
			_add_faceted_tri(st, p0, p3, p2, Vector2(u0, v_bot), Vector2(u0, v_top), Vector2(u1, v_top))
	# Bottom & top caps
	var bot: Array = rings[0]
	var top: Array = rings[rings.size() - 1]
	var cb := Vector3.ZERO
	var ct := Vector3.ZERO
	for v: Vector3 in bot: cb += v / float(sides)
	for v: Vector3 in top: ct += v / float(sides)
	var r_bot := _net_cell_rect(2, 1)
	var r_top := _net_cell_rect(1, 1)
	for si in range(sides):
		var ns := (si + 1) % sides
		_add_faceted_tri(st, cb, bot[si], bot[ns], r_bot.get_center(), r_bot.position, r_bot.end)
		_add_faceted_tri(st, ct, top[ns], top[si], r_top.get_center(), r_top.position, r_top.end)
	return st.commit()

static func _ellipse_ring(y: float, rx: float, rz: float, z_off: float = 0.0, sides: int = 8, pinch_front: float = 0.0) -> Array:
	var pts: Array = []
	for i in range(sides):
		var a := (float(i) / float(sides)) * TAU + PI / float(sides)
		var x := cos(a) * rx
		var z := sin(a) * rz + z_off
		if sin(a) > 0.2:
			z += pinch_front * sin(a)
		pts.append(Vector3(x, y, z))
	return pts

static func make_faceted_helm_mesh(radius: float, height: float, style: String) -> ArrayMesh:
	var rings: Array[Array] = []
	match style:
		"hood":
			rings.append(_ellipse_ring(0.0, radius * 0.78, radius * 0.82, 0.0, 8, 0.04))
			rings.append(_ellipse_ring(height * 0.42, radius * 1.06, radius * 1.04, 0.02, 8, 0.08))
			rings.append(_ellipse_ring(height * 0.78, radius * 0.84, radius * 0.92, -0.04, 8, 0.05))
			rings.append(_ellipse_ring(height * 1.15, radius * 0.24, radius * 0.34, -0.16, 8, 0.0))
		"dragon":
			rings.append(_ellipse_ring(0.0, radius * 0.82, radius * 0.86, 0.0, 8, 0.06))
			rings.append(_ellipse_ring(height * 0.44, radius * 1.08, radius * 1.12, 0.06, 8, 0.16))
			rings.append(_ellipse_ring(height * 0.78, radius * 0.90, radius * 0.96, -0.02, 8, 0.08))
			rings.append(_ellipse_ring(height * 1.08, radius * 0.42, radius * 0.48, -0.10, 8, 0.0))
		"skull":
			rings.append(_ellipse_ring(0.0, radius * 0.62, radius * 0.76, 0.02, 8, 0.10))
			rings.append(_ellipse_ring(height * 0.38, radius * 1.02, radius * 0.98, 0.02, 8, 0.08))
			rings.append(_ellipse_ring(height * 0.76, radius * 0.96, radius * 0.94, 0.0, 8, 0.02))
			rings.append(_ellipse_ring(height * 1.02, radius * 0.56, radius * 0.56, 0.0, 8, 0.0))
		"kasa":
			rings.append(_ellipse_ring(0.0, radius * 0.80, radius * 0.80, 0.0, 8, 0.02))
			rings.append(_ellipse_ring(height * 0.52, radius * 0.98, radius * 0.98, 0.0, 8, 0.04))
			rings.append(_ellipse_ring(height * 0.68, radius * 1.85, radius * 1.85, 0.0, 8, 0.0))
			rings.append(_ellipse_ring(height * 1.12, radius * 0.14, radius * 0.14, 0.0, 8, 0.0))
		"turret":
			rings.append(_ellipse_ring(0.0, radius * 0.90, radius * 0.90, 0.0, 8, 0.04))
			rings.append(_ellipse_ring(height * 0.55, radius * 1.02, radius * 1.02, 0.0, 8, 0.04))
			rings.append(_ellipse_ring(height * 1.02, radius * 0.96, radius * 0.96, 0.0, 8, 0.0))
		"jet":
			rings.append(_ellipse_ring(0.0, radius * 0.76, radius * 0.88, 0.02, 8, 0.10))
			rings.append(_ellipse_ring(height * 0.45, radius * 0.98, radius * 1.10, 0.06, 8, 0.14))
			rings.append(_ellipse_ring(height * 0.85, radius * 0.78, radius * 0.92, -0.06, 8, 0.06))
			rings.append(_ellipse_ring(height * 1.06, radius * 0.38, radius * 0.48, -0.14, 8, 0.0))
		"wizard":
			rings.append(_ellipse_ring(0.0, radius * 0.82, radius * 0.82, 0.0, 8, 0.03))
			rings.append(_ellipse_ring(height * 0.58, radius * 0.96, radius * 0.96, 0.0, 8, 0.03))
			rings.append(_ellipse_ring(height * 0.74, radius * 1.56, radius * 1.56, -0.02, 8, 0.0))
			rings.append(_ellipse_ring(height * 1.38, radius * 0.12, radius * 0.12, -0.18, 8, 0.0))
		_: # "knight"
			rings.append(_ellipse_ring(0.0, radius * 0.78, radius * 0.82, 0.0, 8, 0.06))
			rings.append(_ellipse_ring(height * 0.46, radius * 1.04, radius * 1.02, 0.02, 8, 0.10))
			rings.append(_ellipse_ring(height * 0.82, radius * 0.88, radius * 0.90, 0.0, 8, 0.04))
			rings.append(_ellipse_ring(height * 1.05, radius * 0.44, radius * 0.48, -0.02, 8, 0.0))
	return _build_ring_stack_mesh(rings, 8)

static func make_faceted_armor_torso_mesh(w: float, h: float, d: float, flared_skirt: bool = true) -> ArrayMesh:
	var rings: Array[Array] = []
	var sw := 0.62 if flared_skirt else 0.44
	var sd := 0.58 if flared_skirt else 0.44
	rings.append(_ellipse_ring(-h * 0.52, w * sw, d * sd, 0.0, 8, 0.04))
	rings.append(_ellipse_ring(-h * 0.14, w * 0.40, d * 0.38, 0.0, 8, 0.02))
	rings.append(_ellipse_ring(h * 0.24, w * 0.58, d * 0.52, 0.0, 8, 0.06))
	rings.append(_ellipse_ring(h * 0.48, w * 0.46, d * 0.42, 0.0, 8, 0.02))
	return _build_ring_stack_mesh(rings, 8)

static func make_faceted_limb_mesh(r_top: float, r_bot: float, h: float) -> ArrayMesh:
	var rings: Array[Array] = [
		_ellipse_ring(-h * 0.5, r_bot, r_bot * 1.08, 0.0, 6, 0.02),
		_ellipse_ring(0.0, (r_top + r_bot) * 0.52, (r_top + r_bot) * 0.52, 0.0, 6, 0.0),
		_ellipse_ring(h * 0.5, r_top, r_top, 0.0, 6, 0.0),
	]
	return _build_ring_stack_mesh(rings, 6)

static func make_origami_wing_mesh(span: float, height: float, feathers: int = 3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_r := _net_cell_rect(1, 1)
	var u0 := uv_r.position.x
	var v0 := uv_r.position.y
	var u1 := uv_r.end.x
	var v1 := uv_r.end.y
	for fi in range(feathers):
		var t0 := float(fi) / float(feathers)
		var t1 := float(fi + 1) / float(feathers)
		var root := Vector3(0.0, -height * 0.15 * t0, -0.02 * float(fi))
		var tip := Vector3(span * (0.72 + 0.28 * (1.0 - t0)), height * (0.55 - 0.65 * t0), -0.08 - 0.04 * float(fi))
		var mid := Vector3(span * 0.45, height * (0.28 - 0.55 * t1), 0.06)
		var low := Vector3(0.0, -height * 0.35 * t1, -0.02 * float(fi))
		# Front & back folded ridge facets
		_add_faceted_tri(st, root, mid, tip, Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0))
		_add_faceted_tri(st, root, low, mid, Vector2(u0, v1), Vector2(u0, v0), Vector2(u1, v1))
		_add_faceted_tri(st, root, tip, mid, Vector2(u0, v1), Vector2(u1, v0), Vector2(u1, v1))
		_add_faceted_tri(st, root, mid, low, Vector2(u0, v1), Vector2(u1, v1), Vector2(u0, v0))
	return st.commit()

static func make_origami_cape_mesh(w_top: float, w_bot: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_r := _net_cell_rect(2, 0)
	var panels := 3
	for pi in range(panels):
		var f0 := -0.5 + float(pi) / float(panels)
		var f1 := -0.5 + float(pi + 1) / float(panels)
		var z0 := 0.04 if (pi % 2 == 1) else -0.02
		var z1 := -0.02 if (pi % 2 == 1) else 0.04
		var p0 := Vector3(f0 * w_bot, -length, -0.18 + z0)
		var p1 := Vector3(f1 * w_bot, -length, -0.18 + z1)
		var p2 := Vector3(f1 * w_top, 0.0, 0.0)
		var p3 := Vector3(f0 * w_top, 0.0, 0.0)
		_add_faceted_quad(st, p0, p1, p2, p3, uv_r)
		_add_faceted_quad(st, p1, p0, p3, p2, uv_r)
	return st.commit()

static func make_origami_horse_mesh() -> ArrayMesh:
	var rings: Array[Array] = [
		_ellipse_ring(-0.10, 0.17, 0.34, 0.0, 8, 0.06),
		_ellipse_ring(0.02, 0.20, 0.38, 0.0, 8, 0.08),
		_ellipse_ring(0.14, 0.15, 0.32, 0.02, 8, 0.06),
	]
	return _build_ring_stack_mesh(rings, 8)

static func make_origami_tank_mesh() -> ArrayMesh:
	var rings: Array[Array] = [
		_ellipse_ring(-0.12, 0.28, 0.38, 0.0, 8, 0.04),
		_ellipse_ring(0.04, 0.30, 0.40, 0.0, 8, 0.06),
		_ellipse_ring(0.16, 0.20, 0.26, -0.02, 8, 0.02),
	]
	return _build_ring_stack_mesh(rings, 8)

static func _add_faceted_box(st: SurfaceTool, center: Vector3, size: Vector3, uv_r: Rect2) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var p000 := center + Vector3(-hx, -hy, -hz)
	var p100 := center + Vector3(hx, -hy, -hz)
	var p110 := center + Vector3(hx, hy, -hz)
	var p010 := center + Vector3(-hx, hy, -hz)
	var p001 := center + Vector3(-hx, -hy, hz)
	var p101 := center + Vector3(hx, -hy, hz)
	var p111 := center + Vector3(hx, hy, hz)
	var p011 := center + Vector3(-hx, hy, hz)
	_add_faceted_quad(st, p001, p101, p111, p011, uv_r)
	_add_faceted_quad(st, p100, p000, p010, p110, uv_r)
	_add_faceted_quad(st, p000, p001, p011, p010, uv_r)
	_add_faceted_quad(st, p101, p100, p110, p111, uv_r)
	_add_faceted_quad(st, p011, p111, p110, p010, uv_r)
	_add_faceted_quad(st, p000, p100, p101, p001, uv_r)

static func _add_diamond_blade(st: SurfaceTool, base_y: float, tip_y: float, half_w: float, half_t: float, z_curve: float, uv_r: Rect2) -> void:
	var tip := Vector3(0.0, tip_y, z_curve)
	var bl := Vector3(-half_w, base_y, 0.0)
	var br := Vector3(half_w, base_y, 0.0)
	var bf := Vector3(0.0, base_y, half_t)
	var bb := Vector3(0.0, base_y, -half_t)
	var u0 := uv_r.position.x
	var v0 := uv_r.position.y
	var u1 := uv_r.end.x
	var v1 := uv_r.end.y
	var uc := (u0 + u1) * 0.5
	_add_faceted_tri(st, bl, bf, tip, Vector2(u0, v1), Vector2(uc, v1), Vector2(uc, v0))
	_add_faceted_tri(st, bf, br, tip, Vector2(uc, v1), Vector2(u1, v1), Vector2(uc, v0))
	_add_faceted_tri(st, br, bb, tip, Vector2(u1, v1), Vector2(uc, v1), Vector2(uc, v0))
	_add_faceted_tri(st, bb, bl, tip, Vector2(uc, v1), Vector2(u0, v1), Vector2(uc, v0))

static func make_origami_sword_mesh(blade_len: float, blade_w: float, style: String = "standard") -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_blade := _net_cell_rect(0, 0)
	var uv_hilt := _net_cell_rect(0, 1)
	var uv_foil := _net_cell_rect(1, 1)
	_add_faceted_box(st, Vector3(0.0, -0.05, 0.0), Vector3(0.04, 0.14, 0.04), uv_hilt)
	var guard_w := blade_w * 2.1 if style != "katana" else blade_w * 1.4
	_add_faceted_box(st, Vector3(0.0, 0.03, 0.0), Vector3(guard_w, 0.04, 0.06), uv_foil)
	if style == "scythe":
		_add_faceted_box(st, Vector3(0.0, blade_len * 0.45, 0.0), Vector3(0.04, blade_len, 0.04), uv_hilt)
		_add_diamond_blade(st, blade_len * 0.85, blade_len * 1.10, blade_w * 1.4, 0.025, 0.34, uv_blade)
	elif style == "great":
		_add_diamond_blade(st, 0.05, blade_len * 1.18, blade_w * 0.85, 0.036, 0.0, uv_blade)
	elif style == "katana":
		_add_diamond_blade(st, 0.05, blade_len * 1.05, blade_w * 0.45, 0.022, 0.06, uv_blade)
	elif style == "twin":
		_add_diamond_blade(st, 0.04, blade_len * 0.82, blade_w * 0.48, 0.022, 0.03, uv_blade)
	else:
		_add_diamond_blade(st, 0.05, blade_len, blade_w * 0.62, 0.028, 0.0, uv_blade)
	return st.commit()

static func make_origami_shield_mesh(w: float, h: float, style: String = "kite") -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_sh := _net_cell_rect(1, 0)
	var uv_back := _net_cell_rect(2, 1)
	var hw := w * 0.5
	var hh := h * 0.5
	var ridge := 0.045
	var bot_w := hw * 0.72 if style == "tower" else (hw * 0.12 if style == "kite" else hw * 0.45)
	var tl := Vector3(-hw, hh, 0.0)
	var tc := Vector3(0.0, hh * 1.08, ridge)
	var tr := Vector3(hw, hh, 0.0)
	var ml := Vector3(-hw * 0.96, 0.0, 0.01)
	var mc := Vector3(0.0, 0.0, ridge * 1.35)
	var mr := Vector3(hw * 0.96, 0.0, 0.01)
	var bl := Vector3(-bot_w, -hh, 0.0)
	var bc := Vector3(0.0, -hh * 1.06, ridge * 0.6)
	var br := Vector3(bot_w, -hh, 0.0)
	_add_faceted_quad(st, ml, mc, tc, tl, uv_sh)
	_add_faceted_quad(st, mc, mr, tr, tc, uv_sh)
	_add_faceted_quad(st, bl, bc, mc, ml, uv_sh)
	_add_faceted_quad(st, bc, br, mr, mc, uv_sh)
	_add_faceted_quad(st, mc, ml, tl, tc, uv_back)
	_add_faceted_quad(st, mr, mc, tc, tr, uv_back)
	_add_faceted_quad(st, bc, bl, ml, mc, uv_back)
	_add_faceted_quad(st, br, bc, mc, mr, uv_back)
	return st.commit()

static func make_origami_bow_mesh(height: float, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_wood := _net_cell_rect(0, 1)
	var uv_foil := _net_cell_rect(1, 1)
	var uv_str := _net_cell_rect(0, 0)
	var hh := height * 0.5
	_add_faceted_box(st, Vector3(0.0, 0.0, 0.04), Vector3(0.04, height * 0.28, 0.05), uv_foil)
	_add_faceted_box(st, Vector3(0.0, hh * 0.42, -depth * 0.15), Vector3(0.032, height * 0.34, 0.04), uv_wood)
	_add_faceted_box(st, Vector3(0.0, -hh * 0.42, -depth * 0.15), Vector3(0.032, height * 0.34, 0.04), uv_wood)
	_add_faceted_box(st, Vector3(0.0, hh * 0.78, -depth * 0.48), Vector3(0.026, height * 0.24, 0.03), uv_foil)
	_add_faceted_box(st, Vector3(0.0, -hh * 0.78, -depth * 0.48), Vector3(0.026, height * 0.24, 0.03), uv_foil)
	# Bowstring + notched origami arrow
	_add_faceted_box(st, Vector3(0.0, 0.0, -depth * 0.54), Vector3(0.012, height * 0.88, 0.012), uv_str)
	_add_faceted_box(st, Vector3(0.02, 0.0, 0.06), Vector3(0.02, 0.02, height * 0.75), uv_str)
	return st.commit()

static func make_origami_spear_mesh(shaft_len: float, head_len: float, halberd: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_blade := _net_cell_rect(0, 0)
	var uv_shaft := _net_cell_rect(0, 1)
	var uv_foil := _net_cell_rect(1, 1)
	_add_faceted_box(st, Vector3(0.0, shaft_len * 0.32, 0.0), Vector3(0.04, shaft_len, 0.04), uv_shaft)
	_add_faceted_box(st, Vector3(0.0, shaft_len * 0.82, 0.0), Vector3(0.07, 0.06, 0.07), uv_foil)
	_add_diamond_blade(st, shaft_len * 0.84, shaft_len * 0.84 + head_len, 0.065, 0.03, 0.0, uv_blade)
	if halberd:
		_add_faceted_box(st, Vector3(0.08, shaft_len * 0.78, 0.0), Vector3(0.14, 0.16, 0.025), uv_blade)
	return st.commit()

static func make_origami_staff_mesh(shaft_len: float, style: String = "crystal") -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_shaft := _net_cell_rect(0, 1)
	var uv_foil := _net_cell_rect(1, 1)
	var uv_gem := _net_cell_rect(0, 0)
	_add_faceted_box(st, Vector3(0.0, shaft_len * 0.34, 0.0), Vector3(0.045, shaft_len, 0.045), uv_shaft)
	var top_y := shaft_len * 0.86
	_add_faceted_box(st, Vector3(0.0, top_y, 0.0), Vector3(0.12, 0.05, 0.12), uv_foil)
	if style == "sun":
		_add_diamond_blade(st, top_y + 0.02, top_y + 0.22, 0.09, 0.06, 0.0, uv_foil)
		_add_faceted_box(st, Vector3(0.0, top_y + 0.09, 0.0), Vector3(0.22, 0.04, 0.04), uv_foil)
	elif style == "skull":
		_add_faceted_box(st, Vector3(0.0, top_y + 0.09, 0.0), Vector3(0.13, 0.14, 0.13), uv_gem)
		_add_diamond_blade(st, top_y + 0.08, top_y + 0.22, 0.04, 0.03, 0.0, uv_foil)
	else:
		_add_diamond_blade(st, top_y + 0.02, top_y + 0.20, 0.08, 0.08, 0.0, uv_gem)
	return st.commit()

static func make_origami_crown_mesh(radius: float, height: float, points: int = 5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_r := _net_cell_rect(1, 1)
	for pi in range(points):
		var a0 := float(pi) / float(points) * TAU
		var a1 := float(pi + 1) / float(points) * TAU
		var am := (a0 + a1) * 0.5
		var b0 := Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var b1 := Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		var tip := Vector3(cos(am) * radius * 1.12, height, sin(am) * radius * 1.12)
		_add_faceted_tri(st, b0, tip, b1, uv_r.position, Vector2(uv_r.get_center().x, uv_r.position.y), uv_r.end)
		_add_faceted_tri(st, b1, tip, b0, uv_r.end, Vector2(uv_r.get_center().x, uv_r.position.y), uv_r.position)
	return st.commit()

static func make_origami_halo_mesh(radius: float, spikes: int = 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_r := _net_cell_rect(1, 1)
	for si in range(spikes):
		var a0 := float(si) / float(spikes) * TAU
		var a1 := float(si + 0.5) / float(spikes) * TAU
		var am := (a0 + a1) * 0.5
		var p0 := Vector3(cos(a0) * radius * 0.68, sin(a0) * radius * 0.68, 0.0)
		var p1 := Vector3(cos(a1) * radius * 0.68, sin(a1) * radius * 0.68, 0.0)
		var tip := Vector3(cos(am) * radius * 1.18, sin(am) * radius * 1.18, 0.02)
		_add_faceted_tri(st, p0, p1, tip, uv_r.position, uv_r.end, Vector2(uv_r.get_center().x, uv_r.position.y))
		_add_faceted_tri(st, p1, p0, tip, uv_r.end, uv_r.position, Vector2(uv_r.get_center().x, uv_r.position.y))
	return st.commit()

static func make_origami_pauldron_mesh(w: float, h: float, d: float) -> ArrayMesh:
	var rings: Array[Array] = [
		_ellipse_ring(-h * 0.45, w * 0.65, d * 0.58, 0.0, 6, 0.03),
		_ellipse_ring(0.0, w * 0.58, d * 0.52, 0.0, 6, 0.02),
		_ellipse_ring(h * 0.48, w * 0.28, d * 0.30, 0.0, 6, 0.0),
	]
	return _build_ring_stack_mesh(rings, 6)
