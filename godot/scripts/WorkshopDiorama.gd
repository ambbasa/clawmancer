class_name WorkshopDiorama
extends Node3D

var _paper_mats: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []
var _popup_flaps: Array[Dictionary] = []
var _birds: Array[Dictionary] = []

var _current_leak: Color = Color("#a0602c")
var _world_t := 0.0

func _ready() -> void:
	_build_workshop_backdrop()
	_build_origami_birds()

func _register_flap(node: Node3D, size_h: float, sway_amp: float = 0.0) -> void:
	var f := PaperMotion.FlapSpring.new()
	f.init(clampf(size_h / 3.2, 0.14, 0.68), randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 1.0)
	_popup_flaps.append({
		"node": node,
		"flap": f,
		"sway_amp": sway_amp,
		"sway_phase": randf() * TAU,
	})

func trigger_popup_choreography() -> void:
	for i in range(_popup_flaps.size()):
		var entry: Dictionary = _popup_flaps[i]
		var nd: Node3D = entry["node"]
		var f: PaperMotion.FlapSpring = entry["flap"]
		var dist := Vector2(nd.position.x - 3.0, nd.position.z).length()
		var delay := clampf(dist * 0.030 + float(i % 5) * 0.015, 0.02, 0.64)
		f.init(0.38, randf_range(-1.0, 1.0), randf_range(0.88, 1.15), 0.0)
		f.set_target(1, delay)
		nd.rotation.x = f.get_fold_angle(-PI * 0.48)

func apply_mood(preset: Dictionary) -> void:
	var leak: Color = preset.get("leak", Color("#a0602c"))
	_current_leak = leak
	var leak_v := Vector3(leak.r, leak.g, leak.b)
	for sm in _paper_mats:
		if is_instance_valid(sm):
			sm.set_shader_parameter("leak_color", leak_v)
	var l_energy := float(preset.get("lamp_energy", 0.85))
	for pl in _lamps:
		if is_instance_valid(pl):
			pl.light_energy = l_energy

