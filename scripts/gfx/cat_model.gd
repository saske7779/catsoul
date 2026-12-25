class_name CatModel
extends Node3D
## Gato guerrero low-poly cuadrúpedo construido por código.
## Camina sobre 4 patas, mueve la cola y la cabeza, salta, nada y ataca con la espada
## que lleva en la boca (o con las garras en las patas delanteras).

const JUMP_SQUASH_TIME := 0.18

var _built: bool = false
var _t: float = 0.0
var _moving: bool = false
var _move_blend: float = 0.0
var _swimming: bool = false
var _airborne: bool = false
var _blink: float = 0.0
var _attack_timer: float = 0.0
var _jump_timer: float = 0.0
var _attack_tw: Tween = null
var _celebration_tw: Tween = null

var _body_root: Node3D
var _lunge: Node3D
var _neck: Node3D
var _head: Node3D
var _fur_parts: Array = []
var _belly_parts: Array = []
var _accent_parts: Array = []
var _eye_parts: Array = []
var _legs: Array = []
var _tail_segs: Array = []
var _front_left_lower: Node3D = null
var _front_right_lower: Node3D = null
var _weapon_pivot: Node3D
var _weapon_root: Node3D = null
var _claw_l: Node3D = null
var _claw_r: Node3D = null
var _weapon_style: String = "katana"
var _rest_rot := Vector3(-0.42, 0.22, -0.62)


func _init() -> void:
	_build()


