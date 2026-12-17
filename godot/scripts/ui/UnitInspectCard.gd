class_name UnitInspectCard
extends PanelContainer

## Compact 1-tap unit/enemy inspector card for PREP phase (<= 5 working-memory items).
## Shows Name/Star/Role, scaled combat stats (HP/ATK/APS/Range), and active synergy tiers or boss special.

signal dismissed()

var _lbl_header: Label
var _lbl_role: Label
var _lbl_stats: Label
var _lbl_detail: Label
var _btn_close: Button
var _last_info: Dictionary = {}


func _ready() -> void:
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 14.0
	offset_right = 434.0
	offset_top = -238.0
	offset_bottom = -114.0
	visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1b130ef2")
	sb.border_color = Color("#d8a444")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	add_child(vbox)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vbox.add_child(head)

	_lbl_header = Label.new()
	_lbl_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_header.add_theme_font_size_override("font_size", 15)
	_lbl_header.add_theme_color_override("font_color", Color("#fde68a"))
	head.add_child(_lbl_header)

	_lbl_role = Label.new()
	_lbl_role.add_theme_font_size_override("font_size", 12)
	_lbl_role.add_theme_color_override("font_color", Color("#93c5fd"))
	head.add_child(_lbl_role)

	_btn_close = Button.new()
	_btn_close.text = "✕"
	_btn_close.custom_minimum_size = Vector2(28, 26)
	_btn_close.pressed.connect(clear_card)
	head.add_child(_btn_close)

	_lbl_stats = Label.new()
	_lbl_stats.add_theme_font_size_override("font_size", 13)
	_lbl_stats.add_theme_color_override("font_color", Color("#f5efe2"))
	vbox.add_child(_lbl_stats)

	_lbl_detail = Label.new()
	_lbl_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_detail.add_theme_font_size_override("font_size", 12)
	_lbl_detail.add_theme_color_override("font_color", Color("#cbd5e1"))
	vbox.add_child(_lbl_detail)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_layout)
	_update_layout()


func show_info(info: Dictionary) -> void:
	if info.is_empty():
		visible = false
		_last_info = {}
		return
	_last_info = info.duplicate(true)
	var is_ally := bool(info.get("ally", true))
	var uname := String(info.get("name", "유닛"))
	var star := int(info.get("star", 1))
	var is_boss := bool(info.get("is_boss", false))
	var bench := bool(info.get("bench", false))
	if is_ally:
		var bench_tag := " [대기석]" if bench else ""
		_lbl_header.text = "%s ★%d%s" % [uname, star, bench_tag]
		_lbl_header.add_theme_color_override("font_color", Color("#fde68a"))
	else:
		_lbl_header.text = uname
		_lbl_header.add_theme_color_override("font_color", Color("#fca5a5") if is_boss else Color("#fecaca"))

	_lbl_role.text = String(info.get("role", ""))
	_lbl_role.add_theme_color_override("font_color", Color("#fb7185") if not is_ally else Color("#7dd3fc"))

	_lbl_stats.text = "HP %d · 공격 %d · 공속 %.2f/s · 사거리 %.2f" % [
		int(info.get("hp", 0)),
		int(info.get("atk", 0)),
		float(info.get("aps", 1.0)),
		float(info.get("range", 1.0)),
	]

	var lines: PackedStringArray = []
	if is_ally:
		var syns: Array = info.get("synergies", [])
		for s in syns:
			var sd: Dictionary = s
			var tag := "[활성]" if bool(sd.get("active", false)) else "[대기]"
			lines.append("%s %d/%d %s: %s" % [
				String(sd.get("name", "")),
				int(sd.get("count", 0)),
				int(sd.get("next_tier", 2)),
				tag,
				String(sd.get("summary", "")),
			])
		if lines.is_empty():
			lines.append("빈 보드 칸이나 대기석을 탭해 이동")
		_lbl_detail.add_theme_color_override("font_color", Color("#bbf7d0") if _has_any_active(syns) else Color("#cbd5e1"))
	else:
		lines.append(String(info.get("special", "웨이브 적군")))
		_lbl_detail.add_theme_color_override("font_color", Color("#fecdd3"))
	_lbl_detail.text = "\n".join(lines)

	var sb := get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color("#38bdf8") if is_ally else Color("#f43f5e")
	_update_layout()
	visible = true


func _has_any_active(syns: Array) -> bool:
	for s in syns:
		if bool((s as Dictionary).get("active", false)):
			return true
	return false


func clear_card() -> void:
	visible = false
	_last_info = {}
	dismissed.emit()


func get_last_info() -> Dictionary:
	return _last_info


func _update_layout() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var is_p := sz.y > sz.x
	var k := clampf(sz.x / 1280.0, 0.56, 1.0)
	if is_p:
		anchor_left = 0.03
		anchor_right = 0.97
		anchor_top = 1.0
		anchor_bottom = 1.0
		offset_left = 0.0
		offset_right = 0.0
		offset_bottom = -int(roundf(262.0 * k))
		offset_top = -int(roundf(456.0 * k))
		_lbl_header.add_theme_font_size_override("font_size", int(roundf(30.0 * k)))
		_lbl_role.add_theme_font_size_override("font_size", int(roundf(24.0 * k)))
		_lbl_stats.add_theme_font_size_override("font_size", int(roundf(26.0 * k)))
		_lbl_detail.add_theme_font_size_override("font_size", int(roundf(22.0 * k)))
		_btn_close.custom_minimum_size = Vector2(54.0 * k, 48.0 * k)
		_btn_close.add_theme_font_size_override("font_size", int(roundf(26.0 * k)))
	else:
		anchor_left = 0.0
		anchor_right = 0.0
		anchor_top = 1.0
		anchor_bottom = 1.0
		offset_left = 14.0
		offset_right = 456.0
		offset_bottom = -114.0
		offset_top = -240.0
		_lbl_header.add_theme_font_size_override("font_size", 15)
		_lbl_role.add_theme_font_size_override("font_size", 12)
		_lbl_stats.add_theme_font_size_override("font_size", 13)
		_lbl_detail.add_theme_font_size_override("font_size", 12)
		_btn_close.custom_minimum_size = Vector2(28, 26)
		_btn_close.add_theme_font_size_override("font_size", 13)
