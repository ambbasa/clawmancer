class_name WorkshopStage
extends StageBase

## Cozy wooden artisan workshop diorama (workshop_room.glb + 1-draw-call MultiMesh props).
## Centered around ClawStage (X = -4.2) so workbenches, shelves, blueprint poster, and Edison
## pendant lamps frame the claw cabinet cleanly.

var _shelf_props_mm: MultiMeshInstance3D
var _edison_lights: Array[OmniLight3D] = []


func _ready() -> void:
	_build_workshop()
	EventBus.profile_changed.connect(apply_profile)
	apply_profile(ProfileManager.profile)


func _build_workshop() -> void:
	position = Vector3(-4.2, 0.0, 0.0)

	var room_scn: PackedScene = load("res://assets/stage_modular/workshop_room.glb")
	if room_scn != null:
		var inst := room_scn.instantiate()
		inst.name = "WorkshopRoomGLB"
		for ch in inst.find_children("*", "GeometryInstance3D", true, false):
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(inst)

	# 20 workshop shelf books/parts canisters batched into 1 MultiMeshInstance3D (1 draw call!)
	var prop_mesh := BoxMesh.new()
	prop_mesh.size = Vector3(0.22, 0.52, 0.36)
	var prop_mat := StandardMaterial3D.new()
	prop_mat.vertex_color_use_as_albedo = true
	prop_mat.roughness = 0.62
	prop_mesh.material = prop_mat

	_shelf_props_mm = MultiMeshInstance3D.new()
	_shelf_props_mm.name = "ShelfPropsMultiMesh"
	_shelf_props_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = prop_mesh
	mm.instance_count = 20
	var palette := [Color("#a83c32"), Color("#366b56"), Color("#c89238"), Color("#3b5c85"), Color("#8c563a")]
	for i in range(20):
		var right_side := (i >= 10)
		var local_i := i % 10
		var row := local_i / 5
		var col := local_i % 5
		var base_x := (2.85 if right_side else -5.05) + float(col) * 0.56
		var y := (1.88 if row == 0 else 3.18)
		var tilt := 0.08 if (i % 4 == 0) else 0.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD, tilt), Vector3(base_x, y, -2.90)))
		mm.set_instance_color(i, palette[i % palette.size()])
	_shelf_props_mm.multimesh = mm
	add_child(_shelf_props_mm)

	# Two warm Edison pendant OmniLights (enabled on Steam Forward+, off on Web)
	for lx in [-2.55, 2.55]:
		var l := OmniLight3D.new()
		l.position = Vector3(lx, 2.92, -2.05)
		l.light_color = Color("#ffcf86")
		l.light_energy = 1.45
		l.omni_range = 7.5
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
