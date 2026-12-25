extends Control
## Menú principal: gato 3D animado de fondo, título, botones y accesos rápidos.

const BTN_SIZE := Vector2(372, 62)

var _leaving: bool = false
var _money_pill: PanelContainer = null
var _level_pill: PanelContainer = null
var _lang_btn: Button = null
var _title_label: Label = null
var _sub_label: Label = null
var _tag_label: Label = null
var _play_btn: Button = null
var _shop_btn: Button = null
var _inv_btn: Button = null
var _set_btn: Button = null
var _cred_btn: Button = null
var _exit_btn: Button = null
var _ver_label: Label = null
var _confirm: Control = null

var _vp: SubViewport = null
var _stage: Node3D = null
var _turntable: Node3D = null
var _cat: CatModel = null
var _cam: Camera3D = null
var _floaters: Array = []
var _time: float = 0.0
var _next_blink: float = 2.6
var _next_attack: float = 6.2
var _built_3d: bool = false


func _ready() -> void:
	get_tree().paused = false
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_3d()
	_build_ui()
	GameData.changed.connect(_refresh_pills)
	AudioManager.play_music("menu")
	Router.fade_in(0.5)


func _exit_tree() -> void:
	if GameData.changed.is_connected(_refresh_pills):
		GameData.changed.disconnect(_refresh_pills)


