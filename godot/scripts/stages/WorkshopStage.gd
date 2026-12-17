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

	# Lightweight 2-tri left wall backdrop (eliminates black void in 21:9 & 360° while auto-culling from outside)
	var left_wall := MeshInstance3D.new()
	left_wall.name = "LeftWallBackdrop"
	var qm := QuadMesh.new()
	qm.size = Vector2(11.0, 5.6)
	left_wall.mesh = qm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("#4a3525")
	wm.roughness = 0.88
	left_wall.material_override = wm
	left_wall.position = Vector3(-4.90, 1.85, -0.35)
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
