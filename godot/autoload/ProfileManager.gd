extends Node

## Single point of platform detection. All rendering & physics systems read ProfileManager.profile.

const STEAM_PROFILE_PATH := "res://resources/profiles/profile_steam.tres"
const WEB_PROFILE_PATH := "res://resources/profiles/profile_web_phone.tres"

var profile: RenderProfile = null
var _steam_profile: RenderProfile = null
var _web_profile: RenderProfile = null
var _dev_phase_shortcuts_override: int = 0


func _ready() -> void:
	_steam_profile = load(STEAM_PROFILE_PATH) as RenderProfile
	_web_profile = load(WEB_PROFILE_PATH) as RenderProfile
	if OS.has_feature("web"):
		apply_profile(_web_profile)
	else:
		apply_profile(_steam_profile)


func apply_profile(target: RenderProfile) -> void:
	if target == null:
		return
	profile = target
	Engine.physics_ticks_per_second = profile.physics_hz
	EventBus.profile_changed.emit(profile)


func select_by_id(profile_id: String) -> void:
	if profile_id == "web_phone":
		apply_profile(_web_profile)
	else:
		apply_profile(_steam_profile)


func is_lightweight() -> bool:
	return profile != null and profile.profile_id == "web_phone"


func set_dev_phase_shortcuts_override(mode: int) -> void:
	_dev_phase_shortcuts_override = mode


func dev_phase_shortcuts_enabled() -> bool:
	if _dev_phase_shortcuts_override < 0:
		return false
	if _dev_phase_shortcuts_override > 0:
		return true
	if OS.has_feature("web"):
		return false
	return OS.is_debug_build()


func apply_to_subviewport(svp: SubViewport, host_viewport: Viewport) -> void:
	if svp == null or profile == null:
		return
	svp.msaa_3d = profile.msaa_3d
	var target := profile.viewport_size
	if profile.use_native_window_size and host_viewport != null:
		var win := host_viewport as Window
		if win != null and win.size.x > 0 and win.size.y > 0:
			var max_dim := maxf(float(win.size.x), float(win.size.y))
			var cap := minf(1.0, 2560.0 / max_dim)
			svp.size = Vector2i(maxi(320, int(roundf(float(win.size.x) * cap))), maxi(180, int(roundf(float(win.size.y) * cap))))
		else:
			svp.size = target
	else:
		var ws := DisplayServer.window_get_size()
		var host_sz := Vector2(ws.x, ws.y) if (ws.x > 0 and ws.y > 0) else (host_viewport.get_visible_rect().size if host_viewport != null else Vector2(target.x, target.y))
		var short_side := mini(target.x, target.y)
		if host_sz.y > host_sz.x and host_sz.x > 0.0:
			var aspect_h := clampf(host_sz.y / host_sz.x, 1.0, 2.25)
			var p_short := clampi(int(roundf(host_sz.x)), 480, 720) if is_lightweight() else short_side
			svp.size = Vector2i(p_short, int(roundf(float(p_short) * aspect_h)))
		elif host_sz.x > host_sz.y and host_sz.y > 0.0:
			var aspect_w := clampf(host_sz.x / host_sz.y, 1.0, 2.25)
			var max_h := 1080 if (is_lightweight() and maxf(host_sz.x, host_sz.y) >= 900.0) else short_side
			var l_short := clampi(int(roundf(host_sz.y)), 540, max_h) if is_lightweight() else short_side
			svp.size = Vector2i(int(roundf(float(l_short) * aspect_w)), l_short)
		else:
			svp.size = target
