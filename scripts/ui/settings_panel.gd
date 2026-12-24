class_name SettingsPanel
extends Control
## Panel de ajustes reutilizable (escena de Ajustes y menú de pausa).

signal closed
signal reset_done

const QUALITY_KEYS := ["quality_auto", "quality_low", "quality_medium", "quality_high"]
const QUALITY_IDS := ["auto", "low", "medium", "high"]

var _panel: PanelContainer
var _title: Label
var _row_labels: Dictionary = {}
var _row_icons: Dictionary = {}
var _quality_opt: OptionButton
var _music_slider: HSlider
var _music_val: Label
var _sfx_slider: HSlider
var _sfx_val: Label
var _joy_slider: HSlider
var _joy_val: Label
var _cam_slider: HSlider
var _cam_val: Label
var _lang_opt: OptionButton
var _reset_btn: Button
var _reset_desc: Label
var _confirm_label: Label
var _confirm_yes: Button
var _confirm_no: Button
var _confirm_box: VBoxContainer
var _reset_row: VBoxContainer
var _note: Label
var _saved_label: Label
var _back_btn: Button
var _built: bool = false


func _ready() -> void:
	name = "SettingsPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	Loc.language_changed.connect(_refresh_texts)
	refresh()


func _build() -> void:
	if _built:
		return
	_built = true
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.09, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = UiKit.panel(36, 26, Color(UiKit.PANEL.r, UiKit.PANEL.g, UiKit.PANEL.b, 0.98), 30)
	_panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(_panel)

	var v := UiKit.vbox(10)
	_panel.add_child(v)

	# Cabecera
	var head := UiKit.hbox(14)
	v.add_child(head)
	head.add_child(UiKit.icon("gear", 44, UiKit.ACCENT))
	_title = UiKit.title(Loc.t("set_title"), 42, UiKit.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)

	# Calidad
	_quality_opt = OptionButton.new()
	_quality_opt.custom_minimum_size = Vector2(270, 48)
	for i in QUALITY_IDS.size():
		_quality_opt.add_item(Loc.t(QUALITY_KEYS[i]), i)
	_quality_opt.item_selected.connect(_on_quality_selected)
	_add_row(v, "set_quality", "star", _quality_opt)

	# Música
	var mrow := _slider_control(0.0, 1.0, 0.05)
	_music_slider = mrow[0]
	_music_val = mrow[1]
	_music_slider.value_changed.connect(_on_music_changed)
	_add_row(v, "set_music", "music", mrow[2])

	# SFX
	var srow := _slider_control(0.0, 1.0, 0.05)
	_sfx_slider = srow[0]
	_sfx_val = srow[1]
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_add_row(v, "set_sfx", "sound", srow[2])

	# Sensibilidad del joystick
	var jrow := _slider_control(0.4, 2.0, 0.1)
	_joy_slider = jrow[0]
	_joy_val = jrow[1]
	_joy_slider.value_changed.connect(_on_joy_changed)
	_add_row(v, "set_joystick", "dodge", jrow[2])

	# Sensibilidad de cámara
	var crow := _slider_control(0.3, 2.5, 0.1)
	_cam_slider = crow[0]
	_cam_val = crow[1]
	_cam_slider.value_changed.connect(_on_cam_changed)
	_add_row(v, "set_camera", "cat", crow[2])

	# Idioma
	_lang_opt = OptionButton.new()
	_lang_opt.custom_minimum_size = Vector2(270, 48)
	_lang_opt.add_item(Loc.t("lang_es"), 0)
	_lang_opt.add_item(Loc.t("lang_en"), 1)
	_lang_opt.item_selected.connect(_on_lang_selected)
	_add_row(v, "set_lang", "globe", _lang_opt)

	v.add_child(UiKit.spacer(4, 0))
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.08)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	v.add_child(UiKit.spacer(2, 0))

	# Restablecer progreso
	_reset_row = UiKit.vbox(8)
	v.add_child(_reset_row)
	var rrow := UiKit.hbox(14)
	_reset_row.add_child(rrow)
	rrow.add_child(UiKit.icon("shield", 32, UiKit.DANGER))
	_reset_desc = UiKit.wrap_label(Loc.t("set_reset_desc"), 18, UiKit.MUTED)
	rrow.add_child(_reset_desc)
	_reset_btn = UiKit.button(Loc.t("set_reset"), "danger", 20, Vector2(250, 48))
	_reset_btn.pressed.connect(_on_reset_pressed)
	rrow.add_child(_reset_btn)

	_confirm_box = UiKit.vbox(10)
	_confirm_box.visible = false
	_reset_row.add_child(_confirm_box)
	_confirm_label = UiKit.wrap_label(Loc.t("set_reset_confirm"), 21, UiKit.GOLD, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	_confirm_box.add_child(_confirm_label)
	var cbtns := UiKit.hbox(14)
	cbtns.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm_box.add_child(cbtns)
	_confirm_no = UiKit.button(Loc.t("cancel"), "secondary", 20, Vector2(160, 46))
	_confirm_no.pressed.connect(_on_reset_cancel)
	cbtns.add_child(_confirm_no)
	_confirm_yes = UiKit.button(Loc.t("yes"), "danger", 20, Vector2(160, 46))
	_confirm_yes.pressed.connect(_on_reset_confirm)
	cbtns.add_child(_confirm_yes)

	_saved_label = UiKit.label("", 19, UiKit.GREEN, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_saved_label)

	# Pie
	var foot := UiKit.hbox(16)
	v.add_child(foot)
	_note = UiKit.wrap_label(Loc.t("set_auto_note"), 17, UiKit.MUTED)
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_note)
	_back_btn = UiKit.button(Loc.t("back"), "primary", 24, Vector2(190, 56))
	_back_btn.pressed.connect(_on_back_pressed)
	foot.add_child(_back_btn)


