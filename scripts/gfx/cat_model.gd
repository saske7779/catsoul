class_name CatModel
extends Node3D
## Gato guerrero low-poly construido por código (cabeza, orejas, ojos, patas, cola y arma).

var _built: bool = false
var _t: float = 0.0
var _moving: bool = false
var _move_blend: float = 0.0
var _blink: float = 0.0
var _attack_tw: Tween = null
var _kitsune_tw: Tween = null
var _body_root: Node3D
var _fur_parts: Array = []
var _belly_parts: Array = []
var _accent_parts: Array = []
var _eye_parts: Array = []
var _legs: Array = []
var _tail: Node3D
var _sway: Node3D = null
var _paw_r: Node3D
var _paw_l: Node3D
var _weapon_pivot: Node3D
var _weapon_root: Node3D = null
var _claw_l: Node3D = null
var _rest := Vector3(-0.25, 0.0, -0.35)


func _init() -> void:
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	_body_root = Node3D.new()
	_body_root.name = "Body"
	add_child(_body_root)

	# Cuerpo y barriga
	_part(_fur_parts, MF.sphere_mesh(0.46, 12, 6), Color.WHITE, Vector3(0, 0.72, 0.03), Vector3.ZERO, Vector3(0.95, 1.0, 1.05), 0.85)
	_part(_belly_parts, MF.sphere_mesh(0.34, 10, 5), Color.WHITE, Vector3(0, 0.68, -0.2), Vector3.ZERO, Vector3(0.82, 0.95, 0.62), 0.9)

	# Cabeza
	_part(_fur_parts, MF.sphere_mesh(0.44, 12, 6), Color.WHITE, Vector3(0, 1.3, -0.06), Vector3.ZERO, Vector3(1.05, 0.95, 1.0), 0.85)

	# Orejas (con interior de acento)
	_part(_fur_parts, MF.cyl_mesh(0.0, 0.18, 0.34, 6), Color.WHITE, Vector3(-0.27, 1.72, -0.02), Vector3(0, 0, 0.3), Vector3.ONE, 0.85)
	_part(_fur_parts, MF.cyl_mesh(0.0, 0.18, 0.34, 6), Color.WHITE, Vector3(0.27, 1.72, -0.02), Vector3(0, 0, -0.3), Vector3.ONE, 0.85)
	_part(_accent_parts, MF.cyl_mesh(0.0, 0.095, 0.19, 6), Color.WHITE, Vector3(-0.265, 1.68, -0.09), Vector3(0, 0, 0.3), Vector3.ONE, 0.85)
	_part(_accent_parts, MF.cyl_mesh(0.0, 0.095, 0.19, 6), Color.WHITE, Vector3(0.265, 1.68, -0.09), Vector3(0, 0, -0.3), Vector3.ONE, 0.85)

	# Hocico y nariz
	_part(_belly_parts, MF.sphere_mesh(0.13, 8, 4), Color.WHITE, Vector3(-0.075, 1.2, -0.42), Vector3.ZERO, Vector3(1.0, 0.8, 0.6), 0.9)
	_part(_belly_parts, MF.sphere_mesh(0.13, 8, 4), Color.WHITE, Vector3(0.075, 1.2, -0.42), Vector3.ZERO, Vector3(1.0, 0.8, 0.6), 0.9)
	var nose := MF.part(_body_root, MF.sphere_mesh(0.05, 6, 3), Color(0.98, 0.48, 0.58), Vector3(0, 1.27, -0.5), Vector3.ZERO, Vector3(1.2, 0.8, 0.8), 0.0)
	nose.name = "Nose"

	# Ojos y pupilas
	for sx in [-1.0, 1.0]:
		_part(_eye_parts, MF.sphere_mesh(0.105, 8, 5), Color.WHITE, Vector3(0.175 * sx, 1.37, -0.39), Vector3.ZERO, Vector3(0.85, 1.1, 0.45), 0.35)
		var pupil := MF.part(_body_root, MF.sphere_mesh(0.05, 6, 3), Color(0.07, 0.05, 0.12), Vector3(0.175 * sx, 1.37, -0.443), Vector3.ZERO, Vector3(0.7, 1.25, 0.4), 0.0, true)
		pupil.name = "Pupil"
		MF.part(_body_root, MF.sphere_mesh(0.02, 6, 3), Color.WHITE, Vector3(0.155 * sx, 1.41, -0.47), Vector3.ZERO, Vector3.ONE, 0.0, true)

	# Bigotes
	for sx in [-1.0, 1.0]:
		_part(_belly_parts, MF.box_mesh(Vector3(0.24, 0.016, 0.016)), Color.WHITE, Vector3(0.37 * sx, 1.25, -0.35), Vector3(0, 0, 0.14 * sx), Vector3.ONE, 0.9)
		_part(_belly_parts, MF.box_mesh(Vector3(0.22, 0.016, 0.016)), Color.WHITE, Vector3(0.36 * sx, 1.18, -0.36), Vector3(0, 0, -0.08 * sx), Vector3.ONE, 0.9)

	# Rayas de acento en cabeza y lomo
	_part(_accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0, 1.73, -0.02), Vector3.ZERO, Vector3(0.42, 0.22, 1.15), 0.85)
	_part(_accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(-0.14, 1.7, -0.02), Vector3(0, 0, 0.35), Vector3(0.4, 0.2, 1.0), 0.85)
	_part(_accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0.14, 1.7, -0.02), Vector3(0, 0, -0.35), Vector3(0.4, 0.2, 1.0), 0.85)
	_part(_accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0, 1.03, 0.34), Vector3(-0.5, 0, 0), Vector3(1.25, 0.25, 0.7), 0.85)
	_part(_accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0, 0.86, 0.44), Vector3(-0.6, 0, 0), Vector3(1.35, 0.25, 0.65), 0.85)
	_part(_accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0, 0.69, 0.47), Vector3(-0.7, 0, 0), Vector3(1.2, 0.25, 0.6), 0.85)

	# Patas: FL, FR, BL, BR (pivotes en la cadera)
	var leg_defs := [
		Vector3(-0.2, 0.44, -0.18), Vector3(0.2, 0.44, -0.18),
		Vector3(-0.23, 0.44, 0.24), Vector3(0.23, 0.44, 0.24),
	]
	for p in leg_defs:
		var pivot := Node3D.new()
		pivot.position = p
		_body_root.add_child(pivot)
		_part_to(pivot, _fur_parts, MF.cyl_mesh(0.105, 0.125, 0.42, 8), Color.WHITE, Vector3(0, -0.21, 0), Vector3.ZERO, Vector3.ONE, 0.85)
		_part_to(pivot, _belly_parts, MF.sphere_mesh(0.13, 8, 4), Color.WHITE, Vector3(0, -0.42, -0.03), Vector3.ZERO, Vector3(1.0, 0.6, 1.25), 0.9)
		_legs.append(pivot)

	# Cola
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.76, 0.46)
	_body_root.add_child(_tail)
	for i in 5:
		var fi := float(i)
		var r := 0.115 - 0.012 * fi
		var pos := Vector3(0, 0.05 * fi + 0.035 * fi * fi, 0.1 * fi + 0.05 * fi * fi)
		var arr: Array = _accent_parts if i == 4 else _fur_parts
		_part_to(_tail, arr, MF.sphere_mesh(r, 8, 4), Color.WHITE, pos, Vector3.ZERO, Vector3.ONE, 0.85)

	# Patas delanteras con pivotes para armas
	_paw_r = Node3D.new()
	_paw_r.position = Vector3(0.3, 0.9, -0.22)
	_body_root.add_child(_paw_r)
	_weapon_pivot = Node3D.new()
	_weapon_pivot.position = Vector3(0.1, -0.08, 0.02)
	_weapon_pivot.rotation = _rest
	_paw_r.add_child(_weapon_pivot)

	_paw_l = Node3D.new()
	_paw_l.position = Vector3(-0.3, 0.9, -0.22)
	_body_root.add_child(_paw_l)


