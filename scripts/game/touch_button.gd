class_name TouchButton
extends Control
## Botón circular táctil dibujado por código, con icono SVG local y etiqueta opcional.

signal pressed_down
signal released

var radius: float = 56.0
var icon_name: String = ""
var caption: String = ""
var fill_color: Color = Color(1, 1, 1, 0.16)
var fill_down_color: Color = Color(1.0, 0.62, 0.26, 0.55)
var border_color: Color = Color(1, 1, 1, 0.42)
var icon_color: Color = Color(1, 0.97, 0.92)
var caption_size: int = 16
var icon_scale: float = 0.46
var badge_text: String = ""

var _down: bool = false
var _touch_index: int = -1
var _icon: TextureRect
var _label: Label
var _badge: Label


func configure(p_radius: float, p_icon: String, p_caption: String = "", p_fill: Color = Color(1, 1, 1, 0.16), p_down: Color = Color(1.0, 0.62, 0.26, 0.55)) -> void:
	radius = p_radius
	icon_name = p_icon
	caption = p_caption
	fill_color = p_fill
	fill_down_color = p_down
	custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
	size = custom_minimum_size
	pivot_offset = custom_minimum_size * 0.5
	_build()


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _icon == null:
		_icon = TextureRect.new()
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icon)
	if _label == null:
		_label = Label.new()
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.add_theme_font_override("font", UiKit.font_semi())
		_label.add_theme_color_override("font_color", icon_color)
		_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.12, 0.95))
		_label.add_theme_constant_override("outline_size", 8)
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_label)
	if _badge == null:
		_badge = Label.new()
		_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_badge.add_theme_font_override("font", UiKit.font_bold())
		_badge.add_theme_font_size_override("font_size", 18)
		_badge.add_theme_color_override("font_color", Color.WHITE)
		_badge.add_theme_stylebox_override("normal", UiKit.sb(Color("d64560"), 12, Color.WHITE, 0, 6, 0))
		_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_badge)
	_apply_layout()


func _apply_layout() -> void:
	if _icon == null:
		return
	var tex_path := "res://assets/icons/%s.svg" % icon_name
	_icon.texture = load(tex_path) if ResourceLoader.exists(tex_path) else null
	_icon.modulate = icon_color
	var ic := radius * icon_scale * 2.0
	_icon.custom_minimum_size = Vector2(ic, ic)
	_icon.position = Vector2(radius - ic * 0.5, radius * 0.52 - ic * 0.5)
	_icon.size = Vector2(ic, ic)
	_label.text = caption
	_label.visible = caption != ""
	_label.add_theme_font_size_override("font_size", caption_size)
	_label.position = Vector2(0, radius * 1.3)
	_label.size = Vector2(radius * 2.0, radius * 0.55)
	_badge.visible = badge_text != ""
	_badge.text = badge_text
	_badge.position = Vector2(radius * 1.28, radius * 0.02)
	_badge.size = Vector2(radius * 0.72, radius * 0.62)
	queue_redraw()


func set_caption(text: String) -> void:
	caption = text
	if _label != null:
		_label.text = text
		_label.visible = text != ""


func set_icon(p_icon: String) -> void:
	icon_name = p_icon
	_apply_layout()


func set_badge(text: String) -> void:
	badge_text = text
	if _badge != null:
		_badge.visible = text != ""
		_badge.text = text


func set_colors(fill: Color, down: Color, border: Color = Color(1, 1, 1, 0.42)) -> void:
	fill_color = fill
	fill_down_color = down
	border_color = border
	queue_redraw()


func set_down_state(down: bool) -> void:
	if _down == down:
		return
	_down = down
	queue_redraw()


func is_down() -> bool:
	return _down


func _draw() -> void:
	var c := Vector2(radius, radius)
	var base := fill_down_color if _down else fill_color
	draw_circle(c, radius, Color(0.05, 0.03, 0.1, 0.38), true, -1.0, true)
	draw_circle(c, radius - 4.0, base, true, -1.0, true)
	draw_arc(c, radius - 4.0, 0.0, TAU, 48, border_color, 3.0, true)
	if _down:
		draw_arc(c, radius - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 2.0, true)


func _process(delta: float) -> void:
	var target := Vector2.ONE * (0.93 if _down else 1.0)
	if not scale.is_equal_approx(target):
		scale = scale.lerp(target, clampf(delta * 18.0, 0.0, 1.0))
		if scale.distance_to(target) < 0.01:
			scale = target


func _press(index: int) -> void:
	if _down:
		return
	_down = true
	_touch_index = index
	queue_redraw()
	pressed_down.emit()


func _release() -> void:
	if not _down:
		return
	_down = false
	_touch_index = -1
	queue_redraw()
	released.emit()


func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if not _down and st.index != _touch_index:
				_press(st.index)
				accept_event()
		elif st.index == _touch_index:
			_release()
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press(-2)
			elif _touch_index == -2:
				_release()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _down and sd.index == _touch_index:
			var local := sd.position - global_position
			if local.x < -radius * 0.6 or local.y < -radius * 0.6 or local.x > size.x + radius * 0.6 or local.y > size.y + radius * 0.6:
				_release()
			accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _down and _touch_index == -2:
			var mpos := mm.position - global_position
			if mpos.x < -radius * 0.6 or mpos.y < -radius * 0.6 or mpos.x > size.x + radius * 0.6 or mpos.y > size.y + radius * 0.6:
				_release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()
	elif what == NOTIFICATION_EXIT_TREE:
		_down = false
		_touch_index = -1
