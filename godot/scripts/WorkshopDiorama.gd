class_name WorkshopDiorama
extends Node3D

var _leaves_mm: MultiMeshInstance3D
var _leaves_data: Array[Dictionary] = []
var _leaves_t := 0.0

func _ready() -> void:
	_build_workshop_backdrop()
	_build_sky_rays()
	_build_falling_leaves()

func _build_workshop_backdrop() -> void:
	var factory := Node3D.new()
	factory.name = "PapercraftFactoryDiorama"
	add_child(factory)

	var spawn_prop := func(prop_name: String, pos: Vector3, height_m: float, rot_y: float = 0.0, billboard: bool = true) -> void:
		var tex := PixelHeroArt.get_prop_texture(prop_name)
		if tex == null:
			return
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
		smat.albedo_color = Color(0.08, 0.10, 0.20, 0.42)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sh.material_override = smat
		sh.position.y = 0.006
		root.add_child(sh)

		var sp := Sprite3D.new()
		sp.texture = tex
		sp.pixel_size = height_m / maxf(64.0, float(tex.get_height()))
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.shaded = false
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if billboard else BaseMaterial3D.BILLBOARD_DISABLED
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sp.position.y = height_m * 0.48
		root.add_child(sp)
		factory.add_child(root)

	spawn_prop.call("clocktower", Vector3(-4.9, 0.0, -5.4), 2.95)
	spawn_prop.call("paper_trees", Vector3(-2.3, 0.0, -4.9), 1.65)
	spawn_prop.call("windmill", Vector3(0.8, 0.0, -5.6), 2.85)
	spawn_prop.call("station", Vector3(4.5, 0.0, -5.3), 2.45)
	spawn_prop.call("paper_train", Vector3(7.4, 0.0, -4.9), 1.95)
	spawn_prop.call("paper_mill", Vector3(10.8, 0.0, -5.5), 2.80)

	spawn_prop.call("paper_trees", Vector3(-5.2, 0.0, -2.0), 1.55)
	spawn_prop.call("paper_truck", Vector3(-5.0, 0.0, 0.7), 1.45)
	spawn_prop.call("signs", Vector3(-4.6, 0.0, 2.3), 0.95)

	spawn_prop.call("crates", Vector3(2.5, 0.0, -4.25), 1.15)
	spawn_prop.call("conveyor", Vector3(5.9, 0.0, -4.25), 1.85)
	spawn_prop.call("paper_trees", Vector3(9.1, 0.0, -4.20), 1.45)

	spawn_prop.call("conveyor", Vector3(12.2, 0.0, -2.1), 1.95)
	spawn_prop.call("paper_truck", Vector3(12.0, 0.0, 0.5), 1.55)
	spawn_prop.call("paper_trees", Vector3(12.1, 0.0, 2.8), 1.60)

	spawn_prop.call("paper_trees", Vector3(-3.6, 0.0, 3.4), 1.35)
	spawn_prop.call("crates", Vector3(-0.8, 0.0, 3.8), 1.10)
	spawn_prop.call("paper_truck", Vector3(2.4, 0.0, 4.45), 1.35)
	spawn_prop.call("paper_trees", Vector3(6.2, 0.0, 4.45), 1.40)
	spawn_prop.call("signs", Vector3(9.4, 0.0, 4.35), 0.95)

	var lamp_spots: Array[Vector3] = [
		Vector3(-4.3, 0.0, -2.7),
		Vector3(1.1, 0.0, -4.0),
		Vector3(5.2, 0.0, -4.0),
		Vector3(10.2, 0.0, -4.0),
		Vector3(11.6, 0.0, 1.7),
	]
	for lp: Vector3 in lamp_spots:
		spawn_prop.call("lamp", lp, 2.05)
		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffd591")
		pl.light_energy = 0.72
		pl.omni_range = 4.8
		pl.omni_attenuation = 1.65
		pl.position = lp + Vector3(0.0, 2.0, 0.2)
		factory.add_child(pl)

func _build_sky_rays() -> void:
	var sh := load("res://scripts/sun_shaft.gdshader") as Shader
	if sh == null:
		return
	var rays_root := Node3D.new()
	rays_root.name = "VolumetricSunShafts"
	add_child(rays_root)

	var ray_specs: Array[Array] = [
		[Vector3(-3.0, 3.6, -1.6), Vector2(2.6, 8.2), Color(1.0, 0.93, 0.76, 0.13)],
		[Vector3(1.2, 4.0, -2.0), Vector2(3.4, 9.2), Color(1.0, 0.94, 0.78, 0.11)],
		[Vector3(5.4, 4.2, -1.8), Vector2(3.8, 9.6), Color(1.0, 0.92, 0.74, 0.12)],
		[Vector3(9.2, 3.9, -1.5), Vector2(3.0, 8.8), Color(1.0, 0.94, 0.80, 0.10)],
		[Vector3(3.4, 3.8, 1.4), Vector2(2.8, 8.4), Color(0.95, 0.95, 1.0, 0.08)],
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
