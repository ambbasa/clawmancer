class_name AssetPaths
extends RefCounted

const V3_ROOT := "res://assets/pc_v3/"
const V2_ROOT := "res://assets/pc_v2/"
const RIGGED_ROOT := V3_ROOT + "toy_2mv_rigged/"
const LOD_ROOT := V3_ROOT + "toy_2mv_lod/"
const CLEARCOAT_BY_FAMILY := {
	"candy_red": Vector2(1.0, 0.08),
	"cream_enamel": Vector2(0.4, 0.15),
}
const EMISSION_BY_MATERIAL := {
	"marquee_face": {"energy": 0.35},
	"led_ice_blue": {"color": Color("#ffc2dc"), "energy": 1.6},
}

static func is_v3(rel: String) -> bool:
	return ResourceLoader.exists(V3_ROOT + rel)

static func resolve(rel: String) -> String:
	return (V3_ROOT if is_v3(rel) else V2_ROOT) + rel

static func resolve_character(asset_name: String) -> String:
	var rigged := RIGGED_ROOT + asset_name + ".glb"
	return rigged if ResourceLoader.exists(rigged) else resolve("toy_2mv/%s.glb" % asset_name)

static func resolve_static_figurine(asset_name: String) -> String:
	var lod := LOD_ROOT + asset_name + ".glb"
	return lod if ResourceLoader.exists(lod) else resolve_character(asset_name)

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
				_finish_embedded_pbr(mi.mesh)
			else:
				mi.material_override = legacy_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if OS.has_feature("web") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		nodes.append_array(cur.get_children())
	return inst

static func _finish_embedded_pbr(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as BaseMaterial3D
		if mat == null:
			continue
		mat.vertex_color_use_as_albedo = true
		for family: String in CLEARCOAT_BY_FAMILY:
			if mat.resource_name.begins_with(family):
				var cc: Vector2 = CLEARCOAT_BY_FAMILY[family]
				mat.clearcoat_enabled = (RenderingServer.get_current_rendering_method() == "forward_plus")
				mat.clearcoat = cc.x
				mat.clearcoat_roughness = cc.y
		var emission: Dictionary = EMISSION_BY_MATERIAL.get(mat.resource_name, {})
		if emission.has("color"):
			mat.emission = emission["color"]
		if emission.has("energy"):
			mat.emission_energy_multiplier = emission["energy"]
