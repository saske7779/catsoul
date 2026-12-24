extends Control
## Créditos: texto desplazable con atribuciones de fuentes, herramientas y licencias.

var _from: String = "menu"
var _leaving: bool = false
var _scroll: ScrollContainer = null


func _ready() -> void:
	get_tree().paused = false
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_from = str(Router.payload.get("from", "menu"))
	AudioManager.play_music("menu")

	UiKit.add_background(self, Color("2b1f52"), Color("0d0a1c"))
	UiKit.header(self, Loc.t("credits_title"), "trophy", _go_back)

	var panel := UiKit.panel(34, 26)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 130
	panel.offset_right = -130
	panel.offset_top = 108
	panel.offset_bottom = -64

	var col := UiKit.vbox(12)
	panel.add_child(col)

	var hero := UiKit.hbox(16)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hero)
	var logo := TextureRect.new()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(92, 92)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/icon.png"):
		logo.texture = load("res://assets/icon.png")
	hero.add_child(logo)
	var hero_col := UiKit.vbox(0)
	hero_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero.add_child(hero_col)
	hero_col.add_child(UiKit.title(Loc.t("app_title"), 46, UiKit.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	hero_col.add_child(UiKit.label(Loc.t("app_subtitle"), 24, UiKit.ACCENT, "semi", HORIZONTAL_ALIGNMENT_LEFT))

	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.1)
	sep.custom_minimum_size = Vector2(0, 2)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sep)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 8)
	_scroll.add_child(margin)

	var body := UiKit.wrap_label(Loc.t("credits_body"), 19, UiKit.TEXT, "reg")
	body.add_theme_constant_override("line_spacing", 6)
	margin.add_child(body)

	# Pie con versión
	var foot := UiKit.hbox(12)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 40
	foot.offset_right = -40
	foot.offset_top = -52
	foot.offset_bottom = -16
	var thanks := UiKit.label(Loc.t("menu_tagline"), 17, UiKit.MUTED, "reg")
	thanks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(thanks)
	foot.add_child(UiKit.label("%s  ·  Godot 4.4" % Loc.t("version"), 17, UiKit.MUTED, "semi", HORIZONTAL_ALIGNMENT_RIGHT))

	Router.fade_in(0.45)


func _go_back() -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	AudioManager.play_click()
	if _from == "world":
		Router.change_scene(Router.WORLD_PATH, {})
	else:
		Router.change_scene(Router.MENU_PATH, {})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
