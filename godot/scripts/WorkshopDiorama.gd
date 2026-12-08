class_name WorkshopDiorama
extends Node3D

var _leaves_mm: MultiMeshInstance3D
var _leaves_data: Array[Dictionary] = []
var _leaves_t := 0.0

var _paper_mats: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []
var _flames: Array[Node3D] = []
var _popup_flaps: Array[Dictionary] = []
var _smoke_puffs: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _bunting_nodes: Array[Node3D] = []

var _windmill_blades: Node3D = null
var _clock_hand_h: MeshInstance3D = null
var _clock_hand_m: MeshInstance3D = null
var _current_leak: Color = Color("#8f5034")
var _world_t := 0.0

func _ready() -> void:
	_build_workshop_backdrop()
	_build_sky_rays()
	_build_falling_leaves()
	_build_smoke_puffs()
	_build_origami_birds()

func _register_flap(node: Node3D, size_h: float, sway_amp: float = 0.0, rot_y: float = 0.0) -> void:
	var f := PaperMotion.FlapSpring.new()
	f.init(clampf(size_h / 3.2, 0.14, 0.68), randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 1.0)
	_popup_flaps.append({
		"node": node,
		"flap": f,
		"rot_y": rot_y,
		"sway_amp": sway_amp,
		"sway_phase": randf() * TAU,
	})

func trigger_popup_choreography() -> void:
	for i in range(_popup_flaps.size()):
		var entry: Dictionary = _popup_flaps[i]
		var nd: Node3D = entry["node"]
		var f: PaperMotion.FlapSpring = entry["flap"]
		var dist := Vector2(nd.position.x - 3.0, nd.position.z).length()
		var delay := clampf(dist * 0.032 + float(i % 5) * 0.015, 0.02, 0.68)
		f.init(0.38, randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 0.0)
		f.set_target(1, delay)
		nd.rotation.x = f.get_fold_angle(-PI * 0.48)

func apply_mood(preset: Dictionary) -> void:
	var leak: Color = preset.get("leak", Color("#8f5034"))
	_current_leak = leak
	var leak_v := Vector3(leak.r, leak.g, leak.b)
	for sm in _paper_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("leak_color", leak_v)
	var l_energy := float(preset.get("lamp_energy", 0.92))
	for pl in _lamps:
		if is_instance_valid(pl):
			pl.light_energy = l_energy

