class_name Hud
extends CanvasLayer
## HUD del juego: vida, energía, XP, monedas, minimapa, joystick, botones táctiles, diálogos y pausa.

signal attack_pressed
signal dodge_pressed
signal jump_pressed
signal interact_pressed
signal potion_pressed
signal dialog_action(action_id: String, payload: Variant)
signal dialog_state_changed(open: bool)
signal restart_requested
signal exit_world_requested
signal exit_menu_requested

var player: Player = null
var mode: String = "world"
var joystick: VirtualJoystick
var minimap: Minimap
var pause_menu: PauseMenu

var _safe_root: Control
var _hp_bar: ProgressBar
var _hp_label: Label
var _en_bar: ProgressBar
var _xp_bar: ProgressBar
var _money_pill: PanelContainer
var _level_pill: PanelContainer
var _potion_btn: TouchButton
var _attack_btn: TouchButton
var _dodge_btn: TouchButton
var _jump_btn: TouchButton
var _interact_btn: TouchButton
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _banner: Label
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _dialog_dim: ColorRect
var _dialog_center: CenterContainer
var _dialog_title: Label
var _dialog_text: Label
var _dialog_icon: TextureRect
var _dialog_buttons: HBoxContainer
var _dialog_close: Button
var _dialog_open: bool = false
var _static_markers: Array = []
var _dynamic_markers: Array = []
var _banner_tw: Tween = null
var _prompt_visible: bool = false
var _built: bool = false


func _ready() -> void:
	layer = 20
	name = "HUD"
	_build()
	GameData.changed.connect(_refresh_economy)
	GameData.settings_changed.connect(_apply_safe_area)
	GameData.leveled_up.connect(_on_leveled_up)
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	call_deferred("_apply_safe_area")
	_refresh_economy()


