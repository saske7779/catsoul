class_name Interactable
extends Node3D
## Objetos con los que se interactúa en el mundo: NPCs, cofres, portal y carteles.
## Cada objeto se construye por código con primitivas low-poly.

signal interacted(who: Interactable)

const NPC_NAMES := {
	"guide": "npc_guide_name", "merchant": "npc_merchant_name",
	"guardian": "npc_guardian_name", "kitten": "npc_kitten_name",
}
const NPC_TEXTS := {
	"guide": "npc_guide_text", "merchant": "npc_merchant_text",
	"guardian": "npc_guardian_text", "kitten": "npc_kitten_text",
}
const SIGN_TEXTS := {
	"plaza": "sign_plaza", "forest": "sign_forest", "lake": "sign_lake", "ruins": "sign_ruins",
	"market": "sign_market", "park": "sign_park", "beach": "sign_beach",
}
const SIGN_TITLES := {
	"plaza": "zone_plaza", "forest": "zone_forest", "lake": "zone_lake", "ruins": "zone_ruins",
	"market": "zone_market", "park": "zone_park", "beach": "zone_beach",
}

var kind: String = "sign"
var id: String = ""
var data: Dictionary = {}
var prompt_key: String = "sign_read"
var icon_name: String = "star"
var radius: float = 3.0
var used: bool = false

var _t: float = 0.0
var _phase: float = 0.0
var _bob: Node3D = null
var _spinner: Node3D = null
var _lid: Node3D = null
var _top_crystal: MeshInstance3D = null
var _top_crystal_y: float = 0.0
var _disc: MeshInstance3D = null
var _light: OmniLight3D = null


func setup(p_kind: String, p_id: String, p_data: Dictionary = {}) -> void:
	kind = p_kind
	id = p_id
	data = p_data
	used = bool(p_data.get("opened", false))
	_phase = randf() * 6.28
	match kind:
		"npc":
			_build_npc(str(data.get("npc", "guide")))
		"chest":
			_build_chest()
		"portal":
			_build_portal()
		"house_door":
			_build_house_door(str(data.get("house", "forest")))
		_:
			_build_sign(str(data.get("zone", "plaza")))


