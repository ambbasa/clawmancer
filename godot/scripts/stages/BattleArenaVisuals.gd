class_name BattleArenaVisuals
extends RefCounted

## Procedural 3D battle arena visual builders & contact-shadow/plinth MultiMesh sync.
## Extracted from BattleStage.gd to decouple mesh/texture generation from combat simulation.


static func build_corner_crystal_glow(parent: Node3D, board_scale: float) -> Array[OmniLight3D]:
	var lights: Array[OmniLight3D] = []
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(pow(maxf(0.0, 1.0 - r), 2.2), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.84, 0.56, a))
	var glow_tex: ImageTexture = ImageTexture.create_from_image(img)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_texture = glow_tex
	glow_mat.albedo_color = Color(0.95, 0.74, 0.42, 0.22)
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow_mat.render_priority = -1
	var gq := QuadMesh.new()
	gq.size = Vector2(0.68, 0.74)
	gq.material = glow_mat
	var corners: Array[Vector2] = [
		Vector2(-1.76 * board_scale, -1.4225 * board_scale),
		Vector2( 1.76 * board_scale, -1.4225 * board_scale),
		Vector2(-1.76 * board_scale,  1.4225 * board_scale),
		Vector2( 1.76 * board_scale,  1.4225 * board_scale),
	]
	for idx in range(corners.size()):
		var cp: Vector2 = corners[idx]
		var halo := MeshInstance3D.new()
		halo.name = "CrystalGlowHalo_%d" % idx
		halo.mesh = gq
		halo.position = Vector3(cp.x, 0.30, cp.y)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(halo)
		var l := OmniLight3D.new()
		l.name = "CrystalCornerLight_%d" % idx
		l.position = Vector3(cp.x, 0.34, cp.y)
		l.light_color = Color("#ffd28a")
		l.light_energy = 0.52
		l.omni_range = 3.20
		l.shadow_enabled = false
		parent.add_child(l)
		lights.append(l)
	return lights


static func make_contact_shadow_texture() -> ImageTexture:
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var r: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(1.0 - smoothstep(0.18, 0.96, r), 0.0, 1.0)
			a = pow(a, 1.55) * 0.56
			img.set_pixel(x, y, Color(0.10, 0.06, 0.04, a))
	return ImageTexture.create_from_image(img)


static func build_unit_shadows(parent: Node3D) -> MultiMeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = Vector2(0.92, 0.92)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = make_contact_shadow_texture()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = smat
	var shadow_mm := MultiMeshInstance3D.new()
	shadow_mm.name = "UnitContactShadowsMM"
	shadow_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.mesh = qm
	smm.instance_count = 32
	for i in range(32):
		smm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))
	shadow_mm.multimesh = smm
	parent.add_child(shadow_mm)
	return shadow_mm


static func build_unit_plinths(parent: Node3D) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 12
	var r_bot: float = 0.29
	var r_mid: float = 0.27
	var r_top: float = 0.24
	var h_rim: float = 0.022
	var h_top: float = 0.044
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var c0: float = cos(a0); var s0: float = sin(a0)
		var c1: float = cos(a1); var s1: float = sin(a1)
		var b0 := Vector3(c0 * r_bot, 0.0, s0 * r_bot); var b1 := Vector3(c1 * r_bot, 0.0, s1 * r_bot)
		var m0 := Vector3(c0 * r_mid, h_rim, s0 * r_mid); var m1 := Vector3(c1 * r_mid, h_rim, s1 * r_mid)
		var t0 := Vector3(c0 * r_top, h_top, s0 * r_top); var t1 := Vector3(c1 * r_top, h_top, s1 * r_top)
		st.add_vertex(b0); st.add_vertex(m1); st.add_vertex(m0)
		st.add_vertex(b0); st.add_vertex(b1); st.add_vertex(m1)
		st.add_vertex(m0); st.add_vertex(t1); st.add_vertex(t0)
		st.add_vertex(m0); st.add_vertex(m1); st.add_vertex(t1)
		st.add_vertex(Vector3(0.0, h_top, 0.0)); st.add_vertex(t0); st.add_vertex(t1)
	st.generate_normals()
	var plinth_mesh: ArrayMesh = st.commit()
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.metallic = 0.38
	pmat.roughness = 0.46
	pmat.clearcoat_enabled = false
	plinth_mesh.surface_set_material(0, pmat)
	var plinth_mm := MultiMeshInstance3D.new()
	plinth_mm.name = "UnitDioramaPlinthsMM"
	plinth_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plinth_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pmm := MultiMesh.new()
	pmm.transform_format = MultiMesh.TRANSFORM_3D
	pmm.use_colors = true
	pmm.mesh = plinth_mesh
	pmm.instance_count = 32
	for i in range(32):
		pmm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))
		pmm.set_instance_color(i, Color("#5a4938"))
	plinth_mm.multimesh = pmm
	parent.add_child(plinth_mm)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.255
	ring_mesh.outer_radius = 0.295
	ring_mesh.rings = 16
	ring_mesh.ring_segments = 6
	var rmat := StandardMaterial3D.new()
	rmat.vertex_color_use_as_albedo = true
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mesh.surface_set_material(0, rmat)
	var plinth_ring_mm := MultiMeshInstance3D.new()
	plinth_ring_mm.name = "UnitPlinthRingsMM"
	plinth_ring_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plinth_ring_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.use_colors = true
	rmm.mesh = ring_mesh
	rmm.instance_count = 32
	for ri in range(32):
		rmm.set_instance_transform(ri, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))
		rmm.set_instance_color(ri, Color("#ffe270"))
	plinth_ring_mm.multimesh = rmm
	parent.add_child(plinth_ring_mm)
	return {"plinth_mm": plinth_mm, "ring_mm": plinth_ring_mm}


