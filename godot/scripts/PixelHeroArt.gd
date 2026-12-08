class_name PixelHeroArt
extends RefCounted

# 100% Papercraft Art & Procedural Paper Material Texture Library
# Ultra-fast 2-pass Chamfer Distance Transform (zero freeze on Web/WASM!)
# + Unified 3D Papercraft textures (Kraft Cardboard, Washi Paper, Cutting Mat, Craft Wood, Washi Tape).

static var _cache: Dictionary = {}
static var _anim_cache: Dictionary = {}
static var _external_img_cache: Dictionary = {}

static func clear_cache() -> void:
	_cache.clear()
	_anim_cache.clear()
	_external_img_cache.clear()

# ============================================================================
# 1. PROCEDURAL 3D PAPERCRAFT WORLD TEXTURES (Cached once at startup)
# ============================================================================

static func get_kraft_cardboard_texture(tint: Color = Color("#c89f72")) -> ImageTexture:
	var key := "tex_kraft_%s" % tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			# Subtle vertical corrugated ribs + organic paper fiber specks
			var flute := sin(float(x) * 0.78) * 0.032
			var hv := ((x * 374761393 + y * 668265263) ^ (x * 13 + y * 31)) & 255
			var grain := (float(hv) / 255.0 - 0.5) * 0.075
			var fleck := -0.09 if (hv == 17 or hv == 211) else (0.06 if hv == 93 else 0.0)
			var d := flute + grain + fleck
			img.set_pixel(x, y, Color(
				clampf(tint.r + d, 0.0, 1.0),
				clampf(tint.g + d * 0.92, 0.0, 1.0),
				clampf(tint.b + d * 0.80, 0.0, 1.0),
				1.0
			))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_washi_paper_texture(tint: Color = Color("#f4ede0")) -> ImageTexture:
	var key := "tex_washi_%s" % tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var laid := 0.016 if (y % 4 == 0) else 0.0
		for x in range(w):
			var hv := ((x * 1597334677 + y * 3812015801) ^ (x * y)) & 255
			var tooth := (float(hv) / 255.0 - 0.5) * 0.055
			var fiber := 0.035 if ((x + y * 3) % 47 == 0 and (hv & 7) == 0) else 0.0
			var d := laid + tooth + fiber
			img.set_pixel(x, y, Color(
				clampf(tint.r + d, 0.0, 1.0),
				clampf(tint.g + d * 0.97, 0.0, 1.0),
				clampf(tint.b + d * 0.92, 0.0, 1.0),
				1.0
			))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_cutting_mat_texture() -> Texture2D:
	var key := "tex_cutting_mat"
	if _cache.has(key):
		return _cache[key]
	var ext_path := "res://assets/env/battle_mat.png"
	if ResourceLoader.exists(ext_path):
		var ext_tex := ResourceLoader.load(ext_path) as Texture2D
		if ext_tex != null:
			_cache[key] = ext_tex
			return ext_tex
	var w := 256
	var h := 160
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base_g := Color("#1f7358")
	for y in range(h):
		for x in range(w):
			var hv := ((x * 374761393 + y * 668265263) ^ (x * y)) & 255
			var g := (float(hv) / 255.0 - 0.5) * 0.035
			var col := Color(base_g.r + g, base_g.g + g, base_g.b + g, 1.0)
			# Outer cream ruler frame
			var border := x < 8 or x >= w - 8 or y < 8 or y >= h - 8
			if border:
				col = base_g.darkened(0.18)
			elif x == 8 or x == w - 9 or y == 8 or y == h - 9:
				col = Color("#d8f3dc")
			else:
				# 1cm fine grid (16px) & 5cm bold grid (64px)
				var major_x := (x - 8) % 48 == 0
				var major_y := (y - 8) % 48 == 0
				var minor_x := (x - 8) % 16 == 0
				var minor_y := (y - 8) % 16 == 0
				if major_x or major_y:
					col = col.lerp(Color("#e9fff2"), 0.55)
				elif minor_x or minor_y:
					col = col.lerp(Color("#b7e4c7"), 0.25)
				# Red scissor cut-line on right enemy entry edge!
				if x >= w - 26 and x <= w - 24 and ((y / 8) % 2 == 0):
					col = Color("#ff6b6b")
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_craft_wood_texture(tint: Color = Color("#b58458")) -> ImageTexture:
	var key := "tex_wood_%s" % tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var streak := sin(float(y) * 0.35 + sin(float(x) * 0.06) * 2.4) * 0.045
			var hv := ((x * 374761393 + y * 668265263)) & 255
			var n := (float(hv) / 255.0 - 0.5) * 0.035
			var d := streak + n
			img.set_pixel(x, y, Color(
				clampf(tint.r + d, 0.0, 1.0),
				clampf(tint.g + d * 0.88, 0.0, 1.0),
				clampf(tint.b + d * 0.72, 0.0, 1.0),
				1.0
			))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_washi_tape_texture(col_a: Color = Color("#e85d4a"), col_b: Color = Color("#f6efe2")) -> ImageTexture:
	var key := "tex_tape_%s_%s" % [col_a.to_html(false), col_b.to_html(false)]
	if _cache.has(key):
		return _cache[key]
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var stripe := ((x + y) / 10) % 2 == 0
			var c := col_a if stripe else col_b
			var hv := ((x * 374761393 + y * 668265263)) & 255
			var g := (float(hv) / 255.0 - 0.5) * 0.04
			img.set_pixel(x, y, Color(clampf(c.r + g, 0.0, 1.0), clampf(c.g + g, 0.0, 1.0), clampf(c.b + g, 0.0, 1.0), 1.0))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

# ============================================================================
# 2. FAST PAPERCRAFT DIE-CUT DRAWING PRIMITIVES (ZERO-FREEZE 2-PASS BORDER!)
# ============================================================================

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
		var dy := (float(py) - cy) / maxf(0.1, ry)
		var dy2 := dy * dy
		for px in range(x0, x1 + 1):
			var dx := (float(px) - cx) / maxf(0.1, rx)
			if dx * dx + dy2 <= 1.0:
				img.set_pixel(px, py, col)