# ================================================================ CONSTRUCCIÓN ====
func _build() -> void:
	if _built:
		return
	_built = true
	_body_root = Node3D.new()
	_body_root.name = "Body"
	add_child(_body_root)
	_lunge = Node3D.new()
	_lunge.name = "Lunge"
	_body_root.add_child(_lunge)

	# ---- Torso: pecho + cadera ----
	_part(_fur_parts, MF.sphere_mesh(0.37, 12, 6), Color.WHITE, Vector3(0, 0.66, -0.17), Vector3.ZERO, Vector3(0.98, 0.96, 1.28), 0.85)
	_part(_fur_parts, MF.sphere_mesh(0.345, 12, 6), Color.WHITE, Vector3(0, 0.675, 0.27), Vector3.ZERO, Vector3(0.98, 0.98, 1.12), 0.85)
	_part(_belly_parts, MF.sphere_mesh(0.27, 10, 5), Color.WHITE, Vector3(0, 0.54, 0.03), Vector3.ZERO, Vector3(0.82, 0.62, 1.7), 0.9)
	_part(_belly_parts, MF.sphere_mesh(0.24, 9, 4), Color.WHITE, Vector3(0, 0.68, -0.45), Vector3.ZERO, Vector3(0.95, 0.95, 0.6), 0.9)
	# Rayas del lomo
	for i in 4:
		var zz := -0.34 + float(i) * 0.2
		var yy := 0.995 - absf(zz + 0.05) * 0.05
		_part(_accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0, yy, zz), Vector3.ZERO, Vector3(1.55 - float(i) * 0.12, 0.2, 0.5), 0.85)

	# ---- Cuello y cabeza ----
	_neck = Node3D.new()
	_neck.name = "Neck"
	_neck.position = Vector3(0, 0.8, -0.42)
	_lunge.add_child(_neck)
	_part_to(_neck, _fur_parts, MF.sphere_mesh(0.25, 10, 5), Color.WHITE, Vector3(0, 0.04, -0.08), Vector3(0.3, 0, 0), Vector3(0.95, 1.0, 1.1), 0.85)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0, 0.22, -0.22)
	_neck.add_child(_head)
	_part_to(_head, _fur_parts, MF.sphere_mesh(0.32, 12, 6), Color.WHITE, Vector3.ZERO, Vector3.ZERO, Vector3(1.08, 0.95, 0.98), 0.85)
	# Mejillas esponjosas
	for sx in [-1.0, 1.0]:
		_part_to(_head, _fur_parts, MF.sphere_mesh(0.16, 8, 4), Color.WHITE, Vector3(0.235 * float(sx), -0.1, -0.05), Vector3.ZERO, Vector3(0.85, 0.72, 0.85), 0.85)
	# Orejas
	for sx in [-1.0, 1.0]:
		var fx := float(sx)
		_part_to(_head, _fur_parts, MF.cyl_mesh(0.0, 0.155, 0.32, 6), Color.WHITE, Vector3(0.205 * fx, 0.37, 0.02), Vector3(0, 0, -0.3 * fx), Vector3.ONE, 0.85)
		_part_to(_head, _accent_parts, MF.cyl_mesh(0.0, 0.08, 0.18, 6), Color.WHITE, Vector3(0.198 * fx, 0.345, -0.055), Vector3(0, 0, -0.3 * fx), Vector3.ONE, 0.85)
	# Hocico, nariz y barbilla
	for sx in [-1.0, 1.0]:
		_part_to(_head, _belly_parts, MF.sphere_mesh(0.105, 8, 4), Color.WHITE, Vector3(0.062 * float(sx), -0.075, -0.285), Vector3.ZERO, Vector3(1.0, 0.8, 0.74), 0.9)
	_part_to(_head, _belly_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0, -0.15, -0.235), Vector3.ZERO, Vector3(1.0, 0.6, 0.8), 0.9)
	MF.part(_head, MF.sphere_mesh(0.05, 6, 3), Color(0.98, 0.46, 0.56), Vector3(0, -0.02, -0.355), Vector3.ZERO, Vector3(1.25, 0.82, 0.8), 0.0).name = "Nose"
	# Ojos y pupilas
	for sx in [-1.0, 1.0]:
		var ex := 0.15 * float(sx)
		_part_to(_head, _eye_parts, MF.sphere_mesh(0.098, 8, 5), Color.WHITE, Vector3(ex, 0.06, -0.268), Vector3.ZERO, Vector3(0.88, 1.12, 0.5), 0.3)
		var pupil := MF.part(_head, MF.sphere_mesh(0.05, 6, 3), Color(0.07, 0.05, 0.12), Vector3(ex, 0.06, -0.312), Vector3.ZERO, Vector3(0.7, 1.25, 0.4), 0.0, true)
		pupil.name = "Pupil"
		MF.part(_head, MF.sphere_mesh(0.02, 6, 3), Color.WHITE, Vector3(ex - 0.02 * float(sx), 0.1, -0.335), Vector3.ZERO, Vector3.ONE, 0.0, true)
	# Bigotes
	for sx in [-1.0, 1.0]:
		var fx2 := float(sx)
		_part_to(_head, _belly_parts, MF.box_mesh(Vector3(0.26, 0.015, 0.015)), Color.WHITE, Vector3(0.32 * fx2, -0.04, -0.25), Vector3(0, 0.1 * fx2, 0.14 * fx2), Vector3.ONE, 0.9)
		_part_to(_head, _belly_parts, MF.box_mesh(Vector3(0.24, 0.015, 0.015)), Color.WHITE, Vector3(0.31 * fx2, -0.1, -0.25), Vector3(0, 0.1 * fx2, -0.08 * fx2), Vector3.ONE, 0.9)
	# Rayas de la frente
	_part_to(_head, _accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0, 0.285, 0.0), Vector3.ZERO, Vector3(0.42, 0.22, 1.1), 0.85)
	for sx in [-1.0, 1.0]:
		_part_to(_head, _accent_parts, MF.sphere_mesh(0.1, 8, 4), Color.WHITE, Vector3(0.14 * float(sx), 0.265, 0.0), Vector3(0, 0, -0.35 * float(sx)), Vector3(0.4, 0.2, 0.98), 0.85)

	# ---- Cuatro patas con articulación (hombro/cadera -> codo/rodilla -> pata) ----
	# Pares diagonales: FL+BR y FR+BL.
	var leg_defs := [
		{"x": -0.235, "z": -0.33, "front": true, "phase": 0.0},
		{"x": 0.235, "z": -0.33, "front": true, "phase": PI},
		{"x": -0.23, "z": 0.34, "front": false, "phase": PI},
		{"x": 0.23, "z": 0.34, "front": false, "phase": 0.0},
	]
	for d in leg_defs:
		var ld: Dictionary = d
		var lx := float(ld["x"])
		var lz := float(ld["z"])
		var upper := Node3D.new()
		upper.name = "LegUpper"
		upper.position = Vector3(lx, 0.62, lz)
		_lunge.add_child(upper)
		_part_to(upper, _fur_parts, MF.cyl_mesh(0.118, 0.095, 0.3, 8), Color.WHITE, Vector3(0, -0.14, 0), Vector3.ZERO, Vector3.ONE, 0.85)
		var lower := Node3D.new()
		lower.name = "LegLower"
		lower.position = Vector3(0, -0.27, 0)
		upper.add_child(lower)
		_part_to(lower, _fur_parts, MF.cyl_mesh(0.09, 0.1, 0.28, 8), Color.WHITE, Vector3(0, -0.13, 0), Vector3.ZERO, Vector3.ONE, 0.85)
		_part_to(lower, _belly_parts, MF.sphere_mesh(0.115, 8, 4), Color.WHITE, Vector3(0, -0.28, -0.035), Vector3.ZERO, Vector3(1.0, 0.62, 1.3), 0.9)
		_legs.append({"upper": upper, "lower": lower, "phase": float(ld["phase"]), "front": bool(ld["front"])})
		if bool(ld["front"]):
			if lx < 0.0:
				_front_left_lower = lower
			else:
				_front_right_lower = lower

	# ---- Cola en cadena ----
	var tail_root := Node3D.new()
	tail_root.name = "Tail"
	tail_root.position = Vector3(0, 0.84, 0.58)
	_lunge.add_child(tail_root)
	var parent_seg: Node3D = tail_root
	for i in 6:
		var fi := float(i)
		var seg := Node3D.new()
		seg.name = "TailSeg%d" % i
		seg.position = Vector3.ZERO if i == 0 else Vector3(0, 0, 0.135)
		seg.rotation.x = -0.62 if i == 0 else -0.2
		parent_seg.add_child(seg)
		var r := 0.105 - 0.008 * fi
		var arr: Array = _accent_parts if i >= 4 else _fur_parts
		_part_to(seg, arr, MF.sphere_mesh(r, 8, 4), Color.WHITE, Vector3(0, 0, 0.07), Vector3.ZERO, Vector3(1.0, 1.0, 1.3), 0.85)
		_tail_segs.append({"node": seg, "base_x": -0.62 if i == 0 else -0.2})
		parent_seg = seg

	# ---- Pivote del arma (en la boca) ----
	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector3(0.13, -0.115, -0.3)
	_weapon_pivot.rotation = _rest_rot
	_head.add_child(_weapon_pivot)


