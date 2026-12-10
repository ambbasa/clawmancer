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

static func _paper_mat(col: Color, leak: Color) -> ShaderMaterial:
	return PapercraftBuilder.make_glb_shader_mat(PixelHeroArt.get_washi_paper_texture(col), leak, Color.WHITE)

static func _make_faceted_poly_mesh(rx: float, ry: float, rz: float, segs: int = 7, rings: int = 4, seed_val: int = 1) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Array] = []
	for ri in range(rings + 1):
		var v_frac := float(ri) / float(rings)
		var phi := v_frac * PI
		var ring_pts: Array[Vector3] = []
		for si in range(segs):
			var u_frac := float(si) / float(segs)
			var theta := u_frac * TAU
			var h := sin(float(ri * 31 + si * 17 + seed_val * 13) * 1.37) * 0.13
			var r_scale := 1.0 + (0.0 if (ri == 0 or ri == rings) else h)
			var x := sin(phi) * cos(theta) * rx * r_scale
			var y := -cos(phi) * ry * r_scale
			var z := sin(phi) * sin(theta) * rz * r_scale
			ring_pts.append(Vector3(x, y, z))
		pts.append(ring_pts)
	for ri in range(rings):
		for si in range(segs):
			var ns := (si + 1) % segs
			var p0: Vector3 = pts[ri][si]
			var p1: Vector3 = pts[ri][ns]
			var p2: Vector3 = pts[ri + 1][ns]
			var p3: Vector3 = pts[ri + 1][si]
			if ri > 0:
				_add_faceted_tri(st, p0, p2, p1, Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0))
			if ri < rings - 1:
				_add_faceted_tri(st, p0, p3, p2, Vector2(0.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0))
	return st.commit()

static func _make_faceted_cone_mesh(r_bot: float, r_top: float, h: float, segs: int = 7, flare: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bot: Array[Vector3] = []
	var top: Array[Vector3] = []
	for si in range(segs):
		var a := float(si) / float(segs) * TAU
		var rb := r_bot * (1.0 + flare * (1.0 if si % 2 == 0 else -0.45))
		bot.append(Vector3(cos(a) * rb, 0.0, sin(a) * rb))
		top.append(Vector3(cos(a) * r_top, h, sin(a) * r_top))
	for si in range(segs):
		var ns := (si + 1) % segs
		if r_top > 0.004:
			_add_faceted_tri(st, bot[si], top[ns], bot[ns], Vector2(0, 1), Vector2(1, 0), Vector2(1, 1))
			_add_faceted_tri(st, bot[si], top[si], top[ns], Vector2(0, 1), Vector2(0, 0), Vector2(1, 0))
		else:
			_add_faceted_tri(st, bot[si], Vector3(0.0, h, 0.0), bot[ns], Vector2(0, 1), Vector2(0.5, 0), Vector2(1, 1))
		_add_faceted_tri(st, Vector3.ZERO, bot[ns], bot[si], Vector2(0.5, 0.5), Vector2(1, 1), Vector2(0, 1))
		if r_top > 0.004:
			_add_faceted_tri(st, Vector3(0.0, h, 0.0), top[si], top[ns], Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0))
	return st.commit()

static func make_layered_terrace_mesh(rx: float, rz: float, h: float, segs: int = 12, wobble: float = 0.14, seed_val: int = 1) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bot: Array[Vector3] = []
	var top: Array[Vector3] = []
	for si in range(segs):
		var a := float(si) / float(segs) * TAU
		var w := 1.0 + wobble * sin(a * 3.0 + float(seed_val) * 1.7) + wobble * 0.5 * cos(a * 5.0 - float(seed_val) * 0.9)
		var x := cos(a) * rx * w
		var z := sin(a) * rz * w
		bot.append(Vector3(x * 1.04, 0.0, z * 1.04))
		top.append(Vector3(x, h, z))
	var tc := Vector3(0.0, h, 0.0)
	for si in range(segs):
		var ns := (si + 1) % segs
		_add_faceted_tri(st, bot[si], top[ns], bot[ns], Vector2(0, 1), Vector2(1, 0), Vector2(1, 1))
		_add_faceted_tri(st, bot[si], top[si], top[ns], Vector2(0, 1), Vector2(0, 0), Vector2(1, 0))
		_add_faceted_tri(st, tc, top[si], top[ns], Vector2(0.5, 0.5), Vector2(0.5 + top[si].x / (rx * 2.5), 0.5 + top[si].z / (rz * 2.5)), Vector2(0.5 + top[ns].x / (rx * 2.5), 0.5 + top[ns].z / (rz * 2.5)))
	return st.commit()

