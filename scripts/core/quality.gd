class_name Quality
extends RefCounted
## Calidad gráfica: detección automática del dispositivo y aplicación de ajustes.

const LEVELS := ["low", "medium", "high"]


static func detect() -> String:
	var cores := OS.get_processor_count()
	var mem_mb := 0
	if OS.has_method("get_memory_info"):
		var info: Dictionary = OS.get_memory_info()
		mem_mb = int(info.get("physical", 0)) / 1048576
	if mem_mb >= 5800 and cores >= 6:
		return "high"
	if mem_mb >= 3000 and cores >= 4:
		return "medium"
	if mem_mb == 0 and cores >= 8:
		return "high"
	if mem_mb == 0 and cores >= 4:
		return "medium"
	return "low"


## Resuelve el ajuste actual ("auto" -> detección) a "low" | "medium" | "high".
static func current() -> String:
	var setting := str(GameData.quality_setting())
	if setting == "auto" or not LEVELS.has(setting):
		return detect()
	return setting


static func is_low(q: String) -> bool:
	return q == "low"


static func shadows_enabled(q: String) -> bool:
	return q != "low"


static func glow_enabled(q: String) -> bool:
	return q != "low"


static func fog_enabled(q: String) -> bool:
	return q != "low"


static func particle_factor(q: String) -> float:
	if q == "low":
		return 0.45
	if q == "medium":
		return 0.75
	return 1.0


## Aplica la calidad a un Environment (glow, niebla, tonemap).
static func apply_environment(env: Environment, q: String) -> void:
	if env == null:
		return
	env.glow_enabled = glow_enabled(q)
	env.fog_enabled = fog_enabled(q)
	if q == "high":
		env.glow_intensity = 0.85
		env.glow_bloom = 0.12
		env.glow_hdr_threshold = 1.0
	elif q == "medium":
		env.glow_intensity = 0.65
		env.glow_bloom = 0.08
		env.glow_hdr_threshold = 1.1
	if env.fog_enabled:
		env.fog_density = 0.006 if q == "medium" else 0.0045


## Aplica la calidad al viewport principal (MSAA y escala 3D).
static func apply_viewport(vp: Viewport, q: String) -> void:
	if vp == null:
		return
	if q == "high":
		vp.msaa_3d = Viewport.MSAA_2X
		vp.scaling_3d_scale = 1.0
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	elif q == "medium":
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.scaling_3d_scale = 0.9
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	else:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.scaling_3d_scale = 0.72
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


static func apply_light(light: DirectionalLight3D, q: String) -> void:
	if light == null:
		return
	light.shadow_enabled = shadows_enabled(q)
	if q == "high":
		light.directional_shadow_max_distance = 70.0
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	elif q == "medium":
		light.directional_shadow_max_distance = 48.0
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
