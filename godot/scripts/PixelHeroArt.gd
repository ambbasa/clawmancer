class_name PixelHeroArt
extends RefCounted

static var _cache: Dictionary = {}
static var _anim_cache: Dictionary = {}
static var _external_img_cache: Dictionary = {}

static func clear_cache() -> void:
	_cache.clear()
	_anim_cache.clear()
	_external_img_cache.clear()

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

static func _draw_star_badges(img: Image, star: int) -> void:
	if star < 2:
		return
	var cx := int(img.get_width() / 2)
	var sx := cx - star * 4
	for i in range(star):
		_fill_rect(img, sx + i * 8, 0, 6, 6, Color("#120d1d"))
		_fill_rect(img, sx + i * 8 + 1, 1, 4, 4, Color("#ffd93d"))
		_fill_rect(img, sx + i * 8 + 2, 2, 2, 2, Color.WHITE)

static func _is_frame_empty(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			if img.get_pixel(x, y).a > 0.08:
				return false
	return true

static func _load_external_image(path: String) -> Image:
	if _external_img_cache.has(path):
		return _external_img_cache[path]
	var img: Image = null
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			var raw := (res as Texture2D).get_image()
			if raw != null and not raw.is_empty():
				img = raw.duplicate() as Image
				if img.get_format() != Image.FORMAT_RGBA8:
					img.convert(Image.FORMAT_RGBA8)
		elif res is Image:
			img = (res as Image).duplicate() as Image
			if img.get_format() != Image.FORMAT_RGBA8:
				img.convert(Image.FORMAT_RGBA8)
	_external_img_cache[path] = img
	return img

static func _slice_row_frames(sheet: Image, row: int, frame_w: int, frame_h: int) -> Array[Image]:
	var frames: Array[Image] = []
	if sheet == null or frame_w <= 0 or frame_h <= 0:
		return frames
	var cols := maxi(1, int(sheet.get_width() / frame_w))
	var y0 := row * frame_h
	if y0 + frame_h > sheet.get_height():
		return frames
	for c in range(cols):
		var sub := Image.create(frame_w, frame_h, false, Image.FORMAT_RGBA8)
		sub.fill(Color(0, 0, 0, 0))
		sub.blit_rect(sheet, Rect2i(c * frame_w, y0, frame_w, frame_h), Vector2i.ZERO)
		if not _is_frame_empty(sub):
			frames.append(sub)
	return frames

static func _try_load_external_anim_images(folder: String, entity_id: String, anim_name: String) -> Array[Image]:
	var base := "res://assets/%s/%s" % [folder, entity_id]
	# 1. Combined 2-row sheet: <id>_sheet.png (row 0 = idle, row 1 = attack)
	var sheet := _load_external_image(base + "_sheet.png")
	if sheet != null:
		var has_two_rows := sheet.get_height() >= 128 or (sheet.get_height() % 2 == 0 and sheet.get_width() >= sheet.get_height())
		var rows := 2 if has_two_rows and sheet.get_height() >= 64 * 2 else 1
		var fh := int(sheet.get_height() / rows)
		var fw := fh
		var target_row := 1 if (anim_name == "attack" and rows >= 2) else 0
		var sliced := _slice_row_frames(sheet, target_row, fw, fh)
		if not sliced.is_empty():
			return sliced
		if target_row == 1:
			return _slice_row_frames(sheet, 0, fw, fh)

	# 2. Separate state strip: <id>_idle.png or <id>_attack.png
	var strip := _load_external_image("%s_%s.png" % [base, anim_name])
	if strip != null:
		var fh := strip.get_height()
		var fw := fh if strip.get_width() >= fh else strip.get_width()
		var sliced := _slice_row_frames(strip, 0, fw, fh)
		if not sliced.is_empty():
			return sliced

	# 3. Single static PNG: <id>.png (fallback for both idle and attack)
	var single := _load_external_image(base + ".png")
	if single != null:
		var fh := single.get_height()
		var fw := fh if single.get_width() >= fh * 2 else single.get_width()
		var sliced := _slice_row_frames(single, 0, fw, fh)
		if not sliced.is_empty():
			return sliced

	return []

static func has_external_sprite(folder: String, entity_id: String) -> bool:
	var base := "res://assets/%s/%s" % [folder, entity_id]
	for suffix: String in ["_sheet.png", "_idle.png", "_attack.png", ".png"]:
		if ResourceLoader.exists(base + suffix):
			return true
	return false

static func _draw_hi_res_hero(img: Image, u: Dictionary, anim_name: String = "idle", frame_idx: int = 0) -> void:
	var pal: Dictionary = u["pal"]
	var armor := Color(pal["armor"])
	var armor_hi := armor.lightened(0.28)
	var armor_sh := armor.darkened(0.28)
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

	# Animation offsets (4-frame idle breath/cape sway, 3-frame attack windup -> strike -> recover)
	var bob_y := 0
	var head_y := 0
	var cape_dx := 0
	var wep_dx := 0
	var wep_dy := 0
	var blink := false
	var attack_flash := false

	if anim_name == "idle":
		match frame_idx % 4:
			0:
				bob_y = 0; head_y = 0; cape_dx = 0
			1:
				bob_y = 1; head_y = 1; cape_dx = -1; wep_dy = 1
			2:
				bob_y = 0; head_y = 0; cape_dx = 1; blink = true
			3:
				bob_y = -1; head_y = -1; cape_dx = 0; wep_dy = -1
	elif anim_name == "attack":
		match frame_idx % 3:
			0:
				# Wind-up anticipation (pull back)
				bob_y = 1; head_y = 1; cape_dx = -2; wep_dx = -4; wep_dy = -3
			1:
				# Active strike lunge (thrust forward + flash)
				bob_y = -1; head_y = -1; cape_dx = -3; wep_dx = 6; wep_dy = 2; attack_flash = true
			2:
				# Follow-through recovery
				bob_y = 0; head_y = 0; cape_dx = -1; wep_dx = 2; wep_dy = 1

	# 1. Flowing Layered Cape (behind body, folded pleats)
	_fill_rect(img, 20 + cape_dx, 35 + bob_y, 24, 21, cape)
	_fill_rect(img, 18 + cape_dx, 42 + bob_y, 4, 15, cape_sh)
	_fill_rect(img, 42 + cape_dx, 42 + bob_y, 4, 15, cape_sh)
	_fill_rect(img, 22 + cape_dx, 37 + bob_y, 4, 17, cape_hi)
	_fill_rect(img, 36 + cape_dx, 37 + bob_y, 5, 18, cape_sh)
	_fill_rect(img, 20 + cape_dx, 54 + bob_y, 24, 3, cape_sh)

	# 2. Boots, Greaves & Kneepads (grounded on floor)
	var stride := 2 if (anim_name == "attack" and frame_idx == 1) else 0
	# Left leg
	_fill_rect(img, 23 - stride, 50, 6, 10, Color("#2c243b"))
	_fill_rect(img, 23 - stride, 50, 2, 9, Color("#483c5e"))
	_fill_rect(img, 24 - stride, 52, 4, 3, armor)
	_fill_rect(img, 22 - stride, 58, 7, 3, Color("#1b1526"))
	# Right leg
	_fill_rect(img, 35 + stride, 50, 6, 10, Color("#2c243b"))
	_fill_rect(img, 35 + stride, 50, 2, 9, Color("#483c5e"))
	_fill_rect(img, 36 + stride, 52, 4, 3, armor_sh)
	_fill_rect(img, 35 + stride, 58, 7, 3, Color("#1b1526"))

	# 3. Torso Armor / Tunic
	_fill_rect(img, 22, 33 + bob_y, 20, 18, armor)
	_fill_rect(img, 22, 33 + bob_y, 5, 16, armor_hi)
	_fill_rect(img, 37, 34 + bob_y, 5, 16, armor_sh)
	_fill_rect(img, 25, 35 + bob_y, 14, 10, trim)
	_fill_rect(img, 26, 36 + bob_y, 5, 4, trim_hi)
	# Collar / Neck shadow
	_fill_rect(img, 26, 32 + bob_y, 12, 3, ink)
	_fill_rect(img, 28, 32 + bob_y, 8, 2, skin_sh)
	# Belt + Pouch + Gold Buckle
	_fill_rect(img, 21, 45 + bob_y, 22, 4, Color("#3f291c"))
	_fill_rect(img, 21, 45 + bob_y, 22, 1, Color("#634330"))
	_fill_rect(img, 29, 44 + bob_y, 6, 5, Color("#ffd93d"))
	_fill_rect(img, 30, 45 + bob_y, 4, 3, Color("#fff5b8"))
	_fill_rect(img, 23, 46 + bob_y, 4, 4, Color("#5c3a24"))
	# Tasset / Tunic skirt flap
	_fill_rect(img, 23, 49 + bob_y, 18, 3, armor_sh)
	_fill_rect(img, 29, 49 + bob_y, 6, 4, trim)

	# 4. Layered Pauldrons, Sleeves & Gloves
	_fill_ellipse(img, 19.0, 36.0 + float(bob_y), 4.5, 4.0, armor_hi)
	_fill_rect(img, 16, 38 + bob_y, 6, 9, armor)
	_fill_rect(img, 16, 45 + bob_y, 6, 4, Color("#3a281d"))
	_fill_rect(img, 17, 46 + bob_y, 2, 2, Color("#634330"))

	_fill_ellipse(img, 45.0 + float(wep_dx) * 0.3, 36.0 + float(bob_y + wep_dy * 0.3), 4.5, 4.0, armor_sh)
	_fill_rect(img, 42 + int(wep_dx * 0.3), 38 + bob_y + int(wep_dy * 0.3), 6, 9, armor_sh)
	_fill_rect(img, 42 + int(wep_dx * 0.4), 45 + bob_y + int(wep_dy * 0.4), 6, 4, Color("#2b1d14"))
	_fill_rect(img, 43 + int(wep_dx * 0.4), 46 + bob_y + int(wep_dy * 0.4), 2, 2, Color("#523626"))

	# 5. Sculpted Head & Expressive 16-bit RPG Face
	_fill_ellipse(img, 32.0, 23.0 + float(head_y), 11.5, 10.5, skin)
	_fill_rect(img, 23, 18 + head_y, 18, 13, skin)
	_fill_rect(img, 24, 17 + head_y, 6, 5, skin_hi)
	_fill_rect(img, 23, 30 + head_y, 18, 3, skin_sh)
	_fill_rect(img, 20, 23 + head_y, 2, 4, skin_sh)
	_fill_rect(img, 42, 23 + head_y, 2, 4, skin_sh)

	# Hair volume, side locks & bangs
	_fill_ellipse(img, 32.0, 16.0 + float(head_y), 12.5, 6.5, hair)
	_fill_rect(img, 20, 16 + head_y, 4, 12, hair)
	_fill_rect(img, 40, 16 + head_y, 4, 12, hair_sh)
	_fill_rect(img, 23, 16 + head_y, 4, 5, hair)
	_fill_rect(img, 28, 16 + head_y, 5, 6, hair)
	_fill_rect(img, 35, 16 + head_y, 5, 5, hair_sh)
	_fill_rect(img, 24, 13 + head_y, 14, 2, hair_hi)
	_fill_rect(img, 26, 12 + head_y, 8, 1, hair_hi)

	# Expressive RPG Eyes (with blink frame in idle)
	var eye_col := trim.lightened(0.1)
	if blink:
		_fill_rect(img, 24, 26 + head_y, 5, 2, Color("#151022"))
		_fill_rect(img, 35, 26 + head_y, 5, 2, Color("#151022"))
	else:
		_fill_rect(img, 24, 21 + head_y, 5, 1, hair_sh)
		_fill_rect(img, 24, 23 + head_y, 5, 6, Color("#151022"))
		_fill_rect(img, 25, 26 + head_y, 3, 3, eye_col)
		_fill_rect(img, 24, 23 + head_y, 2, 2, Color.WHITE)
		_px(img, 27, 27 + head_y, Color.WHITE)

		_fill_rect(img, 35, 21 + head_y, 5, 1, hair_sh)
		_fill_rect(img, 35, 23 + head_y, 5, 6, Color("#151022"))
		_fill_rect(img, 36, 26 + head_y, 3, 3, eye_col)
		_fill_rect(img, 35, 23 + head_y, 2, 2, Color.WHITE)
		_px(img, 38, 27 + head_y, Color.WHITE)

	_fill_rect(img, 22, 28 + head_y, 3, 2, Color("#f28b95"))
	_fill_rect(img, 39, 28 + head_y, 3, 2, Color("#f28b95"))
	_fill_rect(img, 30, 30 + head_y, 4, 1, Color("#b86b5e"))

	# 6. Class Headgear & Iconic Weapons (animated with wep_dx / wep_dy)
	match str(u.get("art_base", u["id"])):
		"knight":
			_fill_rect(img, 20, 10 + head_y, 24, 8, Color("#bcc8d8"))
			_fill_rect(img, 22, 10 + head_y, 10, 4, Color("#edf4fc"))
			_fill_rect(img, 38, 11 + head_y, 6, 7, Color("#7e8fa6"))
			_fill_rect(img, 20, 16 + head_y, 24, 2, Color("#ffd93d"))
			_fill_ellipse(img, 32.0 + float(cape_dx), 6.0 + float(head_y), 5.0, 4.5, Color("#e63946"))
			_fill_rect(img, 29 + cape_dx, 4 + head_y, 4, 3, Color("#ff858d"))
			# Fluted Greatsword
			_fill_rect(img, 49 + wep_dx, 10 + wep_dy, 5, 34, Color("#dbe4f0"))
			_fill_rect(img, 49 + wep_dx, 10 + wep_dy, 2, 33, Color.WHITE)
			_fill_rect(img, 51 + wep_dx, 13 + wep_dy, 1, 28, Color("#8899ad"))
			_fill_rect(img, 50 + wep_dx, 7 + wep_dy, 3, 4, Color.WHITE)
			_fill_rect(img, 45 + wep_dx, 42 + wep_dy, 13, 3, Color("#ffd93d"))
			_fill_rect(img, 50 + wep_dx, 45 + wep_dy, 3, 6, Color("#5c3a24"))
			_fill_rect(img, 49 + wep_dx, 51 + wep_dy, 5, 3, Color("#ffd93d"))
			if attack_flash:
				_fill_rect(img, 54, 14, 7, 26, Color(1.0, 0.96, 0.78, 0.85))
			# Crest Kite Shield
			_fill_rect(img, 7, 34 + bob_y, 12, 18, Color("#c92a2a"))
			_fill_rect(img, 9, 52 + bob_y, 8, 3, Color("#991b1b"))
			_stroke_rect(img, 7, 34 + bob_y, 12, 18, 2, Color("#d4deeb"))
			_fill_rect(img, 12, 37 + bob_y, 2, 12, Color("#ffd93d"))
			_fill_rect(img, 9, 41 + bob_y, 8, 2, Color("#ffd93d"))
		"paladin":
			_fill_rect(img, 20, 10 + head_y, 24, 6, Color("#ffd93d"))
			_fill_rect(img, 22, 5 + head_y, 4, 6, Color("#fff3b0"))
			_fill_rect(img, 30, 3 + head_y, 4, 8, Color("#fff3b0"))
			_fill_rect(img, 38, 5 + head_y, 4, 6, Color("#fff3b0"))
			_fill_rect(img, 31, 11 + head_y, 2, 3, Color("#4cc9f0"))
			# Radiant Cathedral Warhammer
			_fill_rect(img, 49 + wep_dx, 20 + wep_dy, 4, 34, Color("#8d5524"))
			_fill_rect(img, 49 + wep_dx, 20 + wep_dy, 1, 34, Color("#b87b48"))
			_fill_rect(img, 43 + wep_dx, 8 + wep_dy, 16, 12, Color("#ffd93d"))
			_fill_rect(img, 44 + wep_dx, 9 + wep_dy, 14, 4, Color("#fff9db"))
			_fill_rect(img, 48 + wep_dx, 12 + wep_dy, 6, 5, Color("#4cc9f0"))
			_fill_rect(img, 49 + wep_dx, 13 + wep_dy, 3, 2, Color.WHITE)
			if attack_flash:
				_fill_ellipse(img, 54.0, 16.0, 7.0, 7.0, Color(0.55, 0.92, 1.0, 0.75))
		"lancer":
			_fill_rect(img, 20, 10 + head_y, 24, 7, Color("#4d82b8"))
			_fill_rect(img, 22, 10 + head_y, 10, 3, Color("#8ecae6"))
			_fill_rect(img, 16, 7 + head_y, 5, 7, Color("#e0fbfc"))
			_fill_rect(img, 43, 7 + head_y, 5, 7, Color("#e0fbfc"))
			# Long Halberd Spear
			_fill_rect(img, 51 + wep_dx, 12 + wep_dy, 3, 48, Color("#cbd5e1"))
			_fill_rect(img, 51 + wep_dx, 12 + wep_dy, 1, 48, Color.WHITE)
			_fill_rect(img, 48 + wep_dx, 3 + wep_dy, 9, 11, Color("#4ecdc4"))
			_fill_rect(img, 50 + wep_dx, 4 + wep_dy, 4, 7, Color("#c9fffb"))
			_fill_rect(img, 54 + wep_dx, 15 + wep_dy + cape_dx, 6, 4, Color("#ff6b6b"))
			_fill_rect(img, 56 + wep_dx, 19 + wep_dy + cape_dx, 5, 4, Color("#ff6b6b"))
			if attack_flash:
				_fill_rect(img, 54, 6, 8, 8, Color(0.65, 1.0, 0.95, 0.85))
		"archer":
			_fill_rect(img, 18, 9 + head_y, 28, 9, Color("#2d6a4f"))
			_fill_rect(img, 22, 5 + head_y, 20, 6, Color("#40916c"))
			_fill_rect(img, 17, 14 + head_y, 5, 15, Color("#1b4332"))
			_fill_rect(img, 42, 14 + head_y, 5, 15, Color("#1b4332"))
			_fill_rect(img, 30, 12 + head_y, 4, 3, Color("#ffd93d"))
			_fill_rect(img, 13, 26 + bob_y, 6, 12, Color("#6f4e37"))
			_fill_rect(img, 13, 22 + bob_y, 2, 5, Color("#f1faee"))
			_fill_rect(img, 16, 21 + bob_y, 2, 6, Color("#ff6b6b"))
			# Recurve Bow + Arrow
			_fill_rect(img, 49 + int(wep_dx * 0.4), 18 + bob_y, 4, 28, Color("#9c6644"))
			_fill_rect(img, 46 + int(wep_dx * 0.4), 16 + bob_y, 4, 4, Color("#7f4f24"))
			_fill_rect(img, 46 + int(wep_dx * 0.4), 44 + bob_y, 4, 4, Color("#7f4f24"))
			var pull := -3 if (anim_name == "attack" and frame_idx == 0) else 0
			_fill_rect(img, 46 + pull, 19 + bob_y, 1, 26, Color("#f1faee"))
			if not attack_flash:
				_fill_rect(img, 44 + pull, 31 + bob_y, 14, 2, Color("#e2e8f0"))
				_fill_rect(img, 56 + pull, 30 + bob_y, 3, 4, Color("#4ecdc4"))
			else:
				_fill_rect(img, 54, 30 + bob_y, 9, 4, Color(0.7, 1.0, 0.9, 0.9))
		"musketeer":
			_fill_rect(img, 13, 12 + head_y, 38, 4, Color("#24314a"))
			_fill_rect(img, 20, 5 + head_y, 24, 8, Color("#3b4f78"))
			_fill_rect(img, 20, 10 + head_y, 24, 2, Color("#ffd166"))
			_fill_ellipse(img, 44.0 + float(cape_dx), 8.0 + float(head_y), 6.0, 3.5, Color("#ff595e"))
			_fill_rect(img, 42 + cape_dx, 6 + head_y, 6, 2, Color("#ff999c"))
			# Brass-Banded Flintlock Musket
			var recoil := -3 if attack_flash else int(wep_dx * 0.3)
			_fill_rect(img, 40 + recoil, 34 + bob_y, 20, 4, Color("#475569"))
			_fill_rect(img, 40 + recoil, 34 + bob_y, 20, 1, Color("#cbd5e1"))
			_fill_rect(img, 46 + recoil, 34 + bob_y, 2, 4, Color("#ffd166"))
			_fill_rect(img, 55 + recoil, 34 + bob_y, 2, 4, Color("#ffd166"))
			_fill_rect(img, 36 + recoil, 37 + bob_y, 10, 5, Color("#8d5524"))
			if attack_flash:
				_fill_ellipse(img, 59.0, 36.0 + float(bob_y), 4.5, 4.5, Color("#ffe66d"))
				_fill_ellipse(img, 59.0, 36.0 + float(bob_y), 2.5, 2.5, Color.WHITE)
		"pyro":
			_fill_rect(img, 12, 12 + head_y, 40, 4, Color("#4a1c7a"))
			_fill_rect(img, 19, 6 + head_y, 26, 7, Color("#6c3baa"))
			_fill_rect(img, 25, 2 + head_y, 14, 5, Color("#7e4bc4"))
			_fill_rect(img, 20, 10 + head_y, 24, 2, Color("#ff9f1c"))
			_fill_rect(img, 30, 9 + head_y, 4, 4, Color("#ffd93d"))
			# Blazing Fire Staff
			_fill_rect(img, 50 + int(wep_dx * 0.4), 18 + wep_dy, 4, 38, Color("#7f4f24"))
			_fill_rect(img, 50 + int(wep_dx * 0.4), 18 + wep_dy, 1, 38, Color("#b07d4f"))
			var flame_r := 8.0 if attack_flash else (6.5 + float(frame_idx % 2) * 0.8)
			_fill_ellipse(img, 52.0 + float(wep_dx) * 0.4, 12.0 + float(wep_dy), flame_r, flame_r, Color("#ff595e"))
			_fill_ellipse(img, 52.0 + float(wep_dx) * 0.4, 13.0 + float(wep_dy), flame_r * 0.7, flame_r * 0.7, Color("#ff9f1c"))
			_fill_ellipse(img, 52.0 + float(wep_dx) * 0.4, 14.0 + float(wep_dy), flame_r * 0.4, flame_r * 0.4, Color("#fff3b0"))
			_px(img, 51 + int(wep_dx * 0.4), 13 + wep_dy, Color.WHITE)
		"bard":
			_fill_ellipse(img, 32.0, 11.0 + float(head_y), 14.0, 5.5, Color("#e86a92"))
			_fill_rect(img, 22, 8 + head_y, 14, 3, Color("#ff9ebb"))
			_fill_ellipse(img, 43.0 + float(cape_dx), 7.0 + float(head_y), 5.0, 3.0, Color("#ffe66d"))
			# Golden Harp
			_fill_rect(img, 44 + int(wep_dx * 0.3), 27 + wep_dy, 14, 3, Color("#ffd93d"))
			_fill_rect(img, 44 + int(wep_dx * 0.3), 27 + wep_dy, 3, 19, Color("#ffd93d"))
			_fill_rect(img, 55 + int(wep_dx * 0.3), 29 + wep_dy, 3, 15, Color("#f59e0b"))
			_fill_rect(img, 44 + int(wep_dx * 0.3), 44 + wep_dy, 13, 3, Color("#ffd93d"))
			for sx: int in [48, 50, 52, 54]:
				_fill_rect(img, sx + int(wep_dx * 0.3), 30 + wep_dy, 1, 14, Color("#fff9e6"))
			if attack_flash:
				_fill_rect(img, 50, 16, 4, 4, Color("#ffe66d"))
				_fill_rect(img, 53, 11, 2, 6, Color("#ffe66d"))
		"rogue":
			_fill_rect(img, 19, 9 + head_y, 26, 9, Color("#1f1c2b"))
			_fill_rect(img, 21, 10 + head_y, 10, 3, Color("#3a3552"))
			_fill_rect(img, 21, 27 + head_y, 22, 6, Color("#2ec4b6"))
			_fill_rect(img, 22, 28 + head_y, 16, 2, Color("#80ffea"))
			_fill_rect(img, 12 + cape_dx, 31 + bob_y, 9, 4, Color("#2ec4b6"))
			_fill_rect(img, 8 + cape_dx, 34 + bob_y, 7, 4, Color("#1c7c7d"))
			# Twin Glowing Plasma Daggers
			_fill_rect(img, 8 - int(wep_dx * 0.4), 37 + wep_dy, 4, 16, Color("#4ecdc4"))
			_fill_rect(img, 9 - int(wep_dx * 0.4), 38 + wep_dy, 2, 14, Color.WHITE)
			_fill_rect(img, 7 - int(wep_dx * 0.4), 49 + wep_dy, 6, 2, Color("#ffd93d"))
			_fill_rect(img, 52 + wep_dx, 37 + wep_dy, 4, 16, Color("#4ecdc4"))
			_fill_rect(img, 53 + wep_dx, 38 + wep_dy, 2, 14, Color.WHITE)
			_fill_rect(img, 51 + wep_dx, 49 + wep_dy, 6, 2, Color("#ffd93d"))
			if attack_flash:
				_fill_rect(img, 50, 28, 10, 4, Color(0.5, 1.0, 0.95, 0.9))

static func _draw_enemy_frame(img: Image, enemy_type: String, is_boss: bool, anim_name: String, frame_idx: int) -> void:
	var col := Color("#e63946") if is_boss else Color(GameData.ENEMY_DEFS.get(enemy_type, {}).get("color", "#777777"))
	var col_hi := col.lightened(0.28)
	var col_sh := col.darkened(0.30)

	var bob_y := 0
	var lunge_x := 0
	var hammer_dy := 0
	if anim_name == "idle":
		match frame_idx % 4:
			0: bob_y = 0
			1: bob_y = -2
			2: bob_y = 0
			3: bob_y = 1
	elif anim_name == "attack":
		match frame_idx % 3:
			0: bob_y = -2; lunge_x = 3; hammer_dy = -5
			1: bob_y = 2; lunge_x = -5; hammer_dy = 6
			2: bob_y = 0; lunge_x = -1; hammer_dy = 1

	_fill_ellipse(img, 32.0 + float(lunge_x), 36.0 + float(bob_y), 17.0, 16.0, col)
	_fill_ellipse(img, 26.0 + float(lunge_x), 31.0 + float(bob_y), 9.0, 10.0, col_hi)
	_fill_rect(img, 36 + lunge_x, 26 + bob_y, 12, 22, col_sh)
	# Feet (stepping)
	var f_off := 2 if (frame_idx % 2 == 1) else -1
	_fill_rect(img, 18 + f_off, 50, 9, 7, col_sh)
	_fill_rect(img, 37 - f_off, 50, 9, 7, col_sh)
	# Angry glowing eyes
	_fill_rect(img, 19 + lunge_x, 28 + bob_y, 10, 3, Color("#140f1d"))
	_fill_rect(img, 35 + lunge_x, 28 + bob_y, 10, 3, Color("#140f1d"))
	var eye_c := Color("#ff4757") if (anim_name == "attack" and frame_idx == 1) else Color("#ffd93d")
	_fill_rect(img, 20 + lunge_x, 31 + bob_y, 8, 6, eye_c)
	_fill_rect(img, 36 + lunge_x, 31 + bob_y, 8, 6, eye_c)
	_fill_rect(img, 23 + lunge_x, 33 + bob_y, 3, 4, Color("#140f1d"))
	_fill_rect(img, 38 + lunge_x, 33 + bob_y, 3, 4, Color("#140f1d"))
	_px(img, 22 + lunge_x, 32 + bob_y, Color.WHITE)
	_px(img, 37 + lunge_x, 32 + bob_y, Color.WHITE)
	# Fangs
	_fill_rect(img, 24 + lunge_x, 42 + bob_y, 16, 4, Color("#140f1d"))
	_fill_rect(img, 26 + lunge_x, 42 + bob_y, 3, 2, Color.WHITE)
	_fill_rect(img, 35 + lunge_x, 42 + bob_y, 3, 2, Color.WHITE)

	if is_boss:
		_fill_rect(img, 17 + lunge_x, 11 + bob_y, 30, 10, Color("#ffd93d"))
		_fill_rect(img, 19 + lunge_x, 5 + bob_y, 6, 7, Color("#fff3b0"))
		_fill_rect(img, 29 + lunge_x, 3 + bob_y, 6, 9, Color("#fff3b0"))
		_fill_rect(img, 39 + lunge_x, 5 + bob_y, 6, 7, Color("#fff3b0"))
		_fill_rect(img, 51 + lunge_x, 20 + hammer_dy, 4, 34, Color("#475569"))
		_fill_rect(img, 45 + lunge_x, 10 + hammer_dy, 16, 11, Color("#ff4757"))
		_fill_rect(img, 47 + lunge_x, 12 + hammer_dy, 12, 3, Color("#ffd93d"))
	else:
		_fill_rect(img, 18 + lunge_x, 16 + bob_y, 6, 8, col_sh)
		_fill_rect(img, 40 + lunge_x, 16 + bob_y, 6, 8, col_sh)

static func get_unit_anim_frames(unit_id: String, star: int = 1, anim_name: String = "idle") -> Array[Texture2D]:
	var key := "hero_anim_%s_%d_%s" % [unit_id, star, anim_name]
	if _anim_cache.has(key):
		return _anim_cache[key]

	var frames: Array[Texture2D] = []
	var ext_imgs := _try_load_external_anim_images("heroes", unit_id, anim_name)
	if not ext_imgs.is_empty():
		for raw_img: Image in ext_imgs:
			var img := raw_img.duplicate() as Image
			if star == 3:
				_add_pixel_outline(img, Color("#ffd93d"))
			_draw_star_badges(img, star)
			frames.append(ImageTexture.create_from_image(img))
	else:
		var u := GameData.get_unit(unit_id)
		var count := 3 if anim_name == "attack" else 4
		for i in range(count):
			var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			_draw_hi_res_hero(img, u, anim_name, i)
			_add_pixel_outline(img, Color("#ffd93d") if star == 3 else Color("#120d1d"))
			_draw_star_badges(img, star)
			frames.append(ImageTexture.create_from_image(img))

	_anim_cache[key] = frames
	return frames

static func get_enemy_anim_frames(enemy_type: String, is_boss: bool = false, anim_name: String = "idle") -> Array[Texture2D]:
	var eid := "boss" if is_boss else enemy_type
	var key := "enemy_anim_%s_%d_%s" % [eid, 1 if is_boss else 0, anim_name]
	if _anim_cache.has(key):
		return _anim_cache[key]

	var frames: Array[Texture2D] = []
	var ext_imgs := _try_load_external_anim_images("enemies", eid, anim_name)
	if not ext_imgs.is_empty():
		for raw_img: Image in ext_imgs:
			frames.append(ImageTexture.create_from_image(raw_img))
	else:
		var count := 3 if anim_name == "attack" else 4
		for i in range(count):
			var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			_draw_enemy_frame(img, enemy_type, is_boss, anim_name, i)
			_add_pixel_outline(img, Color("#ffd93d") if is_boss else Color("#120d1d"))
			frames.append(ImageTexture.create_from_image(img))

	_anim_cache[key] = frames
	return frames

static func get_standee_texture(unit_id: String, star: int = 1) -> ImageTexture:
	var frames := get_unit_anim_frames(unit_id, star, "idle")
	return frames[0] as ImageTexture

static func get_box_front_texture(unit_id: String, is_merge: bool = false) -> ImageTexture:
	var key := "box64_%s_%d" % [unit_id, 1 if is_merge else 0]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var rarity_col := Color("#ffd93d") if is_merge else (Color("#b388ff") if u["rarity"] == "epic" else (Color("#4cc9f0") if u["rarity"] == "rare" else Color("#f5a623")))
	var img := Image.create(72, 80, false, Image.FORMAT_RGBA8)
	img.fill(Color("#1b1629"))
	_fill_rect(img, 4, 8, 64, 66, Color("#2c2542"))
	_fill_rect(img, 6, 10, 60, 44, Color("#3a3258"))
	_fill_rect(img, 6, 54, 60, 18, Color("#241e38"))
	_stroke_rect(img, 0, 0, 72, 80, 3, rarity_col)
	_fill_rect(img, 3, 3, 66, 6, rarity_col)

	var hero_img: Image = null
	var ext_imgs := _try_load_external_anim_images("heroes", unit_id, "idle")
	if not ext_imgs.is_empty():
		hero_img = ext_imgs[0].duplicate() as Image
		if hero_img.get_width() != 64 or hero_img.get_height() != 64:
			hero_img.resize(64, 64, Image.INTERPOLATE_NEAREST)
	else:
		hero_img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
		hero_img.fill(Color(0, 0, 0, 0))
		_draw_hi_res_hero(hero_img, u, "idle", 0)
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
	var frames := get_enemy_anim_frames(enemy_type, is_boss, "idle")
	return frames[0] as ImageTexture
