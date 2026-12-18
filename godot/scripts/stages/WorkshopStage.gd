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
		add_child(inst)

	# Seamless 2-tri left wall matching exact D1 cream plaster & slate wainscot texture
	# (auto backface-culls from isometric front-left outside camera while filling interior views)
	var left_wall := MeshInstance3D.new()
	left_wall.name = "LeftWallBackdrop"
	var qm := QuadMesh.new()
	qm.size = Vector2(10.20, 7.80)
	left_wall.mesh = qm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("#efe6d6")
	wm.roughness = 0.88
	wm.metallic = 0.0
	var wall_alb: Texture2D = load("res://assets/stage_modular/workshop_room_8.jpg")
	var wall_nrm: Texture2D = load("res://assets/stage_modular/workshop_room_9.jpg")
	if wall_alb != null:
		wm.albedo_texture = wall_alb
		wm.uv1_scale = Vector3(2.0, 1.0, 1.0)
	else:
		wm.albedo_color = Color("#d8ccb4")
	if wall_nrm != null:
		wm.normal_enabled = true
		wm.normal_texture = wall_nrm
		wm.normal_scale = 0.85
	left_wall.material_override = wm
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