func _build_workshop_backdrop() -> void:
	var village := Node3D.new()
	village.name = "PapercraftVillageDiorama"
	add_child(village)

	# 1. Warm Cream Flagstone Sidewalks framing the cobblestone avenue (Baker Street 221B feel!)
	var sidewalk_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#e8decb")), Vector2(14.0, 2.0), _current_leak)
	var curb_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color("#cfc2ab")), Vector2(16.0, 1.0), _current_leak)
	for side_z: float in [-4.55, 4.55]:
		var sw := MeshInstance3D.new()
		var swm := BoxMesh.new()
		swm.size = Vector3(26.0, 0.07, 2.15)
		sw.mesh = swm
		sw.material_override = sidewalk_mat
		sw.position = Vector3(3.6, 0.035, side_z)
		village.add_child(sw)

		var curb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(26.0, 0.09, 0.14)
		curb.mesh = cm
		curb.material_override = curb_mat
		curb.position = Vector3(3.6, 0.045, side_z + (1.05 if side_z < 0.0 else -1.05))
		village.add_child(curb)

	# 2. Stepped Layered Paper Horizon Hills behind the village skyline
	var ridge_specs := [
		[-8.2, "#7e8a7d", 3.4, 46.0, 0.02],
		[-7.1, "#9aa389", 2.4, 42.0, -0.02],
	]
	for rs in ridge_specs:
		var r_tex := PixelHeroArt.get_washi_paper_texture(Color(str(rs[1])))
		var r_mat := PapercraftBuilder.make_card_shader_mat(r_tex, _current_leak)
		var r_mesh := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(rs[3]), float(rs[2]))
		r_mesh.mesh = qm
		r_mesh.material_override = r_mat
		r_mesh.position = Vector3(3.2, float(rs[2]) * 0.42, float(rs[0]))
		r_mesh.rotation.z = float(rs[4])
		r_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		village.add_child(r_mesh)

	# 3. Picturesque Row of 3D Baker-Street Papercraft Townhouses & Artisan Shops!
	# [pos, size, wall_hex, roof_hex, awning_hex, floors, rot_y]
	var houses := [
		[Vector3(-4.5, 0.07, -5.2), Vector3(1.95, 2.35, 1.45), "#c57659", "#4f5866", "#d94e4e", 3, 0.08],
		[Vector3(-2.3, 0.07, -5.3), Vector3(2.05, 1.95, 1.40), "#d9b073", "#5c6473", "#3a8d7a", 2, 0.02],
		[Vector3(0.0,  0.07, -5.25), Vector3(2.20, 2.55, 1.50), "#b8684c", "#47505e", "#c94c4c", 3, 0.0],
		[Vector3(2.45, 0.07, -5.3), Vector3(2.10, 2.15, 1.45), "#e0cca6", "#6b5447", "#2b6cb0", 2, 0.0],
		[Vector3(4.80, 0.07, -5.2), Vector3(2.30, 2.45, 1.50), "#c88160", "#4d5663", "#d65145", 3, 0.0],
		[Vector3(7.30, 0.07, -5.3), Vector3(2.15, 2.05, 1.42), "#c2c9b0", "#55606e", "#d49b3b", 2, -0.02],
		[Vector3(9.65, 0.07, -5.2), Vector3(2.15, 2.35, 1.48), "#b97356", "#46515e", "#3b7a75", 3, -0.06],
		# Side village cottages framing left & right avenue entrances
		[Vector3(-5.2, 0.07, -1.6), Vector3(1.55, 1.85, 1.75), "#d8b47c", "#596270", "#d94e4e", 2, 1.42],
		[Vector3(12.2, 0.07, -1.8), Vector3(1.65, 2.05, 1.80), "#c6795c", "#4b5563", "#3a8d7a", 2, -1.45],
		[Vector3(12.1, 0.07, 1.9),  Vector3(1.55, 1.75, 1.65), "#dfd0b2", "#5e5047", "#d49b3b", 2, -1.52],
	]
	for hs in houses:
		var th := PapercraftBuilder.build_village_townhouse(hs[1], str(hs[2]), str(hs[3]), str(hs[4]), int(hs[5]), _current_leak)
		th.position = hs[0]
		th.rotation.y = float(hs[6])
		village.add_child(th)
		_register_flap(th, (hs[1] as Vector3).y, 0.0, float(hs[6]))

	# Clockface mounted on tall center-left townhouse gable + Windmill Accent on right atelier
	var clock_dial := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.28; dm.bottom_radius = 0.28; dm.height = 0.04
	clock_dial.mesh = dm
	clock_dial.material_override = PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(Color("#fbf4e4")), Vector2.ONE, _current_leak)
	clock_dial.rotation.x = PI * 0.5
	clock_dial.position = Vector3(0.0, 2.86, -4.46)
	village.add_child(clock_dial)
	var hand_mat := StandardMaterial3D.new()
	hand_mat.albedo_color = Color("#2e221b")
	hand_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_clock_hand_h = MeshInstance3D.new()
	var hbm := BoxMesh.new(); hbm.size = Vector3(0.035, 0.16, 0.02)
	_clock_hand_h.mesh = hbm; _clock_hand_h.material_override = hand_mat
	_clock_hand_h.position = Vector3(0.0, 2.86, -4.43)
	village.add_child(_clock_hand_h)
	_clock_hand_m = MeshInstance3D.new()
	var mbm := BoxMesh.new(); mbm.size = Vector3(0.025, 0.22, 0.02)
	_clock_hand_m.mesh = mbm; _clock_hand_m.material_override = hand_mat
	_clock_hand_m.position = Vector3(0.0, 2.86, -4.42)
	village.add_child(_clock_hand_m)

	# Cozy Forge Brazier Flame near right workshop
	var mill_flame := PapercraftBuilder.build_paper_flame(0.55)
	mill_flame.position = Vector3(11.15, 0.12, -3.95)
	village.add_child(mill_flame)
	_flames.append(mill_flame)

	# 4. 3D Layered Origami Village Trees (Warm Sage, Olive & Autumn Gold!)
	var tree_specs := [
		[Vector3(-3.5, 0.07, -4.1), 1.48, "#6f8c64"],
		[Vector3(-5.0, 0.07, 1.3),  1.62, "#879c63"],
		[Vector3(-4.2, 0.07, 3.6),  1.38, "#c98b49"],
		[Vector3(1.2,  0.07, -4.05), 1.32, "#759168"],
		[Vector3(6.1,  0.07, -4.05), 1.42, "#c28648"],
		[Vector3(10.8, 0.07, -4.05), 1.50, "#68855f"],
		[Vector3(12.0, 0.07, 3.7),  1.58, "#809860"],
		[Vector3(1.5,  0.07, 4.35), 1.26, "#789668"],
		[Vector3(6.8,  0.07, 4.40), 1.35, "#c98b49"],
		[Vector3(9.8,  0.07, 4.30), 1.28, "#6e8b62"],
	]
	for ts in tree_specs:
		var tr := PapercraftBuilder.build_village_tree(float(ts[1]), str(ts[2]), _current_leak)
		tr.position = ts[0]
		village.add_child(tr)
		_register_flap(tr, float(ts[1]), 0.014)

	# 5. Charming 3D Folded Victorian Paper Carriages & Sidewalk Crates/Luggage!
	var carriage_a := PapercraftBuilder.build_village_carriage(_current_leak)
	carriage_a.position = Vector3(3.6, 0.02, -3.92)
	carriage_a.rotation.y = 0.06
	village.add_child(carriage_a)
	_register_flap(carriage_a, 0.95, 0.0, 0.06)

	var carriage_b := PapercraftBuilder.build_village_carriage(_current_leak)
	carriage_b.position = Vector3(-4.5, 0.02, 2.55)
	carriage_b.rotation.y = 1.22
	village.add_child(carriage_b)
	_register_flap(carriage_b, 0.95, 0.0, 1.22)

	var crate_specs := [
		[Vector3(-1.3, 0.07, -4.15), Vector3(0.42, 0.34, 0.42), "#b88250", 0.2],
		[Vector3(8.5,  0.07, -4.10), Vector3(0.48, 0.36, 0.44), "#a86b49", -0.15],
		[Vector3(4.3,  0.07, 4.30),  Vector3(0.52, 0.38, 0.44), "#b88250", 0.12],
		[Vector3(-0.6, 0.07, 4.25),  Vector3(0.44, 0.34, 0.44), "#8c5b3e", -0.25],
	]
	for cs in crate_specs:
		var cmat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color(str(cs[2]))), Vector2.ONE, _current_leak)
		var bx := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = cs[1]
		bx.mesh = bm; bx.material_override = cmat
		bx.position = (cs[0] as Vector3) + Vector3(0.0, (cs[1] as Vector3).y * 0.5, 0.0)
		bx.rotation.y = float(cs[3])
		bx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		village.add_child(bx)

	# 6. Vintage Iron-and-Paper Village Streetlamps + Warm Amber Light Pools!
	var lamp_spots: Array[Vector3] = [
		Vector3(-3.8, 0.07, -3.55),
		Vector3(0.7,  0.07, -3.55),
		Vector3(5.4,  0.07, -3.55),
		Vector3(10.0, 0.07, -3.55),
		Vector3(-1.8, 0.07, 3.65),
		Vector3(4.8,  0.07, 3.65),
		Vector3(10.6, 0.07, 3.55),
	]
	for lp: Vector3 in lamp_spots:
		var l_root := PapercraftBuilder.build_village_lamp(_current_leak)
		l_root.position = lp
		village.add_child(l_root)
		_register_flap(l_root, 1.95, 0.0)

		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffd58c")
		pl.light_energy = 0.92
		pl.omni_range = 4.8
		pl.omni_attenuation = 1.6
		pl.position = lp + Vector3(0.0, 1.95, 0.15)
		village.add_child(pl)
		_lamps.append(pl)

	# 7. Cozy Festival Paper Bunting Pennants across the Village Street
	var bunting_cols := [Color("#d95b43"), Color("#ecc054"), Color("#4ea295"), Color("#f5ecda")]
	for bi in range(11):
		var b_node := Node3D.new()
		var bx := -3.2 + float(bi) * 1.32
		var sag := sin(float(bi) / 10.0 * PI) * 0.38
		b_node.position = Vector3(bx, 3.15 - sag, -4.10)
		var tri := MeshInstance3D.new()
		var pm := PrismMesh.new(); pm.size = Vector3(0.24, 0.30, 0.02)
		tri.mesh = pm
		tri.material_override = PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_washi_paper_texture(bunting_cols[bi % bunting_cols.size()]), Vector2.ONE, _current_leak)
		tri.rotation.x = PI
		b_node.add_child(tri)
		village.add_child(b_node)
		_bunting_nodes.append(b_node)

	PapercraftBuilder.collect_paper_mats(village, _paper_mats)

