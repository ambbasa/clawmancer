class_name WorldView
extends TextureRect

var world: SubViewport


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func view_transform() -> Transform2D:
	var tex := Vector2(world.size)
	var s := maxf(size.x / tex.x, size.y / tex.y)
	return Transform2D(0.0, Vector2(s, s), 0.0, (size - tex * s) * 0.5)


func _gui_input(event: InputEvent) -> void:
	world.push_input(event.xformed_by(view_transform().affine_inverse()), true)
