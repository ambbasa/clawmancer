class_name PixelHeroArt
extends RefCounted

static var _cache: Dictionary = {}

static func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	var x0 := clampi(x, 0, img.get_width())
	var y0 := clampi(y, 0, img.get_height())
	var x1 := clampi(x + w, 0, img.get_width())
	var y1 := clampi(y + h, 0, img.get_height())
	for py in range(y0, y1):
		for px in range(x0, x1):
			img.set_pixel(px, py, col)

static func _stroke_rect(img: Image, x: int, y: int, w: int, h: int, thick: int, col: Color) -> void:
	_fill_rect(img, x, y, w, thick, col)
	_fill_rect(img, x, y + h - thick, w, thick, col)
	_fill_rect(img, x, y, thick, h, col)
	_fill_rect(img, x + w - thick, y, thick, h, col)

static func _draw_humanoid_hero(img: Image, ox: int, oy: int, u: Dictionary) -> void:
	var pal: Dictionary = u["pal"]
	var armor := Color(pal["armor"])
	var trim := Color(pal["trim"])
	var skin := Color(pal["skin"])
	var hair := Color(pal["hair"])
	var cape := Color(pal["cape"])
	var outline := Color("#1a1426")

	# Shadow
	_fill_rect(img, ox + 13, oy + 44, 22, 4, Color(0.16, 0.12, 0.2, 0.3))
	# Cape
	_fill_rect(img, ox + 14, oy + 24, 20, 17, cape)
	# Boots
	_fill_rect(img, ox + 17, oy + 38, 5, 7, Color("#2d2438"))
	_fill_rect(img, ox + 26, oy + 38, 5, 7, Color("#2d2438"))
	# Torso + outline
	_fill_rect(img, ox + 15, oy + 23, 18, 16, outline)
	_fill_rect(img, ox + 16, oy + 24, 16, 14, armor)
	_fill_rect(img, ox + 19, oy + 25, 10, 11, trim)
	_fill_rect(img, ox + 16, oy + 34, 16, 3, Color("#3b2b20"))
	_fill_rect(img, ox + 22, oy + 34, 4, 3, Color("#ffd93d"))
	# Arms
	_fill_rect(img, ox + 11, oy + 25, 4, 9, armor)
	_fill_rect(img, ox + 33, oy + 25, 4, 9, armor)
	# Head + expressive pixel eyes
	_fill_rect(img, ox + 16, oy + 10, 16, 14, outline)
	_fill_rect(img, ox + 17, oy + 11, 14, 12, skin)
	_fill_rect(img, ox + 17, oy + 10, 14, 5, hair)
	_fill_rect(img, ox + 16, oy + 12, 3, 7, hair)
	_fill_rect(img, ox + 29, oy + 12, 3, 7, hair)
	_fill_rect(img, ox + 19, oy + 16, 3, 4, Color("#151020"))
	_fill_rect(img, ox + 26, oy + 16, 3, 4, Color("#151020"))
	_fill_rect(img, ox + 19, oy + 16, 1, 1, Color.WHITE)
	_fill_rect(img, ox + 26, oy + 16, 1, 1, Color.WHITE)
	_fill_rect(img, ox + 17, oy + 19, 2, 2, Color("#f28b95"))
	_fill_rect(img, ox + 29, oy + 19, 2, 2, Color("#f28b95"))

	# Iconic class headgear & weapons
	match u["id"]:
		"knight":
			_fill_rect(img, ox + 16, oy + 8, 16, 6, Color("#b8c4d4"))
			_fill_rect(img, ox + 22, oy + 5, 4, 4, Color("#e63946"))
			_fill_rect(img, ox + 36, oy + 14, 3, 22, Color("#e2e8f0"))
			_fill_rect(img, ox + 34, oy + 28, 7, 3, Color("#ffd93d"))
			_fill_rect(img, ox + 7, oy + 24, 7, 12, Color("#c92a2a"))
			_fill_rect(img, ox + 9, oy + 26, 3, 8, Color("#ffd93d"))
		"paladin":
			_fill_rect(img, ox + 16, oy + 8, 16, 5, Color("#ffd93d"))
			_fill_rect(img, ox + 22, oy + 5, 4, 4, Color("#fff3b0"))
			_fill_rect(img, ox + 35, oy + 16, 3, 20, Color("#8d5524"))
			_fill_rect(img, ox + 32, oy + 13, 10, 6, Color("#ffd93d"))
		"lancer":
			_fill_rect(img, ox + 16, oy + 8, 16, 5, Color("#5a8bbd"))
			_fill_rect(img, ox + 18, oy + 6, 12, 3, Color("#e0fbfc"))
			_fill_rect(img, ox + 36, oy + 8, 2, 32, Color("#cbd5e1"))
			_fill_rect(img, ox + 35, oy + 6, 4, 5, Color("#4ecdc4"))
		"archer":
			_fill_rect(img, ox + 15, oy + 8, 18, 6, Color("#2d6a4f"))
			_fill_rect(img, ox + 14, oy + 11, 4, 8, Color("#2d6a4f"))
			_fill_rect(img, ox + 36, oy + 16, 3, 18, Color("#8d5524"))
			_fill_rect(img, ox + 34, oy + 17, 2, 16, Color("#f1faee"))
		"musketeer":
			_fill_rect(img, ox + 13, oy + 9, 22, 3, Color("#2b3a55"))
			_fill_rect(img, ox + 17, oy + 5, 14, 5, Color("#3b4f78"))
			_fill_rect(img, ox + 29, oy + 4, 5, 4, Color("#e63946"))
			_fill_rect(img, ox + 33, oy + 22, 11, 3, Color("#4a5568"))
			_fill_rect(img, ox + 31, oy + 24, 5, 3, Color("#8d5524"))
		"pyro":
			_fill_rect(img, ox + 12, oy + 10, 24, 3, Color("#4a1c7a"))
			_fill_rect(img, ox + 17, oy + 4, 14, 7, Color("#6c3baa"))
			_fill_rect(img, ox + 21, oy + 2, 6, 3, Color("#ff9f1c"))
			_fill_rect(img, ox + 36, oy + 14, 3, 24, Color("#8d5524"))
			_fill_rect(img, ox + 34, oy + 10, 7, 7, Color("#ff9f1c"))
			_fill_rect(img, ox + 36, oy + 12, 3, 3, Color("#fff3b0"))
		"bard":
			_fill_rect(img, ox + 15, oy + 7, 18, 5, Color("#e86a92"))
			_fill_rect(img, ox + 28, oy + 5, 5, 4, Color("#ffe66d"))
			_fill_rect(img, ox + 34, oy + 20, 8, 11, Color("#ffd93d"))
			_fill_rect(img, ox + 36, oy + 22, 4, 7, Color("#f6efe2"))
		"rogue":
			_fill_rect(img, ox + 16, oy + 9, 16, 5, Color("#1d1b26"))
			_fill_rect(img, ox + 17, oy + 19, 14, 4, Color("#4ecdc4"))
			_fill_rect(img, ox + 8, oy + 26, 4, 10, Color("#4ecdc4"))
			_fill_rect(img, ox + 36, oy + 26, 4, 10, Color("#4ecdc4"))