func _build_workshop_backdrop() -> void:
	var village := Node3D.new()
	village.name = "PapertrailsVillageDiorama"
	add_child(village)

	# 1. Printed Dusty-Teal Paper Stream running behind the battle mat
	var river := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(36.0, 1.95)
	river.mesh = rm
	river.material_override = PapercraftBuilder.make_ground_shader_mat(
		PapercraftStructures.get_pc_tex("paper_river_strip.png"),
		Vector2(6.0, 1.0),
		_current_leak
	)
	river.position = Vector3(4.0, 0.012, -4.95)
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	village.add_child(river)

	# 2. Warm Paper-Plank Trestle Bridge spanning the stream
	var bridge := PapercraftStructures.build_trestle_walkway(7.4, 1.15, _current_leak)
	bridge.position = Vector3(6.8, 0.0, -4.95)
	village.add_child(bridge)
	_register_flap(bridge, 1.5, 0.0)

	# 3. Folded Paper Workshop Cottages with Terracotta Shingle Roofs & Warm Amber Windows
	var cottages := [
		[Vector3(-5.2, 0.0, -4.4), 2.1, 1.5, 1.35, 0.24],
		[Vector3(0.9, 0.0, -5.9), 2.3, 1.6, 1.45, -0.06],
		[Vector3(11.9, 0.0, -4.5), 2.1, 1.5, 1.35, -0.26],
	]
	for ct in cottages:
		var cot := PapercraftStructures.build_paper_cottage(float(ct[1]), float(ct[2]), float(ct[3]), _current_leak, _lamps)
		cot.position = ct[0]
		cot.rotation.y = float(ct[4])
		village.add_child(cot)
		_register_flap(cot, float(ct[3]) * 1.4, 0.0)

	# 4. Nested Curved Paper Hill Sails framing far left & far right
	for hspec in [[Vector3(-6.2, 0.0, -6.2), 1.05, 0.18], [Vector3(12.8, 0.0, -6.3), 1.05, -0.22]]:
		var hills := PapercraftStructures.build_nested_hills(float(hspec[1]), _current_leak)
		hills.position = hspec[0]
		hills.rotation.y = float(hspec[2])
		village.add_child(hills)
		_register_flap(hills, 2.0, 0.0)

	# 5. Crossed Slotted Paper Trees (Autumn, Pine, Blossom)
	var trees := [
		["tree_autumn.png", Vector3(-3.6, 0.0, -4.1), 1.75, 0.014],
		["tree_pine.png", Vector3(-5.8, 0.0, -2.0), 1.85, 0.012],
		["tree_blossom.png", Vector3(-4.5, 0.0, 2.6), 1.68, 0.015],
		["tree_autumn.png", Vector3(3.1, 0.0, -4.3), 1.70, 0.014],
		["tree_pine.png", Vector3(9.6, 0.0, -4.15), 1.88, 0.012],
		["tree_autumn.png", Vector3(12.3, 0.0, -1.7), 1.76, 0.014],
		["tree_blossom.png", Vector3(12.1, 0.0, 2.2), 1.72, 0.015],
		# Foreground bottom-edge macro scale pieces (Papertrails depth cue!)
		["tree_autumn.png", Vector3(-2.6, 0.0, 4.45), 1.95, 0.012],
		["tree_pine.png", Vector3(6.2, 0.0, 4.65), 1.90, 0.012],
		["tree_autumn.png", Vector3(10.8, 0.0, 4.35), 1.82, 0.012],
	]
	for tr in trees:
		var tnode := PapercraftStructures.build_crossed_tree(str(tr[0]), float(tr[2]), _current_leak)
		tnode.position = tr[1]
		village.add_child(tnode)
		_register_flap(tnode, float(tr[2]), float(tr[3]))

	# 6. Layered Cutout Props (Flowering Bushes, Rocks, Fences, Signposts, Paper Roll Stacks)
	var cutouts := [
		["bush_flowers.png", Vector3(-4.7, 0.0, -0.5), 1.15, 0.72, 0.14],
		["rock_cluster.png", Vector3(-4.2, 0.0, 1.1), 0.95, 0.60, -0.10],
		["fence_picket.png", Vector3(-1.4, 0.0, -3.95), 1.35, 0.74, 0.02],
		["signpost.png", Vector3(-0.2, 0.0, -3.95), 0.78, 0.92, 0.10],
		["bush_flowers.png", Vector3(4.2, 0.0, -3.95), 1.10, 0.68, -0.04],
		["paper_roll_stack.png", Vector3(5.6, 0.0, -3.95), 1.05, 0.66, 0.08],
		["rock_cluster.png", Vector3(8.5, 0.0, -3.95), 0.92, 0.58, 0.06],
		["fence_picket.png", Vector3(11.7, 0.0, 0.4), 1.25, 0.68, -0.45],
		# Foreground macro blur edge props
		["bush_flowers.png", Vector3(-0.4, 0.0, 4.25), 1.30, 0.80, 0.05],
		["signpost.png", Vector3(1.5, 0.0, 4.35), 0.88, 1.02, -0.12],
		["bush_flowers.png", Vector3(3.6, 0.0, 4.45), 1.25, 0.78, 0.08],
		["rock_cluster.png", Vector3(8.2, 0.0, 4.25), 1.05, 0.66, -0.06],
		["paper_roll_stack.png", Vector3(9.4, 0.0, 4.40), 1.10, 0.68, 0.12],
	]
	for co in cutouts:
		var pnode := PapercraftStructures.build_paper_cutout_prop(str(co[0]), float(co[2]), float(co[3]), _current_leak, 2.0)
		pnode.position = co[1]
		pnode.rotation.y = float(co[4])
		village.add_child(pnode)
		_register_flap(pnode, float(co[3]), 0.010 if str(co[0]).begins_with("bush") else 0.0)

	# 7. Craft Crates & Warm Cottage Corner in Foreground
	var crate_specs := [
		[Vector3(-4.8, 0.0, 0.55), Vector3(0.56, 0.52, 0.56), "card_cargo_crate.png", -0.22],
		[Vector3(11.8, 0.0, 3.15), Vector3(0.72, 0.54, 0.88), "card_container_teal.png", -0.18],
		[Vector3(2.4, 0.0, 4.75), Vector3(0.95, 0.58, 0.64), "card_container_orange.png", -0.06],
	]
	for cs in crate_specs:
		var bx := PapercraftStructures.build_uv_crate(cs[1], str(cs[2]), _current_leak)
		bx.position = cs[0]
		bx.rotation.y = float(cs[3])
		village.add_child(bx)
		_register_flap(bx, (cs[1] as Vector3).y, 0.0)

	var fg_cot := PapercraftStructures.build_paper_cottage(1.85, 1.35, 1.15, _current_leak, _lamps)
	fg_cot.position = Vector3(-5.1, 0.0, 4.85)
	fg_cot.rotation.y = 0.45
	village.add_child(fg_cot)
	_register_flap(fg_cot, 1.6, 0.0)

	# 8. Warm Hanging Paper Lantern Posts
	var lamp_spots := [
		[Vector3(-3.9, 0.0, -2.5), 0.15],
		[Vector3(0.4, 0.0, -3.95), 0.0],
		[Vector3(6.8, 0.0, -3.95), -0.08],
		[Vector3(11.3, 0.0, 1.45), -2.4],
	]
	for ls in lamp_spots:
		var lmp := PapercraftStructures.build_paper_lantern_post(1.75, _current_leak, _lamps)
		lmp.position = ls[0]
		lmp.rotation.y = float(ls[1])
		village.add_child(lmp)
		_register_flap(lmp, 1.75, 0.0)

	PapercraftBuilder.collect_paper_mats(village, _paper_mats)