static func build_uv_crate(size: Vector3, tex_name: String, leak: Color) -> Node3D:
	var root := Node3D.new()
	var body_col := Color("#c69d6c")
	if tex_name.find("orange") != -1:
		body_col = Color("#c8724e")
	elif tex_name.find("teal") != -1:
		body_col = Color("#6a9690")
	var body_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex(tex_name), Vector2.ONE, leak, Color(0.94, 0.92, 0.88, 1.0))
	var trim_mat := _paper_mat(body_col.darkened(0.22), leak)

	var mi := MeshInstance3D.new()
	mi.mesh = make_uv_box_mesh(size * Vector3(0.94, 0.94, 0.94))
	mi.material_override = body_mat
	mi.position.y = size.y * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)

	# 3D cardstock corner posts & top/bottom rim slats
	var post_t := minf(size.x, size.z) * 0.11
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = make_uv_box_mesh(Vector3(post_t, size.y, post_t))
			post.material_override = trim_mat
			post.position = Vector3(sx * (size.x * 0.5 - post_t * 0.45), size.y * 0.5, sz * (size.z * 0.5 - post_t * 0.45))
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(post)
	for sy: float in [post_t * 0.45, size.y - post_t * 0.45]:
		var rim_x := MeshInstance3D.new()
		rim_x.mesh = make_uv_box_mesh(Vector3(size.x, post_t * 0.85, size.z))
		rim_x.material_override = trim_mat
		rim_x.position = Vector3(0.0, sy, 0.0)
		root.add_child(rim_x)

	root.add_child(make_soft_contact_shadow(maxf(size.x, size.z) * 0.68))
	return root

