class_name PetModel
extends Node3D
## Mascota low-poly construida por código: gatito, zorro, lechuza, dragón o espíritu.
## Mira hacia -Z (igual que el gato del jugador) y su base está en y = 0.

var kind: String = "kitten"
var _t: float = 0.0
var _moving: bool = false
var _body: Node3D = null
var _tail: Node3D = null
var _ring: Node3D = null
var _wings: Array = []
var _float: bool = false
var _base_y: float = 0.0
var _wag_speed: float = 3.2


func setup(pet: Dictionary) -> void:
	kind = str(pet.get("kind", "kitten"))
	var col: Color = pet.get("color", Color(1.0, 0.93, 0.86))
	var acc: Color = pet.get("accent", Color(1.0, 0.68, 0.78))
	_body = Node3D.new()
	_body.name = "PetBody"
	add_child(_body)
	match kind:
		"fox":
			_build_fox(col, acc)
		"owl":
			_build_owl(col, acc)
		"dragon":
			_build_dragon(col, acc)
		"spirit":
			_build_spirit(col, acc)
		_:
			_build_kitten(col, acc)
	_body.position.y = _base_y


func set_moving(moving: bool) -> void:
	_moving = moving


func _p(parent: Node, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0, unshaded: bool = false, roughness: float = 0.8) -> MeshInstance3D:
	return MF.part(parent, mesh, color, pos, rot, scl, emission, unshaded, roughness)


func _legs(b: Node3D, color: Color, x: float, zf: float, zb: float, y: float, h: float, r: float = 0.05) -> void:
	for sx in [-1.0, 1.0]:
		_p(b, MF.cyl_mesh(r * 0.85, r, h, 7), color, Vector3(x * float(sx), y, zf))
		_p(b, MF.cyl_mesh(r * 0.85, r, h, 7), color, Vector3(x * float(sx), y, zb))


func _eyes(b: Node3D, y: float, z: float, x: float, r: float, color: Color, emission: float = 0.25) -> void:
	for sx in [-1.0, 1.0]:
		_p(b, MF.sphere_mesh(r, 8, 4), color, Vector3(x * float(sx), y, z), Vector3.ZERO, Vector3(0.9, 1.15, 0.55), emission, false, 0.3)
		_p(b, MF.sphere_mesh(r * 0.32, 6, 3), Color.WHITE, Vector3((x + 0.018) * float(sx), y + r * 0.3, z - r * 0.36), Vector3.ZERO, Vector3.ONE, 0.8, true)


func _ears(b: Node3D, color: Color, inner: Color, y: float, z: float, x: float, h: float, r: float) -> void:
	for sx in [-1.0, 1.0]:
		var s := float(sx)
		_p(b, MF.cyl_mesh(0.0, r, h, 4), color, Vector3(x * s, y, z), Vector3(0, deg_to_rad(45.0), -0.24 * s))
		_p(b, MF.cyl_mesh(0.0, r * 0.55, h * 0.72, 4), inner, Vector3(x * s, y - 0.012, z - 0.025), Vector3(0, deg_to_rad(45.0), -0.24 * s), Vector3.ONE, 0.0, false, 0.9)


