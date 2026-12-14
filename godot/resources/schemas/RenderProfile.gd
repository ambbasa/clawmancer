class_name RenderProfile
extends Resource

## Single Source of Truth for platform rendering, physics, and density budgets.
## No gameplay script may check OS.has_feature("web") directly — read ProfileManager.profile instead.

@export var profile_id: String = "steam"
@export var display_label: String = "Steam Ultra"

@export_group("Viewport & Rendering")
@export var viewport_size: Vector2i = Vector2i(1280, 720)
@export var use_native_window_size: bool = true
@export var msaa_3d: Viewport.MSAA = Viewport.MSAA_4X
@export var enable_postfx: bool = true
@export var enable_shadows: bool = true
@export var shadow_atlas_size: int = 2048
@export var enable_clearcoat: bool = true
@export var enable_custom_glass_shader: bool = true
@export var show_workshop_backdrop: bool = true
@export var cull_inactive_stages: bool = false
@export var max_active_lights: int = 4

@export_group("Physics & Density")
@export var physics_hz: int = 120
@export var max_pusher_coins: int = 36
@export var max_capsules: int = 24
@export var capsule_radial_segments: int = 18
@export var capsule_rings: int = 8
@export var enable_capsule_contact_sfx: bool = true

@export_group("Budgets (CI Gates)")
@export var max_draw_calls_budget: int = 80
@export var max_triangles_budget: int = 150000
@export var max_skeletons_budget: int = 6