static func build_trestle_walkway(length: float, height: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var plank_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_timber_bridge.png"), Vector2(4.0, 1.0), leak)
	var kraft_mat := _paper_mat(Color("#a8825a"), leak)
	var rail_mat := _paper_mat(Color("#c4704c"), leak)
	var deck_w := 0.82

	# Individual stepped cardstock planks
	var plank_count := maxi(6, int(round(length / 0.36)))
	var plank_len := length / float(plank_count)
	for pi in range(plank_count):
		var pl := MeshInstance3D.new()
		pl.mesh = make_uv_box_mesh(Vector3(plank_len * 0.88, 0.065, deck_w))
		pl.material_override = plank_mat
		pl.position = Vector3(-length * 0.5 + (float(pi) + 0.5) * plank_len, height, 0.0)
		pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(pl)

	# Side stringers & handrails
	for side: float in [-1.0, 1.0]:
		var stringer := MeshInstance3D.new()
		stringer.mesh = make_uv_box_mesh(Vector3(length, 0.09, 0.06))
		stringer.material_override = kraft_mat
		stringer.position = Vector3(0.0, height - 0.06, side * (deck_w * 0.45))
		root.add_child(stringer)

		var rail := MeshInstance3D.new()
		rail.mesh = make_uv_box_mesh(Vector3(length, 0.07, 0.05))
		rail.material_override = rail_mat
		rail.position = Vector3(0.0, height + 0.28, side * (deck_w * 0.46))
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(rail)

	var bays := maxi(3, int(round(length / 1.45)))
	for bi in range(bays + 1):
		var bx := -length * 0.46 + (float(bi) / float(bays)) * (length * 0.92)
		for side: float in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			leg.mesh = make_uv_box_mesh(Vector3(0.09, height + 0.34, 0.09))
			leg.material_override = kraft_mat
			leg.position = Vector3(bx, (height + 0.34) * 0.5, side * (deck_w * 0.44))
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(leg)
		var brace := MeshInstance3D.new()
		brace.mesh = make_uv_box_mesh(Vector3(0.05, 0.05, deck_w * 0.90))
		brace.material_override = kraft_mat
		brace.position = Vector3(bx, height * 0.50, 0.0)
		brace.rotation.x = 0.52 if (bi % 2 == 0) else -0.52
		root.add_child(brace)
	return root

static func build_gantry_crane(span_w: float, height: float, leak: Color) -> Node3D:
	var root := Node3D.new()
	var kraft_mat := _paper_mat(Color("#b58f64"), leak)
	var orange_mat := _paper_mat(Color("#c46f4a"), leak)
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
	lmat.emission_energy_multiplier = 1.2
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lantern.material_override = lmat
	lantern.position = Vector3(0.0, height - 0.16, 0.0)
	root.add_child(lantern)
	return root

static func build_paper_cottage(w: float, d: float, h: float, leak: Color, out_lamps: Array[OmniLight3D]) -> Node3D:
	var root := Node3D.new()
	var wall_mat := _paper_mat(Color("#e8dec8"), leak)
	var stone_mat := _paper_mat(Color("#9e9484"), leak)
	var timber_mat := _paper_mat(Color("#7c583c"), leak)
	var roof_mat := PapercraftBuilder.make_ground_shader_mat(get_pc_tex("card_cottage_roof.png"), Vector2(2.0, 1.0), leak)
	var ridge_mat := _paper_mat(Color("#9c4e36"), leak)
	var door_mat := _paper_mat(Color("#8c5e3c"), leak)
	var chim_mat := _paper_mat(Color("#b88d68"), leak)

	# 1. Layered stone/cardstock plinth foundation
	var plinth := MeshInstance3D.new()
	plinth.mesh = make_uv_box_mesh(Vector3(w + 0.14, 0.14, d + 0.14))
	plinth.material_override = stone_mat
	plinth.position.y = 0.07
	plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(plinth)

	# 2. Warm cream cotton-paper main body
	var body := MeshInstance3D.new()
	body.mesh = make_uv_box_mesh(Vector3(w, h, d))
	body.material_override = wall_mat
	body.position.y = 0.12 + h * 0.5
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)

	# 3. 3D protruding timber-frame corner posts & horizontal beams
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = make_uv_box_mesh(Vector3(0.09, h + 0.02, 0.09))
			post.material_override = timber_mat
			post.position = Vector3(sx * (w * 0.5), 0.12 + h * 0.5, sz * (d * 0.5))
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(post)
	for by: float in [0.14, 0.12 + h * 0.96]:
		var beam_f := MeshInstance3D.new()
		beam_f.mesh = make_uv_box_mesh(Vector3(w + 0.08, 0.075, d + 0.08))
		beam_f.material_override = timber_mat
		beam_f.position.y = by
		root.add_child(beam_f)

	# 4. Folded 3D Gable Roof (triangle gable ends + overhanging sloped paper roof slabs + ridge cap)
	var roof_h := h * 0.66
	var gable := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(d, roof_h, w - 0.02)
	gable.mesh = pm
	gable.material_override = wall_mat
	gable.position.y = 0.12 + h + roof_h * 0.5
	gable.rotation.y = PI * 0.5
	gable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(gable)

	var slope_len := sqrt((d * 0.5) * (d * 0.5) + roof_h * roof_h) + 0.28
	var slope_ang := atan2(roof_h, d * 0.5)
	for side: float in [-1.0, 1.0]:
		var slab := MeshInstance3D.new()
		slab.mesh = make_uv_box_mesh(Vector3(w + 0.34, 0.075, slope_len))
		slab.material_override = roof_mat
		slab.position = Vector3(0.0, 0.12 + h + roof_h * 0.50 - 0.02, side * (d * 0.25 + 0.05))
		slab.rotation.x = side * slope_ang
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(slab)

	var ridge := MeshInstance3D.new()
	ridge.mesh = make_uv_box_mesh(Vector3(w + 0.38, 0.09, 0.12))
	ridge.material_override = ridge_mat
	ridge.position = Vector3(0.0, 0.12 + h + roof_h + 0.02, 0.0)
	ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(ridge)

	# 5. Folded Chimney with top lip
	var chim := MeshInstance3D.new()
	chim.mesh = make_uv_box_mesh(Vector3(0.26, roof_h * 0.95, 0.26))
	chim.material_override = chim_mat
	chim.position = Vector3(w * 0.26, 0.12 + h + roof_h * 0.58, -d * 0.16)
	chim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(chim)
	var chim_cap := MeshInstance3D.new()
	chim_cap.mesh = make_uv_box_mesh(Vector3(0.32, 0.06, 0.32))
	chim_cap.material_override = ridge_mat
	chim_cap.position = Vector3(w * 0.26, 0.12 + h + roof_h * 1.06, -d * 0.16)
	root.add_child(chim_cap)

	# 6. Recessed 3D Wooden Door + Awning in Center
	var door_frame := MeshInstance3D.new()
	door_frame.mesh = make_uv_box_mesh(Vector3(w * 0.24, h * 0.56, 0.06))
	door_frame.material_override = timber_mat
	door_frame.position = Vector3(0.0, 0.12 + h * 0.28, d * 0.5 + 0.015)
	root.add_child(door_frame)
	var door_leaf := MeshInstance3D.new()
	door_leaf.mesh = make_uv_box_mesh(Vector3(w * 0.18, h * 0.50, 0.07))
	door_leaf.material_override = door_mat
	door_leaf.position = Vector3(0.0, 0.12 + h * 0.26, d * 0.5 + 0.022)
	root.add_child(door_leaf)
	var awning := MeshInstance3D.new()
	awning.mesh = make_uv_box_mesh(Vector3(w * 0.32, 0.045, 0.24))
	awning.material_override = ridge_mat
	awning.position = Vector3(0.0, 0.12 + h * 0.60, d * 0.5 + 0.10)
	awning.rotation.x = 0.28
	awning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(awning)

	# 7. Warm Framed 3D Windows with Mullion Crossbars
	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color("#f5c26b")
	win_mat.emission_enabled = true
	win_mat.emission = Color("#f0a642")
	win_mat.emission_energy_multiplier = 0.65
	win_mat.roughness = 0.92
	win_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	for wx: float in [-w * 0.30, w * 0.30]:
		var wy := 0.12 + h * 0.54
		var wf := MeshInstance3D.new()
		wf.mesh = make_uv_box_mesh(Vector3(w * 0.22, h * 0.28, 0.05))
		wf.material_override = timber_mat
		wf.position = Vector3(wx, wy, d * 0.5 + 0.015)
		root.add_child(wf)
		var pane := MeshInstance3D.new()
		pane.mesh = make_uv_box_mesh(Vector3(w * 0.16, h * 0.22, 0.06))
		pane.material_override = win_mat
		pane.position = Vector3(wx, wy, d * 0.5 + 0.022)
		root.add_child(pane)
		var m_v := MeshInstance3D.new()
		m_v.mesh = make_uv_box_mesh(Vector3(0.025, h * 0.24, 0.07))
		m_v.material_override = timber_mat
		m_v.position = Vector3(wx, wy, d * 0.5 + 0.026)
		root.add_child(m_v)
		var m_h := MeshInstance3D.new()
		m_h.mesh = make_uv_box_mesh(Vector3(w * 0.18, 0.025, 0.07))
		m_h.material_override = timber_mat
		m_h.position = Vector3(wx, wy, d * 0.5 + 0.026)
		root.add_child(m_h)

	var pl := OmniLight3D.new()
	pl.light_color = Color("#ffc468")
	pl.light_energy = 0.0
	pl.omni_range = 3.0
	pl.omni_attenuation = 1.7
	pl.position = Vector3(0.0, h * 0.52, d * 0.5 + 0.45)
	root.add_child(pl)
	out_lamps.append(pl)

	root.add_child(make_soft_contact_shadow(maxf(w, d) * 0.72))
	return root

