extends Node

## Single point of platform detection. All rendering & physics systems read ProfileManager.profile.

const STEAM_PROFILE_PATH := "res://resources/profiles/profile_steam.tres"
const WEB_PROFILE_PATH := "res://resources/profiles/profile_web_phone.tres"

var profile: RenderProfile = null
var _steam_profile: RenderProfile = null
var _web_profile: RenderProfile = null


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


func apply_to_subviewport(svp: SubViewport, host_viewport: Viewport) -> void:
	if svp == null or profile == null:
		return
	svp.msaa_3d = profile.msaa_3d
	if profile.use_native_window_size and host_viewport != null:
		var win := host_viewport as Window
		var base_sz := host_viewport.get_visible_rect().size
		if win != null and win.size.x > 0 and win.size.y > 0 and base_sz.x > 0.0 and base_sz.y > 0.0:
			var sf := minf(float(win.size.x) / base_sz.x, float(win.size.y) / base_sz.y)
			svp.size = Vector2i(maxi(320, int(roundf(base_sz.x * sf))), maxi(180, int(roundf(base_sz.y * sf))))
		else:
			svp.size = profile.viewport_size
	else:
		svp.size = profile.viewport_size
