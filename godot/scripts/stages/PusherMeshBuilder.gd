class_name PusherMeshBuilder
extends RefCounted

## Stateless procedural mesh and material builders for PusherStage.
## Keeps PusherStage.gd focused on Jolt physics, coin lifecycle, and drop logic.


static func build_guild_coin_mesh(r_outer: float, h: float, segs: int) -> ArrayMesh:
	# Embossed 3D Royal Guild Gold Coin: chamfered milled rim + dual-sided recessed medallion with planar UVs & tangents (1 draw call)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hh := h * 0.5
	var r_chamf := r_outer * 0.94
	var r_in := r_outer * 0.82
	var y_edge := hh * 0.72
	var y_rec := hh * 0.64
	var inv_d := 0.5 / r_outer
	var uv_of := func(v: Vector3) -> Vector2:
		return Vector2(0.5 + v.x * inv_d, 0.5 + v.z * inv_d)
	var emit_tri := func(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
		st.set_uv(ua); st.add_vertex(a)
		st.set_uv(ub); st.add_vertex(b)
		st.set_uv(uc); st.add_vertex(c)

	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		# Outer cylindrical milled band (subtle gold rim UV near r=0.92)
		var te0 := Vector3(c0 * r_outer, y_edge, s0 * r_outer)
		var te1 := Vector3(c1 * r_outer, y_edge, s1 * r_outer)
		var be0 := Vector3(c0 * r_outer, -y_edge, s0 * r_outer)
		var be1 := Vector3(c1 * r_outer, -y_edge, s1 * r_outer)
		var u_rim0 := Vector2(0.5 + c0 * 0.46, 0.5 + s0 * 0.46)
		var u_rim1 := Vector2(0.5 + c1 * 0.46, 0.5 + s1 * 0.46)
		emit_tri.call(te0, be0, be1, u_rim0, u_rim0, u_rim1)
		emit_tri.call(te0, be1, te1, u_rim0, u_rim1, u_rim1)

		# Top outer chamfer -> raised rim -> inner recessed medallion face
		var tc0 := Vector3(c0 * r_chamf, hh, s0 * r_chamf)
		var tc1 := Vector3(c1 * r_chamf, hh, s1 * r_chamf)
		var ti0 := Vector3(c0 * r_in, y_rec, s0 * r_in)
		var ti1 := Vector3(c1 * r_in, y_rec, s1 * r_in)
		var t_center := Vector3(0.0, y_rec, 0.0)
		emit_tri.call(te0, te1, tc1, uv_of.call(te0), uv_of.call(te1), uv_of.call(tc1))
		emit_tri.call(te0, tc1, tc0, uv_of.call(te0), uv_of.call(tc1), uv_of.call(tc0))
		emit_tri.call(tc0, tc1, ti1, uv_of.call(tc0), uv_of.call(tc1), uv_of.call(ti1))
		emit_tri.call(tc0, ti1, ti0, uv_of.call(tc0), uv_of.call(ti1), uv_of.call(ti0))
		emit_tri.call(t_center, ti0, ti1, Vector2(0.5, 0.5), uv_of.call(ti0), uv_of.call(ti1))

		# Bottom outer chamfer -> raised rim -> inner recessed medallion face (mirrored so flipped coins shine!)
		var bc0 := Vector3(c0 * r_chamf, -hh, s0 * r_chamf)
		var bc1 := Vector3(c1 * r_chamf, -hh, s1 * r_chamf)
		var bi0 := Vector3(c0 * r_in, -y_rec, s0 * r_in)
		var bi1 := Vector3(c1 * r_in, -y_rec, s1 * r_in)
		var b_center := Vector3(0.0, -y_rec, 0.0)
		emit_tri.call(be0, bc1, be1, uv_of.call(be0), uv_of.call(bc1), uv_of.call(be1))
		emit_tri.call(be0, bc0, bc1, uv_of.call(be0), uv_of.call(bc0), uv_of.call(bc1))
		emit_tri.call(bc0, bi1, bc1, uv_of.call(bc0), uv_of.call(bi1), uv_of.call(bc1))
		emit_tri.call(bc0, bi0, bi1, uv_of.call(bc0), uv_of.call(bi0), uv_of.call(bi1))
		emit_tri.call(b_center, bi1, bi0, Vector2(0.5, 0.5), uv_of.call(bi1), uv_of.call(bi0))
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func enhance_pusher_prop_materials(node: Node, jewel_shader: Shader, gem_base: Color, gem_core: Color, pulse_spd: float) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var n_low := mi.name.to_lower()
		var is_gem := ("gem" in n_low or "spire" in n_low or "servo_glow" in n_low)
		if is_gem and jewel_shader != null:
			var sm := ShaderMaterial.new()
			sm.shader = jewel_shader
			sm.set_shader_parameter("base_color", gem_base)
			sm.set_shader_parameter("core_color", gem_core)
			sm.set_shader_parameter("rim_power", 2.3)
			sm.set_shader_parameter("rim_strength", 1.70)
			sm.set_shader_parameter("core_glow", 0.98)
			sm.set_shader_parameter("pulse_speed", pulse_spd)
			mi.material_override = sm
		elif mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var surf_mat := mi.mesh.surface_get_material(si)
				if surf_mat is StandardMaterial3D:
					var dup := (surf_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if dup.metallic >= 0.70:
						dup.emission_enabled = true
						dup.emission = dup.albedo_color
						dup.emission_energy_multiplier = 0.16
					mi.set_surface_override_material(si, dup)
	for child in node.get_children():
		enhance_pusher_prop_materials(child, jewel_shader, gem_base, gem_core, pulse_spd)


static func extract_glb_mesh(glb_path: String) -> Mesh:
	if not ResourceLoader.exists(glb_path):
		return null
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate()
	var found: Mesh = null
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			found = (cur as MeshInstance3D).mesh
			break
		for ch in cur.get_children():
			stack.append(ch)
	inst.free()
	return found


static func build_curved_showcase_glass_mesh() -> ArrayMesh:
	# Smooth S-curve glass ribbon seated inside the gilded side-cheek brass trim (Y=1.84 down to Y=-0.14)
	var curve_zy: Array[Vector2] = [
		Vector2(1.155,  1.84),
		Vector2(0.980,  1.68),
		Vector2(0.760,  1.42),
		Vector2(0.660,  1.10),
		Vector2(0.740,  0.76),
		Vector2(0.960,  0.46),
		Vector2(1.320,  0.22),
		Vector2(1.422,  0.00),
		Vector2(1.422, -0.14),
	]
	var half_w := 1.14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arc_len: PackedFloat32Array = [0.0]
	var total := 0.0
	for k in range(1, curve_zy.size()):
		total += curve_zy[k].distance_to(curve_zy[k - 1])
		arc_len.append(total)
	for k in range(curve_zy.size() - 1):
		var p0: Vector2 = curve_zy[k]
		var p1: Vector2 = curve_zy[k + 1]
		var v0 := arc_len[k] / maxf(total, 0.001)
		var v1 := arc_len[k + 1] / maxf(total, 0.001)
		var tl := Vector3(-half_w, p0.y, p0.x)
		var tr := Vector3( half_w, p0.y, p0.x)
		var bl := Vector3(-half_w, p1.y, p1.x)
		var br := Vector3( half_w, p1.y, p1.x)
		# Front-facing (+Z) winding
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(tl)
		st.set_uv(Vector2(1.0, v0)); st.add_vertex(tr)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(br)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(tl)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(br)
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(bl)
	st.generate_normals()
	return st.commit()


static func build_pusher_slab_mesh(sz: Vector3) -> ArrayMesh:
	# 1-draw dual-tone solid pusher slab (CW outward winding verified for front +Z pushing face!)
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var top_col := Color("#5c3d22")
	var side_col := Color("#472e18")
	var front_trim_col := Color("#f0cf7a")
	var front_wall_col := Color("#d9a94c")
	var front_base_col := Color("#6a4624")
	var lip_col := Color("#e8c36c")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var emit_quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(a)
		st.set_color(col); st.set_uv(Vector2(1, 0)); st.add_vertex(b)
		st.set_color(col); st.set_uv(Vector2(1, 1)); st.add_vertex(c)
		st.set_color(col); st.set_uv(Vector2(0, 0)); st.add_vertex(a)
		st.set_color(col); st.set_uv(Vector2(1, 1)); st.add_vertex(c)
		st.set_color(col); st.set_uv(Vector2(0, 1)); st.add_vertex(d)
	# Top face (+Y, CW from above)
	var lip_z := hz - 0.06
	emit_quad.call(Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, lip_z), Vector3(-hx, hy, lip_z), top_col)
	emit_quad.call(Vector3(-hx, hy, lip_z), Vector3(hx, hy, lip_z), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), lip_col)
	# Front pushing face (+Z, CW from +Z): bright top trim + satin-brass bumper wall + dark bronze base flange
	var y_trim_b := hy - 0.038
	var y_base_t := -hy + 0.032
	emit_quad.call(Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, y_trim_b, hz), Vector3(-hx, y_trim_b, hz), front_trim_col)
	emit_quad.call(Vector3(-hx, y_trim_b, hz), Vector3(hx, y_trim_b, hz), Vector3(hx, y_base_t, hz), Vector3(-hx, y_base_t, hz), front_wall_col)
	emit_quad.call(Vector3(-hx, y_base_t, hz), Vector3(hx, y_base_t, hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), front_base_col)
	# Left (-X), Right (+X), Back (-Z), Bottom (-Y) faces (all CW outward)
	emit_quad.call(Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz), side_col)
	emit_quad.call(Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), side_col)
	emit_quad.call(Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), side_col)
	emit_quad.call(Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), side_col)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