func _build_sky_rays() -> void:
	var sh := load("res://scripts/sun_shaft.gdshader") as Shader
	if sh == null:
		return
	var rays_root := Node3D.new()
	rays_root.name = "VolumetricSunShafts"
	add_child(rays_root)

	var ray_specs: Array[Array] = [
		[Vector3(-2.6, 3.8, -1.8), Vector2(2.6, 8.2), Color(1.0, 0.94, 0.78, 0.11)],
		[Vector3(1.6, 4.0, -2.0), Vector2(3.4, 9.2), Color(1.0, 0.94, 0.78, 0.10)],
		[Vector3(5.8, 4.2, -1.8), Vector2(3.8, 9.6), Color(1.0, 0.92, 0.74, 0.11)],
		[Vector3(9.4, 3.9, -1.5), Vector2(3.0, 8.8), Color(1.0, 0.94, 0.80, 0.09)],
	]
	for spec: Array in ray_specs:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = spec[1]
		mi.mesh = qm
		var smat := ShaderMaterial.new()
		smat.shader = sh
		smat.set_shader_parameter("ray_color", spec[2])
		smat.set_shader_parameter("shimmer_speed", randf_range(0.35, 0.65))
		mi.material_override = smat
		mi.position = spec[0]
		mi.rotation = Vector3(deg_to_rad(-16.0), deg_to_rad(18.0), deg_to_rad(-34.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rays_root.add_child(mi)

func _build_falling_leaves() -> void:
	var count := 42
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = count

	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.11)
	mm.mesh = qm

	var lmat := StandardMaterial3D.new()
	lmat.vertex_color_use_as_albedo = true
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lmat.roughness = 0.94
	lmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_leaves_mm = MultiMeshInstance3D.new()
	_leaves_mm.multimesh = mm
	_leaves_mm.material_override = lmat
	_leaves_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_leaves_mm)

	var palette: Array[Color] = [
		Color("#d96b43"), Color("#e8a848"), Color("#6d9f71"),
		Color("#f3e7cf"), Color("#c94e4e"), Color("#8fb996")
	]
	_leaves_data.clear()
	for i: int in range(count):
		mm.set_instance_color(i, palette[i % palette.size()])
		_leaves_data.append({
			"base_x": randf_range(-5.5, 12.0),
			"y": randf_range(0.4, 6.2),
			"base_z": randf_range(-4.5, 4.2),
			"fall_spd": randf_range(0.32, 0.62),
			"phase": randf() * TAU,
			"omega": randf_range(1.6, 3.2),
			"slip": randf_range(0.45, 0.95),
			"roll_spd": randf_range(0.9, 2.2),
			"sc": randf_range(0.75, 1.30),
		})

