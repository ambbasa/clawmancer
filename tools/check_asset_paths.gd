extends SceneTree

const AssetPathsScript = preload("res://scripts/AssetPaths.gd")

func _init() -> void:
	var p_v3: String = AssetPathsScript.resolve("stage_3d/probe.tres")
	var p_v2: String = AssetPathsScript.resolve("stage_3d/battle_tray_frame.glb")
	if p_v3 != "res://assets/pc_v3/stage_3d/probe.tres":
		printerr("FAIL v3: expected res://assets/pc_v3/stage_3d/probe.tres, got ", p_v3)
		quit(1)
		return
	if p_v2 != "res://assets/pc_v2/stage_3d/battle_tray_frame.glb":
		printerr("FAIL v2: expected res://assets/pc_v2/stage_3d/battle_tray_frame.glb, got ", p_v2)
		quit(1)
		return
	print("ASSET PATHS OK")
	quit(0)