static func build_crossed_tree(tex_name: String, height_m: float, leak: Color) -> Node3D:
	# Papertrails-style 3D Origami Faceted Cardstock Tree (Zero 2D black-outline PNGs!)
	var root := Node3D.new()
	var trunk_mat := _paper_mat(Color("#7a5438"), leak)
	var is_pine := tex_name.find("pine") != -1
	var is_blossom := tex_name.find("blossom") != -1

	if is_pine:
		var trunk := MeshInstance3D.new()
		trunk.mesh = _make_faceted_cone_mesh(height_m * 0.075, height_m * 0.045, height_m * 0.34, 6)
		trunk.material_override = trunk_mat
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(trunk)
		var cols := [Color("#426448"), Color("#527854"), Color("#638b60"), Color("#759c6c")]
		var tiers := [
			[0.24, 0.44, 0.42],
			[0.44, 0.36, 0.38],
			[0.63, 0.27, 0.34],
			[0.80, 0.17, 0.28],
		]
		for ti in range(tiers.size()):
			var cone := MeshInstance3D.new()
			cone.mesh = _make_faceted_cone_mesh(height_m * float(tiers[ti][1]), 0.0, height_m * float(tiers[ti][2]), 7, 0.12)
			cone.material_override = _paper_mat(cols[ti], leak)
			cone.position.y = height_m * float(tiers[ti][0])
			cone.rotation.y = float(ti) * 0.52
			cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(cone)
	else:
		var trunk := MeshInstance3D.new()
		trunk.mesh = _make_faceted_cone_mesh(height_m * 0.085, height_m * 0.045, height_m * 0.56, 6)
		trunk.material_override = trunk_mat
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(trunk)

		var palette: Array[Color]
		if is_blossom:
			palette = [Color("#de9b98"), Color("#e8b6a8"), Color("#f0dcd0"), Color("#d28a8c")]
		else:
			palette = [Color("#c96742"), Color("#d98b44"), Color("#dfa94c"), Color("#b85538")]

		var puffs := [
			[Vector3(0.0, height_m * 0.72, 0.0), Vector3(0.36, 0.30, 0.34), 11],
			[Vector3(-height_m * 0.20, height_m * 0.62, height_m * 0.10), Vector3(0.26, 0.23, 0.25), 23],
			[Vector3(height_m * 0.21, height_m * 0.64, -height_m * 0.08), Vector3(0.27, 0.22, 0.26), 37],
			[Vector3(height_m * 0.04, height_m * 0.86, height_m * 0.06), Vector3(0.24, 0.20, 0.23), 51],
		]
		for pi in range(puffs.size()):
			var pf := MeshInstance3D.new()
			var sc: Vector3 = puffs[pi][1]
			pf.mesh = _make_faceted_poly_mesh(height_m * sc.x, height_m * sc.y, height_m * sc.z, 7, 4, int(puffs[pi][2]))
			pf.material_override = _paper_mat(palette[pi % palette.size()], leak)
			pf.position = puffs[pi][0]
			pf.rotation.y = float(pi) * 0.85
			pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(pf)

	root.add_child(make_soft_contact_shadow(height_m * 0.34))
	return root