func _pin(c: Control, preset: int, l: float, t: float, r: float, b: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


func _build() -> void:
	if _built:
		return
	_built = true

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.theme = UiKit.theme()
	add_child(_safe_root)
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ---------------------------------------------------------- TOP-LEFT ----
	var tl := UiKit.vbox(8)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(tl)
	_pin(tl, Control.PRESET_TOP_LEFT, 24, 16, 24 + 430, 16 + 190)

	# Vida
	var hp_row := UiKit.hbox(8)
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(hp_row)
	var hp_icon := UiKit.icon("heart", 32, Color("ff5c6c"))
	hp_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_row.add_child(hp_icon)
	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(310, 28)
	hp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(hp_wrap)
	_hp_bar = UiKit.progress(Color("ff5c6c"), Vector2(310, 28), 12)
	hp_wrap.add_child(_hp_bar)
	_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label = UiKit.label("100 / 100", 18, UiKit.TEXT, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_hp_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.12, 0.95))
	_hp_label.add_theme_constant_override("outline_size", 7)
	hp_wrap.add_child(_hp_label)
	_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Energía
	var en_row := UiKit.hbox(8)
	en_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(en_row)
	var en_icon := UiKit.icon("bolt", 26, UiKit.TEAL)
	en_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	en_row.add_child(en_icon)
	_en_bar = UiKit.progress(UiKit.TEAL, Vector2(310, 20), 9)
	en_row.add_child(_en_bar)
	_en_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# XP
	_xp_bar = UiKit.progress(UiKit.GOLD, Vector2(344, 9), 5)
	tl.add_child(_xp_bar)

	# Monedas y nivel
	var pills := UiKit.hbox(10)
	pills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(pills)
	_money_pill = UiKit.pill("coin", "0", UiKit.GOLD, 21)
	pills.add_child(_money_pill)
	_level_pill = UiKit.pill("star", "Nv 1", UiKit.ACCENT, 21)
	pills.add_child(_level_pill)

	# --------------------------------------------------------- TOP-RIGHT ----
	var tr := UiKit.hbox(10)
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(tr)
	_pin(tr, Control.PRESET_TOP_RIGHT, -24 - 166 - 10 - 64, 16, -24, 16 + 166)
	var pause_btn := TouchButton.new()
	pause_btn.name = "PauseButton"
	pause_btn.configure(32.0, "pause", "")
	pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_btn.pressed_down.connect(_on_pause_pressed)
	tr.add_child(pause_btn)

	minimap = Minimap.new()
	minimap.name = "Minimap"
	minimap.radius = 80.0
	tr.add_child(minimap)

	# ------------------------------------------------------------ BANNER ----
	_banner = UiKit.title("", 60, UiKit.GOLD)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_safe_root.add_child(_banner)
	_pin(_banner, Control.PRESET_TOP_WIDE, 60, 104, -60, 200)
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# --------------------------------------------------------- BOSS BAR -----
	_boss_box = UiKit.vbox(4)
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	_safe_root.add_child(_boss_box)
	_pin(_boss_box, Control.PRESET_CENTER_TOP, -290, 74, 290, 142)
	_boss_name = UiKit.label("", 23, Color("ffe1dc"), "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_boss_name.add_theme_color_override("font_outline_color", Color(0.08, 0.03, 0.08, 0.95))
	_boss_name.add_theme_constant_override("outline_size", 8)
	_boss_box.add_child(_boss_name)
	_boss_bar = UiKit.progress(Color("e0455f"), Vector2(0, 22), 11)
	_boss_box.add_child(_boss_bar)

	# ------------------------------------------------------------- PROMPT ---
	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", UiKit.sb(Color(0.08, 0.06, 0.16, 0.82), 22, Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.65), 2, 20, 10))
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_safe_root.add_child(_prompt_panel)
	_pin(_prompt_panel, Control.PRESET_CENTER_BOTTOM, -240, -158, 240, -104)
	var prow := UiKit.hbox(10)
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_panel.add_child(prow)
	prow.add_child(UiKit.icon("interact", 30, UiKit.GOLD))
	_prompt_label = UiKit.label("", 23, UiKit.TEXT, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	prow.add_child(_prompt_label)

	# ----------------------------------------------------------- JOYSTICK ---
	joystick = VirtualJoystick.new()
	joystick.name = "Joystick"
	_safe_root.add_child(joystick)
	_pin(joystick, Control.PRESET_BOTTOM_LEFT, 22, -22 - 224, 22 + 224, -22)
	joystick.reset()

	# ------------------------------------------------------------ BOTONES ---
	_attack_btn = TouchButton.new()
	_attack_btn.name = "AttackButton"
	_attack_btn.configure(72.0, "attack", "", Color(1.0, 0.62, 0.26, 0.34), Color(1.0, 0.62, 0.26, 0.78))
	_attack_btn.icon_scale = 0.5
	_attack_btn.pressed_down.connect(_on_attack_pressed)
	_safe_root.add_child(_attack_btn)
	_pin(_attack_btn, Control.PRESET_BOTTOM_RIGHT, -190, -190, -46, -46)

	_dodge_btn = TouchButton.new()
	_dodge_btn.name = "DodgeButton"
	_dodge_btn.configure(48.0, "dodge", "", Color(0.21, 0.84, 0.75, 0.3), Color(0.21, 0.84, 0.75, 0.72))
	_dodge_btn.pressed_down.connect(_on_dodge_pressed)
	_safe_root.add_child(_dodge_btn)
	_pin(_dodge_btn, Control.PRESET_BOTTOM_RIGHT, -314, -152, -218, -56)

	_jump_btn = TouchButton.new()
	_jump_btn.name = "JumpButton"
	_jump_btn.configure(41.0, "jump", "", Color(0.66, 0.56, 1.0, 0.3), Color(0.66, 0.56, 1.0, 0.78))
	_jump_btn.icon_scale = 0.5
	_jump_btn.pressed_down.connect(_on_jump_pressed)
	_safe_root.add_child(_jump_btn)
	_pin(_jump_btn, Control.PRESET_BOTTOM_RIGHT, -406, -180, -324, -98)

	_interact_btn = TouchButton.new()
	_interact_btn.name = "InteractButton"
	_interact_btn.configure(44.0, "interact", "", Color(1.0, 0.82, 0.4, 0.3), Color(1.0, 0.82, 0.4, 0.75))
	_interact_btn.visible = false
	_interact_btn.pressed_down.connect(_on_interact_pressed)
	_safe_root.add_child(_interact_btn)
	_pin(_interact_btn, Control.PRESET_BOTTOM_RIGHT, -312, -262, -224, -174)

	_potion_btn = TouchButton.new()
	_potion_btn.name = "PotionButton"
	_potion_btn.configure(36.0, "potion", "", Color(1.0, 0.42, 0.62, 0.3), Color(1.0, 0.42, 0.62, 0.75))
	_potion_btn.icon_scale = 0.5
	_potion_btn.pressed_down.connect(_on_potion_pressed)
	_safe_root.add_child(_potion_btn)
	_pin(_potion_btn, Control.PRESET_BOTTOM_RIGHT, -116, -302, -44, -230)

	# ------------------------------------------------------------ DIÁLOGO ---
	_dialog_dim = ColorRect.new()
	_dialog_dim.color = Color(0.04, 0.03, 0.09, 0.55)
	_dialog_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog_dim.visible = false
	add_child(_dialog_dim)
	_dialog_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_dialog_center = CenterContainer.new()
	_dialog_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_center.theme = UiKit.theme()
	_dialog_center.visible = false
	add_child(_dialog_center)
	_dialog_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dpanel := UiKit.panel(36, 28, Color(UiKit.PANEL.r, UiKit.PANEL.g, UiKit.PANEL.b, 0.98), 28, UiKit.ACCENT, 3)
	dpanel.custom_minimum_size = Vector2(820, 0)
	dpanel.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog_center.add_child(dpanel)
	var dv := UiKit.vbox(14)
	dpanel.add_child(dv)
	var dhead := UiKit.hbox(12)
	dv.add_child(dhead)
	_dialog_icon = UiKit.icon("interact", 44, UiKit.ACCENT)
	dhead.add_child(_dialog_icon)
	_dialog_title = UiKit.title("", 38, UiKit.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_dialog_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhead.add_child(_dialog_title)
	_dialog_close = UiKit.button(Loc.t("close"), "ghost", 19, Vector2(104, 44))
	_dialog_close.pressed.connect(_on_dialog_close_pressed)
	dhead.add_child(_dialog_close)
	_dialog_text = UiKit.wrap_label("", 23, UiKit.TEXT, "reg")
	_dialog_text.custom_minimum_size = Vector2(740, 0)
	_dialog_text.add_theme_constant_override("line_spacing", 6)
	dv.add_child(_dialog_text)
	_dialog_buttons = UiKit.hbox(14)
	_dialog_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_child(_dialog_buttons)

	# ------------------------------------------------------------- PAUSA ----
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.restart_requested.connect(func() -> void: restart_requested.emit())
	pause_menu.world_requested.connect(func() -> void: exit_world_requested.emit())
	pause_menu.menu_requested.connect(func() -> void: exit_menu_requested.emit())


func _apply_safe_area() -> void:
	if _safe_root == null:
		return
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile") and DisplayServer.has_method("get_display_safe_area"):
		var win := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			left = clampf(float(safe.position.x) / float(win.x), 0.0, 0.18)
			right = clampf(float(win.x - safe.end.x) / float(win.x), 0.0, 0.18)
			top = clampf(float(safe.position.y) / float(win.y), 0.0, 0.12)
			bottom = clampf(float(win.y - safe.end.y) / float(win.y), 0.0, 0.12)
	var vp := get_viewport()
	if vp == null:
		return
	var vs := vp.get_visible_rect().size
	_safe_root.offset_left = vs.x * left
	_safe_root.offset_top = vs.y * top
	_safe_root.offset_right = -vs.x * right
	_safe_root.offset_bottom = -vs.y * bottom


## Conecta el HUD con el jugador y los marcadores del minimapa.
func setup(p_player: Player, mode_str: String = "world", markers: Array = [], map_view_radius: float = 42.0) -> void:
	player = p_player
	mode = mode_str
	_static_markers = markers
	minimap.player = p_player
	minimap.view_radius = map_view_radius
	_dynamic_markers = []
	if player != null:
		player.hp_changed.connect(_on_hp_changed)
		player.energy_changed.connect(_on_energy_changed)
		_on_hp_changed(player.hp, player.max_hp)
		_on_energy_changed(player.energy, player.max_energy)
	_refresh_economy()


func _refresh_economy() -> void:
	if not _built:
		return
	UiKit.set_pill_text(_money_pill, str(GameData.money))
	UiKit.set_pill_text(_level_pill, "%s %d" % [Loc.t("level"), GameData.level])
	_xp_bar.value = GameData.xp_progress()
	_potion_btn.set_badge(str(GameData.potion_count()))
	var has_potions := GameData.potion_count() > 0
	_potion_btn.set_colors(Color(1.0, 0.42, 0.62, 0.3) if has_potions else Color(1, 1, 1, 0.08), Color(1.0, 0.42, 0.62, 0.75), Color(1, 1, 1, 0.42 if has_potions else 0.18))


func refresh_level() -> void:
	if _xp_bar != null:
		_xp_bar.value = GameData.xp_progress()
	UiKit.set_pill_text(_level_pill, "%s %d" % [Loc.t("level"), GameData.level])


func _on_hp_changed(cur: int, maxv: int) -> void:
	_hp_bar.value = clampf(float(cur) / float(maxi(1, maxv)), 0.0, 1.0)
	_hp_label.text = "%d / %d" % [cur, maxv]


func _on_energy_changed(cur: float, maxv: float) -> void:
	_en_bar.value = clampf(cur / maxf(1.0, maxv), 0.0, 1.0)


func _on_leveled_up(new_level: int) -> void:
	set_banner(Loc.t("level_up") % new_level, 2.2, UiKit.GOLD)
	refresh_level()
	if player != null and is_instance_valid(player):
		player.level_up_bonus()


func _process(delta: float) -> void:
	if player != null and is_instance_valid(player):
		player.move_input = joystick.value
	_sync_minimap_markers()


func _sync_minimap_markers() -> void:
	if minimap == null:
		return
	var out: Array = _static_markers.duplicate()
	for dm in _dynamic_markers:
		var d: Dictionary = dm
		var n: Variant = d.get("node")
		if n != null and is_instance_valid(n):
			var en := n as Enemy
			if en != null and en.alive:
				out.append({"pos": en.global_position, "color": d.get("color", Color(1, 0.4, 0.45)), "size": float(d.get("size", 5.0)), "shape": str(d.get("shape", "dot"))})
	minimap.markers = out


# ----------------------------------------------------------- API MINIMAPA ----
func set_marker_color(marker_id: String, color: Color) -> void:
	for m in _static_markers:
		var md: Dictionary = m
		if str(md.get("id", "")) == marker_id:
			md["color"] = color


func set_marker_hidden(marker_id: String, hidden: bool) -> void:
	for m in _static_markers:
		var md: Dictionary = m
		if str(md.get("id", "")) == marker_id:
			md["hidden"] = hidden


func register_enemy(enemy: Enemy, boss: bool = false) -> void:
	_dynamic_markers.append({"node": enemy, "color": Color(1.0, 0.36, 0.42) if not boss else Color(1.0, 0.25, 0.3), "size": 5.0 if not boss else 8.0, "shape": "dot" if not boss else "diamond"})
	_sync_minimap_markers()


func clear_enemies() -> void:
	_dynamic_markers = []
	_sync_minimap_markers()


# ------------------------------------------------------------- INTERACCIÓN ----
func set_interact(prompt_text: String) -> void:
	_prompt_visible = true
	if not _prompt_panel.visible:
		_prompt_panel.visible = true
		_interact_btn.visible = true
	_prompt_label.text = prompt_text


func is_attack_held() -> bool:
	return _attack_btn != null and _attack_btn.is_down()


func is_dodge_held() -> bool:
	return _dodge_btn != null and _dodge_btn.is_down()


func is_jump_held() -> bool:
	return _jump_btn != null and _jump_btn.is_down()


func clear_interact() -> void:
	if _prompt_visible:
		_prompt_visible = false
		_prompt_panel.visible = false
		_interact_btn.visible = false


func is_dialog_open() -> bool:
	return _dialog_open


func show_dialog(title_text: String, body_text: String, buttons: Array = [], icon_name: String = "interact") -> void:
	_dialog_title.text = title_text
	_dialog_text.text = body_text
	var ipath := "res://assets/icons/%s.svg" % icon_name
	_dialog_icon.texture = load(ipath) if ResourceLoader.exists(ipath) else null
	_dialog_close.text = Loc.t("close")
	for c in _dialog_buttons.get_children():
		c.queue_free()
	var btn_w := 200.0
	if buttons.size() > 3:
		btn_w = maxf(120.0, floorf(740.0 / float(buttons.size())) - 12.0)
	for b in buttons:
		var bd: Dictionary = b
		var btn := UiKit.button(str(bd.get("text", "OK")), str(bd.get("kind", "primary")), 22, Vector2(btn_w, 54))
		var action_id := str(bd.get("id", "ok"))
		btn.pressed.connect(func() -> void: dialog_action.emit(action_id, bd.get("payload")))
		_dialog_buttons.add_child(btn)
	_dialog_dim.visible = true
	_dialog_center.visible = true
	if not _dialog_open:
		_dialog_open = true
		joystick.reset()
		clear_interact()
		dialog_state_changed.emit(true)


func hide_dialog() -> void:
	if not _dialog_open:
		return
	_dialog_open = false
	_dialog_dim.visible = false
	_dialog_center.visible = false
	dialog_state_changed.emit(false)


func _on_dialog_close_pressed() -> void:
	AudioManager.play_click()
	dialog_action.emit("close", null)


# -------------------------------------------------------------- BANNER/BOSS ----
func set_banner(text: String, duration: float = 2.0, color: Color = UiKit.GOLD) -> void:
	if _banner == null:
		return
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(0.8, 0.8)
	_banner.pivot_offset = _banner.size * 0.5
	_banner_tw = create_tween()
	_banner_tw.set_parallel(true)
	_banner_tw.tween_property(_banner, "modulate:a", 1.0, 0.22)
	_banner_tw.tween_property(_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tw.chain().tween_interval(duration)
	_banner_tw.chain().tween_property(_banner, "modulate:a", 0.0, 0.35)


func show_boss(boss_name: String) -> void:
	_boss_name.text = boss_name
	_boss_bar.value = 1.0
	_boss_box.visible = true


func update_boss(ratio: float) -> void:
	_boss_bar.value = clampf(ratio, 0.0, 1.0)


func hide_boss() -> void:
	_boss_box.visible = false


# --------------------------------------------------------------- HANDLERS ----
func _on_pause_pressed() -> void:
	if _dialog_open:
		return
	pause_menu.open(mode)


func _on_attack_pressed() -> void:
	attack_pressed.emit()


func _on_dodge_pressed() -> void:
	dodge_pressed.emit()


func _on_jump_pressed() -> void:
	jump_pressed.emit()


func _on_interact_pressed() -> void:
	interact_pressed.emit()


func _on_potion_pressed() -> void:
	potion_pressed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _dialog_open:
			dialog_action.emit("close", null)
		elif not pause_menu.is_open():
			pause_menu.open(mode)