func _static_box(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	add_child(body)


func _static_cyl(pos: Vector3, r: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	add_child(body)


func _p(parent: Node, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	return MF.part(parent, mesh, color, pos, rot, scl, emission, unshaded)


func _sphere(parent: Node, color: Color, pos: Vector3, r: float, emission: float = 0.0, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return _p(parent, MF.sphere_mesh(r, 10, 5), color, pos, Vector3.ZERO, scl, emission)


# ------------------------------------------------------------------- NPC ----
func _build_npc(npc: String) -> void:
	prompt_key = "npc_talk"
	icon_name = "interact"
	radius = 3.0
	var robe := Color(0.46, 0.32, 0.74)
	var fur := Color(0.96, 0.86, 0.72)
	var belly := Color(1.0, 0.95, 0.86)
	var accent := Color(1.0, 0.8, 0.35)
	var height_scale := 1.0
	match npc:
		"merchant":
			robe = Color(0.18, 0.62, 0.6)
			fur = Color(0.96, 0.62, 0.3)
			belly = Color(1.0, 0.92, 0.8)
			accent = Color(1.0, 0.8, 0.35)
		"guardian":
			robe = Color(0.52, 0.57, 0.7)
			fur = Color(0.64, 0.64, 0.72)
			belly = Color(0.86, 0.86, 0.92)
			accent = Color(0.9, 0.25, 0.32)
			radius = 3.1
		"kitten":
			robe = Color(1.0, 0.7, 0.82)
			fur = Color(0.98, 0.95, 0.92)
			belly = Color(1.0, 1.0, 1.0)
			accent = Color(1.0, 0.6, 0.75)
			height_scale = 0.62
			radius = 2.4

	_bob = Node3D.new()
	_bob.name = "Bob"
	_bob.scale = Vector3.ONE * height_scale
	add_child(_bob)
	var b := _bob

	# Túnica / cuerpo
	_p(b, MF.cyl_mesh(0.24, 0.52, 1.18, 10), robe, Vector3(0, 0.59, 0), Vector3.ZERO, Vector3(0.9, 1.0, 0.82))
	_sphere(b, belly, Vector3(0, 0.66, -0.2), 0.3, 0.0, Vector3(0.78, 0.95, 0.6))
	# Brazos
	_sphere(b, robe, Vector3(-0.42, 0.92, -0.08), 0.15, 0.0, Vector3(0.9, 1.2, 0.9))
	_sphere(b, robe, Vector3(0.42, 0.92, -0.08), 0.15, 0.0, Vector3(0.9, 1.2, 0.9))
	_sphere(b, belly, Vector3(-0.45, 0.74, -0.14), 0.1)
	_sphere(b, belly, Vector3(0.45, 0.74, -0.14), 0.1)
	# Cabeza
	_sphere(b, fur, Vector3(0, 1.46, -0.02), 0.36, 0.0, Vector3(1.04, 0.95, 1.0))
	_p(b, MF.cyl_mesh(0.0, 0.15, 0.3, 6), fur, Vector3(-0.23, 1.8, 0), Vector3(0, 0, 0.28))
	_p(b, MF.cyl_mesh(0.0, 0.15, 0.3, 6), fur, Vector3(0.23, 1.8, 0), Vector3(0, 0, -0.28))
	_p(b, MF.cyl_mesh(0.0, 0.08, 0.17, 6), accent, Vector3(-0.225, 1.77, -0.06), Vector3(0, 0, 0.28))
	_p(b, MF.cyl_mesh(0.0, 0.08, 0.17, 6), accent, Vector3(0.225, 1.77, -0.06), Vector3(0, 0, -0.28))
	_sphere(b, belly, Vector3(-0.065, 1.37, -0.33), 0.1, 0.0, Vector3(1.0, 0.8, 0.6))
	_sphere(b, belly, Vector3(0.065, 1.37, -0.33), 0.1, 0.0, Vector3(1.0, 0.8, 0.6))
	_sphere(b, Color(0.98, 0.5, 0.6), Vector3(0, 1.43, -0.4), 0.042, 0.0, Vector3(1.2, 0.8, 0.8))
	for sx in [-1.0, 1.0]:
		_sphere(b, Color(0.12, 0.09, 0.2), Vector3(0.145 * sx, 1.52, -0.31), 0.075, 0.0, Vector3(0.8, 1.15, 0.5))
		_sphere(b, Color.WHITE, Vector3(0.125 * sx, 1.56, -0.355), 0.022, 0.0, Vector3.ONE)
		_p(b, MF.box_mesh(Vector3(0.2, 0.016, 0.016)), belly, Vector3(0.3 * sx, 1.4, -0.27), Vector3(0, 0, 0.14 * sx))

	match npc:
		"guide":
			_p(b, MF.cyl_mesh(0.0, 0.44, 0.78, 8), Color(0.3, 0.2, 0.58), Vector3(0, 2.06, 0.0))
			_p(b, MF.torus_mesh(0.34, 0.52, 16, 5), Color(0.3, 0.2, 0.58), Vector3(0, 1.85, 0.0), Vector3(0, 0, 0.06))
			_p(b, MF.torus_mesh(0.2, 0.28, 14, 5), accent, Vector3(0, 1.93, 0.0))
			_p(b, MF.cyl_mesh(0.045, 0.05, 1.7, 6), Color(0.4, 0.26, 0.18), Vector3(0.58, 0.95, -0.1), Vector3(0, 0, -0.06))
			_sphere(b, Color(0.5, 0.9, 1.0), Vector3(0.53, 1.86, -0.1), 0.13, 2.4)
		"merchant":
			_sphere(b, accent, Vector3(0, 1.8, 0.0), 0.36, 0.0, Vector3(1.25, 0.32, 1.25))
			_p(b, MF.cyl_mesh(0.22, 0.24, 0.12, 10), Color(0.9, 0.55, 0.25), Vector3(0, 1.88, 0.0))
			_p(b, MF.box_mesh(Vector3(0.56, 0.62, 0.3)), Color(0.5, 0.32, 0.2), Vector3(0, 0.96, 0.44))
			_p(b, MF.torus_mesh(0.1, 0.16, 14, 5), accent, Vector3(0, 0.9, -0.34), Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 0.9)
		"guardian":
			_p(b, MF.cyl_mesh(0.38, 0.43, 0.3, 10), Color(0.62, 0.66, 0.78), Vector3(0, 1.72, 0.0))
			_p(b, MF.box_mesh(Vector3(0.09, 0.3, 0.62)), accent, Vector3(0, 1.98, 0.02))
			_sphere(b, Color(0.68, 0.72, 0.84), Vector3(-0.44, 1.08, 0.0), 0.2, 0.0, Vector3(1.0, 0.8, 1.0))
			_sphere(b, Color(0.68, 0.72, 0.84), Vector3(0.44, 1.08, 0.0), 0.2, 0.0, Vector3(1.0, 0.8, 1.0))
			_p(b, MF.torus_mesh(0.2, 0.28, 14, 5), accent, Vector3(0, 0.9, -0.34), Vector3(deg_to_rad(90.0), 0, 0))
			_p(b, MF.cyl_mesh(0.045, 0.05, 2.5, 6), Color(0.4, 0.28, 0.2), Vector3(0.58, 1.25, -0.05), Vector3(0, 0, -0.05))
			_p(b, MF.cyl_mesh(0.0, 0.13, 0.4, 4), Color(0.85, 0.9, 0.98), Vector3(0.64, 2.7, -0.05), Vector3(0, 0, -0.05), Vector3(1.0, 1.0, 0.35), 0.8)
		"kitten":
			_p(b, MF.torus_mesh(0.2, 0.3, 14, 5), accent, Vector3(0, 0.72, 0.0), Vector3(deg_to_rad(90.0), 0, 0))
			_p(b, MF.cyl_mesh(0.0, 0.16, 0.3, 6), Color(1.0, 0.85, 0.4), Vector3(0, 1.98, 0.0), Vector3(0, 0, 0.25))
			_p(b, MF.cyl_mesh(0.0, 0.16, 0.3, 6), Color(1.0, 0.85, 0.4), Vector3(0, 1.98, 0.0), Vector3(0, 0, -0.25))


# ----------------------------------------------------------------- COFRE ----
func _build_chest() -> void:
	prompt_key = "chest_opened" if used else "chest_open"
	icon_name = "bag"
	radius = 2.8
	var wood := Color(0.58, 0.36, 0.2)
	var wood_light := Color(0.68, 0.45, 0.26)
	var gold := Color(1.0, 0.8, 0.34)
	_p(self, MF.box_mesh(Vector3(1.12, 0.62, 0.74)), wood, Vector3(0, 0.31, 0))
	for sx in [-1.0, 1.0]:
		_p(self, MF.box_mesh(Vector3(0.12, 0.66, 0.78)), gold, Vector3(0.4 * sx, 0.31, 0), Vector3.ZERO, Vector3.ONE, 0.15)
	_p(self, MF.box_mesh(Vector3(1.16, 0.08, 0.78)), gold, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, 0.1)
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.62, 0.37)
	add_child(_lid)
	_p(_lid, MF.box_mesh(Vector3(1.16, 0.28, 0.78)), wood_light, Vector3(0, 0.14, -0.39), Vector3.ZERO, Vector3.ONE, 0.0)
	for sx in [-1.0, 1.0]:
		_p(_lid, MF.box_mesh(Vector3(0.12, 0.32, 0.82)), gold, Vector3(0.4 * sx, 0.14, -0.39), Vector3.ZERO, Vector3.ONE, 0.15)
	_p(_lid, MF.sphere_mesh(0.2, 8, 4), wood_light, Vector3(0, 0.2, 0.0), Vector3.ZERO, Vector3(2.85, 0.62, 0.95))
	if used:
		_lid.rotation.x = deg_to_rad(-105.0)
	else:
		_p(self, MF.box_mesh(Vector3(0.2, 0.26, 0.09)), gold, Vector3(0, 0.6, -0.39), Vector3.ZERO, Vector3.ONE, 0.8)
		_p(self, MF.sphere_mesh(0.05, 6, 3), Color(0.2, 0.12, 0.08), Vector3(0, 0.6, -0.44), Vector3.ZERO, Vector3(1.0, 1.0, 0.6))
	_static_box(Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 0.86))


func set_opened() -> void:
	if used:
		return
	used = true
	prompt_key = "chest_opened"
	if _lid != null:
		var tw := create_tween()
		tw.tween_property(_lid, "rotation:x", deg_to_rad(-108.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- PORTAL ----
func _build_portal() -> void:
	prompt_key = "portal_prompt"
	icon_name = "star"
	radius = 3.8
	var stone := Color(0.44, 0.38, 0.64)
	var stone_dark := Color(0.3, 0.25, 0.48)
	var gold := Color(1.0, 0.82, 0.4)
	for sx in [-1.0, 1.0]:
		_p(self, MF.box_mesh(Vector3(1.25, 0.4, 1.25)), stone_dark, Vector3(2.3 * sx, 0.2, 0))
		_p(self, MF.cyl_mesh(0.4, 0.5, 3.7, 10), stone, Vector3(2.3 * sx, 2.15, 0))
		_p(self, MF.box_mesh(Vector3(1.15, 0.34, 1.15)), stone_dark, Vector3(2.3 * sx, 4.15, 0))
		_p(self, MF.cyl_mesh(0.0, 0.3, 0.62, 4), gold, Vector3(2.3 * sx, 4.65, 0), Vector3(0, deg_to_rad(45.0), 0), Vector3.ONE, 0.9)
		_static_box(Vector3(2.3 * sx, 2.2, 0), Vector3(1.1, 4.4, 1.1))
	_p(self, MF.box_mesh(Vector3(5.9, 0.72, 1.0)), stone, Vector3(0, 4.35, 0))
	_p(self, MF.box_mesh(Vector3(2.0, 0.5, 1.14)), stone_dark, Vector3(0, 4.35, 0))
	_p(self, MF.prism_mesh(Vector3(0.6, 0.5, 0.2)), gold, Vector3(0, 4.36, -0.6), Vector3.ZERO, Vector3.ONE, 1.4)
	_top_crystal = _p(self, MF.prism_mesh(Vector3(0.55, 0.95, 0.55)), Color(1.0, 0.55, 0.9), Vector3(0, 5.5, 0), Vector3.ZERO, Vector3.ONE, 2.4)
	_top_crystal_y = 5.5

	# Remolino mágico
	_spinner = Node3D.new()
	_spinner.position = Vector3(0, 2.0, 0)
	add_child(_spinner)
	var spin_mesh := MF.cyl_mesh(1.72, 1.72, 0.06, 30)
	_p(_spinner, spin_mesh, Color(0.46, 0.22, 0.95), Vector3(0, 0, 0.04), Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 2.0)
	_p(_spinner, MF.cyl_mesh(1.25, 1.25, 0.05, 26), Color(0.28, 0.55, 1.0), Vector3(0, 0, -0.01), Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 2.5)
	_disc = _p(_spinner, MF.sphere_mesh(0.45, 10, 5), Color(0.9, 0.86, 1.0), Vector3(0, 0, -0.07), Vector3.ZERO, Vector3(1.0, 1.0, 0.22), 3.2)
	for i in 4:
		var ang := float(i) * PI * 0.5
		_p(_spinner, MF.box_mesh(Vector3(0.95, 0.17, 0.05)), Color(0.55, 0.9, 1.0), Vector3(cos(ang) * 0.92, sin(ang) * 0.92, -0.06), Vector3(0, 0, ang + 0.7), Vector3.ONE, 3.0, true)
	_p(self, MF.cyl_mesh(1.9, 2.1, 0.16, 28), stone_dark, Vector3(0, 0.08, -0.05), Vector3.ZERO, Vector3.ONE, 0.0).scale = Vector3(1.0, 1.0, 0.75)
	if Quality.current() != "low":
		_light = EnvKit.add_omni(self, Vector3(0, 2.3, -0.9), Color(0.62, 0.42, 1.0), 2.6, 14.0, false)
		var extra := EnvKit.add_omni(self, Vector3(0, 4.8, -0.4), Color(1.0, 0.55, 0.9), 1.4, 9.0, false)
		extra.name = "CrystalLight"
	FX.ambient(self, Vector3(0, 2.0, 0), Color(0.72, 0.55, 1.0), Vector3(1.8, 1.7, 0.45), 14)


# ----------------------------------------------------------- CASA (PUERTA) ----
## Placa con huella, farolillos y candado flotante (si aún no es tuya) junto al escalón de la casa.
func _build_house_door(house_id: String) -> void:
	prompt_key = "house_enter"
	icon_name = "interact"
	radius = 3.2
	var h := Catalog.house(house_id)
	var style := Catalog.house_style(int(h.get("style", 0)))
	var trim: Color = style.get("trim", Color(0.45, 0.3, 0.2))
	var accent: Color = style.get("rug", Color(0.78, 0.34, 0.32))
	var wall: Color = style.get("wall", Color(0.93, 0.85, 0.72))
	# Poste con placa de huella a un lado del escalón
	_p(self, MF.box_mesh(Vector3(0.3, 0.14, 0.3)), trim.darkened(0.2), Vector3(1.05, 0.07, 0.3))
	_p(self, MF.cyl_mesh(0.06, 0.08, 1.5, 8), trim, Vector3(1.05, 0.82, 0.3))
	_p(self, MF.box_mesh(Vector3(0.8, 0.56, 0.1)), wall, Vector3(1.05, 1.66, 0.3))
	_p(self, MF.box_mesh(Vector3(0.9, 0.1, 0.16)), trim, Vector3(1.05, 1.98, 0.3))
	_p(self, MF.box_mesh(Vector3(0.9, 0.1, 0.16)), trim, Vector3(1.05, 1.34, 0.3))
	var paw_c := accent.lightened(0.15)
	_p(self, MF.sphere_mesh(0.12, 8, 4), paw_c, Vector3(1.05, 1.58, 0.24), Vector3.ZERO, Vector3(1.1, 0.9, 0.45), 0.5)
	for i in 3:
		_p(self, MF.sphere_mesh(0.055, 6, 3), paw_c, Vector3(0.93 + 0.12 * float(i), 1.76 + 0.03 * float(i % 2), 0.24), Vector3.ZERO, Vector3(1.0, 1.0, 0.45), 0.5)
	_p(self, MF.prism_mesh(Vector3(0.9, 0.3, 0.2)), accent, Vector3(1.05, 2.18, 0.3))
	_sphere(self, Color(1.0, 0.86, 0.5), Vector3(1.05, 2.38, 0.3), 0.09, 2.2)
	_static_cyl(Vector3(1.05, 0.9, 0.3), 0.16, 1.8)
	# Farolillos gemelos
	for sx in [-1.0, 1.0]:
		_p(self, MF.cyl_mesh(0.035, 0.045, 0.9, 6), trim.darkened(0.15), Vector3(0.86 * float(sx), 1.55, 0.3))
		_sphere(self, Color(1.0, 0.84, 0.5), Vector3(0.86 * float(sx), 2.05, 0.3), 0.12, 2.4, Vector3(1.0, 1.25, 1.0))
	if not bool(data.get("owned", false)):
		# Candado flotante sobre la placa: la casa aún no es tuya.
		_sphere(self, Color(0.86, 0.88, 0.96), Vector3(1.05, 2.72, 0.3), 0.13, 0.4)
		_p(self, MF.torus_mesh(0.08, 0.13, 12, 4), Color(0.7, 0.74, 0.86), Vector3(1.05, 2.86, 0.3), Vector3(deg_to_rad(90.0), 0.0, 0.0))
	if not Quality.is_low(Quality.current()):
		var l := EnvKit.add_omni(self, Vector3(0.0, 2.0, -0.6), Color(1.0, 0.8, 0.52), 0.9, 5.0, false)
		l.name = "DoorGlow"


# --------------------------------------------------------------- CARTEL ----
func _build_sign(zone: String) -> void:
	prompt_key = "sign_read"
	icon_name = "star"
	radius = 2.6
	var wood := Color(0.45, 0.3, 0.2)
	var board := Color(0.82, 0.66, 0.45)
	var paper := Color(1.0, 0.94, 0.8)
	_p(self, MF.cyl_mesh(0.09, 0.12, 1.4, 8), wood, Vector3(0, 0.7, 0))
	_p(self, MF.box_mesh(Vector3(1.6, 0.95, 0.14)), board, Vector3(0, 1.72, 0))
	_p(self, MF.box_mesh(Vector3(1.7, 0.12, 0.2)), wood, Vector3(0, 2.24, 0))
	_p(self, MF.box_mesh(Vector3(1.7, 0.12, 0.2)), wood, Vector3(0, 1.2, 0))
	for i in 3:
		_p(self, MF.box_mesh(Vector3(1.1 - float(i) * 0.18, 0.09, 0.03)), paper, Vector3(0, 1.98 - float(i) * 0.24, -0.08))
	if zone == "ruins":
		_p(self, MF.prism_mesh(Vector3(0.2, 0.3, 0.06)), Color(0.55, 0.9, 1.0), Vector3(0, 2.48, 0), Vector3.ZERO, Vector3.ONE, 2.2)
	else:
		_p(self, MF.sphere_mesh(0.11, 8, 4), Color(1.0, 0.8, 0.36), Vector3(0, 2.46, 0), Vector3.ZERO, Vector3.ONE, 1.6)
	_static_cyl(Vector3(0, 0.9, 0), 0.22, 1.8)


func _process(delta: float) -> void:
	_t += delta
	match kind:
		"npc":
			if _bob != null:
				_bob.position.y = sin(_t * 2.1 + _phase) * 0.035
				_bob.rotation.y = sin(_t * 1.1 + _phase) * 0.12
		"portal":
			if _spinner != null:
				_spinner.rotation.z -= delta * 1.9
			if _disc != null:
				var s := 1.0 + 0.07 * sin(_t * 3.4)
				_disc.scale = Vector3(s, s, 0.22)
			if _top_crystal != null:
				_top_crystal.rotation.y += delta * 1.3
				_top_crystal.position.y = _top_crystal_y + sin(_t * 2.2) * 0.16