static func build_paper_cutout_prop(tex_name: String, width_m: float, height_m: float, leak: Color, lean_deg: float = 2.0) -> Node3D:
	# Papertrails-style 3D Folded Cardstock Props (replaces 2D black-outline PNG cutouts!)
	var root := Node3D.new()
	if tex_name.find("bush") != -1:
		var cols := [Color("#5f7e52"), Color("#739260"), Color("#86a26c"), Color("#527048")]
		var puffs := [
			[Vector3(0.0, height_m * 0.38, 0.0), Vector3(width_m * 0.34, height_m * 0.36, width_m * 0.28), 3],
			[Vector3(-width_m * 0.26, height_m * 0.28, 0.06), Vector3(width_m * 0.24, height_m * 0.26, width_m * 0.22), 7],
			[Vector3(width_m * 0.26, height_m * 0.30, -0.05), Vector3(width_m * 0.25, height_m * 0.27, width_m * 0.22), 13],
			[Vector3(0.04, height_m * 0.26, width_m * 0.16), Vector3(width_m * 0.20, height_m * 0.22, width_m * 0.18), 19],
		]
		for i in range(puffs.size()):
			var m := MeshInstance3D.new()
			var s: Vector3 = puffs[i][1]
			m.mesh = _make_faceted_poly_mesh(s.x, s.y, s.z, 6, 3, int(puffs[i][2]))
			m.material_override = _paper_mat(cols[i], leak)
			m.position = puffs[i][0]
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(m)
		var fcols := [Color("#f0e4cc"), Color("#e08b6c"), Color("#e3b658")]
		var fpos := [
			Vector3(-width_m * 0.16, height_m * 0.56, 0.14),
			Vector3(width_m * 0.12, height_m * 0.62, 0.10),
			Vector3(width_m * 0.24, height_m * 0.44, 0.14),
			Vector3(-width_m * 0.04, height_m * 0.46, 0.24),
		]
		for fi in range(fpos.size()):
			var fl := MeshInstance3D.new()
			fl.mesh = _make_faceted_poly_mesh(0.065, 0.055, 0.065, 5, 2, fi + 41)
			fl.material_override = _paper_mat(fcols[fi % fcols.size()], leak)
			fl.position = fpos[fi]
			root.add_child(fl)
	elif tex_name.find("rock") != -1:
		var rcols := [Color("#9f9688"), Color("#8b8274"), Color("#b5ac9c")]
		var rocks := [
			[Vector3(0.0, height_m * 0.34, 0.0), Vector3(width_m * 0.36, height_m * 0.36, width_m * 0.30), 17],
			[Vector3(-width_m * 0.26, height_m * 0.22, 0.12), Vector3(width_m * 0.22, height_m * 0.22, width_m * 0.20), 29],
			[Vector3(width_m * 0.24, height_m * 0.24, -0.08), Vector3(width_m * 0.24, height_m * 0.24, width_m * 0.22), 43],
		]
		for ri in range(rocks.size()):
			var rm := MeshInstance3D.new()
			var s: Vector3 = rocks[ri][1]
			rm.mesh = _make_faceted_poly_mesh(s.x, s.y, s.z, 6, 3, int(rocks[ri][2]))
			rm.material_override = _paper_mat(rcols[ri], leak)
			rm.position = rocks[ri][0]
			rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(rm)
	elif tex_name.find("signpost") != -1:
		var post_mat := _paper_mat(Color("#7a5538"), leak)
		var post := MeshInstance3D.new()
		post.mesh = make_uv_box_mesh(Vector3(0.08, height_m, 0.08))
		post.material_override = post_mat
		post.position.y = height_m * 0.5
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(post)
		var boards := [
			[height_m * 0.78, 0.12, Color("#d8a64c"), 0.08],
			[height_m * 0.56, -0.10, Color("#c86b4a"), -0.14],
		]
		for bi in range(boards.size()):
			var b := MeshInstance3D.new()
			b.mesh = make_uv_box_mesh(Vector3(width_m * 0.78, 0.14, 0.045))
			b.material_override = _paper_mat(boards[bi][2], leak)
			b.position = Vector3(float(boards[bi][1]), float(boards[bi][0]), 0.04)
			b.rotation.y = float(boards[bi][3])
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(b)
	elif tex_name.find("fence") != -1:
		var wood_mat := _paper_mat(Color("#b69066"), leak)
		var rail_mat := _paper_mat(Color("#9e7952"), leak)
		var pickets := 5
		for pi in range(pickets):
			var px := lerpf(-width_m * 0.44, width_m * 0.44, float(pi) / float(pickets - 1))
			var pk := MeshInstance3D.new()
			pk.mesh = make_uv_box_mesh(Vector3(0.09, height_m * 0.88, 0.045))
			pk.material_override = wood_mat
			pk.position = Vector3(px, height_m * 0.44, 0.0)
			pk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(pk)
		for ry: float in [height_m * 0.28, height_m * 0.64]:
			var rl := MeshInstance3D.new()
			rl.mesh = make_uv_box_mesh(Vector3(width_m * 0.96, 0.065, 0.035))
			rl.material_override = rail_mat
			rl.position = Vector3(0.0, ry, -0.025)
			rl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(rl)
	elif tex_name.find("paper_roll") != -1:
		var rcols := [Color("#e4d8be"), Color("#c8a274"), Color("#789c94")]
		var pos := [
			Vector3(-0.18, 0.13, 0.0),
			Vector3(0.18, 0.13, 0.0),
			Vector3(0.0, 0.34, 0.0),
		]
		for ri in range(3):
			var roll := MeshInstance3D.new()
			roll.mesh = _make_faceted_cone_mesh(0.13, 0.13, width_m * 0.72, 8)
			roll.material_override = _paper_mat(rcols[ri], leak)
			roll.position = pos[ri] + Vector3(0.0, 0.0, -width_m * 0.36)
			roll.rotation.x = PI * 0.5
			roll.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(roll)
	else:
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
	# Papertrails-style 3D Layered Folded Cardstock Hills (instead of flat 2D quads)
	var root := Node3D.new()
	var layers := [
		[Color("#7b9468"), Vector3(2.2, 1.35, 0.75), Vector3(0.0, 0.0, -0.55), 11],
		[Color("#95a66e"), Vector3(1.85, 0.98, 0.65), Vector3(-0.35, 0.0, -0.18), 23],
		[Color("#bfa264"), Vector3(1.45, 0.68, 0.55), Vector3(0.42, 0.0, 0.14), 37],
	]
	for sp in layers:
		var m := MeshInstance3D.new()
		var sz: Vector3 = sp[1]
		m.mesh = _make_faceted_poly_mesh(sz.x * scale_val, sz.y * scale_val, sz.z * scale_val, 8, 4, int(sp[3]))
		m.material_override = _paper_mat(sp[0], leak)
		var p: Vector3 = sp[2]
		m.position = Vector3(p.x * scale_val, sz.y * scale_val * 0.30, p.z * scale_val)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(m)
	return root

