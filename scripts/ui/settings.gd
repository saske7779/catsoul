extends Control
## Escena de Ajustes: aloja el SettingsPanel reutilizable sobre un fondo degradado.

var _from: String = "menu"
var _leaving: bool = false
var _panel: SettingsPanel = null


func _ready() -> void:
	get_tree().paused = false
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_from = str(Router.payload.get("from", "menu"))
	AudioManager.play_music("menu")

	UiKit.add_background(self, Color("241c46"), Color("0c0918"))

	_panel = SettingsPanel.new()
	_panel.name = "SettingsPanel"
	add_child(_panel)
	_panel.closed.connect(_on_closed)
	_panel.reset_done.connect(_on_reset_done)

	Router.fade_in(0.45)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _panel != null and is_instance_valid(_panel):
		get_viewport().set_input_as_handled()
		_panel.close()


func _on_reset_done() -> void:
	AudioManager.play_sfx("levelup", 0.02, -8.0)


func _on_closed() -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	AudioManager.play_click()
	if _from == "world":
		Router.change_scene(Router.WORLD_PATH, {})
	else:
		Router.change_scene(Router.MENU_PATH, {})
