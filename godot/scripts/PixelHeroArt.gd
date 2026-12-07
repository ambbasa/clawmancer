class_name PixelHeroArt
extends RefCounted

static var _cache: Dictionary = {}

static func _px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)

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

static func _fill_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var x0 := clampi(int(floor(cx - rx)), 0, img.get_width() - 1)
	var x1 := clampi(int(ceil(cx + rx)), 0, img.get_width() - 1)
	var y0 := clampi(int(floor(cy - ry)), 0, img.get_height() - 1)
	var y1 := clampi(int(ceil(cy + ry)), 0, img.get_height() - 1)
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var dx := (float(px) - cx) / maxf(0.1, rx)
			var dy := (float(py) - cy) / maxf(0.1, ry)
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(px, py, col)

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

static func _draw_hi_res_hero(img: Image, u: Dictionary) -> void:
	var pal: Dictionary = u["pal"]
	var armor := Color(pal["armor"])
	var armor_hi := armor.lightened(0.28)
	var armor_sh := armor.darkened(0.28)
	var armor_dk := armor.darkened(0.45)
	var trim := Color(pal["trim"])
	var trim_hi := trim.lightened(0.25)
	var skin := Color(pal["skin"])
	var skin_hi := skin.lightened(0.12)
	var skin_sh := skin.darkened(0.18)
	var hair := Color(pal["hair"])
	var hair_hi := hair.lightened(0.25)
	var hair_sh := hair.darkened(0.25)
	var cape := Color(pal["cape"])
	var cape_hi := cape.lightened(0.16)
	var cape_sh := cape.darkened(0.32)
	var ink := Color("#161124")

	# 1. Flowing Layered Cape (behind body, folded pleats)
	_fill_rect(img, 20, 35, 24, 21, cape)
	_fill_rect(img, 18, 42, 4, 15, cape_sh)
	_fill_rect(img, 42, 42, 4, 15, cape_sh)
	_fill_rect(img, 22, 37, 4, 17, cape_hi)
	_fill_rect(img, 36, 37, 5, 18, cape_sh)
	_fill_rect(img, 20, 54, 24, 3, cape_sh)

	# 2. Boots, Greaves & Kneepads (detailed shading + soles)
	# Left leg
	_fill_rect(img, 23, 50, 6, 10, Color("#2c243b"))
	_fill_rect(img, 23, 50, 2, 9, Color("#483c5e")) # highlight
	_fill_rect(img, 24, 52, 4, 3, armor)           # kneepad
	_fill_rect(img, 22, 58, 7, 3, Color("#1b1526")) # sole
	# Right leg
	_fill_rect(img, 35, 50, 6, 10, Color("#2c243b"))
	_fill_rect(img, 35, 50, 2, 9, Color("#483c5e"))
	_fill_rect(img, 36, 52, 4, 3, armor_sh)
	_fill_rect(img, 35, 58, 7, 3, Color("#1b1526"))

	# 3. Torso Armor / Tunic (multi-tone breastplate + emblem + sash)
	_fill_rect(img, 22, 33, 20, 18, armor)
	_fill_rect(img, 22, 33, 5, 16, armor_hi)
	_fill_rect(img, 37, 34, 5, 16, armor_sh)
	_fill_rect(img, 25, 35, 14, 10, trim)
	_fill_rect(img, 26, 36, 5, 4, trim_hi)
	# Collar / Neck shadow
	_fill_rect(img, 26, 32, 12, 3, ink)
	_fill_rect(img, 28, 32, 8, 2, skin_sh)
	# Belt + Pouch + Gold Buckle
	_fill_rect(img, 21, 45, 22, 4, Color("#3f291c"))
	_fill_rect(img, 21, 45, 22, 1, Color("#634330"))
	_fill_rect(img, 29, 44, 6, 5, Color("#ffd93d"))
	_fill_rect(img, 30, 45, 4, 3, Color("#fff5b8"))
	_fill_rect(img, 23, 46, 4, 4, Color("#5c3a24")) # belt pouch
	# Tasset / Tunic skirt flap
	_fill_rect(img, 23, 49, 18, 3, armor_sh)
	_fill_rect(img, 29, 49, 6, 4, trim)

	# 4. Layered Pauldrons, Sleeves & Gloves
	# Left shoulder & arm
	_fill_ellipse(img, 19.0, 36.0, 4.5, 4.0, armor_hi)
	_fill_rect(img, 16, 38, 6, 9, armor)
	_fill_rect(img, 16, 45, 6, 4, Color("#3a281d")) # glove
	_fill_rect(img, 17, 46, 2, 2, Color("#634330"))
	# Right shoulder & arm
	_fill_ellipse(img, 45.0, 36.0, 4.5, 4.0, armor_sh)
	_fill_rect(img, 42, 38, 6, 9, armor_sh)
	_fill_rect(img, 42, 45, 6, 4, Color("#2b1d14"))
	_fill_rect(img, 43, 46, 2, 2, Color("#523626"))

	# 5. Sculpted Head & Expressive 16-bit RPG Face!
	_fill_ellipse(img, 32.0, 23.0, 11.5, 10.5, skin)
	_fill_rect(img, 23, 18, 18, 13, skin)
	_fill_rect(img, 24, 17, 6, 5, skin_hi) # forehead light
	_fill_rect(img, 23, 30, 18, 3, skin_sh) # chin shade
	# Ears
	_fill_rect(img, 20, 23, 2, 4, skin_sh)
	_fill_rect(img, 42, 23, 2, 4, skin_sh)

	# Hair volume, side locks & anime-pixel bangs
	_fill_ellipse(img, 32.0, 16.0, 12.5, 6.5, hair)
	_fill_rect(img, 20, 16, 4, 12, hair)
	_fill_rect(img, 40, 16, 4, 12, hair_sh)
	# Bangs spikes
	_fill_rect(img, 23, 16, 4, 5, hair)
	_fill_rect(img, 28, 16, 5, 6, hair)
	_fill_rect(img, 35, 16, 5, 5, hair_sh)
	# Specular hair shine band
	_fill_rect(img, 24, 13, 14, 2, hair_hi)
	_fill_rect(img, 26, 12, 8, 1, hair_hi)

	# Expressive RPG Eyes (iris + pupil + dual white catchlights + brow + blush!)
	var eye_col := trim.lightened(0.1)
	# Left eye
	_fill_rect(img, 24, 21, 5, 1, hair_sh)        # eyebrow
	_fill_rect(img, 24, 23, 5, 6, Color("#151022"))
	_fill_rect(img, 25, 26, 3, 3, eye_col)        # colored lower iris
	_fill_rect(img, 24, 23, 2, 2, Color.WHITE)    # main catchlight
	_px(img, 27, 27, Color.WHITE)                 # secondary sparkle
	# Right eye
	_fill_rect(img, 35, 21, 5, 1, hair_sh)
	_fill_rect(img, 35, 23, 5, 6, Color("#151022"))
	_fill_rect(img, 36, 26, 3, 3, eye_col)
	_fill_rect(img, 35, 23, 2, 2, Color.WHITE)
	_px(img, 38, 27, Color.WHITE)
	# Cheek blush & cute pixel mouth
	_fill_rect(img, 22, 28, 3, 2, Color("#f28b95"))
	_fill_rect(img, 39, 28, 3, 2, Color("#f28b95"))
	_fill_rect(img, 30, 30, 4, 1, Color("#b86b5e"))

	# 6. High-Detail Class Headgear & Oversized Iconic Weapons!
	match u["id"]:
		"knight":
			# Steel Plumed Knight Helm + Visor Trim
			_fill_rect(img, 20, 10, 24, 8, Color("#bcc8d8"))
			_fill_rect(img, 22, 10, 10, 4, Color("#edf4fc"))
			_fill_rect(img, 38, 11, 6, 7, Color("#7e8fa6"))
			_fill_rect(img, 20, 16, 24, 2, Color("#ffd93d")) # gold brow trim
			# Sweeping Crimson Plume
			_fill_ellipse(img, 32.0, 6.0, 5.0, 4.5, Color("#e63946"))
			_fill_rect(img, 29, 4, 4, 3, Color("#ff858d"))
			# Fluted Greatsword (right hand)
			_fill_rect(img, 49, 10, 5, 34, Color("#dbe4f0"))
			_fill_rect(img, 49, 10, 2, 33, Color.WHITE)
			_fill_rect(img, 51, 13, 1, 28, Color("#8899ad")) # fuller groove
			_fill_rect(img, 50, 7, 3, 4, Color.WHITE)        # blade tip
			_fill_rect(img, 45, 42, 13, 3, Color("#ffd93d")) # crossguard
			_fill_rect(img, 50, 45, 3, 6, Color("#5c3a24"))  # grip
			_fill_rect(img, 49, 51, 5, 3, Color("#ffd93d"))  # pommel
			# Crest Kite Shield (left hand)
			_fill_rect(img, 7, 34, 12, 18, Color("#c92a2a"))
			_fill_rect(img, 9, 52, 8, 3, Color("#991b1b"))
			_stroke_rect(img, 7, 34, 12, 18, 2, Color("#d4deeb"))
			_fill_rect(img, 12, 37, 2, 12, Color("#ffd93d"))
			_fill_rect(img, 9, 41, 8, 2, Color("#ffd93d"))
		"paladin":
			# Winged Golden Crown
			_fill_rect(img, 20, 10, 24, 6, Color("#ffd93d"))
			_fill_rect(img, 22, 5, 4, 6, Color("#fff3b0"))
			_fill_rect(img, 30, 3, 4, 8, Color("#fff3b0"))
			_fill_rect(img, 38, 5, 4, 6, Color("#fff3b0"))
			_fill_rect(img, 31, 11, 2, 3, Color("#4cc9f0")) # sapphire gem
			# Radiant Cathedral Warhammer
			_fill_rect(img, 49, 20, 4, 34, Color("#8d5524"))
			_fill_rect(img, 49, 20, 1, 34, Color("#b87b48"))
			_fill_rect(img, 43, 8, 16, 12, Color("#ffd93d"))
			_fill_rect(img, 44, 9, 14, 4, Color("#fff9db"))
			_fill_rect(img, 48, 12, 6, 5, Color("#4cc9f0"))  # glowing holy core
			_fill_rect(img, 49, 13, 3, 2, Color.WHITE)
		"lancer":
			# Azure Dragoon Helm with twin ear fins
			_fill_rect(img, 20, 10, 24, 7, Color("#4d82b8"))
			_fill_rect(img, 22, 10, 10, 3, Color("#8ecae6"))
			_fill_rect(img, 16, 7, 5, 7, Color("#e0fbfc"))
			_fill_rect(img, 43, 7, 5, 7, Color("#e0fbfc"))
			# Long Halberd Spear + Flowing Teal Ribbon
			_fill_rect(img, 51, 12, 3, 48, Color("#cbd5e1"))
			_fill_rect(img, 51, 12, 1, 48, Color.WHITE)
			_fill_rect(img, 48, 3, 9, 11, Color("#4ecdc4"))
			_fill_rect(img, 50, 4, 4, 7, Color("#c9fffb"))
			_fill_rect(img, 54, 15, 6, 4, Color("#ff6b6b")) # tassel
			_fill_rect(img, 56, 19, 5, 4, Color("#ff6b6b"))
		"archer":
			# Forest Ranger Hood + Leaf Clasp + Quiver
			_fill_rect(img, 18, 9, 28, 9, Color("#2d6a4f"))
			_fill_rect(img, 22, 5, 20, 6, Color("#40916c"))
			_fill_rect(img, 17, 14, 5, 15, Color("#1b4332"))
			_fill_rect(img, 42, 14, 5, 15, Color("#1b4332"))
			_fill_rect(img, 30, 12, 4, 3, Color("#ffd93d"))
			# Quiver with feathered arrows behind shoulder
			_fill_rect(img, 13, 26, 6, 12, Color("#6f4e37"))
			_fill_rect(img, 13, 22, 2, 5, Color("#f1faee"))
			_fill_rect(img, 16, 21, 2, 6, Color("#ff6b6b"))
			# Carved Recurve Bow + Bowstring + Nocked Arrow
			_fill_rect(img, 49, 18, 4, 28, Color("#9c6644"))
			_fill_rect(img, 46, 16, 4, 4, Color("#7f4f24"))
			_fill_rect(img, 46, 44, 4, 4, Color("#7f4f24"))
			_fill_rect(img, 46, 19, 1, 26, Color("#f1faee")) # string
			_fill_rect(img, 44, 31, 14, 2, Color("#e2e8f0")) # arrow
			_fill_rect(img, 56, 30, 3, 4, Color("#4ecdc4"))  # arrowhead
		"musketeer":
			# Cavalier Wide Hat + Sweeping Red Plume
			_fill_rect(img, 13, 12, 38, 4, Color("#24314a"))
			_fill_rect(img, 20, 5, 24, 8, Color("#3b4f78"))
			_fill_rect(img, 20, 10, 24, 2, Color("#ffd166"))
			_fill_ellipse(img, 44.0, 8.0, 6.0, 3.5, Color("#ff595e"))
			_fill_rect(img, 42, 6, 6, 2, Color("#ff999c"))
			# Brass-Banded Flintlock Musket
			_fill_rect(img, 40, 34, 20, 4, Color("#475569"))
			_fill_rect(img, 40, 34, 20, 1, Color("#cbd5e1"))
			_fill_rect(img, 46, 34, 2, 4, Color("#ffd166")) # brass band
			_fill_rect(img, 55, 34, 2, 4, Color("#ffd166"))
			_fill_rect(img, 36, 37, 10, 5, Color("#8d5524")) # wooden stock
		"pyro":
			# Pointed Archmage Hat + Gold Buckle Band
			_fill_rect(img, 12, 12, 40, 4, Color("#4a1c7a"))
			_fill_rect(img, 19, 6, 26, 7, Color("#6c3baa"))
			_fill_rect(img, 25, 2, 14, 5, Color("#7e4bc4"))
			_fill_rect(img, 20, 10, 24, 2, Color("#ff9f1c"))
			_fill_rect(img, 30, 9, 4, 4, Color("#ffd93d"))
			# Blazing Fire Staff with multi-layer flame orb
			_fill_rect(img, 50, 18, 4, 38, Color("#7f4f24"))
			_fill_rect(img, 50, 18, 1, 38, Color("#b07d4f"))
			_fill_ellipse(img, 52.0, 12.0, 6.5, 6.5, Color("#ff595e"))
			_fill_ellipse(img, 52.0, 13.0, 4.5, 4.5, Color("#ff9f1c"))
			_fill_ellipse(img, 52.0, 14.0, 2.5, 2.5, Color("#fff3b0"))
			_px(img, 51, 13, Color.WHITE)
		"bard":
			# Minstrel Beret + Golden Feather
			_fill_ellipse(img, 32.0, 11.0, 14.0, 5.5, Color("#e86a92"))
			_fill_rect(img, 22, 8, 14, 3, Color("#ff9ebb"))
			_fill_ellipse(img, 43.0, 7.0, 5.0, 3.0, Color("#ffe66d"))
			# Ornate Golden Harp with strings
			_fill_rect(img, 44, 27, 14, 3, Color("#ffd93d"))
			_fill_rect(img, 44, 27, 3, 19, Color("#ffd93d"))
			_fill_rect(img, 55, 29, 3, 15, Color("#f59e0b"))
			_fill_rect(img, 44, 44, 13, 3, Color("#ffd93d"))
			for sx in [48, 50, 52, 54]:
				_fill_rect(img, sx, 30, 1, 14, Color("#fff9e6"))
		"rogue":
			# Shadow Cowl + Glowing Cyan Half-Mask + Trailing Scarf
			_fill_rect(img, 19, 9, 26, 9, Color("#1f1c2b"))
			_fill_rect(img, 21, 10, 10, 3, Color("#3a3552"))
			_fill_rect(img, 21, 27, 22, 6, Color("#2ec4b6"))
			_fill_rect(img, 22, 28, 16, 2, Color("#80ffea"))
			_fill_rect(img, 12, 31, 9, 4, Color("#2ec4b6")) # scarf tail
			_fill_rect(img, 8, 34, 7, 4, Color("#1c7c7d"))
			# Twin Glowing Plasma Daggers
			_fill_rect(img, 8, 37, 4, 16, Color("#4ecdc4"))
			_fill_rect(img, 9, 38, 2, 14, Color.WHITE)
			_fill_rect(img, 7, 49, 6, 2, Color("#ffd93d"))
			_fill_rect(img, 52, 37, 4, 16, Color("#4ecdc4"))
			_fill_rect(img, 53, 38, 2, 14, Color.WHITE)
			_fill_rect(img, 51, 49, 6, 2, Color("#ffd93d"))