# ============================================================ FONDO 3D ====
func _build_3d() -> void:
	_built_3d = true
	var q := Quality.current()
	var low := Quality.is_low(q)

	var holder := SubViewportContainer.new()
	holder.name = "SceneBackground"
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.focus_mode = Control.FOCUS_NONE
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_vp = SubViewport.new()
	_vp.name = "MenuViewport"
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.gui_disable_input = true
	_vp.handle_input_locally = false
	_vp.msaa_3d = Viewport.MSAA_2X if q == "high" else Viewport.MSAA_DISABLED
	_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == "medium" else Viewport.SCREEN_SPACE_AA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.size = Vector2i(1280, 720)
	holder.add_child(_vp)

	var env := EnvKit.make_environment(
		Color(0.07, 0.06, 0.22), Color(0.72, 0.36, 0.52), Color(0.2, 0.14, 0.32), Color(0.06, 0.045, 0.14),
		Color(0.62, 0.52, 0.95), 0.85, Color(0.34, 0.2, 0.48), 0.02, 0.9
	)
	env.tonemap_exposure = 1.1
	if low:
		env.glow_enabled = false
		env.ssao_enabled = false
		env.fog_enabled = false
	Quality.apply_environment(env, q)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	sun.light_color = Color(1.0, 0.78, 0.62)
	sun.light_energy = 1.05
	sun.shadow_enabled = q == "high"
	_vp.add_child(sun)

	_cam = Camera3D.new()
	_cam.fov = 36.0
	_cam.near = 0.1
	_cam.far = 90.0
	_cam.position = Vector3(0.25, 2.15, 7.4)
	_cam.current = true
	_vp.add_child(_cam)
	_cam.look_at(Vector3(1.75, 1.35, 0.0))

	# ---- Escenario: una pequeña colina lunar con pedestal ----
	var world := Node3D.new()
	world.name = "MenuStage"
	_vp.add_child(world)

	MF.part(world, MF.cyl_mesh(15.0, 16.0, 1.2, 40), Color(0.17, 0.14, 0.34), Vector3(0, -1.05, -4.0))
	MF.part(world, MF.cyl_mesh(7.6, 8.4, 0.7, 34), Color(0.22, 0.18, 0.42), Vector3(1.9, -0.52, -0.6))
	var glow_ring := MF.part(world, MF.torus_mesh(2.72, 3.0, 40, 4), UiKit.ACCENT, Vector3(1.95, 0.02, 0.0), Vector3.ZERO, Vector3.ONE, 1.8)
	MF.part(world, MF.cyl_mesh(2.55, 2.85, 0.36, 34), Color(0.3, 0.24, 0.56), Vector3(1.95, 0.02, 0.0))
	MF.part(world, MF.cyl_mesh(1.95, 2.2, 0.26, 30), Color(0.36, 0.29, 0.66), Vector3(1.95, 0.3, 0.0))
	MF.part(world, MF.torus_mesh(1.9, 2.06, 34, 4), Color(0.55, 0.86, 1.0), Vector3(1.95, 0.44, 0.0), Vector3.ZERO, Vector3.ONE, 1.6)

	# Gato protagonista sobre tornamesa
	_turntable = Node3D.new()
	_turntable.name = "Turntable"
	_turntable.position = Vector3(1.95, 0.42, 0.0)
	_turntable.rotation.y = 0.35
	world.add_child(_turntable)
	_cat = CatModel.new()
	_cat.name = "HeroCat"
	_cat.scale = Vector3.ONE * 1.95
	_turntable.add_child(_cat)
	_cat.set_skin(GameData.skin_data())
	_cat.set_weapon(GameData.weapon_stats())
	_cat.set_moving(false)

	# Luz cálida sobre el gato + contraluz frío
	var key_light := OmniLight3D.new()
	key_light.position = Vector3(1.4, 4.2, 3.4)
	key_light.light_color = Color(1.0, 0.78, 0.55)
	key_light.light_energy = 4.2
	key_light.omni_range = 12.0
	key_light.omni_attenuation = 1.1
	_vp.add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(3.1, 3.0, -3.2)
	rim_light.light_color = Color(0.55, 0.5, 1.0)
	rim_light.light_energy = 3.6
	rim_light.omni_range = 11.0
	_vp.add_child(rim_light)
	if not low:
		_floaters.append({"light": key_light, "base": 4.2, "speed": 1.3, "phase": 0.0})

	# Luna gigante al fondo
	MF.part(world, MF.sphere_mesh(3.4, 24, 12), Color(1.0, 0.93, 0.78), Vector3(-7.5, 8.8, -26.0), Vector3.ZERO, Vector3.ONE, 1.5, true)
	MF.part(world, MF.torus_mesh(4.3, 4.62, 40, 4), Color(1.0, 0.82, 0.5), Vector3(-7.5, 8.8, -26.0), Vector3(deg_to_rad(66.0), 0.0, deg_to_rad(24.0)), Vector3.ONE, 1.4, true)

	# Estrellas y polvo lunar flotante
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	var star_cols := [Color(1.0, 0.95, 0.8), Color(0.8, 0.86, 1.0), Color(1.0, 0.8, 0.9), Color(0.7, 1.0, 0.95)]
	var star_count := 34 if low else 64
	for i in star_count:
		var sp := Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(2.0, 14.0), rng.randf_range(-30.0, -12.0))
		var ss := rng.randf_range(0.08, 0.26)
		var scol: Color = star_cols[i % star_cols.size()]
		var sm := MF.part(world, MF.sphere_mesh(ss, 6, 3), scol, sp, Vector3.ZERO, Vector3.ONE, 2.4, true)
		if i % 3 == 0:
			_floaters.append({"mesh": sm, "base": 2.4, "amp": 1.0, "speed": rng.randf_range(1.2, 2.6), "phase": rng.randf_range(0.0, TAU)})

	# Cristales y orbes decorativos alrededor
	for i in 9:
		var ang := float(i) * TAU / 9.0 + 0.35
		var r := rng.randf_range(4.6, 6.7)
		var p := Vector3(1.9 + sin(ang) * r, 0.0, -0.4 + cos(ang) * r)
		var h := rng.randf_range(0.7, 1.7)
		var col := Color(0.55, 0.78, 1.0) if i % 2 == 0 else Color(0.86, 0.5, 1.0)
		var crystal := Node3D.new()
		crystal.position = p
		world.add_child(crystal)
		MF.part(crystal, MF.prism_mesh(Vector3(0.34 * h, h, 0.34 * h)), col, Vector3(0, h * 0.45, 0), Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(0.0, TAU), rng.randf_range(-0.18, 0.18)), Vector3.ONE, 2.2)
	_floaters.append({"node": _turntable, "spin_only": true, "speed": 0.32})

	# Orbes flotantes alrededor del gato
	for i in 6:
		var ang := float(i) * TAU / 6.0
		var orb := Node3D.new()
		orb.position = Vector3(1.95 + sin(ang) * 3.1, 2.35 + 0.35 * float(i % 3), cos(ang) * 2.2)
		world.add_child(orb)
		MF.part(orb, MF.sphere_mesh(0.085, 8, 4), Color(1.0, 0.84, 0.48), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 2.8, true)
		_floaters.append({"node": orb, "base": orb.position.y, "amp": 0.28, "speed": 1.2 + 0.25 * float(i), "phase": ang})

	# Farolillos colgantes
	for sx in [-4.6, 6.9]:
		var lp := Vector3(sx, 0.0, -3.6)
		MF.part(world, MF.cyl_mesh(0.09, 0.13, 3.4, 7), Color(0.2, 0.16, 0.32), lp + Vector3(0, 1.7, 0))
		MF.part(world, MF.box_mesh(Vector3(0.5, 0.08, 0.5)), Color(0.2, 0.16, 0.32), lp + Vector3(0, 3.42, 0))
		MF.part(world, MF.sphere_mesh(0.24, 10, 5), Color(1.0, 0.8, 0.46), lp + Vector3(0, 3.08, 0), Vector3.ZERO, Vector3(1.0, 1.25, 1.0), 2.6)
		if not low:
			var gl := OmniLight3D.new()
			gl.position = lp + Vector3(0, 2.9, 0.6)
			gl.light_color = Color(1.0, 0.72, 0.42)
			gl.light_energy = 2.0
			gl.omni_range = 8.5
			_vp.add_child(gl)

	# Partículas ambientales
	if not low:
		FX.ambient(world, Vector3(1.9, 3.0, 0.0), Color(1.0, 0.86, 0.6), Vector3(5.2, 2.4, 4.6), 22)
		FX.ambient(world, Vector3(1.9, 2.2, 0.0), Color(0.72, 0.64, 1.0), Vector3(7.0, 2.0, 5.5), 14)
	if glow_ring != null:
		glow_ring.name = "StageRing"