func _build_smoke_puffs() -> void:
	var origins := [Vector3(0.6, 3.45, -5.42), Vector3(5.4, 3.35, -5.38), Vector3(10.2, 3.25, -5.38)]
	var smoke_tex := PixelHeroArt.get_washi_paper_texture(Color("#f2ece2"))
	for oi in range(origins.size()):
		for pi in range(4):
			var puff := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.24, 0.20, 0.04)
			puff.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = smoke_tex
			mat.albedo_color = Color(0.95, 0.92, 0.88, 0.65)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 1.0
			mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			puff.material_override = mat
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(puff)
			_smoke_puffs.append({
				"node": puff,
				"mat": mat,
				"origin": origins[oi],
				"phase": float(pi) * 0.25,
				"speed": 0.22 + float(oi) * 0.04,
			})

func _build_origami_birds() -> void:
	var bird_cols := ["#f5ebd4", "#f0b86e", "#a2d2cd"]
	for i in range(3):
		var b := PapercraftBuilder.build_origami_bird(bird_cols[i], _current_leak)
		add_child(b)
		PapercraftBuilder.collect_paper_mats(b, _paper_mats)
		_birds.append({
			"node": b,
			"wing_l": b.get_node("WingL"),
			"wing_r": b.get_node("WingR"),
			"phase": float(i) * 2.1,
			"center": Vector3(2.8 + float(i) * 1.4, 4.1 + float(i) * 0.35, -1.6),
			"rx": 3.4 + float(i) * 0.9,
			"rz": 1.8 + float(i) * 0.5,
			"speed": 0.42 + float(i) * 0.08,
		})

