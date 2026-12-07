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

static func _add_pixel_outline(img: Image, outline_col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var copy := img.duplicate() as Image
	for y in range(h):
		for x in range(w):
			if copy.get_pixel(x, y).a > 0.1:
				continue
			var hit := false
			for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and nx < w and ny >= 0 and ny < h:
					if copy.get_pixel(nx, ny).a > 0.5:
						hit = true
						break
			if hit:
				img.set_pixel(x, y, outline_col)

static func _draw_slotbound_hero(img: Image, u: Dictionary) -> void:
	var pal: Dictionary = u["pal"]
	var armor := Color(pal["armor"])
	var armor_hi := armor.lightened(0.26)
	var armor_sh := armor.darkened(0.28)
	var trim := Color(pal["trim"])
	var skin := Color(pal["skin"])
	var skin_sh := skin.darkened(0.16)
	var hair := Color(pal["hair"])
	var hair_hi := hair.lightened(0.22)
	var cape := Color(pal["cape"])
	var cape_sh := cape.darkened(0.30)

	# Flowing Cape (behind)
	_fill_rect(img, 10, 18, 12, 11, cape)
	_fill_rect(img, 10, 26, 12, 3, cape_sh)

	# Boots & Legs (with highlight)
	_fill_rect(img, 12, 26, 3, 4, Color("#2a2238"))
	_fill_rect(img, 17, 26, 3, 4, Color("#2a2238"))
	_fill_rect(img, 12, 26, 2, 1, Color("#4a3f5e"))
	_fill_rect(img, 17, 26, 2, 1, Color("#4a3f5e"))

	# Torso Armor / Tunic (shaded left-lit!)
	_fill_rect(img, 11, 17, 10, 9, armor)
	_fill_rect(img, 11, 17, 3, 8, armor_hi)
	_fill_rect(img, 18, 18, 3, 8, armor_sh)
	_fill_rect(img, 13, 18, 6, 5, trim)
	_fill_rect(img, 11, 23, 10, 2, Color("#3a281d")) # Belt
	_fill_rect(img, 15, 23, 2, 2, Color("#ffd93d")) # Gold buckle

	# Shoulders & Arms
	_fill_rect(img, 8, 17, 3, 6, armor_hi)
	_fill_rect(img, 21, 17, 3, 6, armor_sh)
	_fill_rect(img, 8, 22, 3, 2, skin)
	_fill_rect(img, 21, 22, 3, 2, skin_sh)

	# Head (Large expressive Chibi/Slotbound RPG proportions!)
	_fill_rect(img, 10, 7, 12, 10, skin)
	_fill_rect(img, 10, 15, 12, 2, skin_sh)
	# Hair base + bangs + specular highlight
	_fill_rect(img, 10, 6, 12, 4, hair)
	_fill_rect(img, 9, 8, 2, 6, hair)
	_fill_rect(img, 21, 8, 2, 6, hair)
	_fill_rect(img, 11, 7, 8, 1, hair_hi)
	# Expressive RPG pixel eyes (2x3 dark + bright white catchlight + cheek blush)
	_fill_rect(img, 12, 11, 2, 3, Color("#151022"))
	_fill_rect(img, 18, 11, 2, 3, Color("#151022"))
	_fill_rect(img, 12, 11, 1, 1, Color.WHITE)
	_fill_rect(img, 18, 11, 1, 1, Color.WHITE)
	_fill_rect(img, 10, 14, 2, 1, Color("#f28b95"))
	_fill_rect(img, 20, 14, 2, 1, Color("#f28b95"))

	# Iconic Class Headgear & Oversized Silhouette Weapons (Slotbound readability!)
	match u["id"]:
		"knight":
			# Steel Plumed Helm + Greatsword + Crest Shield
			_fill_rect(img, 10, 5, 12, 4, Color("#c8d4e3"))
			_fill_rect(img, 11, 5, 6, 2, Color("#eef4fc"))
			_fill_rect(img, 14, 2, 4, 3, Color("#e63946"))
			_fill_rect(img, 24, 6, 3, 18, Color("#e2e8f0"))
			_fill_rect(img, 24, 6, 1, 17, Color.WHITE)
			_fill_rect(img, 22, 19, 7, 2, Color("#ffd93d"))
			_fill_rect(img, 4, 17, 6, 9, Color("#c92a2a"))
			_fill_rect(img, 6, 19, 2, 5, Color("#ffd93d"))
		"paladin":
			# Golden Crown + Radiant Warhammer
			_fill_rect(img, 10, 4, 12, 4, Color("#ffd93d"))
			_fill_rect(img, 12, 2, 2, 2, Color("#fff3b0"))
			_fill_rect(img, 18, 2, 2, 2, Color("#fff3b0"))
			_fill_rect(img, 24, 9, 2, 16, Color("#8d5524"))
			_fill_rect(img, 21, 5, 8, 5, Color("#ffd93d"))
			_fill_rect(img, 22, 6, 6, 2, Color("#fff9db"))
		"lancer":
			# Visor Helm + Long Azure Halberd
			_fill_rect(img, 10, 5, 12, 4, Color("#5a8bbd"))
			_fill_rect(img, 12, 4, 8, 2, Color("#e0fbfc"))
			_fill_rect(img, 25, 3, 2, 26, Color("#cbd5e1"))
			_fill_rect(img, 23, 2, 5, 6, Color("#4ecdc4"))
			_fill_rect(img, 24, 3, 2, 3, Color("#c9fffb"))
		"archer":
			# Ranger Hood + Recurve Bow
			_fill_rect(img, 9, 5, 14, 4, Color("#2d6a4f"))
			_fill_rect(img, 8, 7, 3, 7, Color("#2d6a4f"))
			_fill_rect(img, 13, 3, 6, 2, Color("#52b788"))
			_fill_rect(img, 24, 10, 2, 14, Color("#9c6644"))
			_fill_rect(img, 22, 11, 2, 12, Color("#f1faee"))
		"musketeer":
			# Wide Plumed Tricorne Hat + Long Musket
			_fill_rect(img, 7, 6, 18, 2, Color("#24314a"))
			_fill_rect(img, 10, 3, 12, 4, Color("#3b4f78"))
			_fill_rect(img, 19, 2, 5, 3, Color("#ff595e"))
			_fill_rect(img, 21, 17, 9, 2, Color("#64748b"))
			_fill_rect(img, 20, 19, 4, 2, Color("#8d5524"))
		"pyro":
			# Pointed Wizard Hat + Blazing Fire Staff
			_fill_rect(img, 7, 6, 18, 2, Color("#4a1c7a"))
			_fill_rect(img, 10, 3, 12, 3, Color("#6c3baa"))
			_fill_rect(img, 13, 1, 6, 2, Color("#ff9f1c"))
			_fill_rect(img, 25, 8, 2, 19, Color("#8d5524"))
			_fill_rect(img, 23, 4, 6, 6, Color("#ff6b35"))
			_fill_rect(img, 24, 5, 4, 4, Color("#ffd93d"))
			_fill_rect(img, 25, 6, 2, 2, Color.WHITE)
		"bard":
			# Magenta Beret + Golden Harp
			_fill_rect(img, 9, 4, 14, 4, Color("#e86a92"))
			_fill_rect(img, 19, 2, 4, 3, Color("#ffe66d"))
			_fill_rect(img, 22, 14, 7, 9, Color("#ffd93d"))
			_fill_rect(img, 24, 16, 3, 5, Color("#fff3d6"))
		"rogue":
			# Shadow Cowl + Cyan Mask + Twin Glowing Daggers
			_fill_rect(img, 10, 5, 12, 4, Color("#1d1b26"))
			_fill_rect(img, 10, 14, 12, 3, Color("#4ecdc4"))
			_fill_rect(img, 4, 19, 3, 8, Color("#4ecdc4"))
			_fill_rect(img, 5, 20, 1, 6, Color.WHITE)
			_fill_rect(img, 25, 19, 3, 8, Color("#4ecdc4"))
			_fill_rect(img, 26, 20, 1, 6, Color.WHITE)

static func get_standee_texture(unit_id: String, star: int = 1) -> ImageTexture:
	var key := "hero_cutout_%s_%d" % [unit_id, star]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_slotbound_hero(img, u)
	# Crisp 1px dark silhouette outline (or golden outline for 3-star!)
	_add_pixel_outline(img, Color("#ffd93d") if star == 3 else Color("#120d1d"))
	# Small star pips floating above head for 2-star / 3-star
	if star >= 2:
		var sx := 16 - star * 2
		for i in range(star):
			_fill_rect(img, sx + i * 4, 0, 3, 3, Color("#120d1d"))
			_fill_rect(img, sx + i * 4 + 1, 1, 1, 1, Color("#ffd93d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_box_front_texture(unit_id: String, is_merge: bool = false) -> ImageTexture:
	var key := "box_hd_%s_%d" % [unit_id, 1 if is_merge else 0]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var rarity_col := Color("#ffd93d") if is_merge else (Color("#b388ff") if u["rarity"] == "epic" else (Color("#4cc9f0") if u["rarity"] == "rare" else Color("#f5a623")))
	# Clean 36x40 collector display card: dark indigo studio backdrop + crisp cutout hero!
	var img := Image.create(36, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color("#1d182b"))
	# Subtle light inner showcase panel so dark-armored heroes pop cleanly
	_fill_rect(img, 2, 4, 32, 32, Color("#2c2542"))
	_fill_rect(img, 3, 5, 30, 30, Color("#3a3154"))
	_stroke_rect(img, 0, 0, 36, 40, 2, rarity_col)
	_fill_rect(img, 2, 2, 32, 3, rarity_col)

	# Stamp the crisp 32x32 cutout hero right in the center!
	var hero_img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	hero_img.fill(Color(0, 0, 0, 0))
	_draw_slotbound_hero(hero_img, u)
	_add_pixel_outline(hero_img, Color("#120d1d"))
	img.blend_rect(hero_img, Rect2i(0, 0, 32, 32), Vector2i(2, 5))

	# Glossy corner highlight
	for i in range(5):
		_fill_rect(img, 3 + i, 6, 1, 5 - i, Color(1, 1, 1, 0.25))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_special_box_texture(kind: String, bg_hex: String, accent_hex: String) -> ImageTexture:
	var key := "spec_hd_%s_%s" % [kind, bg_hex]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(bg_hex))
	_stroke_rect(img, 1, 1, 30, 30, 2, Color(accent_hex))
	_fill_rect(img, 14, 4, 4, 24, Color(accent_hex))
	_fill_rect(img, 4, 14, 24, 4, Color(accent_hex))
	_fill_rect(img, 11, 11, 10, 10, Color("#fff7e8"))
	_stroke_rect(img, 11, 11, 10, 10, 1, Color("#120d1d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_enemy_texture(enemy_type: String, is_boss: bool = false) -> ImageTexture:
	var key := "enemy_cutout_%s_%d" % [enemy_type, 1 if is_boss else 0]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color("#e63946") if is_boss else Color(GameData.ENEMY_DEFS.get(enemy_type, {}).get("color", "#777777"))
	var col_hi := col.lightened(0.25)
	var col_sh := col.darkened(0.30)

	# Expressive RPG Pixel Monster silhouette (transparent background!)
	_fill_rect(img, 8, 10, 16, 16, col)
	_fill_rect(img, 8, 10, 5, 14, col_hi)
	_fill_rect(img, 19, 12, 5, 14, col_sh)
	# Feet
	_fill_rect(img, 9, 26, 4, 3, col_sh)
	_fill_rect(img, 19, 26, 4, 3, col_sh)
	# Glowing angry eyes
	_fill_rect(img, 10, 15, 4, 3, Color("#ffd93d"))
	_fill_rect(img, 18, 15, 4, 3, Color("#ffd93d"))
	_fill_rect(img, 11, 16, 2, 2, Color("#140f1d"))
	_fill_rect(img, 19, 16, 2, 2, Color("#140f1d"))
	# Horns / Boss Crown
	if is_boss:
		_fill_rect(img, 9, 5, 14, 5, Color("#ffd93d"))
		_fill_rect(img, 10, 3, 3, 2, Color("#ff595e"))
		_fill_rect(img, 19, 3, 3, 2, Color("#ff595e"))
	else:
		_fill_rect(img, 9, 7, 3, 3, col_sh)
		_fill_rect(img, 20, 7, 3, 3, col_sh)

	_add_pixel_outline(img, Color("#120d1d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