func _build_origami_birds() -> void:
	var bird_cols := ["#f5ebd4", "#e6b468", "#8eb8b0"]
	for i in range(3):
		var b := PapercraftBuilder.build_origami_bird(bird_cols[i], _current_leak)
		add_child(b)
		PapercraftBuilder.collect_paper_mats(b, _paper_mats)
		_birds.append({
			"node": b,
			"wing_l": b.get_node("WingL"),
			"wing_r": b.get_node("WingR"),
			"phase": float(i) * 2.1,
			"center": Vector3(2.8 + float(i) * 1.4, 3.8 + float(i) * 0.35, -1.6),
			"rx": 3.4 + float(i) * 0.9,
			"rz": 1.8 + float(i) * 0.5,
			"speed": 0.40 + float(i) * 0.08,
		})

func _process(delta: float) -> void:
	_world_t += delta
	for pf in _popup_flaps:
		var f: PaperMotion.FlapSpring = pf["flap"]
		var nd: Node3D = pf["node"]
		if not is_instance_valid(nd):
			continue
		var sway_amp := float(pf["sway_amp"])
		if not f.still:
			f.step_dt(delta)
			nd.rotation.x = f.get_fold_angle(-PI * 0.48)
		elif sway_amp > 0.0:
			nd.rotation.x = sin(_world_t * 1.65 + float(pf["sway_phase"])) * sway_amp
			nd.rotation.z = cos(_world_t * 1.15 + float(pf["sway_phase"])) * sway_amp * 0.5

	for bd in _birds:
		var nd: Node3D = bd["node"]
		var ang := _world_t * float(bd["speed"]) + float(bd["phase"])
		var c: Vector3 = bd["center"]
		var rx := float(bd["rx"])
		var rz := float(bd["rz"])
		var nx := c.x + cos(ang) * rx
		var nz := c.z + sin(ang * 2.0) * rz * 0.55
		var ny := c.y + sin(ang * 1.5) * 0.25
		var dx := -sin(ang) * rx * float(bd["speed"])
		var dz := cos(ang * 2.0) * rz * 1.1 * float(bd["speed"])
		nd.position = Vector3(nx, ny, nz)
		nd.rotation.y = atan2(dx, dz)
		nd.rotation.z = -sin(ang) * 0.18
		var flap_a := sin(_world_t * 8.5 + float(bd["phase"])) * 0.52
		(bd["wing_l"] as Node3D).rotation.z = flap_a
		(bd["wing_r"] as Node3D).rotation.z = -flap_a
