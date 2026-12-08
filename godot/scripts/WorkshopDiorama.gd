class_name WorkshopDiorama
extends Node3D

var _leaves_mm: MultiMeshInstance3D
var _leaves_data: Array[Dictionary] = []
var _leaves_t := 0.0

var _paper_mats: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []
var _flames: Array[Node3D] = []
var _sway_props: Array[Dictionary] = []
var _smoke_puffs: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _bunting_nodes: Array[Node3D] = []

var _current_leak: Color = Color("#3e3a36")
var _world_t := 0.0

func _ready() -> void:
	_build_workshop_backdrop()
	_build_sky_rays()
	_build_falling_leaves()
	_build_smoke_puffs()
	_build_origami_birds()

func trigger_popup_choreography() -> void:
	# Keep all village buildings standing crisp & upright (zero flat-lying bug!)
	pass

func apply_mood(preset: Dictionary) -> void:
	var leak: Color = preset.get("leak", Color("#3e3a36"))
	_current_leak = leak
	var leak_v := Vector3(leak.r, leak.g, leak.b)
	for sm in _paper_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("leak_color", leak_v)
	var l_energy := float(preset.get("lamp_energy", 0.22))
	for pl in _lamps:
		if is_instance_valid(pl):
			pl.light_energy = l_energy

func _spawn_village_prop(parent: Node3D, pname: String, pos: Vector3, height_m: float, rot_y: float = 0.0, sway_amp: float = 0.0) -> Node3D:
	var tex := PixelHeroArt.get_village_prop_texture(pname)
	if tex == null:
		return null
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	# Soft grounded contact shadow beneath each papercraft building/prop
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = height_m * 0.34
	cm.bottom_radius = height_m * 0.36
	cm.height = 0.008
	sh.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.10, 0.09, 0.08, 0.30)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.position.y = 0.008
	root.add_child(sh)

	var card := PapercraftBuilder.build_thick_cutout(tex, height_m, _current_leak, 0.036)
	root.add_child(card)
	parent.add_child(root)
	if sway_amp > 0.0:
		_sway_props.append({"node": root, "amp": sway_amp, "phase": randf() * TAU})
	return root

