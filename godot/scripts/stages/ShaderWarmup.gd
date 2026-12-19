class_name ShaderWarmup
extends Node3D

## In-frustum frame-spread shader & PSO warmup for both Steam (Vulkan Forward+)
## and Web (WebGL2 gl_compatibility). Runs once at boot behind a compact overlay
## and self-destructs after compiling custom shaders, StandardMaterial3D variants,
## skinned material_overlay flashes, Label3D combat glyphs, and culled stage assets.

const WARMUP_GLYPHS := "0123456789+-!%★☆🪙⚡BOSS치명타보호막수리도발방패강타과부하화염빙결번개"
const SHADER_PATHS := [
	"res://scripts/shaders/weapon_slash_ribbon.gdshader",
	"res://scripts/shaders/impact_decal_cool.gdshader",
	"res://scripts/shaders/skill_shockwave_disc.gdshader",
	"res://scripts/shaders/hp_bar_frame.gdshader",
	"res://scripts/shaders/mana_crystal.gdshader",
	"res://scripts/shaders/orb_crystal.gdshader",
	"res://scripts/shaders/pusher_relic_jewel.gdshader",
	"res://scripts/shaders/aoe_telegraph_ring.gdshader",
	"res://scripts/shaders/helical_cord_tube.gdshader",
	"res://scripts/shaders/seven_seg_led.gdshader",
	"res://scripts/shaders/sconce_glass_candle.gdshader",
	"res://scripts/shaders/downlight_cone.gdshader",
	"res://scripts/shaders/capsule_figurine.gdshader",
	"res://scripts/shaders/capsule_glass_dome.gdshader",
	"res://scripts/shaders/arcade_glass_fresnel.gdshader",
	"res://scripts/shaders/hero_rim_glow.gdshader",
]

var _main: Node = null
var _anchor: Node3D = null
var _scrim: Control = null
var _step: int = 0
var _warm_nodes: Array[Node] = []
var _prev_pusher_vis: bool = false
var _prev_battle_vis: bool = false


static func start(main_node: Node) -> ShaderWarmup:
	if main_node == null or DisplayServer.get_name() == "headless":
		return null
	var w := ShaderWarmup.new()
	w.name = "ShaderWarmup"
	w._main = main_node
	w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	main_node.sub_vp.add_child(w)
	return w


func _ready() -> void:
	if _main == null or _main.camera_rig == null or _main.camera_rig.camera == null:
		queue_free()
		return
	var ui_layer := _main.get_node_or_null("UILayer") as CanvasLayer
	if ui_layer != null:
		var panel := PanelContainer.new()
		panel.name = "WarmupOverlay"
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		panel.offset_left = -130
		panel.offset_right = 130
		panel.offset_top = 12
		panel.offset_bottom = 44
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.08, 0.06, 0.86)
		sb.border_color = Color("#c89d4c")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(6)
		panel.add_theme_stylebox_override("panel", sb)
		var lbl := Label.new()
		lbl.text = "공방 준비 중..."
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("#fde68a"))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(lbl)
		ui_layer.add_child(panel)
		_scrim = panel

	_anchor = Node3D.new()
	_anchor.name = "WarmupAnchor"
	_anchor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_anchor.scale = Vector3.ONE * 0.015
	add_child(_anchor)
	_reposition_anchor()


func _reposition_anchor() -> void:
	if _anchor == null or _main == null or _main.camera_rig == null or _main.camera_rig.camera == null:
		return
	var cam: Camera3D = _main.camera_rig.camera
	var fwd := -cam.global_transform.basis.z
	_anchor.global_position = cam.global_position + fwd * 1.35


