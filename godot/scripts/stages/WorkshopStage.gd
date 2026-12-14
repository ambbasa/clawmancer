class_name WorkshopStage
extends StageBase

## Warm cozy workbench & wooden shelf backdrop — batched with MultiMeshInstance3D (<= 5 draw calls).
## Automatically hidden by ProfileManager on Web Phone Test profile (0 draw calls on phone!).

var _shelf_books_mm: MultiMeshInstance3D


func _ready() -> void:
	_build_workbench_and_shelves()
	EventBus.profile_changed.connect(apply_profile)
	apply_profile(ProfileManager.profile)


func _build_workbench_and_shelves() -> void:
	var oak_mat := StandardMaterial3D.new()
	oak_mat.albedo_color = Color("#9a6a44")
	oak_mat.roughness = 0.56

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color("#4d3426")
	wall_mat.roughness = 0.78

	# Back workshop wall (1 draw call)
	_add_box(Vector3(0.0, 2.2, -3.4), Vector3(24.0, 10.0, 0.2), wall_mat)
	# Two horizontal wooden shelves (2 draw calls)
	_add_box(Vector3(0.0, 1.65, -2.95), Vector3(18.0, 0.14, 0.72), oak_mat)
	_add_box(Vector3(0.0, 3.15, -2.95), Vector3(18.0, 0.14, 0.72), oak_mat)

	# 24 decorative shelf books batched into 1 MultiMeshInstance3D (1 draw call!)
	var book_mesh := BoxMesh.new()
	book_mesh.size = Vector3(0.18, 0.85, 0.52)
	var book_mat := StandardMaterial3D.new()
	book_mat.vertex_color_use_as_albedo = true
	book_mat.roughness = 0.65
	book_mesh.material = book_mat

	_shelf_books_mm = MultiMeshInstance3D.new()
	_shelf_books_mm.name = "ShelfBooksMultiMesh"
	_shelf_books_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = book_mesh
	mm.instance_count = 24
	var palette := [Color("#a83c32"), Color("#366b56"), Color("#c89238"), Color("#3b5c85"), Color("#8c563a")]
	for i in range(24):
		var row := i / 12
		var col := i % 12
		var x := -7.2 + float(col) * 1.28 + (0.25 if row == 1 else 0.0)
		var y := 2.12 if row == 0 else 3.62
		var tilt := 0.08 if (i % 5 == 0) else 0.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD, tilt), Vector3(x, y, -2.95)))
		mm.set_instance_color(i, palette[i % palette.size()])
	_shelf_books_mm.multimesh = mm
	add_child(_shelf_books_mm)


func _add_box(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func apply_profile(profile: RenderProfile) -> void:
	if profile == null:
		return
	visible = profile.show_workshop_backdrop
	process_mode = Node.PROCESS_MODE_INHERIT if profile.show_workshop_backdrop else Node.PROCESS_MODE_DISABLED