# ------------------------------------------------------------------ GATITO ----
func _build_kitten(col: Color, acc: Color) -> void:
	var b := _body
	var pale := col.lightened(0.35)
	var dark := Color(0.1, 0.08, 0.14)
	_legs(b, pale, 0.095, -0.17, 0.16, 0.1, 0.2)
	_p(b, MF.sphere_mesh(0.22, 10, 5), col, Vector3(0, 0.35, 0.02), Vector3.ZERO, Vector3(0.95, 0.9, 1.45))
	_p(b, MF.sphere_mesh(0.17, 9, 4), pale, Vector3(0, 0.32, -0.19), Vector3.ZERO, Vector3(0.8, 0.8, 0.6))
	# Cabeza
	_p(b, MF.sphere_mesh(0.185, 10, 5), col, Vector3(0, 0.53, -0.27), Vector3.ZERO, Vector3(1.12, 0.98, 1.0))
	_ears(b, col, acc, 0.7, -0.25, 0.1, 0.17, 0.085)
	_p(b, MF.sphere_mesh(0.085, 8, 4), pale, Vector3(0, 0.49, -0.42), Vector3.ZERO, Vector3(1.15, 0.72, 0.66))
	_p(b, MF.sphere_mesh(0.032, 6, 3), Color(1.0, 0.5, 0.62), Vector3(0, 0.505, -0.485), Vector3.ZERO, Vector3(1.15, 0.8, 0.7))
	_eyes(b, 0.565, -0.42, 0.075, 0.05, dark, 0.3)
	# Collar con cascabel
	_p(b, MF.torus_mesh(0.115, 0.165, 16, 5), acc, Vector3(0, 0, 0) + Vector3(0, 0.43, -0.22), Vector3(deg_to_rad(68.0), 0, 0), Vector3.ONE, 0.15)
	_p(b, MF.sphere_mesh(0.04, 8, 4), Color(1.0, 0.84, 0.42), Vector3(0, 0.36, -0.35), Vector3.ZERO, Vector3.ONE, 1.4)
	# Cola
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.4, 0.28)
	b.add_child(_tail)
	_p(_tail, MF.sphere_mesh(0.06, 7, 3), col, Vector3(0, 0.02, 0.08))
	_p(_tail, MF.sphere_mesh(0.055, 7, 3), col, Vector3(0, 0.16, 0.17))
	_p(_tail, MF.sphere_mesh(0.05, 7, 3), pale, Vector3(0, 0.3, 0.2), Vector3.ZERO, Vector3.ONE, 0.0)


# -------------------------------------------------------------------- ZORRO ----
func _build_fox(col: Color, acc: Color) -> void:
	var b := _body
	var dark := col.darkened(0.62)
	var dark_eye := Color(0.12, 0.08, 0.1)
	_legs(b, dark, 0.095, -0.16, 0.15, 0.12, 0.24, 0.048)
	_p(b, MF.sphere_mesh(0.21, 10, 5), col, Vector3(0, 0.37, 0.0), Vector3.ZERO, Vector3(0.96, 0.9, 1.55))
	_p(b, MF.sphere_mesh(0.15, 9, 4), acc, Vector3(0, 0.31, -0.2), Vector3.ZERO, Vector3(0.72, 0.8, 0.6))
	# Cabeza y hocico
	_p(b, MF.sphere_mesh(0.18, 10, 5), col, Vector3(0, 0.57, -0.29), Vector3.ZERO, Vector3(1.1, 1.0, 1.0))
	_p(b, MF.sphere_mesh(0.09, 8, 4), acc, Vector3(0, 0.53, -0.46), Vector3.ZERO, Vector3(0.72, 0.62, 1.25))
	_p(b, MF.sphere_mesh(0.035, 6, 3), dark_eye, Vector3(0, 0.545, -0.58), Vector3.ZERO, Vector3(1.1, 0.85, 0.8))
	for sx in [-1.0, 1.0]:
		var s := float(sx)
		_p(b, MF.cyl_mesh(0.0, 0.085, 0.27, 4), col, Vector3(0.1 * s, 0.81, -0.27), Vector3(0, deg_to_rad(45.0), -0.2 * s))
		_p(b, MF.cyl_mesh(0.0, 0.05, 0.16, 4), dark, Vector3(0.118 * s, 0.9, -0.265), Vector3(0, deg_to_rad(45.0), -0.2 * s))
		_p(b, MF.cyl_mesh(0.0, 0.055, 0.17, 4), acc, Vector3(0.1 * s, 0.8, -0.3), Vector3(0, deg_to_rad(45.0), -0.2 * s))
	_eyes(b, 0.62, -0.435, 0.073, 0.046, dark_eye, 0.2)
	# Cola enorme con punta blanca
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.4, 0.24)
	b.add_child(_tail)
	_p(_tail, MF.sphere_mesh(0.13, 8, 4), col, Vector3(0, -0.02, 0.14), Vector3.ZERO, Vector3(0.9, 0.9, 1.0))
	_p(_tail, MF.sphere_mesh(0.17, 9, 4), col, Vector3(0.02, 0.1, 0.32), Vector3(0, 0, 0.15), Vector3(0.95, 0.95, 1.05))
	_p(_tail, MF.sphere_mesh(0.14, 8, 4), col, Vector3(0.04, 0.23, 0.48), Vector3.ZERO, Vector3(0.95, 0.95, 1.0))
	_p(_tail, MF.sphere_mesh(0.1, 8, 4), acc, Vector3(0.05, 0.31, 0.58), Vector3.ZERO, Vector3(0.9, 0.9, 0.95))
	_wag_speed = 4.2


