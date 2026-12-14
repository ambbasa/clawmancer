class_name StageBase
extends Node3D

## Base class for all independent 3D stages (ClawStage, PusherStage, BattleStage, WorkshopStage).
## Enforces deterministic Phase Freezing: inactive stages disable processing and freeze all RigidBody3Ds.

var stage_active: bool = false
var _managed_bodies: Array[RigidBody3D] = []


func register_body(rb: RigidBody3D) -> void:
	if rb != null and not _managed_bodies.has(rb):
		_managed_bodies.append(rb)


func unregister_body(rb: RigidBody3D) -> void:
	_managed_bodies.erase(rb)


func set_stage_active(active: bool, cull_when_inactive: bool = false) -> void:
	stage_active = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	visible = true if active else (not cull_when_inactive)
	for i in range(_managed_bodies.size() - 1, -1, -1):
		var rb: RigidBody3D = _managed_bodies[i]
		if not is_instance_valid(rb):
			_managed_bodies.remove_at(i)
			continue
		rb.freeze = not active
		if active:
			rb.sleeping = false


func apply_profile(_profile: RenderProfile) -> void:
	pass