static func build_paper_lantern_post(height: float, leak: Color, out_lamps: Array[OmniLight3D]) -> Node3D:
	var root := Node3D.new()
	var kraft_mat := _paper_mat(Color("#7c583c"), leak)
	var post := MeshInstance3D.new()
	post.mesh = make_uv_box_mesh(Vector3(0.08, height, 0.08))
	post.material_override = kraft_mat
	post.position.y = height * 0.5
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(post)

	var arm := MeshInstance3D.new()
	arm.mesh = make_uv_box_mesh(Vector3(0.40, 0.065, 0.065))
	arm.material_override = kraft_mat
	arm.position = Vector3(0.17, height - 0.04, 0.0)
	root.add_child(arm)

	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color("#ffd078")
	lmat.emission_enabled = true
	lmat.emission = Color("#f5a638")
	lmat.emission_energy_multiplier = 0.85
	lmat.roughness = 0.92
	lmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var lantern := MeshInstance3D.new()
	lantern.mesh = _make_faceted_poly_mesh(0.11, 0.13, 0.11, 6, 3, 7)
	lantern.material_override = lmat
	lantern.position = Vector3(0.32, height - 0.20, 0.0)
	root.add_child(lantern)

	var pl := OmniLight3D.new()
	pl.light_color = Color("#ffc468")
	pl.light_energy = 0.0
	pl.omni_range = 3.0
	pl.omni_attenuation = 1.7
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