func _part(list_arr: Array, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3, scl: Vector3, rough: float, _unused: float = 0.0) -> MeshInstance3D:
	return _part_to(_lunge, list_arr, mesh, color, pos, rot, scl, rough)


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


# ================================================================== ASPECTO ====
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


## Construye el arma equipada: espada en la boca o garras en ambas patas delanteras.
func set_weapon(w: Dictionary) -> void:
	if _weapon_root != null and is_instance_valid(_weapon_root):
		_weapon_root.queue_free()
	_weapon_root = null
	if _claw_l != null and is_instance_valid(_claw_l):
		_claw_l.queue_free()
	if _claw_r != null and is_instance_valid(_claw_r):
		_claw_r.queue_free()
	_claw_l = null
	_claw_r = null
	_weapon_style = str(w.get("style", "katana"))
	var blade: Color = w.get("blade", Color(0.86, 0.9, 0.96))
	var glow: float = float(w.get("glow", 0.0))
	_weapon_pivot.rotation = _rest_rot
	_weapon_pivot.scale = Vector3.ONE
	if _weapon_style == "claws":
		if _front_right_lower != null:
			_claw_r = _make_claws(blade, glow)
			_front_right_lower.add_child(_claw_r)
			_claw_r.position = Vector3(0, -0.27, -0.06)
			_claw_r.rotation = Vector3(deg_to_rad(-96.0), 0.0, -0.08)
		if _front_left_lower != null:
			_claw_l = _make_claws(blade, glow)
			_front_left_lower.add_child(_claw_l)
			_claw_l.position = Vector3(0, -0.27, -0.06)
			_claw_l.rotation = Vector3(deg_to_rad(-96.0), 0.0, 0.08)
		# La empuñadura de la boca queda oculta tras la cabeza
		_weapon_pivot.scale = Vector3(0.001, 0.001, 0.001)
	elif _weapon_style == "short":
		_weapon_root = _make_short(blade, glow)
		_weapon_root.scale = Vector3.ONE * 0.82
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "tanto":
		_weapon_root = _make_tanto(blade, glow)
		_weapon_root.scale = Vector3.ONE * 0.86
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "shuriken":
		_weapon_root = _make_shuriken(blade, glow)
		_weapon_root.position = Vector3(0.0, 0.16, -0.02)
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "staff":
		_weapon_root = _make_staff(blade, glow)
		_weapon_root.scale = Vector3.ONE * 0.8
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "wand":
		_weapon_root = _make_wand(blade, glow)
		_weapon_root.scale = Vector3.ONE * 0.88
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "orb":
		_weapon_root = _make_orb(blade, glow)
		_weapon_root.position = Vector3(0.0, 0.18, -0.02)
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "axe":
		_weapon_root = _make_axe(blade, glow)
		_weapon_root.scale = Vector3.ONE * 0.84
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "greatsword":
		_weapon_root = _make_greatsword(blade, glow)
		_weapon_root.scale = Vector3.ONE * 0.8
		_weapon_pivot.add_child(_weapon_root)
	elif _weapon_style == "spear":
		_weapon_root = _make_spear(blade, glow)
		_weapon_root.scale = Vector3.ONE * 0.8
		_weapon_pivot.add_child(_weapon_root)
	else:
		var elite := glow > 0.4
		_weapon_root = _make_katana(blade, glow, elite)
		_weapon_root.scale = Vector3.ONE * 0.86
		_weapon_pivot.add_child(_weapon_root)


