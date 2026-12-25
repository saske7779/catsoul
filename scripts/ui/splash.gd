extends Control
## Pantalla de carga: logo, barra de progreso, consejo aleatorio y carga en hilo del menú.

const MIN_TIME := 3.2

var _logo: TextureRect = null
var _bar: ProgressBar = null
var _status: Label = null
var _tap: Label = null
var _retry_btn: Button = null
var _tip_label: Label = null

var _loading_path: String = ""
var _packed: PackedScene = null
var _loaded: bool = false
var _failed: bool = false
var _leaving: bool = false
var _skip: bool = false
var _elapsed: float = 0.0
var _target_progress: float = 0.0
var _shown_progress: float = 0.0


func _ready() -> void:
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	AudioManager.play_music("menu")
	_start_loading()


func _build() -> void:
	UiKit.add_background(self, Color("2c1d57"), Color("0c0818"))

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var col := UiKit.vbox(8)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(col)

	_logo = TextureRect.new()
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(206, 206)
	_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/icon.png"):
		_logo.texture = load("res://assets/icon.png")
	col.add_child(_logo)

	var title := UiKit.title(Loc.t("app_title"), 98, UiKit.TEXT)
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.16, 0.9))
	title.add_theme_constant_override("outline_size", 14)
	col.add_child(title)

	var sub := UiKit.label(Loc.t("app_subtitle"), 34, UiKit.ACCENT, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(sub)

	col.add_child(UiKit.spacer(30, 0))

	var bar_wrap := CenterContainer.new()
	bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar_wrap)
	_bar = UiKit.progress(UiKit.ACCENT, Vector2(580, 20), 10)
	_bar.value = 0.0
	bar_wrap.add_child(_bar)

	_status = UiKit.label(Loc.t("connecting"), 21, UiKit.MUTED, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_status)

	_tap = UiKit.label(Loc.t("tap_to_start"), 21, UiKit.GOLD, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	_tap.modulate.a = 0.0
	col.add_child(_tap)

	_retry_btn = UiKit.button(Loc.t("tap_to_start"), "primary", 24, Vector2(300, 58))
	_retry_btn.visible = false
	_retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_retry_btn.pressed.connect(_on_retry)
	col.add_child(_retry_btn)

	# Consejo aleatorio en la parte inferior
	var tip_panel := PanelContainer.new()
	tip_panel.name = "TipPanel"
	tip_panel.add_theme_stylebox_override("panel", UiKit.sb(Color(0.09, 0.06, 0.18, 0.78), 22, Color(UiKit.ACCENT.r, UiKit.ACCENT.g, UiKit.ACCENT.b, 0.4), 2, 24, 16))
	tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip_panel)
	tip_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tip_panel.offset_left = 120
	tip_panel.offset_right = -120
	tip_panel.offset_top = -138
	tip_panel.offset_bottom = -34
	var tip_row := UiKit.hbox(16)
	tip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_panel.add_child(tip_row)
	var tip_icon := UiKit.icon("cat", 44, UiKit.ACCENT)
	tip_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tip_row.add_child(tip_icon)
	var tip_col := UiKit.vbox(2)
	tip_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tip_row.add_child(tip_col)
	tip_col.add_child(UiKit.label(Loc.t("tip_prefix"), 17, UiKit.GOLD, "bold"))
	var tip_key: String = Catalog.TIPS[randi() % Catalog.TIPS.size()]
	_tip_label = UiKit.wrap_label(Loc.t(tip_key), 21, UiKit.TEXT, "reg")
	tip_col.add_child(_tip_label)
	# La etiqueta con autowrap necesita un ancho mínimo para calcular su altura
	var tip_hint := UiKit.label("", 1, Color(1, 1, 1, 0))
	tip_hint.custom_minimum_size = Vector2(820, 0)
	tip_col.add_child(tip_hint)

	var ver := UiKit.label(Loc.t("version"), 18, UiKit.MUTED, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(ver)
	ver.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ver.offset_left = -160
	ver.offset_top = 18
	ver.offset_right = -26
	ver.offset_bottom = 50


func _start_loading() -> void:
	_failed = false
	_loaded = false
	_packed = null
	_elapsed = 0.0
	_skip = false
	_target_progress = 0.04
	_shown_progress = 0.0
	_status.text = Loc.t("connecting")
	_tap.modulate.a = 0.0
	_retry_btn.visible = false
	_loading_path = Router.MENU_PATH
	var err := ResourceLoader.load_threaded_request(_loading_path, "PackedScene", true)
	if err != OK:
		_fail()


func _fail() -> void:
	_failed = true
	_status.text = Loc.t("error_load")
	_retry_btn.visible = true
	_tap.modulate.a = 0.0


func _on_retry() -> void:
	if _leaving:
		return
	_leaving = true
	Router.change_scene(Router.MENU_PATH, {})


func _process(delta: float) -> void:
	_elapsed += delta
	if _logo != null:
		_logo.pivot_offset = _logo.size * 0.5
		var s := 1.0 + 0.028 * sin(_elapsed * 2.4)
		_logo.scale = Vector2(s, s)
		_logo.rotation = sin(_elapsed * 1.3) * 0.03

	if not _loaded and not _failed:
		var progress: Array = [0.0]
		var st := ResourceLoader.load_threaded_get_status(_loading_path, progress)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_target_progress = clampf(float(progress[0]), 0.04, 0.94)
		elif st == ResourceLoader.THREAD_LOAD_LOADED:
			var res: Resource = ResourceLoader.load_threaded_get(_loading_path)
			if res is PackedScene:
				_packed = res as PackedScene
				_loaded = true
				_target_progress = 1.0
			else:
				_fail()
		else:
			_fail()

	_shown_progress = move_toward(_shown_progress, _target_progress, delta * 0.36)
	if _bar != null:
		_bar.value = clampf(_shown_progress, 0.0, 1.0)

	if _loaded:
		var pct := int(round(clampf(_target_progress, 0.0, 1.0) * 100.0))
		_status.text = "%s %d%%" % [Loc.t("loading"), pct]
		if not _leaving:
			_tap.modulate.a = 0.55 + 0.45 * sin(_elapsed * 5.0)
			if _elapsed >= MIN_TIME or _skip:
				_go()
	else:
		var pct2 := int(round(clampf(_target_progress, 0.0, 1.0) * 100.0))
		if not _failed:
			_status.text = "%s %d%%" % [Loc.t("connecting"), pct2]


func _go() -> void:
	if _leaving or _packed == null:
		return
	_leaving = true
	Router.change_scene_packed(_packed, {})


func _on_tap() -> void:
	if _leaving or _failed:
		return
	if _loaded:
		_skip = true
	else:
		# Acelera la espera mínima una vez cargue
		_skip = true
	AudioManager.play_click()


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	var tapped := false
	if event is InputEventScreenTouch:
		if (event as InputEventScreenTouch).pressed:
			tapped = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			tapped = true
	elif event.is_action_pressed("ui_accept"):
		tapped = true
	if tapped:
		_on_tap()
