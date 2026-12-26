class_name BattleVfxAssets
extends RefCounted

## Stateless procedural mesh and texture builders for BattleCombatVfx.
## Separates one-time GPU asset synthesis from runtime VFX pooling and playback.


static func _emit_tapered_polyline(st: SurfaceTool, pts: Array[Vector3], perp: Vector3, w_start: float, w_end: float) -> void:
	var n := pts.size() - 1
	for i in range(n):
		var a := pts[i]
		var b := pts[i + 1]
		var f0 := float(i) / float(n)
		var f1 := float(i + 1) / float(n)
		var w0 := lerpf(w_start, w_end, f0)
		var w1 := lerpf(w_start, w_end, f1)
		var v0 := a - perp * w0
		var v1 := a + perp * w0
		var v2 := b + perp * w1
		var v3 := b - perp * w1
		st.set_uv(Vector2(f0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(f0, 1.0)); st.add_vertex(v1)
		st.set_uv(Vector2(f1, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(f0, 0.0)); st.add_vertex(v0)
		st.set_uv(Vector2(f1, 1.0)); st.add_vertex(v2)
		st.set_uv(Vector2(f1, 0.0)); st.add_vertex(v3)


static func build_unit_lightning_pair(seed_val: int) -> Array[ArrayMesh]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var dir := Vector3(0.0, 0.0, -1.0)
	var side := Vector3.RIGHT
	var ortho := Vector3.UP
	var segs := 8
	var pts: Array[Vector3] = []
	for i in range(segs + 1):
		var f := float(i) / float(segs)
		var p := dir * f
		if i > 0 and i < segs:
			var jitter := 0.19 * sin(f * PI)
			p += side * rng.randf_range(-jitter, jitter) + ortho * rng.randf_range(-jitter * 0.65, jitter * 0.65)
		pts.append(p)
	var b1_s := pts[2]
	var b1_e := b1_s + (dir * 0.36 + side * 0.62 + ortho * rng.randf_range(-0.20, 0.26)) * 0.46
	var b1_m := b1_s.lerp(b1_e, 0.44) + ortho * 0.055 + side * 0.03
	var b1_pts: Array[Vector3] = [b1_s, b1_m, b1_e]
	var t1_e := b1_m + (dir * 0.15 + side * 0.72 + ortho * 0.28) * 0.22
	var t1_pts: Array[Vector3] = [b1_m, b1_m.lerp(t1_e, 0.5) - ortho * 0.02, t1_e]
	var b2_s := pts[5]
	var b2_e := b2_s + (dir * 0.40 - side * 0.58 + ortho * rng.randf_range(-0.22, 0.18)) * 0.38
	var b2_m := b2_s.lerp(b2_e, 0.52) - ortho * 0.045 - side * 0.02
	var b2_pts: Array[Vector3] = [b2_s, b2_m, b2_e]
	var t2_e := b2_m + (dir * 0.24 - side * 0.68 - ortho * 0.24) * 0.19
	var t2_pts: Array[Vector3] = [b2_m, b2_m.lerp(t2_e, 0.5) + ortho * 0.02, t2_e]
	var b3_s := pts[3]
	var b3_e := b3_s + (dir * 0.28 - side * 0.44 + ortho * 0.48) * 0.28
	var b3_pts: Array[Vector3] = [b3_s, b3_s.lerp(b3_e, 0.48) + side * 0.03, b3_e]

	var st_out := SurfaceTool.new()
	st_out.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_tapered_polyline(st_out, pts, side, 0.038, 0.004)
	_emit_tapered_polyline(st_out, pts, ortho, 0.038, 0.004)
	_emit_tapered_polyline(st_out, b1_pts, side, 0.019, 0.0018)
	_emit_tapered_polyline(st_out, b2_pts, side, 0.017, 0.0018)
	_emit_tapered_polyline(st_out, b3_pts, ortho, 0.014, 0.0015)
	_emit_tapered_polyline(st_out, t1_pts, side, 0.010, 0.0012)
	_emit_tapered_polyline(st_out, t2_pts, side, 0.010, 0.0012)

	var st_core := SurfaceTool.new()
	st_core.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_tapered_polyline(st_core, pts, side, 0.011, 0.0014)
	_emit_tapered_polyline(st_core, pts, ortho, 0.011, 0.0014)
	_emit_tapered_polyline(st_core, b1_pts, side, 0.006, 0.0010)
	_emit_tapered_polyline(st_core, b2_pts, side, 0.0055, 0.0010)
	_emit_tapered_polyline(st_core, b3_pts, ortho, 0.0045, 0.0008)
	return [st_out.commit(), st_core.commit()]


static func build_arc_ribbon_mesh(r_in: float, r_out: float, a0: float, a1: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var ang0 := lerpf(a0, a1, u0)
		var ang1 := lerpf(a0, a1, u1)
		var tap0 := 0.45 + 0.55 * sin(u0 * PI)
		var tap1 := 0.45 + 0.55 * sin(u1 * PI)
		var ro0 := lerpf(r_in + 0.03, r_out, tap0)
		var ro1 := lerpf(r_in + 0.03, r_out, tap1)
		var lift0 := 0.045 * sin(u0 * PI)
		var lift1 := 0.045 * sin(u1 * PI)
		var p_in0 := Vector3(sin(ang0) * r_in, -lift0 * 0.35, cos(ang0) * r_in)
		var p_out0 := Vector3(sin(ang0) * ro0, lift0, cos(ang0) * ro0)
		var p_in1 := Vector3(sin(ang1) * r_in, -lift1 * 0.35, cos(ang1) * r_in)
		var p_out1 := Vector3(sin(ang1) * ro1, lift1, cos(ang1) * ro1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p_in0)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p_out0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p_out1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p_in0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p_out1)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p_in1)
	return st.commit()


static func build_smite_pillar_mesh(base_r: float, height: float, segs: int) -> ArrayMesh:
	# Tapered downward concussive mace-smite dome/column (wide shock base at floor -> focused upper strike neck)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y_stops: Array[float] = [0.0, 0.25, 0.62, 1.0]
	var r_stops: Array[float] = [1.00, 0.68, 0.36, 0.14]
	for si in range(y_stops.size() - 1):
		var v0: float = y_stops[si]
		var v1: float = y_stops[si + 1]
		var y0: float = v0 * height
		var y1: float = v1 * height
		var r0: float = r_stops[si] * base_r
		var r1: float = r_stops[si + 1] * base_r
		for i in range(segs):
			var a0 := (float(i) / float(segs)) * TAU
			var a1 := (float(i + 1) / float(segs)) * TAU
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			st.set_uv(Vector2(1.0 - v0, 0.90 - v0 * 0.72)); st.add_vertex(p00)
			st.set_uv(Vector2(1.0 - v1, 0.90 - v1 * 0.72)); st.add_vertex(p10)
			st.set_uv(Vector2(1.0 - v1, 0.90 - v1 * 0.72)); st.add_vertex(p11)
			st.set_uv(Vector2(1.0 - v0, 0.90 - v0 * 0.72)); st.add_vertex(p00)
			st.set_uv(Vector2(1.0 - v1, 0.90 - v1 * 0.72)); st.add_vertex(p11)
			st.set_uv(Vector2(1.0 - v0, 0.90 - v0 * 0.72)); st.add_vertex(p01)
	return st.commit()


static func build_lance_needle_mesh(length: float, max_w: float) -> ArrayMesh:
	# Razor-slender piercing spear needle fins (aerodynamic, narrow, ZERO bulbous diamond or blunt cone!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_stops: Array[float] = [0.0, 0.25, 0.65, 0.88, 1.0]
	var w_stops: Array[float] = [0.04, 0.52, 1.00, 0.65, 0.01]
	for fi in range(3):
		var ang := float(fi) * (PI / 3.0)
		var dir_w := Vector3(cos(ang), sin(ang), 0.0)
		for side_sign: float in [-1.0, 1.0]:
			var svec := dir_w * side_sign
			for si in range(z_stops.size() - 1):
				var u0: float = z_stops[si]
				var u1: float = z_stops[si + 1]
				var z0: float = u0 * length
				var z1: float = u1 * length
				var w0: float = w_stops[si] * max_w
				var w1: float = w_stops[si + 1] * max_w
				var c0 := Vector3(0.0, 0.0, z0)
				var c1 := Vector3(0.0, 0.0, z1)
				var o0 := svec * w0 + Vector3(0.0, 0.0, z0)
				var o1 := svec * w1 + Vector3(0.0, 0.0, z1)
				st.set_uv(Vector2(u0, 0.12)); st.add_vertex(o0)
				st.set_uv(Vector2(u0, 0.92)); st.add_vertex(c0)
				st.set_uv(Vector2(u1, 0.92)); st.add_vertex(c1)
				st.set_uv(Vector2(u0, 0.12)); st.add_vertex(o0)
				st.set_uv(Vector2(u1, 0.92)); st.add_vertex(c1)
				st.set_uv(Vector2(u1, 0.12)); st.add_vertex(o1)
	return st.commit()


static func build_glint_star_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axes: Array[Vector3] = [
		Vector3(1.0, 0.0, 0.0),
		Vector3(0.0, 1.0, 0.0),
		Vector3(0.0, 0.0, 1.0),
	]
	for ax: Vector3 in axes:
		var u_ax := Vector3(ax.y, ax.z, ax.x)
		var v_ax := ax.cross(u_ax)
		var tip_p := ax * 0.72
		var tip_n := -ax * 0.72
		var r := 0.10
		var ring: Array[Vector3] = [u_ax * r, v_ax * r, -u_ax * r, -v_ax * r]
		for i in range(4):
			var a: Vector3 = ring[i]
			var b: Vector3 = ring[(i + 1) % 4]
			st.add_vertex(tip_p); st.add_vertex(a); st.add_vertex(b)
			st.add_vertex(tip_n); st.add_vertex(b); st.add_vertex(a)
	return st.commit()


static func build_spark_needle_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip_f := Vector3(0.0, 0.0, -0.58)
	var tip_b := Vector3(0.0, 0.0, 0.58)
	var ring: Array[Vector3] = [
		Vector3(0.50, 0.0, -0.08),
		Vector3(0.0, 0.50, -0.08),
		Vector3(-0.50, 0.0, -0.08),
		Vector3(0.0, -0.50, -0.08),
	]
	for i in range(4):
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		st.add_vertex(tip_f); st.add_vertex(a); st.add_vertex(b)
		st.add_vertex(tip_b); st.add_vertex(b); st.add_vertex(a)
	st.generate_normals()
	return st.commit()


static func build_rock_shard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.08, 0.58, -0.06)
	var bot := Vector3(-0.10, -0.46, 0.08)
	var eq: Array[Vector3] = [
		Vector3(0.54, 0.04, 0.14),
		Vector3(0.06, 0.14, 0.52),
		Vector3(-0.48, -0.06, 0.20),
		Vector3(-0.34, 0.08, -0.44),
		Vector3(0.32, -0.10, -0.38),
	]
	for i in range(eq.size()):
		var a: Vector3 = eq[i]
		var b: Vector3 = eq[(i + 1) % eq.size()]
		st.add_vertex(top); st.add_vertex(b); st.add_vertex(a)
		st.add_vertex(bot); st.add_vertex(a); st.add_vertex(b)
	st.generate_normals()
	return st.commit()