func _spawn_quad(mat: Material, mesh: Mesh = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh if mesh != null else QuadMesh.new()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 100.0
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_anchor.add_child(mi)
	_warm_nodes.append(mi)
	return mi


func _warm_shader_slice(start_i: int, end_i: int) -> void:
	for i in range(start_i, mini(end_i, SHADER_PATHS.size())):
		var p: String = SHADER_PATHS[i]
		if not ResourceLoader.exists(p):
			continue
		var sh := load(p) as Shader
		if sh == null:
			continue
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_spawn_quad(sm)


func _warm_std_variants() -> void:
	# Unshaded + Alpha (spark_unshaded, ring, core_flash, ground_glow, dust_wisp, lightning)
	var m_unsh := StandardMaterial3D.new()
	m_unsh.albedo_color = Color(1.0, 0.85, 0.4, 0.85)
	m_unsh.emission_enabled = true
	m_unsh.emission = Color("#fb923c")
	m_unsh.emission_energy_multiplier = 2.0
	m_unsh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_unsh.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m_unsh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_unsh.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_unsh.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_spawn_quad(m_unsh)

	# Unshaded + Alpha + Billboard (dust_wisp)
	var m_bb := m_unsh.duplicate() as StandardMaterial3D
	m_bb.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m_bb.emission_enabled = false
	_spawn_quad(m_bb)

	# Per-pixel + Alpha (rock_chunk)
	var m_rock := StandardMaterial3D.new()
	m_rock.albedo_color = Color("#3b2f28")
	m_rock.roughness = 0.88
	m_rock.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_rock.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m_rock.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	_spawn_quad(m_rock, BoxMesh.new())

	# Pusher drop spark (emissive translucent TorusMesh)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.08
	tm.outer_radius = 0.14
	tm.rings = 10
	tm.ring_segments = 6
	var m_ring := StandardMaterial3D.new()
	m_ring.albedo_color = Color("#ffd859")
	m_ring.emission_enabled = true
	m_ring.emission = Color("#ffd859")
	m_ring.emission_energy_multiplier = 2.6
	m_ring.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spawn_quad(m_ring, tm)

	# Standard unshaded opaque-ish ring/lightning variant
	var m_lt := m_unsh.duplicate() as StandardMaterial3D
	m_lt.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	_spawn_quad(m_lt, tm)


func _warm_skinned_overlay() -> void:
	var warrior_path := "res://assets/battle_rigged/hero_warrior.glb"
	if not ResourceLoader.exists(warrior_path):
		return
	var ps := load(warrior_path) as PackedScene
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return
	inst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var flash_mat: Material = _main.battle_stage._hit_flash_mat if _main.battle_stage != null else null
	var tint_mat: Material = _main.battle_stage._hit_tint_mat if _main.battle_stage != null else null
	for ch in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 100.0
		if flash_mat != null:
			mi.material_overlay = flash_mat
	_anchor.add_child(inst)
	_warm_nodes.append(inst)

	if tint_mat != null:
		var inst2 := ps.instantiate() as Node3D
		if inst2 != null:
			inst2.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			for ch in inst2.find_children("*", "MeshInstance3D", true, false):
				var mi2 := ch as MeshInstance3D
				mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi2.extra_cull_margin = 100.0
				mi2.material_overlay = tint_mat
			_anchor.add_child(inst2)
			_warm_nodes.append(inst2)


func _warm_label_glyphs() -> void:
	for cfg in [[24, 7], [38, 10]]:
		var lbl := Label3D.new()
		lbl.text = WARMUP_GLYPHS
		lbl.font_size = int(cfg[0])
		lbl.outline_size = int(cfg[1])
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.pixel_size = 0.0008
		lbl.modulate = Color(1.0, 1.0, 1.0, 0.04)
		lbl.outline_modulate = Color(0.08, 0.05, 0.03, 0.04)
		lbl.extra_cull_margin = 100.0
		lbl.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_anchor.add_child(lbl)
		_warm_nodes.append(lbl)


func _process(_delta: float) -> void:
	_reposition_anchor()
	match _step:
		0:
			_warm_shader_slice(0, 6)
		1:
			_warm_shader_slice(6, 12)
		2:
			_warm_shader_slice(12, SHADER_PATHS.size())
		3:
			_warm_std_variants()
		4:
			_warm_skinned_overlay()
		5:
			_warm_label_glyphs()
		6:
			# On WebGL2 where cull_inactive_stages hides Pusher/Battle at boot, expose them
			# briefly (frozen, process_mode DISABLED) so textures upload & shaders compile now.
			if _main.pusher_stage != null:
				_prev_pusher_vis = _main.pusher_stage.visible
				_main.pusher_stage.visible = true
			if _main.battle_stage != null:
				_prev_battle_vis = _main.battle_stage.visible
				_main.battle_stage.visible = true
		7:
			pass
		_:
			if _main.pusher_stage != null:
				_main.pusher_stage.visible = _prev_pusher_vis
			if _main.battle_stage != null:
				_main.battle_stage.visible = _prev_battle_vis
			for n in _warm_nodes:
				if is_instance_valid(n):
					n.queue_free()
			_warm_nodes.clear()
			if is_instance_valid(_scrim):
				_scrim.queue_free()
			queue_free()
			return
	_step += 1