func _part(list_arr: Array, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3, scl: Vector3, rough: float, _unused: float = 0.0) -> MeshInstance3D:
	return _part_to(_body_root, list_arr, mesh, color, pos, rot, scl, rough)


func _part_to(parent: Node, list_arr: Array, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3, scl: Vector3, rough: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = MF.std_mat(color, 0.0, rough)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	list_arr.append(mi)
	return mi


## Aplica el aspecto de un gato del catálogo.
func set_skin(skin: Dictionary) -> void:
	var fur: Color = skin.get("fur", Color(0.98, 0.62, 0.24))
	var belly: Color = skin.get("belly", Color(1, 0.9, 0.76))
	var accent: Color = skin.get("accent", Color(0.72, 0.36, 0.12))
	var eye: Color = skin.get("eye", Color(0.25, 0.85, 0.55))
	var glow: float = float(skin.get("glow", 0.0))
	_apply(_fur_parts, fur, glow * 0.7, 0.85)
	_apply(_belly_parts, belly, glow * 0.4, 0.9)
	_apply(_accent_parts, accent, glow * 0.9, 0.8)
	_apply(_eye_parts, eye, 1.2 + glow * 0.5, 0.3)


func _apply(list_arr: Array, color: Color, emission: float, rough: float) -> void:
	for mi in list_arr:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_override = MF.std_mat(color, emission, rough)


## Construye el arma equipada (se muestra en la pata derecha; las garras también en la izquierda).
func set_weapon(w: Dictionary) -> void:
	if _weapon_root != null and is_instance_valid(_weapon_root):
		_weapon_root.queue_free()
	_weapon_root = null
	if _claw_l != null and is_instance_valid(_claw_l):
		_claw_l.queue_free()
	_claw_l = null
	_weapon_pivot.rotation = _rest
	_weapon_pivot.scale = Vector3.ONE
	var style := str(w.get("style", "katana"))
	var blade: Color = w.get("blade", Color(0.86, 0.9, 0.96))
	var glow: float = float(w.get("glow", 0.0))
	if style == "claws":
		_weapon_root = _make_claws(blade, glow)
		_weapon_pivot.add_child(_weapon_root)
		_weapon_pivot.position = Vector3(0.06, -0.1, 0.0)
		_weapon_pivot.rotation = Vector3(-0.2, 0.0, -0.15)
		_claw_l = _make_claws(blade, glow)
		_paw_l.add_child(_claw_l)
		_claw_l.position = Vector3(-0.06, -0.1, 0.0)
		_claw_l.rotation = Vector3(-0.2, 0.0, 0.15)
	elif style == "short":
		_weapon_root = _make_short(blade, glow)
		_weapon_pivot.add_child(_weapon_root)
		_weapon_pivot.position = Vector3(0.1, -0.08, 0.02)
	else:
		var elite := glow > 0.4
		_weapon_root = _make_katana(blade, glow, elite)
		_weapon_pivot.add_child(_weapon_root)
		_weapon_pivot.position = Vector3(0.1, -0.08, 0.02)


func _make_katana(blade: Color, glow: float, elite: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Katana"
	var dark := Color(0.14, 0.11, 0.2)
	var gold := Color(1.0, 0.76, 0.3)
	MF.part(root, MF.cyl_mesh(0.04, 0.046, 0.36, 8), dark, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
	MF.part(root, MF.sphere_mesh(0.052, 8, 4), gold, Vector3(0, -0.19, 0), Vector3.ZERO, Vector3.ONE, 0.3)
	MF.part(root, MF.cyl_mesh(0.125, 0.125, 0.036, 10), gold, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	var e := 0.15 + glow * 2.6
	MF.part(root, MF.box_mesh(Vector3(0.075, 1.12, 0.024)), blade, Vector3(0, 0.79, 0), Vector3.ZERO, Vector3.ONE, e, 0.25)
	MF.part(root, MF.cyl_mesh(0.0, 0.045, 0.17, 4), blade, Vector3(0, 1.43, 0), Vector3(0, deg_to_rad(45.0), 0), Vector3(0.95, 1.0, 0.32), e, 0.25)
	if elite:
		MF.part(root, MF.box_mesh(Vector3(0.03, 1.05, 0.034)), blade, Vector3(0.03, 0.78, 0), Vector3.ZERO, Vector3.ONE, e + 1.4, 0.25)
		MF.part(root, MF.torus_mesh(0.1, 0.14, 12, 4), blade, Vector3(0, 0.2, 0), Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 1.5 + glow)
	return root


func _make_short(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "ShortSword"
	MF.part(root, MF.cyl_mesh(0.04, 0.046, 0.28, 8), Color(0.3, 0.18, 0.12), Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, 0.0, 0.6)
	MF.part(root, MF.sphere_mesh(0.05, 8, 4), Color(0.95, 0.72, 0.3), Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, 0.3)
	MF.part(root, MF.cyl_mesh(0.15, 0.15, 0.05, 8), Color(0.95, 0.72, 0.3), Vector3(0, 0.155, 0), Vector3.ZERO, Vector3.ONE, 0.3)
	var e := 0.2 + glow * 2.4
	MF.part(root, MF.box_mesh(Vector3(0.14, 0.78, 0.032)), blade, Vector3(0, 0.58, 0), Vector3.ZERO, Vector3.ONE, e, 0.3)
	MF.part(root, MF.cyl_mesh(0.0, 0.075, 0.2, 4), blade, Vector3(0, 1.07, 0), Vector3(0, deg_to_rad(45.0), 0), Vector3(1.0, 1.0, 0.26), e, 0.3)
	return root


func _make_claws(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Claws"
	MF.part(root, MF.cyl_mesh(0.085, 0.1, 0.14, 8), Color(0.22, 0.16, 0.3), Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, 0.0, 0.7)
	var e := 0.4 + glow * 2.2
	for i in 3:
		var x := (float(i) - 1.0) * 0.07
		MF.part(root, MF.cyl_mesh(0.0, 0.045, 0.46, 5), blade, Vector3(x, 0.28, -0.1), Vector3(deg_to_rad(-42.0), 0, (float(i) - 1.0) * -0.12), Vector3.ONE, e, 0.25)
	return root


func set_moving(moving: bool) -> void:
	_moving = moving


func blink(duration: float) -> void:
	_blink = duration


func play_attack() -> void:
	if _attack_tw != null and _attack_tw.is_valid():
		_attack_tw.kill()
	var style := ""
	if _weapon_root != null and is_instance_valid(_weapon_root):
		style = _weapon_root.name
	if style == "Claws":
		_attack_tw = create_tween()
		_attack_tw.set_parallel(true)
		_attack_tw.tween_property(_weapon_pivot, "rotation:z", 0.9, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_attack_tw.tween_property(_paw_l, "rotation:z", -0.95, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_attack_tw.chain().tween_property(_weapon_pivot, "rotation:z", -0.15, 0.16)
		_attack_tw.parallel().tween_property(_paw_l, "rotation:z", 0.0, 0.16)
		return
	_weapon_pivot.rotation = Vector3(-0.45, 0.0, -1.35)
	_attack_tw = create_tween()
	_attack_tw.tween_property(_weapon_pivot, "rotation", Vector3(-0.45, 0.0, 1.15), 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_attack_tw.tween_property(_weapon_pivot, "rotation", _rest, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func celebrate() -> void:
	if _kitsune_tw != null and _kitsune_tw.is_valid():
		_kitsune_tw.kill()
	_kitsune_tw = create_tween()
	_kitsune_tw.set_loops(3)
	_kitsune_tw.tween_property(_body_root, "scale", Vector3(1.08, 0.92, 1.08), 0.18).set_trans(Tween.TRANS_SINE)
	_kitsune_tw.tween_property(_body_root, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	if _blink > 0.0:
		_blink -= delta
		_body_root.visible = int(_blink * 16.0) % 2 == 0
	else:
		_body_root.visible = true
	if _body_root.visible == false:
		return
	_move_blend = move_toward(_move_blend, 1.0 if _moving else 0.0, delta * 6.0)
	var speed := lerpf(2.2, 11.0, _move_blend)
	var bob := absf(sin(_t * speed)) * lerpf(0.022, 0.075, _move_blend)
	_body_root.position.y = bob
	_body_root.rotation.x = lerpf(0.0, 0.1, _move_blend) + sin(_t * speed * 0.5) * 0.02
	if _kitsune_tw == null or not _kitsune_tw.is_running():
		if _body_root.scale != Vector3.ONE and _move_blend < 0.05:
			_body_root.scale = Vector3.ONE
	var dirs := [1.0, -1.0, -1.0, 1.0]
	for i in _legs.size():
		var target: float = sin(_t * speed) * 0.65 * float(dirs[i]) * _move_blend
		(_legs[i] as Node3D).rotation.x = lerpf((_legs[i] as Node3D).rotation.x, target, clampf(delta * 18.0, 0.0, 1.0))
	_tail.rotation.y = sin(_t * 2.6) * 0.45
	_tail.rotation.x = sin(_t * 1.9) * 0.1
	# Respiración sutil de la cabeza (las orejas y el hocico son hijos de Body, así que basta la escala)
	if _move_blend < 0.05:
		_body_root.scale = Vector3(1.0 + sin(_t * 2.2) * 0.012, 1.0 - sin(_t * 2.2) * 0.012, 1.0 + sin(_t * 2.2) * 0.012)