static func sync_unit_shadows(
	actors: Array[Dictionary],
	shadow_mm: MultiMeshInstance3D,
	plinth_mm: MultiMeshInstance3D,
	plinth_ring_mm: MultiMeshInstance3D,
	idle_anim_t: float,
	branch_vis_fn: Callable
) -> void:
	if shadow_mm == null or shadow_mm.multimesh == null:
		return
	var mm: MultiMesh = shadow_mm.multimesh
	var cap: int = mm.instance_count
	var flat_rot := Basis(Vector3.RIGHT, -PI * 0.5)
	var slot: int = 0
	for a in actors:
		if slot >= cap:
			break
		if not bool(a.get("alive", true)):
			continue
		var n: Node3D = a.get("node")
		if not is_instance_valid(n):
			continue
		var sh_s: float = float(a.get("shadow_scale", 0.78))
		var b: Basis = flat_rot.scaled(Vector3(sh_s, sh_s, sh_s))
		mm.set_instance_transform(slot, Transform3D(b, Vector3(n.position.x, 0.012, n.position.z)))
		slot += 1
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	for i in range(slot, cap):
		mm.set_instance_transform(i, hidden)
	if plinth_mm == null or plinth_mm.multimesh == null:
		return
	var pmm: MultiMesh = plinth_mm.multimesh
	var pcap: int = pmm.instance_count
	var rmm: MultiMesh = plinth_ring_mm.multimesh if (plinth_ring_mm != null and plinth_ring_mm.multimesh != null) else null
	var pslot: int = 0
	var rslot: int = 0
	for a in actors:
		if pslot >= pcap:
			break
		if not bool(a.get("alive", true)):
			continue
		var n: Node3D = a.get("node")
		if not is_instance_valid(n):
			continue
		var is_ally_u: bool = bool(a.get("ally", true))
		var is_boss_u: bool = bool(a.get("is_boss", false))
		var star_u: int = int(a.get("star", 1))
		var tier_scale: float = 1.08 if is_boss_u else ((1.12 if star_u >= 3 else (1.05 if star_u == 2 else 1.0)) if is_ally_u else 1.0)
		var ps: float = clampf(float(a.get("shadow_scale", 0.78)) * 0.96 * tier_scale, 0.68, 1.48)
		pmm.set_instance_transform(pslot, Transform3D(Basis.from_scale(Vector3(ps, 1.0, ps)), Vector3(n.position.x, n.position.y + 0.004, n.position.z)))
		var pcol := Color("#383238")
		if is_boss_u:
			pcol = Color("#8a2626")
		elif is_ally_u:
			pcol = Color("#e8b949") if star_u >= 3 else (Color("#b5883e") if star_u == 2 else Color("#5c4a36"))
		pmm.set_instance_color(pslot, pcol)
		pslot += 1
		if rmm != null and rslot < rmm.instance_count:
			var pulse: float = 1.0 + (sin(idle_anim_t * 4.2 + float(a.get("idle_phase", 0.0))) * 0.06 if (is_boss_u or (is_ally_u and star_u >= 3)) else 0.0)
			var rsc: float = ps * (1.16 if (is_boss_u or star_u >= 2) else 1.08) * pulse
			rmm.set_instance_transform(rslot, Transform3D(Basis.from_scale(Vector3(rsc, 0.58, rsc)), Vector3(n.position.x, n.position.y + 0.020, n.position.z)))
			var br_id_r: String = String(a.get("branch", ""))
			var bvis: Dictionary = branch_vis_fn.call(br_id_r) if br_id_r != "" else {}
			var rcol: Color
			if is_boss_u:
				rcol = Color("#ff3b4a")
			elif is_ally_u:
				if star_u >= 3:
					rcol = Color(bvis.get("color", Color("#ffe270"))) if br_id_r != "" else Color("#ffe270")
				elif star_u == 2:
					rcol = Color(bvis.get("color", Color("#f5c84c"))) if br_id_r != "" else Color("#f5c84c")
				else:
					rcol = Color("#38bdf8")
			else:
				rcol = Color("#ef4444")
			rcol.a = 0.94 if (star_u >= 3 or is_boss_u) else (0.84 if (is_ally_u and star_u == 2) else 0.74)
			rmm.set_instance_color(rslot, rcol)
			rslot += 1
	for j in range(pslot, pcap):
		pmm.set_instance_transform(j, hidden)
	if rmm != null:
		for k in range(rslot, rmm.instance_count):
			rmm.set_instance_transform(k, hidden)
