class_name AssetPaths
extends RefCounted

const V3_ROOT := "res://assets/pc_v3/"
const V2_ROOT := "res://assets/pc_v2/"

static func is_v3(rel: String) -> bool:
	return ResourceLoader.exists(V3_ROOT + rel)

static func resolve(rel: String) -> String:
	return (V3_ROOT if is_v3(rel) else V2_ROOT) + rel

static func instantiate_stage(rel: String, legacy_mat: Material) -> Node3D:
	var ps := load(resolve(rel)) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	var keep_embedded := is_v3(rel)
	var nodes: Array[Node] = [inst]
	while not nodes.is_empty():
		var cur: Node = nodes.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if keep_embedded:
				_tint_by_vertex_color(mi.mesh)
			else:
				mi.material_override = legacy_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		nodes.append_array(cur.get_children())
	return inst

static func _tint_by_vertex_color(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as BaseMaterial3D
		if mat != null:
			mat.vertex_color_use_as_albedo = true
