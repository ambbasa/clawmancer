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

var _current_leak: Color = Color("#56628e")
var _world_t := 0.0

func _ready() -> void:
	_build_workshop_backdrop()
	_build_sky_rays()
	_build_falling_leaves()
	_build_smoke_puffs()
	_build_origami_birds()

func _register_flap(node: Node3D, size_h: float, sway_amp: float = 0.0) -> void:
	var f := PaperMotion.FlapSpring.new()
	f.init(clampf(size_h / 3.2, 0.14, 0.68), randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 1.0)
	_popup_flaps.append({
		"node": node,
		"flap": f,
		"sway_amp": sway_amp,
		"sway_phase": randf() * TAU,
	})

func trigger_popup_choreography() -> void:
	for i in range(_popup_flaps.size()):
		var entry: Dictionary = _popup_flaps[i]
		var nd: Node3D = entry["node"]
		var f: PaperMotion.FlapSpring = entry["flap"]
		var dist := Vector2(nd.position.x - 3.0, nd.position.z).length()
		var delay := clampf(dist * 0.030 + float(i % 5) * 0.015, 0.02, 0.64)
		f.init(0.38, randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 0.0)
		f.set_target(1, delay)
		nd.rotation.x = f.get_fold_angle(-PI * 0.48)

func apply_mood(preset: Dictionary) -> void:
	var leak: Color = preset.get("leak", Color("#56628e"))
	_current_leak = leak
	var leak_v := Vector3(leak.r, leak.g, leak.b)
	for sm in _paper_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("leak_color", leak_v)
	var l_energy := float(preset.get("lamp_energy", 0.78))
	for pl in _lamps:
		if is_instance_valid(pl):
			pl.light_energy = l_energy

func _spawn_studio_prop(parent: Node3D, prop_name: String, pos: Vector3, height_m: float, rot_y: float = 0.0, is_cross: bool = false, sway_amp: float = 0.0) -> Node3D:
	var tex := PixelHeroArt.get_prop_texture(prop_name)
	if tex == null:
		return null
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y

	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = height_m * 0.34
	cm.bottom_radius = height_m * 0.34
	cm.height = 0.008
	sh.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.08, 0.10, 0.20, 0.40)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.position.y = 0.006
	root.add_child(sh)

	var piece := PapercraftBuilder.build_slotted_cross(tex, height_m, _current_leak) if is_cross else PapercraftBuilder.build_thick_cutout(tex, height_m, _current_leak, 0.026)
	root.add_child(piece)
	parent.add_child(root)
	_register_flap(root, height_m, sway_amp)
	return root