static func get_standee_texture(unit_id: String, star: int = 1) -> ImageTexture:
	var key := "standee_%s_%d" % [unit_id, star]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var img := Image.create(48, 56, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var border := Color("#ffd93d") if star == 3 else (Color("#b388ff") if u["rarity"] == "epic" else (Color("#4cc9f0") if u["rarity"] == "rare" else Color("#d6c8b0")))
	_fill_rect(img, 2, 2, 44, 52, Color("#f6efe2"))
	_stroke_rect(img, 2, 2, 44, 52, 3 if star == 3 else 2, border)
	_draw_humanoid_hero(img, 0, 0, u)
	# Star pips at top-left
	for i in range(star):
		_fill_rect(img, 5 + i * 5, 5, 4, 4, Color("#1a1426"))
		_fill_rect(img, 6 + i * 5, 6, 2, 2, Color("#ffd93d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_box_front_texture(unit_id: String, is_merge: bool = false) -> ImageTexture:
	var key := "box_%s_%d" % [unit_id, 1 if is_merge else 0]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var rarity_col := Color("#ffd93d") if is_merge else (Color("#b388ff") if u["rarity"] == "epic" else (Color("#4cc9f0") if u["rarity"] == "rare" else Color("#f5a623")))
	var img := Image.create(64, 80, false, Image.FORMAT_RGBA8)
	img.fill(Color(u["pal"]["cape"]))
	_fill_rect(img, 3, 3, 58, 74, Color("#1b1626"))
	_stroke_rect(img, 4, 4, 56, 72, 3 if is_merge else 2, rarity_col)
	# Header bar
	_fill_rect(img, 6, 6, 52, 7, rarity_col)
	# Cream window with pixel hero inside!
	_fill_rect(img, 8, 15, 48, 52, Color("#f6efe2"))
	_draw_humanoid_hero(img, 8, 13, u)
	# Window acetate gloss corner
	for i in range(9):
		_fill_rect(img, 9 + i, 16, 1, 9 - i, Color(1, 1, 1, 0.22))
	# Bottom barcode / nameplate strip
	_fill_rect(img, 6, 68, 52, 7, Color("#14101d"))
	_fill_rect(img, 10, 70, 26, 3, rarity_col)
	_fill_rect(img, 42, 70, 12, 3, Color("#f6efe2"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_special_box_texture(kind: String, bg_hex: String, accent_hex: String) -> ImageTexture:
	var key := "spec_%s_%s" % [kind, bg_hex]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(bg_hex))
	_stroke_rect(img, 2, 2, 44, 44, 3, Color(accent_hex))
	_fill_rect(img, 21, 6, 6, 36, Color(accent_hex))
	_fill_rect(img, 6, 21, 36, 6, Color(accent_hex))
	_fill_rect(img, 18, 18, 12, 12, Color("#f6efe2"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_enemy_texture(enemy_type: String, is_boss: bool = false) -> ImageTexture:
	var key := "enemy_%s_%d" % [enemy_type, 1 if is_boss else 0]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(48, 56, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bg := Color("#2c1828") if is_boss else Color("#e8dfd1")
	var border := Color("#ff4757") if is_boss else Color("#5e4b6e")
	var body_col := Color("#ff4757") if is_boss else Color(GameData.ENEMY_DEFS.get(enemy_type, {}).get("color", "#777777"))
	_fill_rect(img, 2, 2, 44, 52, bg)
	_stroke_rect(img, 2, 2, 44, 52, 3, border)
	_fill_rect(img, 11, 12, 26, 30, Color("#140f1d"))
	_fill_rect(img, 13, 14, 22, 26, body_col)
	_fill_rect(img, 16, 20, 5, 4, Color("#ffd93d"))
	_fill_rect(img, 27, 20, 5, 4, Color("#ffd93d"))
	_fill_rect(img, 18, 21, 2, 2, Color("#140f1d"))
	_fill_rect(img, 28, 21, 2, 2, Color("#140f1d"))
	if is_boss:
		_fill_rect(img, 12, 6, 24, 6, Color("#ffd93d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