# ================================================================= UI ====
func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 54)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var main := UiKit.vbox(10)
	main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(main)

	# ---- Barra superior ----
	var top := UiKit.hbox(12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(top)

	var brand := UiKit.vbox(-4)
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(brand)
	_title_label = UiKit.title(Loc.t("app_title"), 88, UiKit.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_title_label.add_theme_color_override("font_outline_color", Color(0.09, 0.055, 0.2, 0.85))
	_title_label.add_theme_constant_override("outline_size", 12)
	brand.add_child(_title_label)
	_sub_label = UiKit.label(Loc.t("app_subtitle"), 34, UiKit.ACCENT, "semi", HORIZONTAL_ALIGNMENT_LEFT)
	brand.add_child(_sub_label)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(top_spacer)

	var top_right := UiKit.hbox(12)
	top_right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(top_right)

	_money_pill = UiKit.pill("coin", str(GameData.money), UiKit.GOLD, 24)
	top_right.add_child(_money_pill)
	_level_pill = UiKit.pill("star", "%s %d" % [Loc.t("level"), GameData.level], UiKit.ACCENT, 24)
	top_right.add_child(_level_pill)

	if ResourceLoader.exists("res://assets/icons/globe.svg"):
		_lang_btn = UiKit.button(Loc.t("menu_lang"), "secondary", 20, Vector2(76, 50))
	else:
		_lang_btn = UiKit.button(Loc.t("menu_lang"), "secondary", 20, Vector2(76, 50))
	_lang_btn.name = "LangButton"
	_lang_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lang_btn.pressed.connect(_on_lang)
	top_right.add_child(_lang_btn)

	# ---- Contenido central ----
	var content := UiKit.hbox(20)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(content)

	var left := UiKit.vbox(10)
	left.name = "LeftColumn"
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(left)

	_tag_label = UiKit.wrap_label(Loc.t("menu_tagline"), 20, UiKit.MUTED, "reg")
	_tag_label.custom_minimum_size = Vector2(372, 0)
	_tag_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_tag_label)
	left.add_child(UiKit.spacer(4))

	_play_btn = UiKit.button(Loc.t("play"), "primary", 28, BTN_SIZE)
	_play_btn.name = "PlayButton"
	_play_btn.pressed.connect(_on_play)
	left.add_child(_play_btn)

	_shop_btn = UiKit.button(Loc.t("shop"), "secondary", 24, BTN_SIZE)
	_shop_btn.pressed.connect(_on_shop)
	left.add_child(_shop_btn)

	_inv_btn = UiKit.button(Loc.t("inventory"), "secondary", 24, BTN_SIZE)
	_inv_btn.pressed.connect(_on_inventory)
	left.add_child(_inv_btn)

	_set_btn = UiKit.button(Loc.t("settings"), "secondary", 24, BTN_SIZE)
	_set_btn.pressed.connect(_on_settings)
	left.add_child(_set_btn)

	_cred_btn = UiKit.button(Loc.t("credits"), "secondary", 24, BTN_SIZE)
	_cred_btn.pressed.connect(_on_credits)
	left.add_child(_cred_btn)

	_exit_btn = UiKit.button(Loc.t("exit"), "danger", 24, BTN_SIZE)
	_exit_btn.pressed.connect(_on_exit)
	left.add_child(_exit_btn)

	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(right_spacer)

	# ---- Barra inferior ----
	var bottom := UiKit.hbox(10)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(bottom)
	_ver_label = UiKit.label("%s  ·  Godot 4.4" % Loc.t("version"), 17, Color(UiKit.MUTED.r, UiKit.MUTED.g, UiKit.MUTED.b, 0.85), "semi")
	bottom.add_child(_ver_label)
	var b_spacer := Control.new()
	b_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(b_spacer)
	var hint := UiKit.label(Loc.t("menu_tagline"), 16, Color(UiKit.MUTED.r, UiKit.MUTED.g, UiKit.MUTED.b, 0.8), "reg", HORIZONTAL_ALIGNMENT_RIGHT)
	bottom.add_child(hint)

	# Iconos en los botones (si existen)
	_decorate_button(_play_btn, "play", 30)
	_decorate_button(_shop_btn, "shop", 26)
	_decorate_button(_inv_btn, "bag", 26)
	_decorate_button(_set_btn, "gear", 26)
	_decorate_button(_cred_btn, "star", 26)
	_decorate_button(_exit_btn, "close", 24)


func _decorate_button(btn: Button, icon_name: String, icon_size: float = 26.0) -> void:
	if btn == null or not ResourceLoader.exists("res://assets/icons/%s.svg" % icon_name):
		return
	var ic := UiKit.icon(icon_name, icon_size, UiKit.TEXT)
	ic.name = "BtnIcon"
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(ic)
	ic.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	ic.offset_left = 22
	ic.offset_top = -icon_size * 0.5
	ic.offset_right = 22 + icon_size
	ic.offset_bottom = icon_size * 0.5
	# Deja hueco para que el texto no toque el icono
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var style_names := ["normal", "hover", "pressed", "disabled", "focus"]
	for sn in style_names:
		var sb := btn.get_theme_stylebox(sn)
		if sb is StyleBoxFlat:
			var dup := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			dup.content_margin_left = dup.content_margin_left + icon_size


func _refresh_pills() -> void:
	if _money_pill != null and is_instance_valid(_money_pill):
		UiKit.set_pill_text(_money_pill, str(GameData.money))
	if _level_pill != null and is_instance_valid(_level_pill):
		UiKit.set_pill_text(_level_pill, "%s %d" % [Loc.t("level"), GameData.level])


# ============================================================= ACCIONES ====
func _go(path: String, payload: Dictionary = {}) -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	AudioManager.play_click()
	Router.change_scene(path, payload)


func _on_play() -> void:
	_go(Router.WORLD_PATH, {})


func _on_shop() -> void:
	_go(Router.SHOP_PATH, {"from": "menu"})


func _on_inventory() -> void:
	_go(Router.INVENTORY_PATH, {"from": "menu"})


func _on_settings() -> void:
	_go(Router.SETTINGS_PATH, {"from": "menu"})


func _on_credits() -> void:
	_go(Router.CREDITS_PATH, {"from": "menu"})


func _on_lang() -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	var next_code := "en" if Loc.lang == "es" else "es"
	GameData.set_setting("lang", next_code)
	Router.change_scene(Router.MENU_PATH, {})


func _on_exit() -> void:
	if _leaving:
		return
	AudioManager.play_click()
	_open_quit_confirm()


func _open_quit_confirm() -> void:
	if _confirm != null and is_instance_valid(_confirm):
		return
	var root := Control.new()
	root.name = "QuitConfirm"
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = UiKit.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.09, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := UiKit.panel(34, 28)
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)

	var col := UiKit.vbox(18)
	panel.add_child(col)

	var ic := UiKit.icon("cat", 64, UiKit.ACCENT)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ic)
	var lbl := UiKit.wrap_label(Loc.t("quit_confirm"), 26, UiKit.TEXT, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(lbl)
	col.add_child(UiKit.spacer(4))
	var row := UiKit.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var no_btn := UiKit.button(Loc.t("quit_no"), "secondary", 24, Vector2(196, 58))
	no_btn.pressed.connect(_close_quit_confirm)
	row.add_child(no_btn)
	var yes_btn := UiKit.button(Loc.t("quit_yes"), "danger", 24, Vector2(196, 58))
	yes_btn.pressed.connect(_do_quit)
	row.add_child(yes_btn)

	_confirm = root
	root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.16)