static func build_crossed_trail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane in range(2):
		var n := Vector3(1.0, 0.0, 0.0) if plane == 0 else Vector3(0.0, 1.0, 0.0)
		var p_tail := Vector3(0.0, 0.0, 1.0)
		var p_head := Vector3(0.0, 0.0, -0.04)
		var v0 := p_tail - n * 0.10
		var v1 := p_tail + n * 0.10
		var v2 := p_head + n * 0.54
		var v3 := p_head - n * 0.54
		st.set_uv(Vector2(0.0, 0.08)); st.add_vertex(v0)
		st.set_uv(Vector2(0.0, 0.92)); st.add_vertex(v1)
		st.set_uv(Vector2(1.0, 0.92)); st.add_vertex(v2)
		st.set_uv(Vector2(0.0, 0.08)); st.add_vertex(v0)
		st.set_uv(Vector2(1.0, 0.92)); st.add_vertex(v2)
		st.set_uv(Vector2(1.0, 0.08)); st.add_vertex(v3)
	return st.commit()


static func build_brush_noise_tex() -> ImageTexture:
	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var vy := float(y) / float(h - 1)
		var fiber := sin(vy * 9.42) * 0.16 + sin(vy * 18.84 + 1.1) * 0.10
		for x in range(w):
			var vx := float(x) / float(w)
			var w1 := sin(vx * TAU * 2.0 + vy * 3.2) * 0.22
			var w2 := sin(vx * TAU * 4.0 - vy * 6.5 + 0.9) * 0.14
			var w3 := cos(vx * TAU * 7.0 + vy * 9.0) * 0.08
			var v := clampf(0.56 + fiber + w1 + w2 + w3, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return ImageTexture.create_from_image(img)


static func build_crater_tex() -> ImageTexture:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s - 1) * 0.5
	var cracks: Array[float] = [0.18, 1.05, 1.92, 2.86, 3.74, 4.68, 5.52]
	for y in range(s):
		for x in range(s):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			if ang < 0.0:
				ang += TAU
			var edge_warp := 0.84 + 0.12 * sin(ang * 5.0 + 0.7) + 0.06 * cos(ang * 9.0)
			var mask := clampf(1.0 - smoothstep(edge_warp - 0.22, edge_warp, r), 0.0, 1.0)
			var scorch := clampf((1.0 - smoothstep(0.10, 0.86, r)) * (0.72 + 0.28 * sin(dx * 15.0) * cos(dy * 15.0)), 0.0, 1.0)
			var crack_v := clampf(1.0 - smoothstep(0.0, 0.28, r), 0.0, 1.0)
			for ca in cracks:
				var da := absf(wrapf(ang - ca + sin(r * 9.0 + ca * 3.0) * 0.09, -PI, PI))
				var line := (1.0 - smoothstep(0.025, 0.085, da)) * (1.0 - smoothstep(0.45, 0.84, r))
				crack_v = maxf(crack_v, line)
			img.set_pixel(x, y, Color(scorch, crack_v, mask, 1.0))
	return ImageTexture.create_from_image(img)


static func build_glow_tex() -> ImageTexture:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var half := float(s - 1) * 0.5
	for y in range(s):
		for x in range(s):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var v := pow(clampf(1.0 - r, 0.0, 1.0), 2.3)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, v))
	return ImageTexture.create_from_image(img)
