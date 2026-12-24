class_name EnemyModel
extends Node3D
## Modelos low-poly de enemigos: limo (cuerpo a cuerpo), murciélago (rápido), gólem (tanque) y jefe.

var _type: String = "slime"
var _t: float = 0.0
var _body: Node3D
var _mats: Array = []
var _base_em: Array = []
var _wing_l: Node3D = null
var _wing_r: Node3D = null
var _arm_l: Node3D = null
var _arm_r: Node3D = null
var _tail: Node3D = null
var _windup_tw: Tween = null
var _react_tw: Tween = null
var _base_y: float = 0.0
var _chasing: bool = false
var _arm_busy_until: int = 0


func setup(type_key: String, cfg: Dictionary) -> void:
	_type = type_key
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var col: Color = cfg.get("color", Color(0.4, 0.8, 0.5))
	var dark: Color = cfg.get("dark", col.darkened(0.4))
	match type_key:
		"bat":
			_build_bat(col, dark)
		"golem":
			_build_golem(col, dark)
		"boss":
			_build_boss(col, dark)
		_:
			_build_slime(col, dark)


func _mat(color: Color, emission: float = 0.0, rough: float = 0.8, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic_specular = 0.3
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = emission > 0.0 or unshaded
	m.emission = color
	m.emission_energy_multiplier = emission
	_mats.append(m)
	_base_em.append(emission)
	return m


func _mi(parent: Node, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0, unshaded: bool = false, rough: float = 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, emission, rough, unshaded)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _eyes(parent: Node, y: float, z: float, spread: float, size: float, color: Color, emission: float = 2.0, pupil_color: Color = Color(0.05, 0.03, 0.08)) -> void:
	for sx in [-1.0, 1.0]:
		_mi(parent, MF.sphere_mesh(size, 8, 4), color, Vector3(spread * sx, y, z), Vector3.ZERO, Vector3(1.0, 1.15, 0.6), emission, true)
		_mi(parent, MF.sphere_mesh(size * 0.5, 6, 3), pupil_color, Vector3(spread * sx, y, z - size * 0.42), Vector3.ZERO, Vector3(0.6, 1.2, 0.4), 0.0, true)


# ------------------------------------------------------------------ SLIME ----
func _build_slime(col: Color, dark: Color) -> void:
	_mi(_body, MF.sphere_mesh(0.62, 12, 6), col, Vector3(0, 0.58, 0), Vector3.ZERO, Vector3(1.0, 0.88, 0.98), 0.3, false, 0.35)
	_mi(_body, MF.sphere_mesh(0.4, 10, 5), dark, Vector3(0, 0.42, -0.04), Vector3.ZERO, Vector3(0.95, 0.8, 0.92), 0.1, false, 0.4)
	_mi(_body, MF.sphere_mesh(0.16, 8, 4), col.lightened(0.25), Vector3(0.46, 0.5, 0.1), Vector3.ZERO, Vector3(0.8, 1.0, 0.8), 0.25, false, 0.3)
	_mi(_body, MF.sphere_mesh(0.12, 8, 4), col.lightened(0.25), Vector3(-0.42, 0.82, 0.22), Vector3.ZERO, Vector3(1.0, 0.9, 1.0), 0.25, false, 0.3)
	_eyes(_body, 0.74, -0.5, 0.21, 0.1, Color(1.0, 0.95, 0.75), 1.6, Color(0.1, 0.12, 0.2))
	# Ceño enfadado
	_mi(_body, MF.box_mesh(Vector3(0.18, 0.035, 0.04)), dark, Vector3(-0.21, 0.87, -0.52), Vector3(0, 0, -0.45), Vector3.ONE, 0.0, true)
	_mi(_body, MF.box_mesh(Vector3(0.18, 0.035, 0.04)), dark, Vector3(0.21, 0.87, -0.52), Vector3(0, 0, 0.45), Vector3.ONE, 0.0, true)
	# Boca
	_mi(_body, MF.box_mesh(Vector3(0.26, 0.06, 0.05)), dark, Vector3(0, 0.52, -0.5), Vector3.ZERO, Vector3.ONE, 0.0, true)
	# Antena brillante
	_mi(_body, MF.cyl_mesh(0.02, 0.03, 0.26, 6), dark, Vector3(0, 1.2, 0), Vector3(0.2, 0, 0), Vector3.ONE)
	_mi(_body, MF.sphere_mesh(0.09, 8, 4), Color(0.85, 1.0, 0.6), Vector3(0, 1.36, 0.03), Vector3.ZERO, Vector3.ONE, 2.0, false, 0.3)


# -------------------------------------------------------------------- BAT ----
func _build_bat(col: Color, dark: Color) -> void:
	_body.position = Vector3(0, 0.85, 0)
	_base_y = 0.85
	_mi(_body, MF.sphere_mesh(0.3, 10, 5), dark, Vector3(0, 0, 0), Vector3.ZERO, Vector3(0.9, 1.0, 1.15), 0.15, false, 0.6)
	_mi(_body, MF.sphere_mesh(0.16, 8, 4), col.lightened(0.15), Vector3(0, -0.02, -0.22), Vector3.ZERO, Vector3(0.85, 0.95, 0.6), 0.25, false, 0.5)
	_mi(_body, MF.sphere_mesh(0.26, 10, 5), dark.lightened(0.06), Vector3(0, 0.28, -0.1), Vector3.ZERO, Vector3(1.0, 0.95, 0.95), 0.1, false, 0.6)
	# Orejas puntiagudas
	_mi(_body, MF.cyl_mesh(0.0, 0.12, 0.3, 5), dark, Vector3(-0.17, 0.6, -0.05), Vector3(0, 0, 0.25), Vector3.ONE)
	_mi(_body, MF.cyl_mesh(0.0, 0.12, 0.3, 5), dark, Vector3(0.17, 0.6, -0.05), Vector3(0, 0, -0.25), Vector3.ONE)
	_mi(_body, MF.cyl_mesh(0.0, 0.07, 0.18, 5), col, Vector3(-0.17, 0.58, -0.09), Vector3(0, 0, 0.25), Vector3.ONE, 0.4)
	_mi(_body, MF.cyl_mesh(0.0, 0.07, 0.18, 5), col, Vector3(0.17, 0.58, -0.09), Vector3(0, 0, -0.25), Vector3.ONE, 0.4)
	# Ojos brillantes
	_eyes(_body, 0.32, -0.35, 0.11, 0.075, Color(1.0, 0.85, 0.3), 2.6, Color(0.45, 0.05, 0.1))
	# Colmillos
	_mi(_body, MF.cyl_mesh(0.0, 0.035, 0.13, 4), Color(1, 1, 1), Vector3(-0.07, 0.13, -0.36), Vector3(3.14159, 0, 0), Vector3.ONE, 0.0, false, 0.5)
	_mi(_body, MF.cyl_mesh(0.0, 0.035, 0.13, 4), Color(1, 1, 1), Vector3(0.07, 0.13, -0.36), Vector3(3.14159, 0, 0), Vector3.ONE, 0.0, false, 0.5)
	# Alas (pivotes a los lados)
	_wing_l = Node3D.new()
	_wing_l.position = Vector3(-0.22, 0.08, 0.06)
	_body.add_child(_wing_l)
	_mi(_wing_l, MF.box_mesh(Vector3(0.9, 0.05, 0.5)), col.darkened(0.15), Vector3(-0.5, 0, 0.05), Vector3(0, 0.2, 0), Vector3.ONE, 0.2, false, 0.7)
	_mi(_wing_l, MF.prism_mesh(Vector3(0.5, 0.42, 0.05)), dark, Vector3(-0.52, -0.02, 0.2), Vector3(0, 0, 0), Vector3.ONE, 0.1, false, 0.7)
	_wing_r = Node3D.new()
	_wing_r.position = Vector3(0.22, 0.08, 0.06)
	_body.add_child(_wing_r)
	_mi(_wing_r, MF.box_mesh(Vector3(0.9, 0.05, 0.5)), col.darkened(0.15), Vector3(0.5, 0, 0.05), Vector3(0, -0.2, 0), Vector3.ONE, 0.2, false, 0.7)
	_mi(_wing_r, MF.prism_mesh(Vector3(0.5, 0.42, 0.05)), dark, Vector3(0.52, -0.02, 0.2), Vector3.ZERO, Vector3.ONE, 0.1, false, 0.7)


# ------------------------------------------------------------------ GOLEM ----
func _build_golem(col: Color, dark: Color) -> void:
	var stone := col
	# Piernas
	_mi(_body, MF.box_mesh(Vector3(0.36, 0.56, 0.42)), dark, Vector3(-0.29, 0.28, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	_mi(_body, MF.box_mesh(Vector3(0.36, 0.56, 0.42)), dark, Vector3(0.29, 0.28, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	# Torso
	_mi(_body, MF.box_mesh(Vector3(1.0, 0.94, 0.72)), stone, Vector3(0, 1.08, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	_mi(_body, MF.box_mesh(Vector3(1.14, 0.24, 0.82)), dark, Vector3(0, 1.52, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	# Cabeza
	_mi(_body, MF.box_mesh(Vector3(0.54, 0.46, 0.48)), stone.lightened(0.06), Vector3(0, 1.86, -0.02), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	_mi(_body, MF.box_mesh(Vector3(0.62, 0.14, 0.54)), dark, Vector3(0, 2.1, -0.02), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	# Ojos y núcleo mágico
	_mi(_body, MF.sphere_mesh(0.07, 6, 3), Color(1.0, 0.6, 0.2), Vector3(-0.14, 1.88, -0.26), Vector3.ZERO, Vector3(1.2, 0.8, 0.5), 3.0, true)
	_mi(_body, MF.sphere_mesh(0.07, 6, 3), Color(1.0, 0.6, 0.2), Vector3(0.14, 1.88, -0.26), Vector3.ZERO, Vector3(1.2, 0.8, 0.5), 3.0, true)
	_mi(_body, MF.box_mesh(Vector3(0.3, 0.08, 0.06)), dark, Vector3(0, 1.76, -0.26), Vector3(0, 0, 0.15), Vector3.ONE, 0.0, true)
	_mi(_body, MF.prism_mesh(Vector3(0.3, 0.34, 0.14)), Color(1.0, 0.62, 0.22), Vector3(0, 1.14, -0.38), Vector3.ZERO, Vector3.ONE, 2.4, false, 0.3)
	# Brazos con pivotes en los hombros
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.68, 1.46, 0)
	_body.add_child(_arm_l)
	_mi(_arm_l, MF.box_mesh(Vector3(0.36, 0.7, 0.4)), stone.darkened(0.06), Vector3(-0.04, -0.32, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	_mi(_arm_l, MF.box_mesh(Vector3(0.46, 0.42, 0.5)), dark, Vector3(-0.06, -0.82, -0.04), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.68, 1.46, 0)
	_body.add_child(_arm_r)
	_mi(_arm_r, MF.box_mesh(Vector3(0.36, 0.7, 0.4)), stone.darkened(0.06), Vector3(0.04, -0.32, 0), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	_mi(_arm_r, MF.box_mesh(Vector3(0.46, 0.42, 0.5)), dark, Vector3(0.06, -0.82, -0.04), Vector3.ZERO, Vector3.ONE, 0.0, false, 0.95)
	# Musgo en la espalda
	_mi(_body, MF.sphere_mesh(0.2, 8, 4), Color(0.35, 0.6, 0.35), Vector3(0.2, 1.6, 0.3), Vector3.ZERO, Vector3(1.4, 0.5, 0.8), 0.0, false, 0.95)


# ------------------------------------------------------------------- BOSS ----
func _build_boss(col: Color, dark: Color) -> void:
	var glow := Color(1.0, 0.32, 0.22)
	var armor := Color(0.28, 0.16, 0.44)
	# Piernas
	_mi(_body, MF.cyl_mesh(0.24, 0.3, 0.72, 8), dark, Vector3(-0.36, 0.36, 0), Vector3.ZERO, Vector3.ONE)
	_mi(_body, MF.cyl_mesh(0.24, 0.3, 0.72, 8), dark, Vector3(0.36, 0.36, 0), Vector3.ZERO, Vector3.ONE)
	_mi(_body, MF.sphere_mesh(0.24, 8, 4), armor, Vector3(-0.36, 0.12, -0.1), Vector3.ZERO, Vector3(1.0, 0.55, 1.35), 0.0, false, 0.5)
	_mi(_body, MF.sphere_mesh(0.24, 8, 4), armor, Vector3(0.36, 0.12, -0.1), Vector3.ZERO, Vector3(1.0, 0.55, 1.35), 0.0, false, 0.5)
	# Cuerpo
	_mi(_body, MF.sphere_mesh(0.82, 12, 6), col, Vector3(0, 1.55, 0.05), Vector3.ZERO, Vector3(0.95, 1.1, 1.0), 0.15, false, 0.6)
	_mi(_body, MF.sphere_mesh(0.6, 10, 5), Color(0.5, 0.28, 0.68), Vector3(0, 1.48, -0.38), Vector3.ZERO, Vector3(0.82, 0.95, 0.55), 0.25, false, 0.55)
	# Núcleo brillante en el pecho
	_mi(_body, MF.sphere_mesh(0.17, 8, 4), glow, Vector3(0, 1.62, -0.86), Vector3.ZERO, Vector3(0.8, 1.15, 0.5), 3.0, true)
	_mi(_body, MF.torus_mesh(0.2, 0.28, 14, 5), armor, Vector3(0, 1.62, -0.84), Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 0.3, false, 0.4)
	# Cabeza
	_mi(_body, MF.sphere_mesh(0.64, 12, 6), col.lightened(0.05), Vector3(0, 2.78, -0.12), Vector3.ZERO, Vector3(1.06, 0.95, 1.0), 0.15, false, 0.6)
	_mi(_body, MF.sphere_mesh(0.3, 10, 5), Color(0.62, 0.4, 0.78), Vector3(0, 2.62, -0.62), Vector3.ZERO, Vector3(1.25, 0.72, 0.55), 0.2, false, 0.55)
	# Cuernos-orejas
	_mi(_body, MF.cyl_mesh(0.0, 0.3, 0.74, 6), armor, Vector3(-0.44, 3.4, -0.05), Vector3(0, 0, 0.38), Vector3.ONE, 0.2, false, 0.45)
	_mi(_body, MF.cyl_mesh(0.0, 0.3, 0.74, 6), armor, Vector3(0.44, 3.4, -0.05), Vector3(0, 0, -0.38), Vector3.ONE, 0.2, false, 0.45)
	_mi(_body, MF.cyl_mesh(0.0, 0.16, 0.42, 6), glow, Vector3(-0.45, 3.36, -0.16), Vector3(0, 0, 0.38), Vector3.ONE, 2.2, false, 0.4)
	_mi(_body, MF.cyl_mesh(0.0, 0.16, 0.42, 6), glow, Vector3(0.45, 3.36, -0.16), Vector3(0, 0, -0.38), Vector3.ONE, 2.2, false, 0.4)
	# Corona dorada
	_mi(_body, MF.torus_mesh(0.22, 0.32, 14, 5), Color(1.0, 0.8, 0.3), Vector3(0, 3.38, -0.12), Vector3.ZERO, Vector3.ONE, 0.8, false, 0.3)
	for i in 4:
		var ang := float(i) * PI * 0.5 + PI * 0.25
		_mi(_body, MF.cyl_mesh(0.0, 0.075, 0.24, 4), Color(1.0, 0.82, 0.35), Vector3(cos(ang) * 0.27, 3.58, -0.12 + sin(ang) * 0.27), Vector3.ZERO, Vector3.ONE, 1.0, false, 0.3)
	# Ojos y pupila rasgada
	for sx in [-1.0, 1.0]:
		_mi(_body, MF.sphere_mesh(0.15, 8, 5), glow, Vector3(0.25 * sx, 2.86, -0.64), Vector3(0, 0, -0.2 * sx), Vector3(1.0, 1.1, 0.5), 3.2, true)
		_mi(_body, MF.box_mesh(Vector3(0.04, 0.24, 0.05)), Color(0.15, 0.03, 0.08), Vector3(0.25 * sx, 2.86, -0.73), Vector3(0, 0, -0.2 * sx), Vector3.ONE, 0.0, true)
		_mi(_body, MF.box_mesh(Vector3(0.34, 0.06, 0.06)), armor, Vector3(0.26 * sx, 3.04, -0.64), Vector3(0, 0, 0.42 * sx), Vector3.ONE, 0.0, true)
	# Boca con colmillos
	_mi(_body, MF.box_mesh(Vector3(0.42, 0.1, 0.08)), Color(0.2, 0.05, 0.1), Vector3(0, 2.44, -0.72), Vector3.ZERO, Vector3.ONE, 0.0, true)
	_mi(_body, MF.cyl_mesh(0.0, 0.06, 0.2, 4), Color(1, 0.97, 0.9), Vector3(-0.15, 2.36, -0.74), Vector3(3.14159, 0, 0), Vector3.ONE, 0.0, false, 0.4)
	_mi(_body, MF.cyl_mesh(0.0, 0.06, 0.2, 4), Color(1, 0.97, 0.9), Vector3(0.15, 2.36, -0.74), Vector3(3.14159, 0, 0), Vector3.ONE, 0.0, false, 0.4)
	# Patas delanteras gigantes con garras
	for sx in [-1.0, 1.0]:
		_mi(_body, MF.sphere_mesh(0.34, 10, 5), dark, Vector3(0.92 * sx, 1.5, -0.15), Vector3.ZERO, Vector3(0.9, 1.2, 0.95), 0.0, false, 0.55)
		for c in 3:
			_mi(_body, MF.cyl_mesh(0.0, 0.06, 0.3, 4), Color(1.0, 0.92, 0.8), Vector3(0.92 * sx + (float(c) - 1.0) * 0.11, 1.05, -0.38), Vector3(2.5, 0, 0), Vector3.ONE, 0.1, false, 0.4)
	# Alas demoníacas
	_wing_l = Node3D.new()
	_wing_l.position = Vector3(-0.6, 2.05, 0.5)
	_body.add_child(_wing_l)
	_mi(_wing_l, MF.sphere_mesh(0.5, 10, 5), armor, Vector3(-0.55, 0.5, 0.1), Vector3(0.2, 0, 0.55), Vector3(1.0, 1.7, 0.14), 0.35, false, 0.6)
	_mi(_wing_l, MF.box_mesh(Vector3(0.14, 1.5, 0.12)), dark, Vector3(-0.2, 0.35, 0.08), Vector3(0, 0, 0.3), Vector3.ONE)
	_wing_r = Node3D.new()
	_wing_r.position = Vector3(0.6, 2.05, 0.5)
	_body.add_child(_wing_r)
	_mi(_wing_r, MF.sphere_mesh(0.5, 10, 5), armor, Vector3(0.55, 0.5, 0.1), Vector3(0.2, 0, -0.55), Vector3(1.0, 1.7, 0.14), 0.35, false, 0.6)
	_mi(_wing_r, MF.box_mesh(Vector3(0.14, 1.5, 0.12)), dark, Vector3(0.2, 0.35, 0.08), Vector3(0, 0, -0.3), Vector3.ONE)
	# Cola con punta de flecha
	_tail = Node3D.new()
	_tail.position = Vector3(0, 1.35, 0.72)
	_body.add_child(_tail)
	for i in 5:
		var fi := float(i)
		_mi(_tail, MF.sphere_mesh(0.17 - fi * 0.018, 8, 4), col.darkened(0.1), Vector3(0.1 * fi + 0.04 * fi * fi, 0.12 * fi, 0.18 * fi), Vector3.ZERO, Vector3.ONE)
	_mi(_tail, MF.prism_mesh(Vector3(0.34, 0.44, 0.12)), glow, Vector3(0.95, 0.78, 0.9), Vector3(0, 0, -0.7), Vector3.ONE, 1.8, false, 0.5)


func set_chasing(chasing: bool) -> void:
	_chasing = chasing


## Marca visual de preparación de ataque (se ilumina en rojo).
func set_windup(active: bool) -> void:
	if active:
		_set_boost(1.6, Color(1.0, 0.25, 0.15))
	else:
		_set_boost(0.0, Color.WHITE)


func _set_boost(amount: float, col: Color) -> void:
	for i in _mats.size():
		var m: StandardMaterial3D = _mats[i]
		m.emission_enabled = amount > 0.0 or float(_base_em[i]) > 0.0
		m.emission = col if amount > 0.0 else m.albedo_color
		m.emission_energy_multiplier = float(_base_em[i]) + amount


func play_attack() -> void:
	if _windup_tw != null and _windup_tw.is_valid():
		_windup_tw.kill()
	_body.scale = Vector3.ONE
	if _type == "golem":
		_arm_busy_until = Time.get_ticks_msec() + 420
		var tw := create_tween()
		tw.set_parallel(true)
		if _arm_l != null:
			tw.tween_property(_arm_l, "rotation:x", -1.7, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if _arm_r != null:
			tw.tween_property(_arm_r, "rotation:x", -1.7, 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if _arm_l != null:
			tw.chain().tween_property(_arm_l, "rotation:x", 0.0, 0.25)
		if _arm_r != null:
			tw.parallel().tween_property(_arm_r, "rotation:x", 0.0, 0.25)
		return
	# Limo / murciélago / jefe: embestida con rebote de escala
	_windup_tw = create_tween()
	_windup_tw.tween_property(_body, "scale", Vector3(1.3, 0.75, 1.3), 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_windup_tw.tween_property(_body, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func windup(duration: float) -> void:
	if _windup_tw != null and _windup_tw.is_valid():
		_windup_tw.kill()
	set_windup(true)
	_windup_tw = create_tween()
	_windup_tw.tween_property(_body, "scale", Vector3(1.0, 1.0, 1.22) if _type == "golem" or _type == "boss" else Vector3(1.22, 0.82, 1.22), duration * 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func clear_windup() -> void:
	set_windup(false)
	if _type != "golem" and _type != "boss":
		if _windup_tw != null and _windup_tw.is_valid():
			_windup_tw.kill()
		_body.scale = Vector3.ONE


func hit_react() -> void:
	if _react_tw != null and _react_tw.is_valid():
		_react_tw.kill()
	_react_tw = create_tween()
	_react_tw.tween_property(self, "scale", Vector3(1.14, 0.86, 1.14), 0.06).set_trans(Tween.TRANS_CUBIC)
	_react_tw.tween_property(self, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _body == null:
		return
	_t += delta
	match _type:
		"slime":
			var hop := absf(sin(_t * 4.2))
			_body.position.y = hop * 0.22
			if _windup_tw == null or not _windup_tw.is_running():
				_body.rotation.z = sin(_t * 8.4) * 0.05
		"bat":
			_body.position.y = _base_y + 0.22 + sin(_t * 3.6) * 0.16
			var flap := sin(_t * 15.0) * 0.75
			if _wing_l != null:
				_wing_l.rotation.z = -flap
			if _wing_r != null:
				_wing_r.rotation.z = flap
		"golem":
			_body.rotation.z = sin(_t * 2.2) * 0.035
			if _arm_l != null and _arm_r != null and Time.get_ticks_msec() >= _arm_busy_until:
				var swing := sin(_t * (5.5 if _chasing else 1.6)) * (0.35 if _chasing else 0.06)
				_arm_l.rotation.x = lerpf(_arm_l.rotation.x, swing, clampf(delta * 6.0, 0.0, 1.0))
				_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -swing, clampf(delta * 6.0, 0.0, 1.0))
		"boss":
			_body.position.y = sin(_t * 2.0) * 0.05
			var flap2 := sin(_t * 3.2) * 0.28
			if _wing_l != null:
				_wing_l.rotation.z = -flap2
			if _wing_r != null:
				_wing_r.rotation.z = flap2
			if _tail != null:
				_tail.rotation.y = sin(_t * 2.4) * 0.35
