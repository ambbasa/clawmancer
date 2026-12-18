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

	# Seamless 2-tri warm terracotta studio plaster left wall with soft floor bounce & corner vignette
	var left_wall := MeshInstance3D.new()
	left_wall.name = "LeftWallBackdrop"
	var qm := QuadMesh.new()
	qm.size = Vector2(10.20, 7.80)
	left_wall.mesh = qm
	var lw_sh := Shader.new()
	lw_sh.code = """shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
void fragment() {
	vec3 top_col = vec3(0.54, 0.36, 0.24);
	vec3 mid_col = vec3(0.72, 0.51, 0.36);
	vec3 bot_col = vec3(0.92, 0.80, 0.67);
	float y = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 col = mix(bot_col, mid_col, smoothstep(0.0, 0.36, y));
	col = mix(col, top_col, smoothstep(0.45, 1.0, y));
	// Soft studio shadow darkening near pilaster seam & gentle floor bounce glow matching Concept Art
	float right_ao = mix(0.86, 1.0, smoothstep(0.0, 0.18, UV.x));
	float floor_bounce = smoothstep(0.42, 0.0, y) * smoothstep(0.08, 0.75, UV.x);
	ALBEDO = col * right_ao;
	EMISSION = col * (0.16 + 0.30 * floor_bounce) * right_ao;
	ROUGHNESS = 0.90;
	METALLIC = 0.0;
}
"""
	var wm := ShaderMaterial.new()
	wm.shader = lw_sh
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