func _slider_control(minv: float, maxv: float, stepv: float) -> Array:
	var h := UiKit.hbox(12)
	var s := HSlider.new()
	s.min_value = minv
	s.max_value = maxv
	s.step = stepv
	s.custom_minimum_size = Vector2(280, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var val := UiKit.label("", 20, UiKit.GOLD, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	val.custom_minimum_size = Vector2(76, 0)
	h.add_child(val)
	return [s, val, h]


func _add_row(parent: VBoxContainer, key: String, icon_name: String, control: Control) -> void:
	var row := UiKit.hbox(14)
	var ic := UiKit.icon(icon_name, 32, UiKit.ACCENT)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var l := UiKit.label(Loc.t(key), 23, UiKit.TEXT, "semi")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	_row_labels[key] = l
	_row_icons[key] = ic
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	parent.add_child(row)


func open() -> void:
	visible = true
	_saved_label.text = ""
	_confirm_box.visible = false
	_reset_row.visible = true
	refresh()


func close() -> void:
	GameData.save_settings()
	visible = false
	closed.emit()


func refresh() -> void:
	if not _built:
		return
	var st: Dictionary = GameData.settings
	var qidx := QUALITY_IDS.find(str(st.get("quality", "auto")))
	if qidx < 0:
		qidx = 0
	_quality_opt.selected = qidx
	_music_slider.set_value_no_signal(float(st.get("music", 0.7)))
	_sfx_slider.set_value_no_signal(float(st.get("sfx", 0.85)))
	_joy_slider.set_value_no_signal(float(st.get("joystick", 1.0)))
	_cam_slider.set_value_no_signal(float(st.get("camera", 1.0)))
	_lang_opt.selected = 1 if str(st.get("lang", "es")) == "en" else 0
	_update_values()


func _update_values() -> void:
	_music_val.text = "%d%%" % int(round(_music_slider.value * 100.0))
	_sfx_val.text = "%d%%" % int(round(_sfx_slider.value * 100.0))
	_joy_val.text = "%.1fx" % _joy_slider.value
	_cam_val.text = "%.1fx" % _cam_slider.value


func _refresh_texts() -> void:
	if not _built:
		return
	_title.text = Loc.t("set_title")
	for key in _row_labels.keys():
		(_row_labels[key] as Label).text = Loc.t(str(key))
	for i in QUALITY_IDS.size():
		_quality_opt.set_item_text(i, Loc.t(QUALITY_KEYS[i]))
	_lang_opt.set_item_text(0, Loc.t("lang_es"))
	_lang_opt.set_item_text(1, Loc.t("lang_en"))
	_reset_desc.text = Loc.t("set_reset_desc")
	_reset_btn.text = Loc.t("set_reset")
	_confirm_label.text = Loc.t("set_reset_confirm")
	_confirm_yes.text = Loc.t("yes")
	_confirm_no.text = Loc.t("cancel")
	_note.text = Loc.t("set_auto_note")
	_back_btn.text = Loc.t("back")


func _on_quality_selected(index: int) -> void:
	if index < 0 or index >= QUALITY_IDS.size():
		return
	GameData.set_setting("quality", QUALITY_IDS[index])


func _on_music_changed(v: float) -> void:
	GameData.set_setting("music", v)
	_update_values()


func _on_sfx_changed(v: float) -> void:
	GameData.set_setting("sfx", v)
	_update_values()
	AudioManager.play_sfx("click", 0.03, -6.0)


func _on_joy_changed(v: float) -> void:
	GameData.set_setting("joystick", v)
	_update_values()


func _on_cam_changed(v: float) -> void:
	GameData.set_setting("camera", v)
	_update_values()


func _on_lang_selected(index: int) -> void:
	GameData.set_setting("lang", "en" if index == 1 else "es")
	_refresh_texts()


func _on_reset_pressed() -> void:
	_confirm_box.visible = true
	_reset_btn.visible = false
	AudioManager.play_click()


func _on_reset_cancel() -> void:
	_confirm_box.visible = false
	_reset_btn.visible = true


func _on_reset_confirm() -> void:
	GameData.reset_progress()
	_confirm_box.visible = false
	_reset_btn.visible = true
	_saved_label.text = Loc.t("set_reset_done")
	refresh()
	reset_done.emit()


func _on_back_pressed() -> void:
	close()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _confirm_box.visible:
			_on_reset_cancel()
		else:
			close()