# ------------------------------------------------------------------ LECHUZA ----
func _build_owl(col: Color, acc: Color) -> void:
	var b := _body
	var feather := col.darkened(0.25)
	var face := col.lightened(0.55)
	var dark := Color(0.1, 0.08, 0.16)
	_float = true
	_base_y = 0.42
	# Cuerpo redondeado
	_p(b, MF.sphere_mesh(0.22, 10, 5), col, Vector3(0, 0.4, 0.0), Vector3.ZERO, Vector3(0.95, 1.14, 0.9))
	_p(b, MF.sphere_mesh(0.165, 9, 4), acc, Vector3(0, 0.36, -0.12), Vector3.ZERO, Vector3(0.78, 0.92, 0.55), 0.2)
	# Disco facial y ojos grandes
	_p(b, MF.sphere_mesh(0.1, 9, 4), face, Vector3(-0.085, 0.6, -0.185), Vector3.ZERO, Vector3(1.0, 1.06, 0.5))
	_p(b, MF.sphere_mesh(0.1, 9, 4), face, Vector3(0.085, 0.6, -0.185), Vector3.ZERO, Vector3(1.0, 1.06, 0.5))
	for sx in [-1.0, 1.0]:
		var s := float(sx)
		_p(b, MF.sphere_mesh(0.058, 8, 4), dark, Vector3(0.085 * s, 0.6, -0.238), Vector3.ZERO, Vector3(1.0, 1.0, 0.5), 0.2)
		_p(b, MF.sphere_mesh(0.022, 6, 3), Color.WHITE, Vector3(0.1 * s, 0.615, -0.268), Vector3.ZERO, Vector3.ONE, 1.2, true)
		# Mechones de oreja
		_p(b, MF.cyl_mesh(0.0, 0.06, 0.18, 4), feather, Vector3(0.125 * s, 0.79, -0.07), Vector3(0, 0, -0.35 * s))
		# Patitas
		_p(b, MF.box_mesh(Vector3(0.08, 0.05, 0.12)), Color(1.0, 0.72, 0.36), Vector3(0.085 * s, 0.21, -0.07))
		_p(b, MF.box_mesh(Vector3(0.02, 0.03, 0.1)), Color(1.0, 0.72, 0.36), Vector3((0.085 + 0.045) * s, 0.205, -0.08))
	_p(b, MF.sphere_mesh(0.05, 7, 4), Color(1.0, 0.78, 0.36), Vector3(0, 0.535, -0.255), Vector3.ZERO, Vector3(0.72, 1.0, 0.8), 0.3)
	# Alas plegadas (aletean al volar)
	for sx in [-1.0, 1.0]:
		var s := float(sx)
		var wing := Node3D.new()
		wing.position = Vector3(0.2 * s, 0.47, 0.0)
		b.add_child(wing)
		_p(wing, MF.sphere_mesh(0.12, 8, 4), feather, Vector3(0.05 * s, -0.06, 0.02), Vector3.ZERO, Vector3(0.55, 1.35, 0.85))
		_p(wing, MF.sphere_mesh(0.075, 7, 3), col, Vector3(0.06 * s, -0.17, 0.03), Vector3.ZERO, Vector3(0.6, 1.0, 0.7))
		_wings.append({"node": wing, "side": s})
	# Cola de plumas
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.3, 0.18)
	b.add_child(_tail)
	for i in 3:
		_p(_tail, MF.box_mesh(Vector3(0.08, 0.035, 0.24)), feather if i != 1 else col, Vector3((float(i) - 1.0) * 0.07, -0.05, 0.1), Vector3(0.35, (float(i) - 1.0) * 0.25, 0))
	_wag_speed = 2.6


