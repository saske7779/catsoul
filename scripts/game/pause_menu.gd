class_name PauseMenu
extends CanvasLayer
## Menú de pausa (capa superior). Congela el árbol mientras está abierto.

signal resume_requested
signal restart_requested
signal world_requested
signal menu_requested

var _root: Control
var _panel: PanelContainer
var _title: Label
var _btn_resume: Button
var _btn_settings: Button
var _btn_restart: Button
var _btn_world: Button
var _btn_menu: Button
var _settings: SettingsPanel
var _mode: String = "world"
var _open: bool = false
var _built: bool = false


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Loc.language_changed.connect(_refresh_texts)
	visibility_changed.connect(_on_visibility_changed)


func _build() -> void:
	if _built:
		return
	_built = true
	_root = Control.new()
	_root.name = "PauseRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiKit.theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.09, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_panel = UiKit.panel(40, 30, Color(UiKit.PANEL.r, UiKit.PANEL.g, UiKit.PANEL.b, 0.98), 30)
	_panel.custom_minimum_size = Vector2(480, 0)
	center.add_child(_panel)

	var v := UiKit.vbox(14)
	_panel.add_child(v)
	var head := UiKit.hbox(12)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(head)
	head.add_child(UiKit.icon("pause", 40, UiKit.ACCENT))
	_title = UiKit.title(Loc.t("paused_title"), 46, UiKit.TEXT)
	head.add_child(_title)
	v.add_child(UiKit.spacer(4, 0))

	_btn_resume = UiKit.button(Loc.t("pause_resume"), "primary", 26, Vector2(0, 62))
	_btn_resume.pressed.connect(_on_resume)
	v.add_child(_btn_resume)

	_btn_settings = UiKit.button(Loc.t("pause_settings"), "secondary", 24, Vector2(0, 58))
	_btn_settings.pressed.connect(_on_settings)
	v.add_child(_btn_settings)

	_btn_restart = UiKit.button(Loc.t("pause_restart"), "gold", 24, Vector2(0, 58))
	_btn_restart.pressed.connect(_on_restart)
	v.add_child(_btn_restart)

	_btn_world = UiKit.button(Loc.t("pause_world"), "teal", 24, Vector2(0, 58))
	_btn_world.pressed.connect(_on_world)
	v.add_child(_btn_world)

	_btn_menu = UiKit.button(Loc.t("pause_menu"), "danger", 24, Vector2(0, 58))
	_btn_menu.pressed.connect(_on_menu)
	v.add_child(_btn_menu)

	_root.visible = false

	_settings = SettingsPanel.new()
	_settings.theme = UiKit.theme()
	_settings.visible = false
	add_child(_settings)
	_settings.closed.connect(_on_settings_closed)


func _refresh_texts() -> void:
	if not _built:
		return
	_title.text = Loc.t("paused_title")
	_btn_resume.text = Loc.t("pause_resume")
	_btn_settings.text = Loc.t("pause_settings")
	_btn_restart.text = Loc.t("pause_restart")
	_btn_world.text = Loc.t("pause_world")
	_btn_menu.text = Loc.t("pause_menu")


func is_open() -> bool:
	return _open


func open(mode: String = "world") -> void:
	_mode = mode
	_refresh_texts()
	var in_dungeon := _mode == "dungeon"
	_btn_restart.visible = in_dungeon
	_btn_world.visible = in_dungeon
	_root.visible = true
	_settings.visible = false
	_open = true
	get_tree().paused = true


func close() -> void:
	if not _open:
		return
	_open = false
	_settings.visible = false
	_root.visible = false
	get_tree().paused = false


func _on_visibility_changed() -> void:
	if not is_visible_in_tree() and _open:
		_open = false
		if _root != null:
			_root.visible = false
		if _settings != null:
			_settings.visible = false
		if get_tree() != null:
			get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _settings != null and _settings.visible:
			_settings.close()
		else:
			_on_resume()


func _on_resume() -> void:
	close()
	resume_requested.emit()


func _on_settings() -> void:
	_root.visible = false
	_settings.open()


func _on_settings_closed() -> void:
	if _open:
		_root.visible = true


func _on_restart() -> void:
	close()
	restart_requested.emit()


func _on_world() -> void:
	close()
	world_requested.emit()


func _on_menu() -> void:
	close()
	menu_requested.emit()