func _close_quit_confirm() -> void:
	if _confirm != null and is_instance_valid(_confirm):
		_confirm.queue_free()
	_confirm = null


func _do_quit() -> void:
	GameData.save_game()
	get_tree().quit()


# ============================================================== PROCESS ====
func _process(delta: float) -> void:
	if not _built_3d:
		return
	_time += delta
	if _turntable != null:
		_turntable.rotation.y += 0.3 * delta
	if _cat != null:
		_next_blink -= delta
		if _next_blink <= 0.0:
			_next_blink = randf_range(2.4, 4.8)
			_cat.blink(0.16)
		_next_attack -= delta
		if _next_attack <= 0.0:
			_next_attack = randf_range(6.5, 10.0)
			_cat.play_attack()
	for f in _floaters:
		var fd: Dictionary = f
		if fd.has("light"):
			var l: OmniLight3D = fd["light"]
			if is_instance_valid(l):
				l.light_energy = float(fd["base"]) * (0.9 + 0.1 * sin(_time * float(fd["speed"]) + float(fd["phase"])))
		elif fd.has("mesh"):
			var m: MeshInstance3D = fd["mesh"]
			if is_instance_valid(m):
				var mat := m.material_override as StandardMaterial3D
				if mat != null:
					mat.emission_energy_multiplier = float(fd["base"]) + float(fd["amp"]) * (0.5 + 0.5 * sin(_time * float(fd["speed"]) + float(fd["phase"])))
		elif fd.has("node"):
			if bool(fd.get("spin_only", false)):
				continue
			var n: Node3D = fd["node"]
			if is_instance_valid(n):
				n.position.y = float(fd["base"]) + sin(_time * float(fd["speed"]) + float(fd["phase"])) * float(fd["amp"])
	if _cam != null:
		_cam.position.y = 2.15 + sin(_time * 0.55) * 0.07
		_cam.look_at(Vector3(1.75, 1.35, 0.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _confirm != null and is_instance_valid(_confirm):
			_close_quit_confirm()
		elif not _leaving:
			_open_quit_confirm()
