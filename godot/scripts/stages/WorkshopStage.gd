class_name WorkshopStage
extends StageBase

## TRUE Layout 09 90-degree L-corner workshop backdrop (workshop_room.glb — 5 draw calls).
## 2-wall L-corner cutaway (Z=-4.80 & X=+4.80), ZERO bunting flags, corner brass pendant lamp.

var _edison_lights: Array[OmniLight3D] = []


func _ready() -> void:
	_build_workshop()
	EventBus.profile_changed.connect(apply_profile)
	apply_profile(ProfileManager.profile)


func _build_workshop() -> void:
	position = Vector3.ZERO

	var room_scn: PackedScene = load("res://assets/stage_modular/workshop_room.glb")
	var wall_mat_shared: Material = null
	if room_scn != null:
		var inst := room_scn.instantiate()
		inst.name = "WorkshopRoomGLB"
		var sconce_sh: Shader = load("res://scripts/shaders/sconce_glass_candle.gdshader") if ResourceLoader.exists("res://scripts/shaders/sconce_glass_candle.gdshader") else null
		for ch in inst.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if sconce_sh != null and ch is MeshInstance3D and ch.name.find("D1SconceGlow") != -1:
				var sm := ShaderMaterial.new()
				sm.shader = sconce_sh
				(ch as MeshInstance3D).material_override = sm
			elif wall_mat_shared == null and ch is MeshInstance3D and (ch.name.find("Wall") != -1 or ch.name.find("Panel") != -1):
				var mi := ch as MeshInstance3D
				if mi.mesh != null and mi.mesh.get_surface_count() > 0:
					var m0 := mi.get_active_material(0)
					if m0 is BaseMaterial3D:
						var dup := m0.duplicate() as BaseMaterial3D
						dup.cull_mode = BaseMaterial3D.CULL_BACK
						dup.uv1_scale = Vector3(2.0, 1.0, 1.0)
						wall_mat_shared = dup
		add_child(inst)

	# One-way (cull_back) D1 Guild Parchment & Wainscoting Left Wall (visible inside CLAW view, transparent from cutaway diorama!)
	var left_wall := MeshInstance3D.new()
	left_wall.name = "LeftWallBackdrop"
	var qm := QuadMesh.new()
	qm.size = Vector2(10.20, 7.80)
	left_wall.mesh = qm
	if wall_mat_shared != null:
		left_wall.material_override = wall_mat_shared
	else:
		var fallback_wm := StandardMaterial3D.new()
		fallback_wm.albedo_color = Color("#d8c8ae")
		fallback_wm.roughness = 0.85
		left_wall.material_override = fallback_wm
	left_wall.position = Vector3(-5.10, 1.62, 0.0)
	left_wall.rotation.y = PI * 0.5
	left_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(left_wall)

	# Warm Edison pendant light in the 90° corner + subtle tabletop fill (Steam Forward+ only)
	var specs := [
		{"pos": Vector3(2.65, 3.10, -2.65), "energy": 1.65, "range": 10.5},
		{"pos": Vector3(-1.45, 2.30, 2.35), "energy": 0.90, "range": 7.5},
	]
	for sp in specs:
		var l := OmniLight3D.new()
		l.position = sp["pos"]
		l.light_color = Color("#ffcf86")
		l.light_energy = float(sp["energy"])
		l.omni_range = float(sp["range"])
		l.shadow_enabled = false
		add_child(l)
		_edison_lights.append(l)


func apply_profile(profile: RenderProfile) -> void:
	if profile == null:
		return
	visible = profile.show_workshop_backdrop
	process_mode = Node.PROCESS_MODE_INHERIT if profile.show_workshop_backdrop else Node.PROCESS_MODE_DISABLED
	for l in _edison_lights:
		if is_instance_valid(l):
			l.visible = profile.enable_postfx