static func get_standee_texture(unit_id: String, star: int = 1) -> ImageTexture:
	var key := "hero64_%s_%d" % [unit_id, star]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_hi_res_hero(img, u)
	_add_pixel_outline(img, Color("#ffd93d") if star == 3 else Color("#120d1d"))
	if star >= 2:
		var sx := 32 - star * 4
		for i in range(star):
			_fill_rect(img, sx + i * 8, 0, 6, 6, Color("#120d1d"))
			_fill_rect(img, sx + i * 8 + 1, 1, 4, 4, Color("#ffd93d"))
			_fill_rect(img, sx + i * 8 + 2, 2, 2, 2, Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_box_front_texture(unit_id: String, is_merge: bool = false) -> ImageTexture:
	var key := "box64_%s_%d" % [unit_id, 1 if is_merge else 0]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var rarity_col := Color("#ffd93d") if is_merge else (Color("#b388ff") if u["rarity"] == "epic" else (Color("#4cc9f0") if u["rarity"] == "rare" else Color("#f5a623")))
	# Crisp 72x80 collector display window wrapping the full 64x64 hero!
	var img := Image.create(72, 80, false, Image.FORMAT_RGBA8)
	img.fill(Color("#1b1629"))
	# Clean studio gradient showcase inside the box window
	_fill_rect(img, 4, 8, 64, 66, Color("#2c2542"))
	_fill_rect(img, 6, 10, 60, 44, Color("#3a3258"))
	_fill_rect(img, 6, 54, 60, 18, Color("#241e38"))
	_stroke_rect(img, 0, 0, 72, 80, 3, rarity_col)
	_fill_rect(img, 3, 3, 66, 6, rarity_col)

	var hero_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	hero_img.fill(Color(0, 0, 0, 0))
	_draw_hi_res_hero(hero_img, u)
	_add_pixel_outline(hero_img, Color("#120d1d"))
	img.blend_rect(hero_img, Rect2i(0, 0, 64, 64), Vector2i(4, 11))

	# Subtle glossy window highlight
	for i in range(10):
		_fill_rect(img, 6 + i, 11, 1, 10 - i, Color(1, 1, 1, 0.22))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_special_box_texture(kind: String, bg_hex: String, accent_hex: String) -> ImageTexture:
	var key := "spec64_%s_%s" % [kind, bg_hex]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var bg := Color(bg_hex)
	img.fill(bg)
	_fill_rect(img, 4, 4, 56, 24, bg.lightened(0.14))
	_stroke_rect(img, 2, 2, 60, 60, 4, Color(accent_hex))
	_fill_rect(img, 28, 6, 8, 52, Color(accent_hex))
	_fill_rect(img, 6, 28, 52, 8, Color(accent_hex))
	_fill_rect(img, 22, 22, 20, 20, Color("#fff7e8"))
	_stroke_rect(img, 22, 22, 20, 20, 2, Color("#120d1d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_enemy_texture(enemy_type: String, is_boss: bool = false) -> ImageTexture:
	var key := "enemy64_%s_%d" % [enemy_type, 1 if is_boss else 0]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color("#e63946") if is_boss else Color(GameData.ENEMY_DEFS.get(enemy_type, {}).get("color", "#777777"))
	var col_hi := col.lightened(0.28)
	var col_sh := col.darkened(0.30)

	# 64x64 Detailed RPG Monster / Boss Silhouette!
	_fill_ellipse(img, 32.0, 36.0, 17.0, 16.0, col)
	_fill_ellipse(img, 26.0, 31.0, 9.0, 10.0, col_hi)
	_fill_rect(img, 36, 26, 12, 22, col_sh)
	# Stubby armored feet
	_fill_rect(img, 18, 50, 9, 7, col_sh)
	_fill_rect(img, 37, 50, 9, 7, col_sh)
	# Glowing angry pixel eyes + brows
	_fill_rect(img, 19, 28, 10, 3, Color("#140f1d"))
	_fill_rect(img, 35, 28, 10, 3, Color("#140f1d"))
	_fill_rect(img, 20, 31, 8, 6, Color("#ffd93d"))
	_fill_rect(img, 36, 31, 8, 6, Color("#ffd93d"))
	_fill_rect(img, 23, 33, 3, 4, Color("#140f1d"))
	_fill_rect(img, 38, 33, 3, 4, Color("#140f1d"))
	_px(img, 22, 32, Color.WHITE)
	_px(img, 37, 32, Color.WHITE)
	# Fangs / Grimace
	_fill_rect(img, 24, 42, 16, 4, Color("#140f1d"))
	_fill_rect(img, 26, 42, 3, 2, Color.WHITE)
	_fill_rect(img, 35, 42, 3, 2, Color.WHITE)

	if is_boss:
		# Towering Boss Crown + Red Stamp Hammer
		_fill_rect(img, 17, 11, 30, 10, Color("#ffd93d"))
		_fill_rect(img, 19, 5, 6, 7, Color("#fff3b0"))
		_fill_rect(img, 29, 3, 6, 9, Color("#fff3b0"))
		_fill_rect(img, 39, 5, 6, 7, Color("#fff3b0"))
		_fill_rect(img, 51, 20, 4, 34, Color("#475569"))
		_fill_rect(img, 45, 10, 16, 11, Color("#ff4757"))
		_fill_rect(img, 47, 12, 12, 3, Color("#ffd93d"))
	else:
		# Horns / Wind-up Key / Shield accents
		_fill_rect(img, 18, 16, 6, 8, col_sh)
		_fill_rect(img, 40, 16, 6, 8, col_sh)

	_add_pixel_outline(img, Color("#120d1d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