static func _fill_tri(img: Image, p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	var min_x := clampi(int(floor(minf(p0.x, minf(p1.x, p2.x)))), 0, img.get_width() - 1)
	var max_x := clampi(int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))), 0, img.get_width() - 1)
	var min_y := clampi(int(floor(minf(p0.y, minf(p1.y, p2.y)))), 0, img.get_height() - 1)
	var max_y := clampi(int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))), 0, img.get_height() - 1)
	var denom := (p1.y - p2.y) * (p0.x - p2.x) + (p2.x - p1.x) * (p0.y - p2.y)
	if absf(denom) < 0.001:
		return
	var inv_denom := 1.0 / denom
	for py in range(min_y, max_y + 1):
		for px in range(min_x, max_x + 1):
			var a := ((p1.y - p2.y) * (float(px) - p2.x) + (p2.x - p1.x) * (float(py) - p2.y)) * inv_denom
			var b := ((p2.y - p0.y) * (float(px) - p2.x) + (p0.x - p2.x) * (float(py) - p2.y)) * inv_denom
			if a >= 0.0 and b >= 0.0 and (a + b) <= 1.0:
				img.set_pixel(px, py, col)

static func _apply_papercraft_finish(img: Image, border_col: Color, ink_col: Color, radius: int = 4) -> void:
	# Ultra-fast O(W*H) 2-Pass Chamfer Distance Transform on PackedByteArray (100x faster than nested loops!)
	var w := img.get_width()
	var h := img.get_height()
	var n := w * h
	var raw := img.get_data() # RGBA8 byte array: 4 bytes per pixel
	var dist := PackedByteArray()
	dist.resize(n)
	var max_d := 250
	var cx := int(w / 2)

	# Pass 0: Init mask + apply subtle paper fiber grain & center fold crease directly to raw bytes
	for y in range(h):
		var row_off := y * w
		for x in range(w):
			var idx := row_off + x
			var bi := idx * 4
			if raw[bi + 3] > 90:
				dist[idx] = 0
				var hv := ((x * 374761393 + y * 668265263) ^ (x * y)) & 255
				var delta_b := int((float(hv) / 255.0 - 0.5) * 12.0) + (-14 if abs(x - cx) <= 1 else (6 if x < cx else -5))
				raw[bi] = clampi(raw[bi] + delta_b, 0, 255)
				raw[bi + 1] = clampi(raw[bi + 1] + delta_b, 0, 255)
				raw[bi + 2] = clampi(raw[bi + 2] + delta_b, 0, 255)
			else:
				dist[idx] = max_d

	# Pass 1: Forward chamfer distance (3 = orthogonal, 4 = diagonal -> approximates Euclidean * 3)
	for y in range(h):
		var row_off := y * w
		for x in range(w):
			var idx := row_off + x
			var d := dist[idx]
			if d == 0:
				continue
			if x > 0:
				d = mini(d, dist[idx - 1] + 3)
			if y > 0:
				d = mini(d, dist[idx - w] + 3)
				if x > 0:
					d = mini(d, dist[idx - w - 1] + 4)
				if x < w - 1:
					d = mini(d, dist[idx - w + 1] + 4)
			dist[idx] = d

	# Pass 2: Backward chamfer distance + paint die-cut cream paper margin & 1px outer cut edge!
	var ir := int(ink_col.r8)
	var ig := int(ink_col.g8)
	var ib := int(ink_col.b8)
	var br := int(border_col.r8)
	var bg := int(border_col.g8)
	var bb := int(border_col.b8)
	var cut_lim := maxi(6, radius * 3) # thin ~2px dark brown cut edge (no sticker halo!)

	for y in range(h - 1, -1, -1):
		var row_off := y * w
		for x in range(w - 1, -1, -1):
			var idx := row_off + x
			var d := dist[idx]
			if d == 0:
				# Pale lit highlight lip ONLY on top-left silhouette edge facing key light!
				if x > 1 and y > 1 and (dist[idx - 1] > 0 or dist[idx - w] > 0):
					var bi0 := idx * 4
					raw[bi0] = mini(255, int(raw[bi0] * 0.65 + br * 0.35))
					raw[bi0 + 1] = mini(255, int(raw[bi0 + 1] * 0.65 + bg * 0.35))
					raw[bi0 + 2] = mini(255, int(raw[bi0 + 2] * 0.65 + bb * 0.35))
				continue
			if x < w - 1:
				d = mini(d, dist[idx + 1] + 3)
			if y < h - 1:
				d = mini(d, dist[idx + w] + 3)
				if x < w - 1:
					d = mini(d, dist[idx + w + 1] + 4)
				if x > 0:
					d = mini(d, dist[idx + w - 1] + 4)
			dist[idx] = d
			if d <= cut_lim:
				var bi := idx * 4
				raw[bi] = ir; raw[bi + 1] = ig; raw[bi + 2] = ib; raw[bi + 3] = 255

	img.set_data(w, h, false, Image.FORMAT_RGBA8, raw)

static func _draw_star_stickers(img: Image, star: int) -> void:
	if star < 2:
		return
	var sc := float(img.get_width()) / 128.0
	var cx := int(img.get_width() / 2)
	var step := int(18.0 * sc)
	var sx := cx - int(float(star - 1) * float(step) * 0.5)
	var cy := 12.0 * sc
	for i in range(star):
		var px := float(sx + i * step)
		_fill_ellipse(img, px, cy, 7.5 * sc, 7.5 * sc, Color("#3a261a"))
		_fill_ellipse(img, px, cy, 5.8 * sc, 5.8 * sc, Color("#ffd93d"))
		_fill_ellipse(img, px - 1.5 * sc, cy - 1.5 * sc, 2.2 * sc, 2.2 * sc, Color.WHITE)

