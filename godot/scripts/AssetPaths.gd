class_name AssetPaths
extends RefCounted

static func resolve(rel: String) -> String:
	var v3 := "res://assets/pc_v3/" + rel
	if ResourceLoader.exists(v3):
		return v3
	return "res://assets/pc_v2/" + rel