func _make_katana(blade: Color, glow: float, elite: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Katana"
	var dark := Color(0.14, 0.11, 0.2)
	var gold := Color(1.0, 0.76, 0.3)
	MF.part(root, MF.cyl_mesh(0.04, 0.046, 0.36, 8), dark, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.6)
	MF.part(root, MF.sphere_mesh(0.052, 8, 4), gold, Vector3(0, -0.19, 0), Vector3.ZERO, Vector3.ONE, 0.3)
	MF.part(root, MF.cyl_mesh(0.125, 0.125, 0.036, 10), gold, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	var e := 0.15 + glow * 2.6
	MF.part(root, MF.box_mesh(Vector3(0.075, 1.12, 0.024)), blade, Vector3(0, 0.79, 0), Vector3.ZERO, Vector3.ONE, e, false, 0.25)
	MF.part(root, MF.cyl_mesh(0.0, 0.045, 0.17, 4), blade, Vector3(0, 1.43, 0), Vector3(0, deg_to_rad(45.0), 0), Vector3(0.95, 1.0, 0.32), e, false, 0.25)
	if elite:
		MF.part(root, MF.box_mesh(Vector3(0.03, 1.05, 0.034)), blade, Vector3(0.03, 0.78, 0), Vector3.ZERO, Vector3.ONE, e + 1.4, false, 0.25)
		MF.part(root, MF.torus_mesh(0.1, 0.14, 12, 4), blade, Vector3(0, 0.2, 0), Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 1.5 + glow)
	return root


func _make_short(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "ShortSword"
	MF.part(root, MF.cyl_mesh(0.04, 0.046, 0.28, 8), Color(0.3, 0.18, 0.12), Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.6)
	MF.part(root, MF.sphere_mesh(0.05, 8, 4), Color(0.95, 0.72, 0.3), Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, 0.3)
	MF.part(root, MF.cyl_mesh(0.15, 0.15, 0.05, 8), Color(0.95, 0.72, 0.3), Vector3(0, 0.155, 0), Vector3.ZERO, Vector3.ONE, 0.3)
	var e := 0.2 + glow * 2.4
	MF.part(root, MF.box_mesh(Vector3(0.14, 0.78, 0.032)), blade, Vector3(0, 0.58, 0), Vector3.ZERO, Vector3.ONE, e, false, 0.3)
	MF.part(root, MF.cyl_mesh(0.0, 0.075, 0.2, 4), blade, Vector3(0, 1.07, 0), Vector3(0, deg_to_rad(45.0), 0), Vector3(1.0, 1.0, 0.26), e, false, 0.3)
	return root


func _make_claws(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Claws"
	MF.part(root, MF.cyl_mesh(0.085, 0.1, 0.14, 8), Color(0.22, 0.16, 0.3), Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.7)
	var e := 0.4 + glow * 2.2
	for i in 3:
		var x := (float(i) - 1.0) * 0.07
		MF.part(root, MF.cyl_mesh(0.0, 0.045, 0.46, 5), blade, Vector3(x, 0.28, -0.1), Vector3(deg_to_rad(-42.0), 0, (float(i) - 1.0) * -0.12), Vector3.ONE, e, false, 0.25)
	return root


## Daga ninja (tanto): hoja corta y oscura con filo brillante y empuñadura envuelta.
func _make_tanto(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Tanto"
	var wrap := Color(0.12, 0.1, 0.18)
	MF.part(root, MF.cyl_mesh(0.036, 0.042, 0.26, 8), wrap, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.7)
	MF.part(root, MF.cyl_mesh(0.046, 0.05, 0.03, 8), Color(0.86, 0.3, 0.5), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, 0.2)
	MF.part(root, MF.cyl_mesh(0.1, 0.1, 0.03, 10), Color(0.2, 0.18, 0.28), Vector3(0, 0.145, 0), Vector3.ZERO, Vector3.ONE, 0.0)
	var e := 0.25 + glow * 2.8
	MF.part(root, MF.box_mesh(Vector3(0.062, 0.62, 0.024)), blade, Vector3(0.012, 0.47, 0), Vector3(0, 0, -0.05), Vector3.ONE, e, false, 0.25)
	MF.part(root, MF.cyl_mesh(0.0, 0.05, 0.2, 4), blade, Vector3(0.02, 0.88, 0), Vector3(0, deg_to_rad(45.0), 0), Vector3(0.7, 1.1, 0.3), e, false, 0.25)
	MF.part(root, MF.box_mesh(Vector3(0.016, 0.56, 0.03)), blade.lightened(0.4), Vector3(0.04, 0.46, 0), Vector3(0, 0, -0.05), Vector3.ONE, e + 0.8, true)
	return root


## Shuriken de cuatro puntas que brilla en la boca.
func _make_shuriken(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Shuriken"
	var e := 0.5 + glow * 2.6
	MF.part(root, MF.sphere_mesh(0.105, 10, 5), Color(0.2, 0.2, 0.3), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.45), 0.0)
	MF.part(root, MF.torus_mesh(0.12, 0.17, 16, 4), blade.lightened(0.3), Vector3.ZERO, Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 1.6 + glow * 1.5, true)
	for i in 4:
		var ang := float(i) * PI * 0.5 + 0.0
		var px := sin(ang) * 0.27
		var py := cos(ang) * 0.27
		MF.part(root, MF.prism_mesh(Vector3(0.17, 0.4, 0.035)), blade, Vector3(px, py, 0.0), Vector3(0, 0, -ang), Vector3.ONE, e, false, 0.25)
		MF.part(root, MF.box_mesh(Vector3(0.03, 0.3, 0.04)), blade.lightened(0.45), Vector3(px * 0.9, py * 0.9, 0.0), Vector3(0, 0, -ang), Vector3.ONE, e + 0.9, true)
	return root


## Bastón arcano con orbe de cristal en la punta.
func _make_staff(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Staff"
	var wood := Color(0.42, 0.28, 0.2)
	var gold := Color(1.0, 0.8, 0.42)
	MF.part(root, MF.cyl_mesh(0.036, 0.048, 1.55, 8), wood, Vector3(0, 0.55, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.7)
	MF.part(root, MF.sphere_mesh(0.055, 8, 4), gold, Vector3(0, -0.24, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	MF.part(root, MF.cyl_mesh(0.06, 0.075, 0.12, 8), gold, Vector3(0, 1.32, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	for sx in [-1.0, 1.0]:
		MF.part(root, MF.cyl_mesh(0.0, 0.05, 0.42, 5), gold, Vector3(0.13 * float(sx), 1.58, 0), Vector3(0, 0, -0.55 * float(sx)), Vector3.ONE, 0.35)
	var e := 1.2 + glow * 2.6
	var orb := MF.part(root, MF.sphere_mesh(0.18, 12, 6), blade, Vector3(0, 1.72, 0), Vector3.ZERO, Vector3(1.0, 1.12, 1.0), e, false, 0.2)
	orb.name = "StaffOrb"
	MF.part(root, MF.torus_mesh(0.2, 0.27, 18, 4), blade.lightened(0.35), Vector3(0, 1.72, 0), Vector3(deg_to_rad(72.0), 0, deg_to_rad(20.0)), Vector3.ONE, 1.4 + glow * 1.4, true)
	return root


## Varita estelar: ligera, con una estrella brillante en la punta.
func _make_wand(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Wand"
	MF.part(root, MF.cyl_mesh(0.03, 0.04, 0.95, 8), Color(0.3, 0.24, 0.46), Vector3(0, 0.32, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.5)
	MF.part(root, MF.cyl_mesh(0.05, 0.055, 0.09, 8), Color(1.0, 0.82, 0.44), Vector3(0, -0.14, 0), Vector3.ZERO, Vector3.ONE, 0.4)
	var e := 1.0 + glow * 2.6
	MF.part(root, MF.sphere_mesh(0.11, 10, 5), Color(1.0, 0.94, 0.72), Vector3(0, 0.88, 0), Vector3.ZERO, Vector3.ONE, e + 0.6, false, 0.2)
	for i in 5:
		var ang := float(i) * TAU / 5.0
		MF.part(root, MF.prism_mesh(Vector3(0.13, 0.26, 0.05)), blade, Vector3(sin(ang) * 0.18, 0.88 + cos(ang) * 0.18, 0), Vector3(0, 0, -ang), Vector3.ONE, e, false, 0.25)
	return root


## Orbe lunar flotante con anillos giratorios.
func _make_orb(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Orb"
	var e := 1.4 + glow * 2.4
	MF.part(root, MF.sphere_mesh(0.2, 12, 6), blade, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, e, false, 0.2)
	MF.part(root, MF.sphere_mesh(0.1, 8, 4), Color(1.0, 0.98, 0.9), Vector3(-0.05, 0.06, 0.0), Vector3.ZERO, Vector3.ONE, e + 1.0, true)
	MF.part(root, MF.torus_mesh(0.28, 0.34, 20, 4), blade.lightened(0.25), Vector3.ZERO, Vector3(deg_to_rad(74.0), 0, 0.0), Vector3.ONE, 1.6 + glow * 1.5, true)
	MF.part(root, MF.torus_mesh(0.28, 0.34, 20, 4), Color(0.82, 0.62, 1.0), Vector3.ZERO, Vector3(deg_to_rad(74.0), 0, deg_to_rad(70.0)), Vector3.ONE, 1.6 + glow * 1.5, true)
	return root


## Hacha de bárbaro de doble filo.
func _make_axe(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Axe"
	var wood := Color(0.34, 0.24, 0.2)
	var iron := Color(0.26, 0.24, 0.32)
	var e := 0.35 + glow * 2.4
	MF.part(root, MF.cyl_mesh(0.042, 0.052, 1.25, 8), wood, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.7)
	MF.part(root, MF.sphere_mesh(0.06, 8, 4), iron, Vector3(0, -0.33, 0), Vector3.ZERO, Vector3.ONE, 0.0)
	MF.part(root, MF.box_mesh(Vector3(0.16, 0.3, 0.12)), iron, Vector3(0, 0.86, 0), Vector3.ZERO, Vector3.ONE, 0.0)
	for sx in [-1.0, 1.0]:
		var fx := float(sx)
		MF.part(root, MF.box_mesh(Vector3(0.34, 0.46, 0.06)), blade, Vector3(0.24 * fx, 0.86, 0), Vector3.ZERO, Vector3.ONE, e, false, 0.3)
		MF.part(root, MF.prism_mesh(Vector3(0.3, 0.3, 0.06)), blade.lightened(0.3), Vector3(0.48 * fx, 0.86, 0), Vector3(0, 0, -PI * 0.5 * fx), Vector3.ONE, e + 0.5, false, 0.3)
		MF.part(root, MF.box_mesh(Vector3(0.05, 0.34, 0.07)), Color(0.96, 0.96, 1.0), Vector3(0.42 * fx, 0.86, 0), Vector3.ZERO, Vector3.ONE, e + 0.9, true)
	return root


## Mandoble: hoja ancha y larga con gran guarda.
func _make_greatsword(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Greatsword"
	var dark := Color(0.16, 0.14, 0.24)
	var gold := Color(1.0, 0.8, 0.42)
	var e := 0.3 + glow * 2.4
	MF.part(root, MF.cyl_mesh(0.048, 0.055, 0.5, 8), dark, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.6)
	MF.part(root, MF.sphere_mesh(0.07, 8, 4), gold, Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	MF.part(root, MF.box_mesh(Vector3(0.5, 0.09, 0.11)), gold, Vector3(0, 0.32, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	MF.part(root, MF.box_mesh(Vector3(0.22, 1.42, 0.04)), blade, Vector3(0, 1.08, 0), Vector3.ZERO, Vector3.ONE, e, false, 0.28)
	MF.part(root, MF.prism_mesh(Vector3(0.22, 0.34, 0.04)), blade, Vector3(0, 1.95, 0), Vector3.ZERO, Vector3.ONE, e, false, 0.28)
	MF.part(root, MF.box_mesh(Vector3(0.05, 1.36, 0.05)), blade.lightened(0.45), Vector3(0, 1.08, 0), Vector3.ZERO, Vector3.ONE, e + 0.8, true)
	return root


## Lanza real: asta larga con punta dorada.
func _make_spear(blade: Color, glow: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Spear"
	var wood := Color(0.48, 0.32, 0.22)
	var gold := Color(1.0, 0.8, 0.42)
	var e := 0.35 + glow * 2.4
	MF.part(root, MF.cyl_mesh(0.036, 0.044, 2.2, 8), wood, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.65)
	MF.part(root, MF.sphere_mesh(0.055, 8, 4), gold, Vector3(0, -0.42, 0), Vector3.ZERO, Vector3.ONE, 0.35)
	MF.part(root, MF.cyl_mesh(0.075, 0.05, 0.16, 8), gold, Vector3(0, 1.82, 0), Vector3.ZERO, Vector3.ONE, 0.4)
	MF.part(root, MF.prism_mesh(Vector3(0.2, 0.62, 0.055)), blade, Vector3(0, 2.2, 0), Vector3.ZERO, Vector3.ONE, e, false, 0.25)
	MF.part(root, MF.prism_mesh(Vector3(0.08, 0.44, 0.065)), blade.lightened(0.5), Vector3(0, 2.18, 0), Vector3.ZERO, Vector3.ONE, e + 1.0, true)
	MF.part(root, MF.box_mesh(Vector3(0.34, 0.07, 0.07)), Color(0.86, 0.3, 0.36), Vector3(0, 1.72, 0), Vector3.ZERO, Vector3.ONE, 0.2)
	return root


# ================================================================= ANIMACIÓN ====
func set_moving(moving: bool) -> void:
	_moving = moving


func set_swimming(swimming: bool) -> void:
	_swimming = swimming


func set_airborne(airborne: bool) -> void:
	_airborne = airborne


func blink(duration: float) -> void:
	_blink = duration


## Pequeño estirón al saltar (se llama justo al despegar).
func play_jump() -> void:
	_jump_timer = JUMP_SQUASH_TIME


## Ataque con espada (en la boca) o con las dos garras delanteras.
func play_attack() -> void:
	if _attack_tw != null and _attack_tw.is_valid():
		_attack_tw.kill()
	if _weapon_style == "claws":
		_attack_timer = 0.34
		var fl_upper: Node3D = _legs[0]["upper"]
		var fr_upper: Node3D = _legs[1]["upper"]
		var fl_lower: Node3D = _legs[0]["lower"]
		var fr_lower: Node3D = _legs[1]["lower"]
		_attack_tw = create_tween()
		# Zarpazo derecho
		_attack_tw.tween_property(fr_upper, "rotation:x", 0.85, 0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_attack_tw.parallel().tween_property(_lunge, "rotation:y", -0.3, 0.06)
		_attack_tw.parallel().tween_property(_neck, "rotation:y", -0.25, 0.06)
		_attack_tw.chain().tween_property(fr_upper, "rotation:x", -1.0, 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_attack_tw.parallel().tween_property(fr_lower, "rotation:x", 0.3, 0.09)
		_attack_tw.parallel().tween_property(_lunge, "rotation:y", -0.45, 0.09)
		_attack_tw.parallel().tween_property(_lunge, "position:z", -0.26, 0.09)
		_attack_tw.parallel().tween_property(_neck, "rotation:y", 0.35, 0.09)
		# Zarpazo izquierdo
		_attack_tw.chain().tween_property(fl_upper, "rotation:x", 0.85, 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_attack_tw.parallel().tween_property(fr_upper, "rotation:x", 0.0, 0.07)
		_attack_tw.parallel().tween_property(fr_lower, "rotation:x", 0.0, 0.07)
		_attack_tw.chain().tween_property(fl_upper, "rotation:x", -1.0, 0.09).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_attack_tw.parallel().tween_property(fl_lower, "rotation:x", 0.3, 0.09)
		_attack_tw.parallel().tween_property(_lunge, "rotation:y", 0.4, 0.09)
		_attack_tw.parallel().tween_property(_lunge, "position:z", -0.32, 0.09)
		_attack_tw.parallel().tween_property(_neck, "rotation:y", -0.3, 0.09)
		# Recuperación
		_attack_tw.chain().tween_property(_lunge, "rotation:y", 0.0, 0.15)
		_attack_tw.parallel().tween_property(_lunge, "position:z", 0.0, 0.15)
		_attack_tw.parallel().tween_property(_neck, "rotation:y", 0.0, 0.15)
		_attack_tw.parallel().tween_property(fl_upper, "rotation:x", 0.0, 0.15)
		_attack_tw.parallel().tween_property(fr_upper, "rotation:x", 0.0, 0.15)
		_attack_tw.parallel().tween_property(fl_lower, "rotation:x", 0.0, 0.15)
		_attack_tw.parallel().tween_property(fr_lower, "rotation:x", 0.0, 0.15)
		return
	# ---- Espada en la boca: anticipación -> tajo diagonal -> recuperación ----
	_attack_timer = 0.5
	_weapon_pivot.rotation = _rest_rot
	_neck.rotation = Vector3.ZERO
	_head.rotation = Vector3.ZERO
	_lunge.position = Vector3.ZERO
	_lunge.rotation = Vector3.ZERO
	_attack_tw = create_tween()
	# 1) Anticipación: se agacha, gira la cabeza a la derecha y alza la hoja
	_attack_tw.set_parallel(true)
	_attack_tw.tween_property(_neck, "rotation", Vector3(0.4, 0.55, 0.0), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_attack_tw.tween_property(_weapon_pivot, "rotation", Vector3(0.5, 0.35, -1.3), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_attack_tw.tween_property(_lunge, "position", Vector3(0.0, -0.07, 0.13), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_attack_tw.tween_property(_lunge, "rotation", Vector3(0.06, -0.32, -0.12), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 2) Tajo: se lanza hacia delante y la hoja cruza en diagonal
	_attack_tw.chain().set_parallel(true)
	_attack_tw.tween_property(_neck, "rotation", Vector3(-0.28, -0.72, 0.1), 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_attack_tw.tween_property(_weapon_pivot, "rotation", Vector3(-0.95, -0.5, 1.3), 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_attack_tw.tween_property(_lunge, "position", Vector3(0.0, 0.07, -0.4), 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_attack_tw.tween_property(_lunge, "rotation", Vector3(0.12, 0.34, 0.2), 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 3) Pausa breve y vuelta a la pose de reposo
	_attack_tw.chain().tween_interval(0.07)
	_attack_tw.chain().set_parallel(true)
	_attack_tw.tween_property(_neck, "rotation", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_attack_tw.tween_property(_weapon_pivot, "rotation", _rest_rot, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_attack_tw.tween_property(_lunge, "position", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_attack_tw.tween_property(_lunge, "rotation", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Saltito de alegría (victoria, subir de nivel).
func celebrate() -> void:
	if _celebration_tw != null and _celebration_tw.is_valid():
		_celebration_tw.kill()
	_celebration_tw = create_tween()
	_celebration_tw.set_loops(3)
	_celebration_tw.tween_property(_lunge, "position:y", 0.42, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_celebration_tw.tween_property(_lunge, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_celebration_tw.tween_callback(_reset_lunge_y)


func _reset_lunge_y() -> void:
	if _attack_timer <= 0.0 and _lunge != null:
		_lunge.position.y = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _blink > 0.0:
		_blink -= delta
		_body_root.visible = int(_blink * 16.0) % 2 == 0
	else:
		_body_root.visible = true
	if not _body_root.visible:
		return
	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
	if _jump_timer > 0.0:
		_jump_timer = maxf(0.0, _jump_timer - delta)

	var want_move := 1.0 if (_moving or _swimming) else 0.0
	_move_blend = move_toward(_move_blend, want_move, delta * 6.0)
	var speed := lerpf(2.2, 10.5, _move_blend) * (1.3 if _swimming else 1.0)

	# ---- Cuerpo: respiración, balanceo y estirón al saltar ----
	var bob := absf(sin(_t * speed)) * lerpf(0.014, 0.062, _move_blend)
	if _swimming:
		bob = sin(_t * 4.6) * 0.045 + 0.03
	if _attack_timer <= 0.0 and not (_celebration_tw != null and _celebration_tw.is_running()):
		_body_root.position.y = bob
		_body_root.rotation.x = lerpf(0.0, 0.035, _move_blend) + sin(_t * speed * 0.5) * 0.014
		_body_root.rotation.z = sin(_t * speed) * 0.04 * _move_blend
	var squash := 1.0
	if _jump_timer > 0.0:
		var k := _jump_timer / JUMP_SQUASH_TIME
		squash = 1.0 + 0.12 * sin(k * PI)
	elif _airborne:
		squash = 1.04
	_body_root.scale = _body_root.scale.lerp(Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash)), clampf(delta * 18.0, 0.0, 1.0))

	# ---- Cabeza: asentimiento al caminar (el cuello lo controla el ataque) ----
	if _attack_timer <= 0.0:
		_head.rotation.x = sin(_t * 2.1) * 0.045 + sin(_t * speed) * 0.035 * _move_blend
		_head.rotation.z = sin(_t * 1.3) * 0.03

	# ---- Patas: trote diagonal, salto, nado o reposo ----
	if _attack_timer <= 0.0:
		for leg in _legs:
			var ld: Dictionary = leg
			var upper: Node3D = ld["upper"]
			var lower: Node3D = ld["lower"]
			var phase := float(ld["phase"])
			var front := bool(ld["front"])
			var target_u := 0.0
			var target_l := 0.0
			if _swimming:
				target_u = sin(_t * 9.5 + phase) * 0.8
				target_l = 0.25 + sin(_t * 9.5 + phase + 1.1) * 0.35
			elif _airborne:
				target_u = 0.7 if front else -0.72
				target_l = -0.55 if front else -0.15
			elif _move_blend > 0.01:
				var amp := lerpf(0.16, 0.62, _move_blend)
				var sw := sin(_t * speed + phase)
				target_u = sw * amp * (1.0 if front else 0.9)
				target_l = maxf(0.0, -sin(_t * speed + phase + 0.55)) * 0.9 * _move_blend
			upper.rotation.x = lerpf(upper.rotation.x, target_u, clampf(delta * 17.0, 0.0, 1.0))
			lower.rotation.x = lerpf(lower.rotation.x, target_l, clampf(delta * 17.0, 0.0, 1.0))

	# ---- Cola: vaivén con onda ----
	for i in _tail_segs.size():
		var td: Dictionary = _tail_segs[i]
		var seg: Node3D = td["node"]
		var base_x := float(td["base_x"])
		var fi := float(i)
		seg.rotation.x = base_x + sin(_t * 1.7 - fi * 0.45) * 0.07
		seg.rotation.y = sin(_t * (2.6 + _move_blend * 1.6) - fi * 0.55) * (0.1 + 0.1 * fi) * (1.0 + _move_blend * 0.35)
