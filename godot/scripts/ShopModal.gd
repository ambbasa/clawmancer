class_name ShopModal
extends ColorRect

signal buy_pressed(idx: int)
signal freeze_toggled(idx: int)
signal reroll_pressed()
signal next_pressed()

var _hud: HUD
var _coin_lbl: Label
var _items_box: VBoxContainer
var _btn_reroll: Button
var _btn_next: Button

func setup(hud_ref: HUD) -> void:
	_hud = hud_ref
	color = Color(0.08, 0.06, 0.05, 0.72)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", _hud._style_paper(HUD.COL_CREAM, HUD.COL_GOLD, 8, 14, 8))
	sp.set_anchors_preset(Control.PRESET_CENTER)
	sp.offset_left = -335; sp.offset_right = 335; sp.offset_top = -268; sp.offset_bottom = 268
	add_child(sp)

	var shop_v := VBoxContainer.new()
	shop_v.add_theme_constant_override("separation", 10)
	sp.add_child(shop_v)
	_coin_lbl = _hud._make_ink_label("심야 캡슐 자판기 — 0G", HUD.COL_INK)
	_coin_lbl.add_theme_font_size_override("font_size", 17)
	shop_v.add_child(_coin_lbl)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_v.add_child(sc)
	_items_box = VBoxContainer.new()
	_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_box.add_theme_constant_override("separation", 6)
	sc.add_child(_items_box)

	var sfoot := HBoxContainer.new()
	sfoot.add_theme_constant_override("separation", 8)
	_btn_reroll = Button.new(); _btn_reroll.text = "상점 리롤 (10G)"
	_btn_reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud._style_btn(_btn_reroll, Color("#d8ecf0"))
	_btn_reroll.pressed.connect(func(): reroll_pressed.emit())
	_btn_reroll.focus_mode = Control.FOCUS_ALL
	_btn_next = Button.new(); _btn_next.text = "다음 웨이브로 →"
	_btn_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud._style_btn(_btn_next, HUD.COL_TEAL, Color.WHITE)
	_btn_next.focus_mode = Control.FOCUS_ALL
	_btn_next.pressed.connect(func(): next_pressed.emit())
	sfoot.add_child(_btn_reroll); sfoot.add_child(_btn_next)
	shop_v.add_child(sfoot)

func show_offers(coins: int, offers: Array[Dictionary], reroll_cost: int = 10) -> void:
	var was_vis := visible
	visible = true
	if not was_vis and _hud != null and get_child_count() > 0:
		_hud.animate_paper_open(get_child(0) as Control)
	if _btn_next != null:
		_btn_next.call_deferred("grab_focus")
	_coin_lbl.text = "심야 캡슐 자판기 — 보유 %dG ([유지] 선택 시 다음 웨이브 유지)" % coins
	_btn_reroll.text = "상점 리롤 (%dG)" % reroll_cost
	_btn_reroll.disabled = coins < reroll_cost
	for c in _items_box.get_children():
		c.queue_free()
	for i in range(offers.size()):
		var o: Dictionary = offers[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.text = "%s (%dG) — %s" % [o["title"], int(o["cost"]), o["desc"]]
		btn.disabled = coins < int(o["cost"])
		var o_type: String = str(o.get("type", ""))
		if o_type == "relic":
			_hud._style_btn(btn, Color("#fff3d1"), HUD.COL_INK, HUD.COL_GOLD)
		elif o_type == "item":
			_hud._style_btn(btn, Color("#eef6f9"), HUD.COL_INK, HUD.COL_BLUE)
		else:
			_hud._style_btn(btn, HUD.COL_CARD)
		var idx := i
		btn.pressed.connect(func(): buy_pressed.emit(idx))
		var fbtn := Button.new()
		var is_frz := bool(o.get("frozen", false))
		fbtn.text = "유지됨" if is_frz else "유지"
		_hud._style_btn(fbtn, Color("#cbe9f7") if is_frz else HUD.COL_KRAFT, HUD.COL_INK, HUD.COL_BLUE if is_frz else HUD.COL_BORDER)
		fbtn.pressed.connect(func(): freeze_toggled.emit(idx))
		row.add_child(btn); row.add_child(fbtn)
		_items_box.add_child(row)
