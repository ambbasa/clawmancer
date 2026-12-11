class_name Stage2D
extends RefCounted

# Exact 1280x720 perspective projection onto stage_ch1_cabinet.png (Build-up C)
const VIEW_W := 1280.0
const VIEW_H := 720.0

# Logical board bounds (matches BattleBoard.gd constants 1:1)
const MAT_MIN_X := -0.20
const MAT_MAX_X := 10.80
const MAT_MIN_Z := -3.40
const MAT_MAX_Z := 3.40

# 8x5 cobblestone parchment grid inner corners in 1280x720 space
const GRID_TL := Vector2(395.0, 294.0)
const GRID_TR := Vector2(998.0, 294.0)
const GRID_BL := Vector2(318.0, 610.0)
const GRID_BR := Vector2(1106.0, 610.0)

# Perspective foreshortening curve along Z (matches rows 0..5 within ~1.5px)
const PERSP_A := 0.835
const PERSP_B := 0.165

# Left transparent acrylic origami prize bin trapezoid in 1280x720 space
const BIN_TL := Vector2(246.0, 314.0)
const BIN_TR := Vector2(334.0, 314.0)
const BIN_BL := Vector2(138.0, 598.0)
const BIN_BR := Vector2(244.0, 598.0)

# Overhead brass side rails (Left and Right diagonal gantry tracks)
const RAIL_L_TOP := Vector2(226.0, 52.0)
const RAIL_L_BOT := Vector2(32.0, 355.0)
const RAIL_R_TOP := Vector2(1054.0, 52.0)
const RAIL_R_BOT := Vector2(1248.0, 355.0)

# Bottom walnut arcade deck landmarks
const JOYSTICK_POS := Vector2(222.0, 626.0)
const COIN_SLOT_POS := Vector2(324.0, 658.0)
const BENCH_SLOTS: Array[Vector2] = [
	Vector2(460.0, 660.0),
	Vector2(550.0, 660.0),
	Vector2(640.0, 660.0),
	Vector2(730.0, 660.0),
	Vector2(820.0, 660.0),
]
const BTN_DROP_POS := Vector2(972.0, 656.0)
const BTN_START_POS := Vector2(1056.0, 656.0)

static func _persp_v(v: float) -> float:
	return v * (PERSP_A + PERSP_B * v)

static func _inv_persp_v(vp: float) -> float:
	var disc := PERSP_A * PERSP_A + 4.0 * PERSP_B * vp
	if disc < 0.0:
		return 0.0
	return (-PERSP_A + sqrt(disc)) / (2.0 * PERSP_B)

static func board_to_screen(pos_xz: Vector2, height_y: float = 0.0) -> Vector2:
	var u := (pos_xz.x - MAT_MIN_X) / (MAT_MAX_X - MAT_MIN_X)
	var v := (pos_xz.y - MAT_MIN_Z) / (MAT_MAX_Z - MAT_MIN_Z)
	var vp := _persp_v(v)
	var left_p := GRID_TL.lerp(GRID_BL, vp)
	var right_p := GRID_TR.lerp(GRID_BR, vp)
	var p := left_p.lerp(right_p, u)
	if height_y != 0.0:
		p.y -= height_y * 42.0 * depth_scale(pos_xz)
	return p

static func board3_to_screen(pos3: Vector3) -> Vector2:
	return board_to_screen(Vector2(pos3.x, pos3.z), pos3.y)

static func screen_to_board(screen_pos: Vector2) -> Vector2:
	var vp := (screen_pos.y - GRID_TL.y) / (GRID_BL.y - GRID_TL.y)
	var v := _inv_persp_v(clampf(vp, -0.25, 1.25))
	var left_x := lerpf(GRID_TL.x, GRID_BL.x, vp)
	var right_x := lerpf(GRID_TR.x, GRID_BR.x, vp)
	var u := (screen_pos.x - left_x) / maxf(1.0, right_x - left_x)
	return Vector2(
		lerpf(MAT_MIN_X, MAT_MAX_X, u),
		lerpf(MAT_MIN_Z, MAT_MAX_Z, v)
	)

static func is_in_board_screen(screen_pos: Vector2, margin_px: float = 18.0) -> bool:
	if screen_pos.y < GRID_TL.y - margin_px or screen_pos.y > GRID_BL.y + margin_px:
		return false
	var vp := clampf((screen_pos.y - GRID_TL.y) / (GRID_BL.y - GRID_TL.y), 0.0, 1.0)
	var lx := lerpf(GRID_TL.x, GRID_BL.x, vp) - margin_px
	var rx := lerpf(GRID_TR.x, GRID_BR.x, vp) + margin_px
	return screen_pos.x >= lx and screen_pos.x <= rx

static func depth_scale(pos_xz: Vector2) -> float:
	var v := clampf((pos_xz.y - MAT_MIN_Z) / (MAT_MAX_Z - MAT_MIN_Z), 0.0, 1.0)
	return lerpf(0.84, 1.14, _persp_v(v))

static func bin_uv_to_screen(uv: Vector2) -> Vector2:
	var u := clampf(uv.x, 0.0, 1.0)
	var v := clampf(uv.y, 0.0, 1.0)
	var vp := _persp_v(v)
	var lp := BIN_TL.lerp(BIN_BL, vp)
	var rp := BIN_TR.lerp(BIN_BR, vp)
	return lp.lerp(rp, u)

static func screen_to_bin_uv(screen_pos: Vector2) -> Vector2:
	var vp := clampf((screen_pos.y - BIN_TL.y) / (BIN_BL.y - BIN_TL.y), 0.0, 1.0)
	var v := _inv_persp_v(vp)
	var lx := lerpf(BIN_TL.x, BIN_BL.x, vp)
	var rx := lerpf(BIN_TR.x, BIN_BR.x, vp)
	var u := clampf((screen_pos.x - lx) / maxf(1.0, rx - lx), 0.0, 1.0)
	return Vector2(u, v)

static func is_in_bin_screen(screen_pos: Vector2, margin_px: float = 14.0) -> bool:
	if screen_pos.y < BIN_TL.y - margin_px or screen_pos.y > BIN_BL.y + margin_px:
		return false
	var vp := clampf((screen_pos.y - BIN_TL.y) / (BIN_BL.y - BIN_TL.y), 0.0, 1.0)
	var lx := lerpf(BIN_TL.x, BIN_BL.x, vp) - margin_px
	var rx := lerpf(BIN_TR.x, BIN_BR.x, vp) + margin_px
	return screen_pos.x >= lx and screen_pos.x <= rx

static func rail_anchors(t: float) -> Array[Vector2]:
	var ct := clampf(t, 0.0, 1.0)
	return [RAIL_L_TOP.lerp(RAIL_L_BOT, ct), RAIL_R_TOP.lerp(RAIL_R_BOT, ct)]
