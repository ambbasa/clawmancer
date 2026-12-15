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
		for ch in inst.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)

	# Extended left-side warm workshop wall panel (eliminates desktop left-edge void in Claw view, 1 draw call)
	var ext_wall := MeshInstance3D.new()
	ext_wall.name = "LeftExtWall"
	var ewm := PlaneMesh.new()
	ewm.size = Vector2(14.0, 7.2)
	ext_wall.mesh = ewm
	var ew_mat := StandardMaterial3D.new()
	ew_mat.albedo_color = Color("#d8c8ad")
	ew_mat.roughness = 0.72
	var cream_tex: Texture2D = load("res://assets/textures/d1_cream_enamel_tile.jpg")
	if cream_tex != null:
		ew_mat.albedo_texture = cream_tex
		ew_mat.uv1_scale = Vector3(5.0, 2.5, 1.0)
	ext_wall.material_override = ew_mat
	ext_wall.position = Vector3(-4.95, 1.35, -1.6)
	ext_wall.rotation_degrees = Vector3(0.0, 90.0, -90.0)
	ext_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ext_wall)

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
