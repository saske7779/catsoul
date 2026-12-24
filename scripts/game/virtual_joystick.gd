class_name VirtualJoystick
extends Control
## Joystick virtual izquierdo: arrastra el pulgar para mover al gato.
## value.x = derecha (+), value.y = adelante (+).

signal value_changed(vec: Vector2)

var base_radius: float = 96.0
var knob_radius: float = 40.0
var dead_zone: float = 0.14
var value: Vector2 = Vector2.ZERO

var _active: bool = false
var _touch_index: int = -1
var _center: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(base_radius * 2.0 + 32.0, base_radius * 2.0 + 32.0)
	size = custom_minimum_size
	_center = size * 0.5
	_knob = _center
	value = Vector2.ZERO


func reset() -> void:
	_active = false
	_touch_index = -1
	value = Vector2.ZERO
	_knob = _center
	queue_redraw()
	value_changed.emit(value)


func _begin(index: int, pos: Vector2) -> void:
	_active = true
	_touch_index = index
	_center = Vector2(clampf(pos.x, base_radius, size.x - base_radius), clampf(pos.y, base_radius, size.y - base_radius))
	_update(pos)


func _update(pos: Vector2) -> void:
	var v := pos - _center
	var max_len := base_radius * 0.72
	if v.length() > max_len:
		v = v.normalized() * max_len
	_knob = _center + v
	var n := v / max_len
	if n.length() < dead_zone:
		n = Vector2.ZERO
	# y en pantalla es hacia abajo; hacia adelante es hacia arriba
	value = Vector2(n.x, -n.y)
	queue_redraw()
	value_changed.emit(value)


func _end() -> void:
	_active = false
	_touch_index = -1
	value = Vector2.ZERO
	_knob = _center
	queue_redraw()
	value_changed.emit(value)


func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if not _active:
				_begin(st.index, st.position)
				accept_event()
		elif st.index == _touch_index:
			_end()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _active and sd.index == _touch_index:
			_update(sd.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and not _active:
				_begin(-2, mb.position)
				accept_event()
			elif not mb.pressed and _touch_index == -2:
				_end()
				accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _active and _touch_index == -2:
			_update(mm.position)
			accept_event()


func _process(delta: float) -> void:
	if not _active and _touch_index == -1:
		# los valores externos (teclado) no tocan el joystick
		pass
	queue_redraw()


func _draw() -> void:
	var outer_r := base_radius * 0.78
	draw_circle(_center, outer_r, Color(0.06, 0.04, 0.13, 0.42), true, -1.0, true)
	draw_arc(_center, outer_r, 0.0, TAU, 48, Color(1, 1, 1, 0.3), 3.0, true)
	draw_arc(_center, outer_r * 0.55, 0.0, TAU, 36, Color(1, 1, 1, 0.12), 2.0, true)
	# Flechas direccionales sutiles
	for i in 4:
		var ang := float(i) * PI * 0.5
		var dir := Vector2(cos(ang), sin(ang))
		var tip := _center + dir * (outer_r - 12.0)
		var side := Vector2(-dir.y, dir.x) * 7.0
		var base := _center + dir * (outer_r - 26.0)
		draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), Color(1, 1, 1, 0.28 if _active else 0.18))
	var knob_col := Color(1.0, 0.68, 0.32, 0.92) if _active else Color(0.92, 0.86, 1.0, 0.75)
	draw_circle(_knob, knob_radius + 5.0, Color(0.05, 0.03, 0.1, 0.35), true, -1.0, true)
	draw_circle(_knob, knob_radius, knob_col, true, -1.0, true)
	draw_arc(_knob, knob_radius, 0.0, TAU, 36, Color(1, 1, 1, 0.75), 3.0, true)
	draw_circle(_knob + Vector2(-knob_radius * 0.3, -knob_radius * 0.32), knob_radius * 0.22, Color(1, 1, 1, 0.4), true, -1.0, true)