func _process(delta: float) -> void:
	_world_t += delta
	if _windmill_blades != null:
		_windmill_blades.rotation.z += delta * 0.85
	if _clock_hand_h != null:
		_clock_hand_h.rotation.z = -_world_t * 0.12
	if _clock_hand_m != null:
		_clock_hand_m.rotation.z = -_world_t * 0.75

	for fi in range(_flames.size()):
		var fl: Node3D = _flames[fi]
		if is_instance_valid(fl):
			var wob := 1.0 + sin(_world_t * 11.0 + float(fi) * 1.7) * 0.12
			fl.scale = Vector3(0.55, 0.55 * wob, 0.55)
			fl.rotation.z = sin(_world_t * 8.3 + float(fi)) * 0.09

	for pf in _popup_flaps:
		var f: PaperMotion.FlapSpring = pf["flap"]
		var nd: Node3D = pf["node"]
		if not is_instance_valid(nd):
			continue
		var sway_amp := float(pf["sway_amp"])
		if not f.still:
			f.step_dt(delta)
			nd.rotation.x = f.get_fold_angle(-PI * 0.48)
		elif sway_amp > 0.0:
			nd.rotation.x = sin(_world_t * 1.65 + float(pf["sway_phase"])) * sway_amp
			nd.rotation.z = cos(_world_t * 1.15 + float(pf["sway_phase"])) * sway_amp * 0.5

	for bi in range(_bunting_nodes.size()):
		var bn: Node3D = _bunting_nodes[bi]
		if is_instance_valid(bn):
			bn.rotation.x = sin(_world_t * 2.1 + float(bi) * 0.55) * 0.14

	for sp in _smoke_puffs:
		var t_p := fmod(_world_t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var nd: MeshInstance3D = sp["node"]
		var mat: StandardMaterial3D = sp["mat"]
		var org: Vector3 = sp["origin"]
		nd.position = org + Vector3(sin(t_p * TAU) * 0.22 + t_p * 0.48, t_p * 1.85, cos(t_p * 4.0) * 0.12)
		nd.rotation.z = t_p * 1.4
		var sc := 0.45 + t_p * 1.15
		nd.scale = Vector3(sc, sc, 1.0)
		mat.albedo_color.a = (1.0 - t_p) * 0.60

	for bd in _birds:
		var nd: Node3D = bd["node"]
		var ang := _world_t * float(bd["speed"]) + float(bd["phase"])
		var c: Vector3 = bd["center"]
		var rx := float(bd["rx"])
		var rz := float(bd["rz"])
		var nx := c.x + cos(ang) * rx
		var nz := c.z + sin(ang * 2.0) * rz * 0.55
		var ny := c.y + sin(ang * 1.5) * 0.25
		var dx := -sin(ang) * rx * float(bd["speed"])
		var dz := cos(ang * 2.0) * rz * 1.1 * float(bd["speed"])
		nd.position = Vector3(nx, ny, nz)
		nd.rotation.y = atan2(dx, dz)
		nd.rotation.z = -sin(ang) * 0.18
		var flap_a := sin(_world_t * 8.5 + float(bd["phase"])) * 0.52
		(bd["wing_l"] as Node3D).rotation.z = flap_a
		(bd["wing_r"] as Node3D).rotation.z = -flap_a

func step_leaves(delta: float) -> void:
	if _leaves_mm == null or _leaves_data.is_empty():
		return
	_leaves_t += delta
	var mm := _leaves_mm.multimesh
	var wind_x := sin(_leaves_t * 0.35) * 0.25
	for i: int in range(_leaves_data.size()):
		var lf: Dictionary = _leaves_data[i]
		lf["y"] = float(lf["y"]) - float(lf["fall_spd"]) * delta
		if float(lf["y"]) < 0.30:
			lf["y"] = randf_range(5.4, 6.6)
			lf["base_x"] = randf_range(-5.5, 12.0)
			lf["base_z"] = randf_range(-4.5, 4.2)
		var omega := float(lf["omega"])
		var angle := float(lf["phase"]) + omega * _leaves_t
		var side_off := -(float(lf["slip"]) / omega) * cos(angle)
		var pos := Vector3(
			float(lf["base_x"]) + side_off + wind_x * (6.2 - float(lf["y"])) * 0.18,
			float(lf["y"]),
			float(lf["base_z"]) + sin(angle * 0.65) * 0.35
		)
		var b := Basis.from_euler(Vector3(angle, _leaves_t * float(lf["roll_spd"]), sin(angle) * 0.85))
		b = b.scaled(Vector3.ONE * float(lf["sc"]))
		mm.set_instance_transform(i, Transform3D(b, pos))
