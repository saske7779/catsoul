class_name Minimap
extends Control
## Minimapa circular: el jugador siempre en el centro; los marcadores se actualizan en tiempo real.

var radius: float = 80.0
var player: Player = null
var markers: Array = []
var view_radius: float = 42.0
var map_title: String = ""
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(radius * 2.0 + 8.0, radius * 2.0 + 8.0)
	size = custom_minimum_size


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	# Fondo
	draw_circle(c, radius, Color(0.07, 0.05, 0.15, 0.74), true, -1.0, true)
	draw_circle(c, radius * 0.72, Color(0.16, 0.11, 0.3, 0.45), true, -1.0, true)
	draw_circle(c, radius * 0.42, Color(0.22, 0.15, 0.4, 0.35), true, -1.0, true)
	# Anillos y cruz
	draw_arc(c, radius, 0.0, TAU, 56, Color(1.0, 0.72, 0.36, 0.85), 4.0, true)
	draw_arc(c, radius - 7.0, 0.0, TAU, 56, Color(1, 1, 1, 0.12), 2.0, true)
	draw_line(c + Vector2(-radius + 10, 0), c + Vector2(radius - 10, 0), Color(1, 1, 1, 0.07), 1.5, true)
	draw_line(c + Vector2(0, -radius + 10), c + Vector2(0, radius - 10), Color(1, 1, 1, 0.07), 1.5, true)

	if player == null or not is_instance_valid(player):
		return
	var ppos := player.global_position
	var scale := (radius - 10.0) / maxf(1.0, view_radius)

	for m in markers:
		var md: Dictionary = m
		if md.get("hidden", false):
			continue
		var pos: Vector3 = md.get("pos", Vector3.ZERO)
		var off := Vector2(pos.x - ppos.x, pos.z - ppos.z) * scale
		var dist := off.length()
		var limit := radius - 12.0
		var clamped := false
		if dist > limit:
			off = off / dist * limit
			clamped = true
		var col: Color = md.get("color", Color(1, 1, 1))
		if clamped:
			col.a *= 0.55
		var mpos := c + off
		var msize: float = float(md.get("size", 6.0))
		var shape := str(md.get("shape", "dot"))
		if shape == "square":
			draw_rect(Rect2(mpos - Vector2(msize, msize), Vector2(msize * 2.0, msize * 2.0)), Color(0.05, 0.03, 0.1, 0.8))
			draw_rect(Rect2(mpos - Vector2(msize - 1.5, msize - 1.5), Vector2(msize * 2.0 - 3.0, msize * 2.0 - 3.0)), col)
		elif shape == "ring":
			var pr := 0.5 + 0.5 * sin(_t * 4.5)
			draw_circle(mpos, msize * (0.9 + pr * 0.35), Color(col.r, col.g, col.b, 0.16 + pr * 0.14), true, -1.0, true)
			draw_arc(mpos, msize, 0.0, TAU, 24, col, 2.5, true)
		elif shape == "diamond":
			var s := msize * 1.35
			draw_colored_polygon(PackedVector2Array([mpos + Vector2(0, -s), mpos + Vector2(s, 0), mpos + Vector2(0, s), mpos + Vector2(-s, 0)]), col)
		else:
			draw_circle(mpos, msize + 1.6, Color(0.05, 0.03, 0.1, 0.85), true, -1.0, true)
			draw_circle(mpos, msize, col, true, -1.0, true)

	# Flecha del jugador (siempre mirando hacia su rumbo)
	var yaw := player.rotation.y
	var ca := cos(-yaw)
	var sa := sin(-yaw)
	var pts := [Vector2(0, -11), Vector2(7.5, 8), Vector2(0, 4), Vector2(-7.5, 8)]
	var poly := PackedVector2Array()
	for pt in pts:
		var q: Vector2 = pt
		poly.append(c + Vector2(q.x * ca - q.y * sa, q.x * sa + q.y * ca))
	draw_colored_polygon(poly, Color(1.0, 0.63, 0.26, 1.0))
	poly.append(poly[0])
	draw_polyline(poly, Color(0.1, 0.06, 0.16, 0.95), 2.2, true)
	draw_circle(c, 2.6, Color.WHITE, true, -1.0, true)

	# Norte
	var n_pos := c + Vector2(0, -radius + 13.0)
	draw_circle(n_pos, 9.0, Color(0.08, 0.06, 0.16, 0.95), true, -1.0, true)
	var font := UiKit.font_bold()
	var txt := "N"
	var tsize := 13
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x
	draw_string(font, n_pos + Vector2(-tw * 0.5, 5.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize, Color(1.0, 0.85, 0.45, 1.0))