func _build_workshop_backdrop() -> void:
	var village := Node3D.new()
	village.name = "PapercraftVillageDiorama"
	add_child(village)

	# 1. Neutral Cream Flagstone Sidewalks framing the cobblestone street (zero yellow cast!)
	var sidewalk_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_village_cobblestone_texture(), Vector2(14.0, 1.4), _current_leak, Color("#d8cfc0"))
	var curb_mat := PapercraftBuilder.make_ground_shader_mat(PixelHeroArt.get_kraft_cardboard_texture(Color("#b6a996")), Vector2(16.0, 1.0), _current_leak)
	for side_z: float in [-4.55, 4.55]:
		var sw := MeshInstance3D.new()
		var swm := BoxMesh.new()
		swm.size = Vector3(26.0, 0.06, 2.15)
		sw.mesh = swm
		sw.material_override = sidewalk_mat
		sw.position = Vector3(3.6, 0.03, side_z)
		village.add_child(sw)

		var curb := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(26.0, 0.08, 0.14)
		curb.mesh = cm
		curb.material_override = curb_mat
		curb.position = Vector3(3.6, 0.04, side_z + (1.05 if side_z < 0.0 else -1.05))
		village.add_child(curb)

	# 2. Hand-Painted Baker Street 221B Papercraft Village Skyline (standing upright, crisp watercolor-ink!)
	_spawn_village_prop(village, "village_clocktower", Vector3(-4.5, 0.06, -5.05), 3.35, 0.10)
	_spawn_village_prop(village, "village_bakery",     Vector3(-2.1, 0.06, -5.10), 2.85, 0.04)
	_spawn_village_prop(village, "village_bookshop",   Vector3(0.55, 0.06, -5.05), 2.70, 0.02)
	_spawn_village_prop(village, "village_atelier",    Vector3(3.25, 0.06, -5.05), 2.75, 0.0)
	_spawn_village_prop(village, "village_cafe",       Vector3(6.00, 0.06, -5.05), 2.80, -0.02)
	_spawn_village_prop(village, "village_windmill",   Vector3(8.65, 0.06, -5.10), 2.95, -0.04)
	_spawn_village_prop(village, "village_cottage",    Vector3(11.1, 0.06, -4.95), 2.65, -0.10)

	# Side village facades framing left & right edges of the street
	_spawn_village_prop(village, "village_cottage",    Vector3(-5.1, 0.06, -1.65), 2.40, 0.28)
	_spawn_village_prop(village, "village_bookshop",   Vector3(12.2, 0.06, -1.55), 2.50, -0.28)
	_spawn_village_prop(village, "village_cafe",       Vector3(12.1, 0.06, 2.05),  2.35, -0.32)

	# 3. Hand-Painted Layered Cut-Paper Village Trees (Sage & Autumn Maple)
	_spawn_village_prop(village, "village_trees_green", Vector3(-3.3, 0.06, -4.15), 1.65, 0.0, 0.012)
	_spawn_village_prop(village, "village_tree_autumn", Vector3(1.90, 0.06, -4.10), 1.58, 0.0, 0.012)
	_spawn_village_prop(village, "village_trees_green", Vector3(7.35, 0.06, -4.15), 1.68, 0.0, 0.012)
	_spawn_village_prop(village, "village_tree_autumn", Vector3(-4.8, 0.06, 1.35),  1.72, 0.0, 0.012)
	_spawn_village_prop(village, "village_trees_green", Vector3(-3.9, 0.06, 3.85),  1.48, 0.0, 0.012)
	_spawn_village_prop(village, "village_tree_autumn", Vector3(1.85, 0.06, 4.30),  1.40, 0.0, 0.012)
	_spawn_village_prop(village, "village_trees_green", Vector3(7.60, 0.06, 4.35),  1.45, 0.0, 0.012)
	_spawn_village_prop(village, "village_tree_autumn", Vector3(11.9, 0.06, 3.75),  1.58, 0.0, 0.012)

	# 4. Vintage Paper Carriages & Sidewalk Luggage / Postbox Clusters
	_spawn_village_prop(village, "village_carriage", Vector3(4.55, 0.02, -3.88), 1.48, 0.0)
	_spawn_village_prop(village, "village_carriage", Vector3(-4.3, 0.02, 2.75),  1.42, 0.18)
	_spawn_village_prop(village, "village_luggage",  Vector3(-0.7, 0.06, -4.15), 0.95, 0.0)
	_spawn_village_prop(village, "village_luggage",  Vector3(9.85, 0.06, -4.10), 0.98, 0.0)
	_spawn_village_prop(village, "village_luggage",  Vector3(4.65, 0.06, 4.25),  0.92, 0.0)

	# 5. Vintage Iron-and-Brass Papercraft Streetlamps (subtle accent glow, zero yellow blowout!)
	var lamp_spots: Array[Vector3] = [
		Vector3(-3.7, 0.06, -3.65),
		Vector3(0.95, 0.06, -3.65),
		Vector3(5.65, 0.06, -3.65),
		Vector3(10.3, 0.06, -3.65),
		Vector3(-1.3, 0.06, 3.75),
		Vector3(5.85, 0.06, 3.75),
	]
	for lp: Vector3 in lamp_spots:
		_spawn_village_prop(village, "village_lamp", lp, 1.95, 0.0)
		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffe6bd")
		pl.light_energy = 0.22
		pl.omni_range = 2.6
		pl.omni_attenuation = 1.8
		pl.position = lp + Vector3(0.0, 1.85, 0.15)
		village.add_child(pl)
		_lamps.append(pl)

	# Subtle paper forge flame accent near workshop
	var mill_flame := PapercraftBuilder.build_paper_flame(0.42)
	mill_flame.position = Vector3(11.0, 0.12, -3.85)
	village.add_child(mill_flame)
	_flames.append(mill_flame)

	# 6. Overhead Festival Paper Bunting Pennants
	var bunting_cols := [Color("#d95b43"), Color("#ecc054"), Color("#4ea295"), Color("#f5ecda")]
	for bi in range(11):
		var b_node := Node3D.new()
		var bx := -3.2 + float(bi) * 1.32
		var sag := sin(float(bi) / 10.0 * PI) * 0.36
		b_node.position = Vector3(bx, 3.15 - sag, -4.15)
		var tri := MeshInstance3D.new()
		var pm := PrismMesh.new(); pm.size = Vector3(0.22, 0.28, 0.02)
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
		[Vector3(-2.6, 3.8, -1.8), Vector2(2.4, 7.6), Color(1.0, 0.98, 0.94, 0.045)],
		[Vector3(2.4,  4.0, -2.0), Vector2(3.0, 8.2), Color(1.0, 0.98, 0.94, 0.040)],
		[Vector3(7.6,  3.9, -1.8), Vector2(2.8, 7.8), Color(1.0, 0.98, 0.94, 0.040)],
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
	var count := 36
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = count

	var qm := QuadMesh.new()
	qm.size = Vector2(0.15, 0.10)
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
			"sc": randf_range(0.75, 1.25),
		})

func _build_smoke_puffs() -> void:
	var origins := [Vector3(-2.4, 2.95, -5.08), Vector3(3.4, 2.85, -5.05), Vector3(6.1, 2.88, -5.05)]
	var smoke_tex := PixelHeroArt.get_washi_paper_texture(Color("#f2ece2"))
	for oi in range(origins.size()):
		for pi in range(4):
			var puff := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.22, 0.18, 0.04)
			puff.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = smoke_tex
			mat.albedo_color = Color(0.95, 0.93, 0.90, 0.58)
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

	for fi in range(_flames.size()):
		var fl: Node3D = _flames[fi]
		if is_instance_valid(fl):
			var wob := 1.0 + sin(_world_t * 11.0 + float(fi) * 1.7) * 0.12
			fl.scale = Vector3(0.42, 0.42 * wob, 0.42)
			fl.rotation.z = sin(_world_t * 8.3 + float(fi)) * 0.08

	for sw in _sway_props:
		var nd: Node3D = sw["node"]
		if is_instance_valid(nd):
			var amp := float(sw["amp"])
			nd.rotation.z = sin(_world_t * 1.6 + float(sw["phase"])) * amp

	for bi in range(_bunting_nodes.size()):
		var bn: Node3D = _bunting_nodes[bi]
		if is_instance_valid(bn):
			bn.rotation.x = sin(_world_t * 2.1 + float(bi) * 0.55) * 0.14

	for sp in _smoke_puffs:
		var t_p := fmod(_world_t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var nd: MeshInstance3D = sp["node"]
		var mat: StandardMaterial3D = sp["mat"]
		var org: Vector3 = sp["origin"]
		nd.position = org + Vector3(sin(t_p * TAU) * 0.20 + t_p * 0.42, t_p * 1.75, cos(t_p * 4.0) * 0.10)
		nd.rotation.z = t_p * 1.4
		var sc := 0.45 + t_p * 1.10
		nd.scale = Vector3(sc, sc, 1.0)
		mat.albedo_color.a = (1.0 - t_p) * 0.55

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