func _build_workshop_backdrop() -> void:
	var factory := Node3D.new()
	factory.name = "PapercraftFactoryDiorama"
	add_child(factory)

	# 1. Back Skyline: All 14 studio hand-painted papercraft props as thick shaded standees
	_spawn_studio_prop(factory, "clocktower", Vector3(-4.9, 0.0, -5.4), 3.15, 0.12)
	_spawn_studio_prop(factory, "paper_trees", Vector3(-2.3, 0.0, -4.9), 1.65, 0.25, true, 0.016)
	_spawn_studio_prop(factory, "windmill", Vector3(0.8, 0.0, -5.6), 2.95, 0.06)
	_spawn_studio_prop(factory, "station", Vector3(4.5, 0.0, -5.3), 2.55, -0.05)
	_spawn_studio_prop(factory, "paper_train", Vector3(7.6, 0.0, -4.9), 1.95, -0.08)
	var mill_root := _spawn_studio_prop(factory, "paper_mill", Vector3(11.0, 0.0, -5.5), 2.85, -0.14)
	if mill_root != null:
		var mill_flame := PapercraftBuilder.build_paper_flame(0.60)
		mill_flame.position = Vector3(-0.55, 0.06, 0.18)
		mill_root.add_child(mill_flame)
		_flames.append(mill_flame)

	# 2. Left Yard & Approach Framing (workshop warehouse, machines, trucks, trees, signs)
	_spawn_studio_prop(factory, "warehouse", Vector3(-5.6, 0.0, -3.5), 2.25, 0.22)
	_spawn_studio_prop(factory, "paper_trees", Vector3(-5.2, 0.0, -1.8), 1.55, 0.45, true, 0.016)
	_spawn_studio_prop(factory, "machine", Vector3(-5.4, 0.0, -0.2), 1.65, 0.18)
	_spawn_studio_prop(factory, "paper_truck", Vector3(-5.0, 0.0, 1.3), 1.45, 0.14)
	_spawn_studio_prop(factory, "signs", Vector3(-4.6, 0.0, 2.7), 1.00, 0.16)

	# 3. Mid-Back Storytelling Row (crates, conveyor, bridge, trees)
	_spawn_studio_prop(factory, "crates", Vector3(2.4, 0.0, -4.20), 1.15, 0.10)
	_spawn_studio_prop(factory, "bridge", Vector3(4.1, 0.0, -4.15), 1.35, 0.04)
	_spawn_studio_prop(factory, "conveyor", Vector3(6.2, 0.0, -4.25), 1.85, -0.06)
	_spawn_studio_prop(factory, "paper_trees", Vector3(9.1, 0.0, -4.20), 1.50, 0.18, true, 0.016)

	# 4. Right Convoy & Industrial Approach
	_spawn_studio_prop(factory, "conveyor", Vector3(12.2, 0.0, -2.2), 1.95, -0.20)
	_spawn_studio_prop(factory, "machine", Vector3(12.4, 0.0, -0.5), 1.75, -0.18)
	_spawn_studio_prop(factory, "paper_truck", Vector3(12.0, 0.0, 1.1), 1.55, -0.14)
	_spawn_studio_prop(factory, "paper_trees", Vector3(12.1, 0.0, 2.8), 1.60, 0.70, true, 0.016)

	# 5. Foreground Macro Edge Props (softly defocused by tilt-shift blur)
	_spawn_studio_prop(factory, "paper_trees", Vector3(-3.6, 0.0, 3.6), 1.38, 0.35, true, 0.016)
	_spawn_studio_prop(factory, "crates", Vector3(-0.8, 0.0, 4.05), 1.12, 0.15)
	_spawn_studio_prop(factory, "paper_truck", Vector3(2.5, 0.0, 4.55), 1.38, -0.08)
	_spawn_studio_prop(factory, "crates", Vector3(4.4, 0.0, 4.65), 1.05, 0.12)
	_spawn_studio_prop(factory, "paper_trees", Vector3(6.3, 0.0, 4.50), 1.42, 0.85, true, 0.016)
	_spawn_studio_prop(factory, "signs", Vector3(9.4, 0.0, 4.38), 0.98, -0.18)

	# 6. Hand-Painted Paper Streetlamps + Warm OmniLight3D Pools
	var lamp_spots: Array[Vector3] = [
		Vector3(-4.3, 0.0, -2.7),
		Vector3(1.1, 0.0, -4.0),
		Vector3(5.2, 0.0, -4.0),
		Vector3(10.2, 0.0, -4.0),
		Vector3(11.6, 0.0, 1.8),
	]
	for lp: Vector3 in lamp_spots:
		_spawn_studio_prop(factory, "lamp", lp, 2.05, 0.08)
		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffd591")
		pl.light_energy = 0.78
		pl.omni_range = 4.8
		pl.omni_attenuation = 1.65
		pl.position = lp + Vector3(0.0, 2.0, 0.2)
		factory.add_child(pl)
		_lamps.append(pl)

	PapercraftBuilder.collect_paper_mats(factory, _paper_mats)

func _build_sky_rays() -> void:
	var sh := load("res://scripts/sun_shaft.gdshader") as Shader
	if sh == null:
		return
	var rays_root := Node3D.new()
	rays_root.name = "VolumetricSunShafts"
	add_child(rays_root)

	var ray_specs: Array[Array] = [
		[Vector3(-3.0, 3.6, -1.6), Vector2(2.6, 8.2), Color(1.0, 0.93, 0.76, 0.11)],
		[Vector3(1.2, 4.0, -2.0), Vector2(3.4, 9.2), Color(1.0, 0.94, 0.78, 0.09)],
		[Vector3(5.4, 4.2, -1.8), Vector2(3.8, 9.6), Color(1.0, 0.92, 0.74, 0.10)],
		[Vector3(9.2, 3.9, -1.5), Vector2(3.0, 8.8), Color(1.0, 0.94, 0.80, 0.08)],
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
	var count := 48
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = count

	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.12)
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
			"sc": randf_range(0.75, 1.35),
		})

func _build_smoke_puffs() -> void:
	var origins := [Vector3(11.35, 2.75, -5.50), Vector3(7.15, 1.35, -4.90)]
	var smoke_tex := PixelHeroArt.get_washi_paper_texture(Color("#e8e4ec"))
	for oi in range(origins.size()):
		for pi in range(5):
			var puff := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.28, 0.24, 0.04)
			puff.mesh = sm
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = smoke_tex
			mat.albedo_color = Color(0.92, 0.90, 0.94, 0.72)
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
				"phase": float(pi) * 0.20,
				"speed": 0.26 if oi == 0 else 0.34,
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
			"center": Vector3(2.8 + float(i) * 1.4, 3.9 + float(i) * 0.35, -1.6),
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
			fl.scale = Vector3(0.60, 0.60 * wob, 0.60)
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

	for sp in _smoke_puffs:
		var t_p := fmod(_world_t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var nd: MeshInstance3D = sp["node"]
		var mat: StandardMaterial3D = sp["mat"]
		var org: Vector3 = sp["origin"]
		nd.position = org + Vector3(sin(t_p * TAU) * 0.28 + t_p * 0.55, t_p * 1.95, cos(t_p * 4.0) * 0.14)
		nd.rotation.z = t_p * 1.6
		var sc := 0.45 + t_p * 1.25
		nd.scale = Vector3(sc, sc, 1.0)
		mat.albedo_color.a = (1.0 - t_p) * 0.68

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