# ------------------------------------------------------------------- DRAGÓN ----
func _build_dragon(col: Color, acc: Color) -> void:
	var b := _body
	var dark := col.darkened(0.28)
	var belly := acc.darkened(0.08)
	var dark_eye := Color(0.1, 0.08, 0.12)
	_legs(b, dark, 0.125, -0.17, 0.16, 0.11, 0.22, 0.058)
	_p(b, MF.sphere_mesh(0.24, 10, 5), col, Vector3(0, 0.39, 0.02), Vector3.ZERO, Vector3(0.95, 0.92, 1.35))
	_p(b, MF.sphere_mesh(0.19, 9, 4), belly, Vector3(0, 0.33, -0.05), Vector3.ZERO, Vector3(0.76, 0.82, 1.1))
	# Cabeza y hocico
	_p(b, MF.sphere_mesh(0.19, 10, 5), col, Vector3(0, 0.57, -0.3), Vector3.ZERO, Vector3(1.06, 0.95, 1.05))
	_p(b, MF.sphere_mesh(0.12, 8, 4), col, Vector3(0, 0.52, -0.47), Vector3.ZERO, Vector3(1.05, 0.7, 1.18))
	_p(b, MF.sphere_mesh(0.03, 6, 3), dark_eye, Vector3(-0.045, 0.56, -0.6), Vector3.ZERO, Vector3(1.0, 0.8, 0.8))
	_p(b, MF.sphere_mesh(0.03, 6, 3), dark_eye, Vector3(0.045, 0.56, -0.6), Vector3.ZERO, Vector3(1.0, 0.8, 0.8))
	_eyes(b, 0.62, -0.43, 0.088, 0.046, acc.lightened(0.2), 0.9)
	# Cuernos
	for sx in [-1.0, 1.0]:
		var s := float(sx)
		_p(b, MF.cyl_mesh(0.0, 0.055, 0.22, 5), acc, Vector3(0.09 * s, 0.75, -0.24), Vector3(-0.45, 0, -0.26 * s), Vector3.ONE, 0.25)
		_p(b, MF.sphere_mesh(0.05, 6, 3), dark, Vector3(0.155 * s, 0.56, -0.36), Vector3.ZERO, Vector3(0.8, 0.8, 0.8))
	# Cresta de espinas en la espalda
	for i in 3:
		_p(b, MF.prism_mesh(Vector3(0.07, 0.13, 0.07)), acc, Vector3(0, 0.63 - 0.012 * float(i), -0.1 + 0.13 * float(i)), Vector3.ZERO, Vector3.ONE, 0.35)
	# Alas
	for sx in [-1.0, 1.0]:
		var s := float(sx)
		var wing := Node3D.new()
		wing.position = Vector3(0.15 * s, 0.52, 0.04)
		b.add_child(wing)
		_p(wing, MF.box_mesh(Vector3(0.3, 0.055, 0.07)), dark, Vector3(0.15 * s, 0.02, 0.0), Vector3(0, 0, 0.25 * s))
		_p(wing, MF.box_mesh(Vector3(0.46, 0.035, 0.34)), acc.darkened(0.12), Vector3(0.34 * s, 0.03, 0.1), Vector3(0, 0.25 * s, 0.12 * s), Vector3.ONE, 0.15)
		_p(wing, MF.prism_mesh(Vector3(0.3, 0.22, 0.04)), belly, Vector3(0.5 * s, 0.1, 0.16), Vector3(0, 0.4 * s, 0.2 * s), Vector3.ONE, 0.15)
		_wings.append({"node": wing, "side": s})
	# Cola
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.35, 0.28)
	b.add_child(_tail)
	_p(_tail, MF.sphere_mesh(0.12, 8, 4), col, Vector3(0, -0.02, 0.1), Vector3.ZERO, Vector3(0.9, 0.9, 1.1))
	_p(_tail, MF.sphere_mesh(0.09, 8, 4), col, Vector3(0.02, -0.04, 0.28))
	_p(_tail, MF.sphere_mesh(0.065, 7, 3), col, Vector3(0.04, -0.02, 0.42))
	_p(_tail, MF.prism_mesh(Vector3(0.16, 0.22, 0.05)), acc, Vector3(0.055, 0.06, 0.52), Vector3(0.4, 0, 0), Vector3.ONE, 0.4)
	_wag_speed = 4.6


