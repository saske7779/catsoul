extends Control
## Pantalla de resultados tras la mazmorra: victoria o derrota, estadísticas y recompensas.

var _leaving: bool = false
var _victory: bool = false
var _run: Dictionary = {}
var _panel: PanelContainer = null
var _hero_icon: TextureRect = null
var _title_label: Label = null
var _time: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_run = GameData.last_run.duplicate(true)
	_victory = bool(_run.get("victory", Router.payload.get("victory", false)))
	AudioManager.play_music("menu")
	_build_ui()
	Router.fade_in(0.5)


func _build_ui() -> void:
	if _victory:
		UiKit.add_background(self, Color("3b2a66"), Color("120c24"))
	else:
		UiKit.add_background(self, Color("2b1733"), Color("0b0714"))

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var border_col := UiKit.GOLD if _victory else Color(0.82, 0.38, 0.48)
	var panel := UiKit.panel(34, 22, Color(0.11, 0.085, 0.21, 0.96), 30, border_col, 3)
	panel.custom_minimum_size = Vector2(880, 0)
	center.add_child(panel)
	_panel = panel
	panel.modulate.a = 0.0

	var col := UiKit.vbox(10)
	panel.add_child(col)

	# ---- Cabecera ----
	var hero := UiKit.hbox(16)
	hero.alignment = BoxContainer.ALIGNMENT_CENTER
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hero)

	_hero_icon = UiKit.icon("trophy" if _victory else "skull", 62, UiKit.GOLD if _victory else Color(0.86, 0.52, 0.62))
	_hero_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero.add_child(_hero_icon)

	_title_label = UiKit.title(Loc.t("res_victory_title") if _victory else Loc.t("res_defeat_title"), 66, UiKit.GOLD if _victory else Color(1.0, 0.52, 0.6))
	hero.add_child(_title_label)

	var sub := UiKit.wrap_label(Loc.t("res_victory_sub") if _victory else Loc.t("res_defeat_sub"), 19, UiKit.MUTED, "reg", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(sub)

	# ---- Insignias (récord / subida de nivel) ----
	var badges := UiKit.hbox(12)
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(badges)
	if bool(_run.get("record", false)):
		var rec := UiKit.pill("star", Loc.t("res_record"), UiKit.GOLD, 20)
		badges.add_child(rec)
	var levels_gained := int(_run.get("levels_gained", 0))
	if levels_gained > 0:
		var lv_pill := UiKit.pill("cat", Loc.t("level_up") % int(_run.get("level", GameData.level)), UiKit.GREEN, 20)
		badges.add_child(lv_pill)
	if not bool(_run.get("record", false)) and levels_gained <= 0:
		badges.add_child(UiKit.pill("paw", Loc.t("dg_title"), UiKit.ACCENT, 19))

	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.09)
	sep.custom_minimum_size = Vector2(0, 2)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sep)
	col.add_child(UiKit.spacer(2, 0))

	# ---- Estadísticas en rejilla ----
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(grid)

	var wave_reached := int(_run.get("wave_reached", 0))
	var wave_total := int(_run.get("wave_total", Catalog.total_waves()))
	var floor_reached := int(_run.get("floor_reached", 1))
	var floors_total := int(_run.get("floors_total", Catalog.FLOORS.size()))
	grid.add_child(_stat_cell("trophy", UiKit.GOLD, Loc.t("res_wave"), "%d / %d" % [wave_reached, wave_total], UiKit.TEXT))
	grid.add_child(_stat_cell("shield", Color(0.72, 0.56, 1.0), Loc.t("res_floor_reached"), "%d / %d" % [floor_reached, floors_total], UiKit.TEXT))
	grid.add_child(_stat_cell("skull", Color(0.8, 0.62, 1.0), Loc.t("res_kills"), "%d" % int(_run.get("kills", 0)), UiKit.TEXT))
	grid.add_child(_stat_cell("coin", UiKit.GOLD, Loc.t("res_money"), "+%d" % int(_run.get("money_earned", 0)), UiKit.GOLD))
	var lost := int(_run.get("money_lost", 0))
	if lost > 0:
		grid.add_child(_stat_cell("coin", UiKit.DANGER, Loc.t("res_money_lost"), "-%d" % lost, UiKit.DANGER))
	grid.add_child(_stat_cell("star", UiKit.TEAL, Loc.t("res_xp"), "+%d" % int(_run.get("xp_earned", 0)), UiKit.TEAL))
	grid.add_child(_stat_cell("play", UiKit.GREEN, Loc.t("res_time"), UiKit.format_time(float(_run.get("time", 0.0))), UiKit.TEXT))
	grid.add_child(_stat_cell("cat", UiKit.ACCENT, Loc.t("res_level"), "%d" % int(_run.get("level", GameData.level)), UiKit.TEXT))
	# Rellena la celda que falta para mantener la rejilla equilibrada (2 columnas)
	if (grid.get_child_count() % 2) == 1:
		var fill := Control.new()
		fill.custom_minimum_size = Vector2(380, 48)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(fill)

	col.add_child(UiKit.spacer(4, 0))

	# ---- Botones ----
	var btn_row := UiKit.hbox(14)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(btn_row)

	var retry := UiKit.button(Loc.t("res_retry"), "primary", 23, Vector2(236, 56))
	retry.pressed.connect(_on_retry)
	btn_row.add_child(retry)

	var world := UiKit.button(Loc.t("res_world"), "teal", 23, Vector2(250, 56))
	world.pressed.connect(_on_world)
	btn_row.add_child(world)

	var menu := UiKit.button(Loc.t("res_menu"), "secondary", 23, Vector2(236, 56))
	menu.pressed.connect(_on_menu)
	btn_row.add_child(menu)

	# ---- Animación de entrada ----
	panel.pivot_offset = Vector2(440, 260)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.42).from(Vector2(0.93, 0.93)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _stat_cell(icon_name: String, icon_col: Color, label_text: String, value_text: String, value_col: Color) -> PanelContainer:
	var p := UiKit.panel(14, 9, Color(0.17, 0.13, 0.32, 0.8), 16, Color(1, 1, 1, 0.08), 2)
	p.custom_minimum_size = Vector2(380, 48)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiKit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	var ic := UiKit.icon(icon_name, 26, icon_col)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var l := UiKit.label(label_text, 18, UiKit.MUTED, "reg")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var v := UiKit.label(value_text, 22, value_col, "bold", HORIZONTAL_ALIGNMENT_RIGHT)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(v)
	return p


func _process(delta: float) -> void:
	_time += delta
	if _hero_icon != null and is_instance_valid(_hero_icon):
		_hero_icon.pivot_offset = _hero_icon.size * 0.5
		var amp := 0.07 if _victory else 0.025
		var s := 1.0 + amp * sin(_time * 3.2)
		_hero_icon.scale = Vector2(s, s)
		if not _victory:
			_hero_icon.rotation = sin(_time * 1.4) * 0.05
	# Brillo suave del título
	if _title_label != null and is_instance_valid(_title_label):
		var base := UiKit.GOLD if _victory else Color(1.0, 0.52, 0.6)
		var k := 0.86 + 0.14 * (0.5 + 0.5 * sin(_time * 2.6))
		var shown := base
		if _victory:
			shown = Color(clampf(base.r * k, 0.0, 1.0), clampf(base.g * k, 0.0, 1.0), clampf(base.b * k, 0.0, 1.0), 1.0)
		_title_label.add_theme_color_override("font_color", shown)


func _go(path: String, payload: Dictionary = {}) -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	AudioManager.play_click()
	Router.change_scene(path, payload)


func _on_retry() -> void:
	_go(Router.DUNGEON_PATH, {})


func _on_world() -> void:
	_go(Router.WORLD_PATH, {})


func _on_menu() -> void:
	_go(Router.MENU_PATH, {})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_menu()