static func _is_frame_empty(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(0, h, 4):
		for x in range(0, w, 4):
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

static func _slice_atlas_row(tex: Texture2D, row: int, frame_w: int, frame_h: int) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	if tex == null or frame_w <= 0 or frame_h <= 0:
		return frames
	var tw := int(tex.get_width())
	var th := int(tex.get_height())
	var cols := maxi(1, int(tw / frame_w))
	var y0 := row * frame_h
	if y0 + frame_h > th:
		return frames
	for c in range(cols):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(c * frame_w, y0, frame_w, frame_h)
		at.filter_clip = true
		frames.append(at)
	return frames

static func _try_load_external_anim_textures(folder: String, entity_id: String, anim_name: String) -> Array[Texture2D]:
	var base := "res://assets/%s/%s" % [folder, entity_id]
	var sheet_path := base + "_sheet.png"
	if ResourceLoader.exists(sheet_path):
		var sheet_tex := ResourceLoader.load(sheet_path) as Texture2D
		if sheet_tex != null:
			var sh := int(sheet_tex.get_height())
			var sw := int(sheet_tex.get_width())
			var rows := 2 if (sh >= 128 and sh % 2 == 0 and sw >= int(sh / 2)) else 1
			var fh := int(sh / rows)
			var fw := fh
			var target_row := 1 if (anim_name == "attack" and rows >= 2) else 0
			var sliced := _slice_atlas_row(sheet_tex, target_row, fw, fh)
			if not sliced.is_empty():
				return sliced
			if target_row == 1:
				return _slice_atlas_row(sheet_tex, 0, fw, fh)

	var strip_path := "%s_%s.png" % [base, anim_name]
	if ResourceLoader.exists(strip_path):
		var strip_tex := ResourceLoader.load(strip_path) as Texture2D
		if strip_tex != null:
			var fh := int(strip_tex.get_height())
			var fw := fh if int(strip_tex.get_width()) >= fh else int(strip_tex.get_width())
			return _slice_atlas_row(strip_tex, 0, fw, fh)

	var single_path := base + ".png"
	if ResourceLoader.exists(single_path):
		var single_tex := ResourceLoader.load(single_path) as Texture2D
		if single_tex != null:
			var fh := int(single_tex.get_height())
			var fw := fh if int(single_tex.get_width()) >= fh * 2 else int(single_tex.get_width())
			return _slice_atlas_row(single_tex, 0, fw, fh)
	return []

static func _draw_papercraft_hero(img: Image, u: Dictionary, anim_name: String = "idle", frame_idx: int = 0) -> void:
	var pal: Dictionary = u["pal"]
	var armor := Color(pal["armor"])
	var armor_hi := armor.lightened(0.22)
	var armor_sh := armor.darkened(0.22)
	var trim := Color(pal["trim"])
	var paper := Color(pal["skin"])
	var paper_sh := paper.darkened(0.12)
	var hair := Color(pal["hair"])
	var cape := Color(pal["cape"])
	var cape_sh := cape.darkened(0.26)
	var ink := Color("#23192d")

	var bob := 0
	var wep_dx := 0
	var wep_dy := 0
	var cape_dx := 0
	var blink := false
	var flash := false
	if anim_name == "idle":
		match frame_idx % 4:
			0: bob = 0
			1: bob = 2; cape_dx = -2
			2: bob = 0; cape_dx = 2; blink = true
			3: bob = -2
	elif anim_name == "attack":
		match frame_idx % 3:
			0: bob = 2; wep_dx = -8; wep_dy = -6; cape_dx = -4
			1: bob = -2; wep_dx = 12; wep_dy = 4; cape_dx = -6; flash = true
			2: bob = 0; wep_dx = 4; wep_dy = 2; cape_dx = -2

	# 1. Folded Origami Cape
	_fill_tri(img, Vector2(64 + cape_dx, 62 + bob), Vector2(30 + cape_dx, 112 + bob), Vector2(98 + cape_dx, 112 + bob), cape)
	_fill_tri(img, Vector2(64 + cape_dx, 62 + bob), Vector2(64 + cape_dx, 112 + bob), Vector2(98 + cape_dx, 112 + bob), cape_sh)

	# 2. Paper Accordion Legs
	var st := 4 if (anim_name == "attack" and frame_idx == 1) else 0
	_fill_rect(img, 46 - st, 98, 12, 20, Color("#3a2e47"))
	_fill_rect(img, 70 + st, 98, 12, 20, Color("#2c2238"))

	# 3. Folded Paper Tunic / Torso
	_fill_tri(img, Vector2(64, 58 + bob), Vector2(38, 102 + bob), Vector2(90, 102 + bob), armor)
	_fill_tri(img, Vector2(64, 58 + bob), Vector2(64, 102 + bob), Vector2(90, 102 + bob), armor_sh)
	_fill_rect(img, 48, 70 + bob, 32, 16, trim)
	_fill_rect(img, 42, 88 + bob, 44, 7, Color("#e8d5b7"))
	_fill_rect(img, 58, 86 + bob, 12, 10, Color("#ffd166"))

	# 4. Crisp Origami Paper Head + Cute Paper-Mario Eyes
	_fill_ellipse(img, 64.0, 48.0 + float(bob), 21.0, 19.0, paper)
	_fill_ellipse(img, 70.0, 52.0 + float(bob), 14.0, 13.0, paper_sh)
	_fill_ellipse(img, 62.0, 46.0 + float(bob), 18.0, 16.0, paper)
	_fill_tri(img, Vector2(44, 38 + bob), Vector2(64, 24 + bob), Vector2(84, 38 + bob), hair)
	_fill_tri(img, Vector2(46, 36 + bob), Vector2(56, 48 + bob), Vector2(64, 36 + bob), hair)
	_fill_tri(img, Vector2(64, 36 + bob), Vector2(74, 48 + bob), Vector2(82, 36 + bob), hair)

	if blink:
		_fill_rect(img, 50, 50 + bob, 10, 3, ink)
		_fill_rect(img, 68, 50 + bob, 10, 3, ink)
	else:
		_fill_ellipse(img, 54.0, 50.0 + float(bob), 4.5, 6.0, ink)
		_fill_ellipse(img, 74.0, 50.0 + float(bob), 4.5, 6.0, ink)
		_fill_ellipse(img, 52.5, 48.0 + float(bob), 1.8, 2.2, Color.WHITE)
		_fill_ellipse(img, 72.5, 48.0 + float(bob), 1.8, 2.2, Color.WHITE)
	_fill_ellipse(img, 46.0, 56.0 + float(bob), 4.0, 2.5, Color("#f28b95"))
	_fill_ellipse(img, 82.0, 56.0 + float(bob), 4.0, 2.5, Color("#f28b95"))
	_fill_rect(img, 60, 58 + bob, 8, 2, Color("#9e5a50"))

	match str(u.get("art_base", "box_knight")):
		"box_knight":
			_fill_rect(img, 40, 20 + bob, 48, 22, Color("#c89f72"))
			_fill_rect(img, 40, 20 + bob, 24, 22, Color("#ddb88d"))
			_fill_rect(img, 60, 20 + bob, 8, 22, Color("#f4e3c1"))
			_stroke_rect(img, 40, 20 + bob, 48, 22, 2, Color("#8d6744"))
			_fill_rect(img, 92 + wep_dx, 24 + wep_dy, 12, 66, Color("#f4d06f"))
			_fill_rect(img, 92 + wep_dx, 24 + wep_dy, 5, 66, Color("#fff1b8"))
			for ry: int in range(30, 82, 8):
				_fill_rect(img, 99 + wep_dx, ry + wep_dy, 5, 2, ink)
			_fill_rect(img, 86 + wep_dx, 86 + wep_dy, 24, 6, Color("#d94e4e"))
			_fill_rect(img, 18, 66 + bob, 24, 34, Color("#c89f72"))
			_stroke_rect(img, 18, 66 + bob, 24, 34, 3, Color("#8d6744"))
			_fill_rect(img, 27, 70 + bob, 6, 26, Color("#f4e3c1"))
			_fill_rect(img, 21, 79 + bob, 18, 6, Color("#f4e3c1"))
		"glider_archer":
			_fill_tri(img, Vector2(64, 14 + bob), Vector2(36, 36 + bob), Vector2(92, 36 + bob), armor_hi)
			_fill_ellipse(img, 54.0, 32.0 + float(bob), 6.0, 5.0, Color("#ffd166"))
			_fill_ellipse(img, 74.0, 32.0 + float(bob), 6.0, 5.0, Color("#ffd166"))
			_fill_tri(img, Vector2(114 + wep_dx, 56 + wep_dy), Vector2(82 + wep_dx, 44 + wep_dy), Vector2(88 + wep_dx, 68 + wep_dy), Color("#ffffff"))
			_fill_tri(img, Vector2(114 + wep_dx, 56 + wep_dy), Vector2(88 + wep_dx, 56 + wep_dy), Vector2(88 + wep_dx, 68 + wep_dy), Color("#cbd5e1"))
			if flash:
				_fill_tri(img, Vector2(124, 56), Vector2(104, 48), Vector2(104, 64), Color("#90e0ef"))
		"pencil_lancer":
			_fill_tri(img, Vector2(64, 14 + bob), Vector2(34, 38 + bob), Vector2(94, 38 + bob), armor)
			_fill_tri(img, Vector2(64, 18 + bob), Vector2(44, 34 + bob), Vector2(54, 10 + bob), trim)
			_fill_tri(img, Vector2(64, 18 + bob), Vector2(84, 34 + bob), Vector2(74, 10 + bob), trim)
			_fill_rect(img, 96 + wep_dx, 26 + wep_dy, 10, 74, Color("#f4b942"))
			_fill_rect(img, 96 + wep_dx, 26 + wep_dy, 4, 74, Color("#ffe66d"))
			_fill_tri(img, Vector2(101 + wep_dx, 10 + wep_dy), Vector2(96 + wep_dx, 26 + wep_dy), Vector2(106 + wep_dx, 26 + wep_dy), Color("#f0d3b0"))
			_fill_tri(img, Vector2(101 + wep_dx, 10 + wep_dy), Vector2(99 + wep_dx, 17 + wep_dy), Vector2(103 + wep_dx, 17 + wep_dy), ink)
			_fill_rect(img, 96 + wep_dx, 96 + wep_dy, 10, 8, Color("#ff85a1"))
		"ink_mage":
			_fill_tri(img, Vector2(64, 8 + bob), Vector2(32, 36 + bob), Vector2(96, 36 + bob), Color("#e8e2d5"))
			_fill_rect(img, 30, 34 + bob, 68, 6, armor)
			_fill_rect(img, 54, 24 + bob, 20, 3, Color("#94a3b8"))
			_fill_rect(img, 50, 30 + bob, 28, 2, Color("#94a3b8"))
			_fill_rect(img, 96 + wep_dx, 36 + wep_dy, 7, 70, Color("#8d5524"))
			_fill_rect(img, 94 + wep_dx, 30 + wep_dy, 11, 8, Color("#cbd5e1"))
			_fill_tri(img, Vector2(99 + wep_dx, 12 + wep_dy), Vector2(92 + wep_dx, 30 + wep_dy), Vector2(107 + wep_dx, 30 + wep_dy), trim)
			if flash:
				_fill_ellipse(img, 100.0, 20.0, 12.0, 12.0, trim.lightened(0.3))
		"origami_rider":
			_fill_rect(img, 44, 24 + bob, 40, 12, Color("#ffd166"))
			_fill_tri(img, Vector2(46, 14 + bob), Vector2(44, 24 + bob), Vector2(54, 24 + bob), Color("#fff3b0"))
			_fill_tri(img, Vector2(64, 10 + bob), Vector2(56, 24 + bob), Vector2(72, 24 + bob), Color("#fff3b0"))
			_fill_tri(img, Vector2(82, 14 + bob), Vector2(74, 24 + bob), Vector2(84, 24 + bob), Color("#fff3b0"))
			_fill_tri(img, Vector2(104 + wep_dx, 64 + bob), Vector2(80, 56 + bob), Vector2(88, 92 + bob), Color("#f6efe2"))
			_fill_tri(img, Vector2(104 + wep_dx, 64 + bob), Vector2(114 + wep_dx, 76 + bob), Vector2(94 + wep_dx, 82 + bob), Color("#e2d8c5"))
			_fill_ellipse(img, 96.0 + float(wep_dx), 68.0 + float(bob), 2.5, 2.5, ink)
			_fill_rect(img, 24, 52 + wep_dy, 8, 52, Color("#ffd166"))
		"scissor_duelist":
			_fill_tri(img, Vector2(64, 16 + bob), Vector2(38, 38 + bob), Vector2(90, 38 + bob), armor)
			_fill_rect(img, 44, 52 + bob, 40, 12, trim)
			_fill_tri(img, Vector2(114 + wep_dx, 56 + wep_dy), Vector2(86 + wep_dx, 68 + wep_dy), Vector2(90 + wep_dx, 78 + wep_dy), Color("#e2e8f0"))
			_fill_tri(img, Vector2(112 + wep_dx, 82 + wep_dy), Vector2(86 + wep_dx, 68 + wep_dy), Vector2(90 + wep_dx, 60 + wep_dy), Color("#cbd5e1"))
			_fill_ellipse(img, 84.0 + float(wep_dx), 72.0 + float(wep_dy), 6.0, 6.0, trim)
			_fill_tri(img, Vector2(14 - wep_dx / 2, 64 + wep_dy), Vector2(36, 72 + wep_dy), Vector2(36, 80 + wep_dy), Color("#e2e8f0"))

static func _draw_papercraft_enemy(img: Image, enemy_type: String, is_boss: bool, anim_name: String, frame_idx: int) -> void:
	var col := Color("#d64550") if is_boss else Color(GameData.ENEMY_DEFS.get(enemy_type, {}).get("color", "#8d82a3"))
	var col_hi := col.lightened(0.20)
	var col_sh := col.darkened(0.24)
	var ink := Color("#1e1628")

	var bob := 0
	var lunge := 0
	if anim_name == "idle":
		bob = -4 if (frame_idx % 4 == 1) else (2 if (frame_idx % 4 == 3) else 0)
	elif anim_name == "attack":
		lunge = 6 if (frame_idx % 3 == 0) else (-10 if (frame_idx % 3 == 1) else -2)
		bob = -4 if (frame_idx % 3 == 0) else 4

	if is_boss:
		_fill_ellipse(img, 64.0 + float(lunge), 32.0 + float(bob), 20.0, 22.0, Color("#c89f72"))
		_fill_rect(img, 54 + lunge, 46 + bob, 20, 18, Color("#a4794f"))
		_fill_rect(img, 24 + lunge, 62 + bob, 80, 34, Color("#d64550"))
		_fill_rect(img, 24 + lunge, 62 + bob, 80, 10, Color("#ff6b6b"))
		_fill_rect(img, 20 + lunge, 96 + bob, 88, 16, Color("#2b1e2e"))
		_fill_rect(img, 24 + lunge, 108 + bob, 80, 6, Color("#ff4757"))
		_fill_rect(img, 36 + lunge, 74 + bob, 18, 12, Color("#ffd93d"))
		_fill_rect(img, 74 + lunge, 74 + bob, 18, 12, Color("#ffd93d"))
		_fill_rect(img, 42 + lunge, 77 + bob, 7, 8, ink)
		_fill_rect(img, 80 + lunge, 77 + bob, 7, 8, ink)
		return

	_fill_rect(img, 34 + lunge, 44 + bob, 60, 56, col)
	_fill_rect(img, 34 + lunge, 44 + bob, 28, 56, col_hi)
	_fill_rect(img, 78 + lunge, 44 + bob, 16, 56, col_sh)
	var f_off := 4 if (frame_idx % 2 == 1) else -2
	_fill_rect(img, 40 + f_off, 100, 16, 14, col_sh)
	_fill_rect(img, 72 - f_off, 100, 16, 14, col_sh)

	_fill_tri(img, Vector2(38 + lunge, 56 + bob), Vector2(58 + lunge, 64 + bob), Vector2(38 + lunge, 64 + bob), ink)
	_fill_tri(img, Vector2(90 + lunge, 56 + bob), Vector2(70 + lunge, 64 + bob), Vector2(90 + lunge, 64 + bob), ink)
	_fill_ellipse(img, 48.0 + float(lunge), 68.0 + float(bob), 7.0, 7.0, Color("#ffd93d"))
	_fill_ellipse(img, 80.0 + float(lunge), 68.0 + float(bob), 7.0, 7.0, Color("#ffd93d"))
	_fill_ellipse(img, 48.0 + float(lunge), 69.0 + float(bob), 3.5, 4.0, ink)
	_fill_ellipse(img, 80.0 + float(lunge), 69.0 + float(bob), 3.5, 4.0, ink)
	_fill_rect(img, 48 + lunge, 84 + bob, 32, 7, ink)
	_fill_rect(img, 54 + lunge, 84 + bob, 5, 4, Color.WHITE)
	_fill_rect(img, 69 + lunge, 84 + bob, 5, 4, Color.WHITE)

	match enemy_type:
		"mold":
			_fill_ellipse(img, 30.0 + float(lunge), 74.0 + float(bob), 16.0, 22.0, Color("#d4a373"))
			_fill_ellipse(img, 30.0 + float(lunge), 74.0 + float(bob), 7.0, 10.0, Color("#f6efe2"))
		"screw":
			_fill_rect(img, 24 + lunge, 32 + bob, 72, 16, Color("#e63946"))
			_fill_rect(img, 24 + lunge, 48 + bob, 20, 6, Color("#cbd5e1"))
		"collector":
			_fill_tri(img, Vector2(64 + lunge, 14 + bob), Vector2(44 + lunge, 44 + bob), Vector2(84 + lunge, 44 + bob), Color("#cbd5e1"))


# ============================================================================
# 2B. LIVING ORIGAMI FOLD-MERGE (덧접기) 2★/3★ MODULAR LAYER DEFINITIONS
# ============================================================================

const EVO2_LAYER_CONFIG: Dictionary = {
	"paladin":       {"mode": "attach", "ox": 0.16,  "oy": 0.48, "z": 0.022,  "sc": 0.64, "spin": 0.0},
	"berserker":     {"mode": "attach", "ox": 0.02,  "oy": 0.72, "z": 0.020,  "sc": 0.68, "spin": 0.0},
	"marksman":      {"mode": "morph",  "ox": 0.0,   "oy": 0.50, "z": 0.0,    "sc": 1.00, "spin": 0.0},
	"trapper":       {"mode": "morph",  "ox": 0.0,   "oy": 0.52, "z": 0.0,    "sc": 1.02, "spin": 0.0},
	"dragoon":       {"mode": "attach", "ox": -0.08, "oy": 0.68, "z": -0.018, "sc": 0.86, "spin": 0.0},
	"sentinel":      {"mode": "attach", "ox": 0.0,   "oy": 0.50, "z": -0.018, "sc": 1.04, "spin": 0.0},
	"pyromancer":    {"mode": "attach", "ox": 0.0,   "oy": 0.68, "z": -0.018, "sc": 0.84, "spin": 0.0},
	"necromancer":   {"mode": "attach", "ox": 0.0,   "oy": 0.64, "z": -0.018, "sc": 0.88, "spin": 0.0},
	"lancer_knight": {"mode": "morph",  "ox": 0.0,   "oy": 0.50, "z": 0.0,    "sc": 1.04, "spin": 0.0},
	"clockwork":     {"mode": "morph",  "ox": 0.0,   "oy": 0.48, "z": 0.0,    "sc": 1.04, "spin": 0.0},
	"assassin":      {"mode": "attach", "ox": -0.14, "oy": 0.54, "z": -0.018, "sc": 0.86, "spin": 0.0},
	"blademaster":   {"mode": "attach", "ox": -0.02, "oy": 0.54, "z": -0.018, "sc": 0.96, "spin": 1.75},
}

const EVO3_HALO_MAP: Dictionary = {
	"seraph_guard":    {"halo": "foil_seraph",      "spin": 0.0,  "sc": 1.32, "oy": 0.56},
	"veil_judge":      {"halo": "foil_seraph",      "spin": 0.0,  "sc": 1.28, "oy": 0.56},
	"blood_warlord":   {"halo": "foil_crimson",     "spin": 0.0,  "sc": 1.30, "oy": 0.58},
	"doom_reaver":     {"halo": "foil_crimson",     "spin": 0.0,  "sc": 1.32, "oy": 0.58},
	"sniper_lord":     {"halo": "foil_frost",       "spin": 0.0,  "sc": 1.26, "oy": 0.54},
	"star_archer":     {"halo": "foil_solar",       "spin": 0.45, "sc": 1.24, "oy": 0.54},
	"frost_ranger":    {"halo": "foil_frost",       "spin": 0.0,  "sc": 1.30, "oy": 0.54},
	"tempest_hunter":  {"halo": "foil_clockwork",   "spin": 0.65, "sc": 1.26, "oy": 0.54},
	"sky_dragoon":     {"halo": "foil_pegasus",     "spin": 0.0,  "sc": 1.34, "oy": 0.58},
	"inferno_lancer":  {"halo": "foil_crimson",     "spin": 0.0,  "sc": 1.30, "oy": 0.58},
	"glacier_warden":  {"halo": "foil_frost",       "spin": 0.0,  "sc": 1.32, "oy": 0.56},
	"iron_bastion":    {"halo": "foil_clockwork",   "spin": 0.35, "sc": 1.30, "oy": 0.56},
	"solar_archmage":  {"halo": "foil_solar",       "spin": 0.40, "sc": 1.32, "oy": 0.56},
	"meteor_sage":     {"halo": "foil_solar",       "spin": 0.55, "sc": 1.28, "oy": 0.56},
	"necro_lord":      {"halo": "foil_ink",         "spin": 0.0,  "sc": 1.32, "oy": 0.56},
	"lich_king":       {"halo": "foil_ink",         "spin": 0.0,  "sc": 1.34, "oy": 0.56},
	"sun_cavalier":    {"halo": "foil_pegasus",     "spin": 0.0,  "sc": 1.34, "oy": 0.58},
	"dawn_breaker":    {"halo": "foil_pegasus",     "spin": 0.0,  "sc": 1.30, "oy": 0.58},
	"iron_chariot":    {"halo": "foil_clockwork",   "spin": 0.42, "sc": 1.30, "oy": 0.56},
	"chrono_knight":   {"halo": "foil_clockwork",   "spin": 0.72, "sc": 1.32, "oy": 0.56},
	"phantom_blade":   {"halo": "foil_ink",         "spin": 0.0,  "sc": 1.28, "oy": 0.56},
	"night_reaper":    {"halo": "foil_ink",         "spin": 0.0,  "sc": 1.30, "oy": 0.56},
	"shadowless_sage": {"halo": "foil_clockwork",   "spin": 0.85, "sc": 1.28, "oy": 0.56},
	"celestial_blade": {"halo": "foil_sword_array", "spin": 0.0,  "sc": 1.34, "oy": 0.58},
}

static func is_evo2_morph(unit_id: String) -> bool:
	if not EVO2_LAYER_CONFIG.has(unit_id):
		return false
	var cfg: Dictionary = EVO2_LAYER_CONFIG[unit_id]
	return str(cfg.get("mode", "")) == "morph"

static func get_evo2_layer_config(unit_id: String) -> Dictionary:
	if EVO2_LAYER_CONFIG.has(unit_id):
		return EVO2_LAYER_CONFIG[unit_id]
	return {}

static func get_evo2_part_texture(unit_id: String) -> Texture2D:
	if unit_id == "":
		return null
	var key := "evo2_part_%s" % unit_id
	if _cache.has(key):
		return _cache[key] as Texture2D
	var path := "res://assets/heroes/evo2_%s.png" % unit_id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	_cache[key] = tex
	return tex

static func get_evo3_halo_info(tier3_id: String, unit_id: String = "") -> Dictionary:
	var cfg: Dictionary = {}
	if tier3_id != "" and EVO3_HALO_MAP.has(tier3_id):
		cfg = EVO3_HALO_MAP[tier3_id]
	else:
		# Fallback by 2★ branch or family so every 3★ unit gets an iconic foil halo
		match unit_id:
			"paladin": cfg = {"halo": "foil_seraph", "spin": 0.0, "sc": 1.30, "oy": 0.56}
			"berserker", "dragoon": cfg = {"halo": "foil_crimson", "spin": 0.0, "sc": 1.30, "oy": 0.58}
			"marksman", "trapper", "sentinel": cfg = {"halo": "foil_frost", "spin": 0.0, "sc": 1.30, "oy": 0.56}
			"pyromancer": cfg = {"halo": "foil_solar", "spin": 0.42, "sc": 1.30, "oy": 0.56}
			"necromancer", "assassin": cfg = {"halo": "foil_ink", "spin": 0.0, "sc": 1.30, "oy": 0.56}
			"lancer_knight": cfg = {"halo": "foil_pegasus", "spin": 0.0, "sc": 1.32, "oy": 0.58}
			"clockwork": cfg = {"halo": "foil_clockwork", "spin": 0.55, "sc": 1.30, "oy": 0.56}
			"blademaster": cfg = {"halo": "foil_sword_array", "spin": 0.0, "sc": 1.34, "oy": 0.58}
			_: cfg = {"halo": "foil_solar", "spin": 0.40, "sc": 1.28, "oy": 0.56}
	var hid: String = str(cfg.get("halo", "foil_solar"))
	var key := "evo3_halo_%s" % hid
	var tex: Texture2D = null
	if _cache.has(key):
		tex = _cache[key] as Texture2D
	else:
		var path := "res://assets/heroes/evo3_%s.png" % hid
		if ResourceLoader.exists(path):
			tex = ResourceLoader.load(path) as Texture2D
		_cache[key] = tex
	return {
		"tex": tex,
		"spin": float(cfg.get("spin", 0.0)),
		"sc": float(cfg.get("sc", 1.30)),
		"oy": float(cfg.get("oy", 0.56)),
	}

static func get_unit_anim_frames(unit_id: String, star: int = 1, anim_name: String = "idle") -> Array[Texture2D]:
	var key := "paper_hero_%s_%d_%s" % [unit_id, star, anim_name]
	if _anim_cache.has(key):
		return _anim_cache[key]

	var frames: Array[Texture2D] = []
	var border_col := Color("#ffe999") if star >= 3 else Color("#f6ecd9")
	var ink_col := Color("#b8861e") if star >= 3 else Color("#382418")

	if star >= 2 and is_evo2_morph(unit_id):
		var morph_tex := get_evo2_part_texture(unit_id)
		if morph_tex != null:
			frames = [morph_tex]
			_anim_cache[key] = frames
			return frames

	var ext_texs := _try_load_external_anim_textures("heroes", unit_id, anim_name)
	if ext_texs.is_empty():
		var fam := str(GameData.get_unit(unit_id).get("family", ""))
		if fam != "" and fam != unit_id:
			ext_texs = _try_load_external_anim_textures("heroes", fam, anim_name)
	if not ext_texs.is_empty():
		frames = ext_texs
	else:
		var u := GameData.get_unit(unit_id)
		var count := 2
		for i in range(count):
			var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			_draw_papercraft_hero(img, u, anim_name, i)
			_apply_papercraft_finish(img, border_col, ink_col, 2)
			_draw_star_stickers(img, star)
			frames.append(ImageTexture.create_from_image(img))

	_anim_cache[key] = frames
	return frames

static func get_enemy_anim_frames(enemy_type: String, is_boss: bool = false, anim_name: String = "idle") -> Array[Texture2D]:
	var eid := enemy_type if (enemy_type != "" and enemy_type != "red_stamp") else ("boss" if is_boss else enemy_type)
	var key := "paper_enemy_%s_%d_%s" % [eid, 1 if is_boss else 0, anim_name]
	if _anim_cache.has(key):
		return _anim_cache[key]

	var frames: Array[Texture2D] = []
	var border_col := Color("#ffd93d") if is_boss else Color("#f4ede0")
	var ink_col := Color("#23192d")

	var ext_texs := _try_load_external_anim_textures("enemies", eid, anim_name)
	if ext_texs.is_empty() and is_boss and eid != "boss":
		ext_texs = _try_load_external_anim_textures("enemies", "boss", anim_name)
	if not ext_texs.is_empty():
		frames = ext_texs
	else:
		var count := 2
		for i in range(count):
			var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			_draw_papercraft_enemy(img, enemy_type, is_boss, anim_name, i)
			_apply_papercraft_finish(img, border_col, ink_col, 2)
			frames.append(ImageTexture.create_from_image(img))

	_anim_cache[key] = frames
	return frames

static func get_standee_texture(unit_id: String, star: int = 1) -> Texture2D:
	var frames := get_unit_anim_frames(unit_id, star, "idle")
	return frames[0]

static func get_box_front_texture(unit_id: String, is_merge: bool = false) -> ImageTexture:
	var key := "paper_box_%s_%d" % [unit_id, 1 if is_merge else 0]
	if _cache.has(key):
		return _cache[key]
	var u := GameData.get_unit(unit_id)
	var rarity_col := Color("#ffd93d") if is_merge else (Color("#b388ff") if u["rarity"] == "epic" else (Color("#4cc9f0") if u["rarity"] == "rare" else Color("#f4b942")))
	var img := Image.create(144, 160, false, Image.FORMAT_RGBA8)
	img.fill(Color("#d8b88c"))
	_fill_rect(img, 8, 16, 128, 132, Color("#f2e8d5"))
	_fill_rect(img, 12, 20, 120, 88, Color("#faf4e8"))
	_stroke_rect(img, 0, 0, 144, 160, 6, rarity_col)
	_fill_rect(img, 6, 6, 132, 12, rarity_col)

	var hero_tex := get_standee_texture(unit_id, 1)
	var hero_img := hero_tex.get_image()
	if hero_img.get_width() != 128 or hero_img.get_height() != 128:
		hero_img.resize(128, 128, Image.INTERPOLATE_BILINEAR)
	img.blend_rect(hero_img, Rect2i(0, 0, 128, 128), Vector2i(8, 22))

	for i in range(18):
		_fill_rect(img, 12 + i, 22, 1, 18 - i, Color(1, 1, 1, 0.28))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_special_box_texture(kind: String, bg_hex: String, accent_hex: String) -> ImageTexture:
	var key := "spec128_%s_%s" % [kind, bg_hex]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var bg := Color(bg_hex)
	img.fill(bg)
	_fill_rect(img, 8, 8, 112, 48, bg.lightened(0.14))
	_stroke_rect(img, 4, 4, 120, 120, 8, Color(accent_hex))
	_fill_rect(img, 56, 12, 16, 104, Color(accent_hex))
	_fill_rect(img, 12, 56, 104, 16, Color(accent_hex))
	_fill_rect(img, 44, 44, 40, 40, Color("#fff7e8"))
	_stroke_rect(img, 44, 44, 40, 40, 4, Color("#23192d"))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_enemy_texture(enemy_type: String, is_boss: bool = false) -> ImageTexture:
	var frames := get_enemy_anim_frames(enemy_type, is_boss, "idle")
	return frames[0] as ImageTexture

static func get_paper_tree_texture(variant: int = 0) -> ImageTexture:
	var key := "paper_tree_%d" % variant
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var trunk_c := Color("#6b4a33")
	var leaf_a := Color("#3d6b47") if variant == 0 else (Color("#5a7d44") if variant == 1 else Color("#9e5a38"))
	var leaf_b := leaf_a.lightened(0.18)
	var accent := Color("#e06c4e") if variant == 2 else Color("#d4a84f")
	# Trunk
	_fill_rect(img, 42, 86, 12, 36, trunk_c)
	_fill_rect(img, 42, 86, 5, 36, trunk_c.lightened(0.16))
	# Layered tiered conifer/foliage triangles (hand-cut paper collage!)
	_fill_tri(img, Vector2(48, 44), Vector2(14, 92), Vector2(82, 92), leaf_a)
	_fill_tri(img, Vector2(48, 44), Vector2(14, 92), Vector2(48, 92), leaf_b)
	_fill_tri(img, Vector2(48, 24), Vector2(20, 68), Vector2(76, 68), leaf_a.darkened(0.08))
	_fill_tri(img, Vector2(48, 24), Vector2(20, 68), Vector2(48, 68), leaf_b)
	_fill_tri(img, Vector2(48, 8), Vector2(28, 44), Vector2(68, 44), leaf_a)
	_fill_tri(img, Vector2(48, 8), Vector2(28, 44), Vector2(48, 44), leaf_b)
	# Contrasting paper berry/leaf ornaments (xikhar Law 4!)
	for pt: Vector2 in [Vector2(36, 78), Vector2(60, 74), Vector2(42, 54), Vector2(56, 50), Vector2(46, 32)]:
		_fill_ellipse(img, pt.x, pt.y, 4.0, 4.0, accent)
	_apply_papercraft_finish(img, Color("#f2e6cf"), Color("#2c1d14"), 2)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_factory_floor_texture() -> Texture2D:
	var key := "tex_factory_floor"
	if _cache.has(key):
		return _cache[key]
	var ext_path := "res://assets/env/factory_floor.png"
	if ResourceLoader.exists(ext_path):
		var ext_tex := ResourceLoader.load(ext_path) as Texture2D
		if ext_tex != null:
			_cache[key] = ext_tex
			return ext_tex
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("#394264")
	var line_c := Color("#c7cfe2")
	var dash_c := Color("#8d99ba")
	var safe_c := Color("#d49653")
	for y in range(h):
		for x in range(w):
			var hv := ((x * 374761393 + y * 668265263) ^ (x * y)) & 255
			var g := (float(hv) / 255.0 - 0.5) * 0.048
			var col := Color(clampf(base.r + g, 0.0, 1.0), clampf(base.g + g, 0.0, 1.0), clampf(base.b + g, 0.0, 1.0), 1.0)
			# Printed paper tile seams
			if x == 0 or y == 0 or x == 128 or y == 128:
				col = base.darkened(0.22)
			# Crisp cream-white factory bay guide lines
			elif x == 10 or y == 10:
				col = col.lerp(line_c, 0.55)
			# Dashed inner traffic lane
			elif (y == 64 or y == 192) and ((x / 14) % 2 == 0):
				col = col.lerp(dash_c, 0.65)
			elif (x == 64 or x == 192) and ((y / 14) % 2 == 0):
				col = col.lerp(dash_c, 0.45)
			# Warm orange safety hazard tick near corners
			elif x >= 14 and x <= 38 and y >= 14 and y <= 18 and ((x / 6) % 2 == 0):
				col = safe_c
			img.set_pixel(x, y, col)
	# Printed octagonal manhole/hatch & directional arrow on paper floor
	_fill_ellipse(img, 192.0, 192.0, 15.0, 15.0, Color("#29304d"))
	_fill_ellipse(img, 192.0, 192.0, 11.0, 11.0, Color("#49537a"))
	_fill_rect(img, 36, 188, 22, 5, line_c)
	_fill_tri(img, Vector2(68, 190), Vector2(56, 180), Vector2(56, 200), line_c)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_prop_texture(prop_name: String) -> Texture2D:
	var key := "prop_tex_%s" % prop_name
	if _cache.has(key):
		return _cache[key]
	var path := "res://assets/props/%s.png" % prop_name
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	_cache[key] = tex
	return tex

static func get_claw_asset(asset_name: String) -> Texture2D:
	var key := "claw_asset_%s" % asset_name
	if _cache.has(key):
		return _cache[key]
	var path := "res://assets/claw/%s.png" % asset_name
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	_cache[key] = tex
	return tex

static func get_vinyl_wrap_texture() -> ImageTexture:
	var key := "tex_vinyl_wrap"
	if _cache.has(key):
		return _cache[key]
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			# Diagonal glossy cellophane shrink-wrap reflection streaks + crease lines!
			var d1 := absf(float((x + y) % 64) - 24.0)
			var d2 := absf(float((x + y) % 64) - 34.0)
			var alpha := 0.14
			if d1 < 5.0:
				alpha = 0.46 * (1.0 - d1 / 5.0) + 0.14
			elif d2 < 2.2:
				alpha = 0.34 * (1.0 - d2 / 2.2) + 0.14
			if x < 3 or x >= w - 3 or y < 3 or y >= h - 3:
				alpha = maxf(alpha, 0.38)
			img.set_pixel(x, y, Color(0.92, 0.98, 1.0, clampf(alpha, 0.0, 0.65)))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func get_vfx_asset(asset_name: String) -> Texture2D:
	var key := "vfx_asset_%s" % asset_name
	if _cache.has(key):
		return _cache[key]
	var path := "res://assets/vfx/%s.png" % asset_name
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	_cache[key] = tex
	return tex