# ------------------------------------------------------------------ ESPÍRITU ----
func _build_spirit(col: Color, acc: Color) -> void:
	var b := _body
	var pale := col.lightened(0.35)
	var dark := Color(0.16, 0.2, 0.44)
	_float = true
	_base_y = 0.62
	# Núcleo luminoso
	_p(b, MF.sphere_mesh(0.2, 12, 6), col, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1.0, 1.05, 0.95), 1.5, false, 0.35)
	_p(b, MF.sphere_mesh(0.11, 8, 4), pale, Vector3(0, 0.07, -0.12), Vector3.ZERO, Vector3(1.0, 0.9, 0.55), 2.2, false, 0.3)
	# Orejitas
	for sx in [-1.0, 1.0]:
		var s := float(sx)
		_p(b, MF.cyl_mesh(0.0, 0.075, 0.2, 4), col, Vector3(0.125 * s, 0.26, 0.0), Vector3(0, deg_to_rad(45.0), -0.24 * s), Vector3.ONE, 1.2)
		# Brazos flotantes
		_p(b, MF.sphere_mesh(0.065, 7, 3), pale, Vector3(0.225 * s, -0.02, -0.03), Vector3.ZERO, Vector3(1.0, 0.85, 0.85), 1.4)
	# Ojos
	_eyes(b, 0.055, -0.175, 0.072, 0.048, dark, 0.0)
	# Cola de niebla
	_p(b, MF.sphere_mesh(0.125, 8, 4), col, Vector3(0, -0.19, 0.05), Vector3.ZERO, Vector3(0.95, 0.9, 0.95), 1.2)
	_p(b, MF.sphere_mesh(0.085, 8, 4), pale, Vector3(0.01, -0.35, 0.12), Vector3.ZERO, Vector3(0.9, 0.9, 0.9), 1.0)
	_p(b, MF.sphere_mesh(0.055, 7, 3), acc, Vector3(0.025, -0.48, 0.19), Vector3.ZERO, Vector3(0.9, 0.9, 0.9), 0.9)
	# Anillos giratorios
	_ring = Node3D.new()
	_ring.position = Vector3(0, 0.02, 0)
	b.add_child(_ring)
	_p(_ring, MF.torus_mesh(0.3, 0.36, 22, 4), acc, Vector3.ZERO, Vector3(deg_to_rad(74.0), 0, 0), Vector3.ONE, 1.6, true)
	_p(_ring, MF.torus_mesh(0.26, 0.31, 22, 4), pale, Vector3.ZERO, Vector3(deg_to_rad(74.0), 0, deg_to_rad(64.0)), Vector3.ONE, 1.4, true)
	_wag_speed = 2.0


# ------------------------------------------------------------------ ANIMACIÓN ----
func _process(delta: float) -> void:
	_t += delta
	if _body == null:
		return
	var bob := sin(_t * 2.6) * (0.075 if _float else 0.02)
	_body.position.y = _base_y + bob
	if _float:
		_body.rotation.z = sin(_t * 1.4) * 0.06
	elif _moving:
		_body.rotation.z = sin(_t * 10.0) * 0.055
		_body.position.y += absf(sin(_t * 10.0)) * 0.035
	else:
		_body.rotation.z = lerp_angle(_body.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if _tail != null:
		_tail.rotation.y = sin(_t * (_wag_speed + (2.6 if _moving else 0.0))) * (0.38 if _moving else 0.22)
		_tail.rotation.x = sin(_t * 1.7) * 0.05
	for w in _wings:
		var wd: Dictionary = w
		var node: Node3D = wd["node"]
		var side := float(wd["side"])
		if is_instance_valid(node):
			var speed := 12.0 if (_moving or kind == "owl") else 3.2
			var flap := 0.16 + sin(_t * speed) * (0.46 if _moving or kind == "owl" else 0.16)
			node.rotation.z = side * flap
	if _ring != null:
		_ring.rotation.y += delta * 1.7
		_ring.rotation.z = sin(_t * 1.3) * 0.18
