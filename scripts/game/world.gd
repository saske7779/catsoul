extends Node3D
## Mundo abierto 3D: aldea de la Plaza Luna, bosque, lago, ruinas y portal a la mazmorra.

const PLAYER_START := Vector3(0.0, 0.3, 4.4)
const BOUNDS_RADIUS := 52.5
const PORTAL_POS := Vector3(0.0, 0.0, -18.0)
const LAKE_CENTER := Vector2(-29.0, -21.0)
const RUINS_CENTER := Vector3(33.0, 0.0, -31.0)
const NPC_POS := {
	"guide": Vector3(6.4, 0.0, 6.0),
	"merchant": Vector3(-6.4, 0.0, 6.0),
	"kitten": Vector3(2.6, 0.0, 7.8),
	"guardian": Vector3(0.0, 0.0, -11.8),
}
const SIGN_DATA := [
	{"zone": "plaza", "pos": Vector3(-3.4, 0.0, 8.0)},
	{"zone": "forest", "pos": Vector3(16.0, 0.0, 4.8)},
	{"zone": "lake", "pos": Vector3(-14.2, 0.0, -5.4)},
	{"zone": "ruins", "pos": Vector3(22.5, 0.0, -16.5)},
]
const WATER_Y := 0.1
const RIVER_Y := 0.085
const RIVER_POINTS := [Vector2(-20.8, -17.2), Vector2(-17.8, 2.0), Vector2(-17.0, 20.0), Vector2(-10.5, 39.0)]
const RIVER_WIDTH := 3.4
const HOUSE_SPOTS := [
	{"id": "forest", "pos": Vector3(10.8, 0.0, -8.4), "wall": Color(0.9, 0.82, 0.7), "roof": Color(0.72, 0.34, 0.28), "w": 3.6, "d": 3.2, "h": 2.6},
	{"id": "moon", "pos": Vector3(-10.8, 0.0, -8.4), "wall": Color(0.72, 0.64, 0.88), "roof": Color(0.42, 0.26, 0.6), "w": 3.4, "d": 3.0, "h": 2.5},
	{"id": "garden", "pos": Vector3(12.6, 0.0, 9.8), "wall": Color(0.92, 0.76, 0.56), "roof": Color(0.2, 0.5, 0.56), "w": 3.8, "d": 3.2, "h": 2.7},
	{"id": "sakura", "pos": Vector3(-12.6, 0.0, 9.8), "wall": Color(0.9, 0.7, 0.72), "roof": Color(0.36, 0.2, 0.38), "w": 3.4, "d": 3.0, "h": 2.5},
]

var player: Player = null
var hud: Hud = null
var markers: Array = []
var interactables: Array = []

var _env: Environment = null
var _sun: DirectionalLight3D = null
var _focus: Interactable = null
var _reserved: Array = []
var _tree_points: Array = []
var _flicker: Array = []
var _floaters: Array = []
var _water: MeshInstance3D = null
var _water_base_y: float = WATER_Y
var _time: float = 0.0
var _portal_lock: float = 0.0
var _leaving: bool = false
var _intro_done: bool = false
var _rng := RandomNumberGenerator.new()
var _low_q: bool = false


func _ready() -> void:
	get_tree().paused = false
	_rng.seed = 20241209
	_low_q = Quality.is_low(Quality.current())
	_reserve_points()
	_build_environment()
	_build_ground()
	_build_paths()
	_build_plaza()
	_build_houses()
	_build_lake()
	_build_river()
	_build_ruins()
	_build_nature()
	_build_decor()
	_build_interactables()
	_build_player_and_hud()
	AudioManager.play_music("world")
	if bool(Router.payload.get("from_defeat", false)):
		_portal_lock = 6.0
	GameData.settings_changed.connect(_apply_quality)
	Router.fade_in(0.55)


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false


# ================================================================ HELPERS ====
func _part(parent: Node, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	return MF.part(parent, mesh, color, pos, rot, scl, emission, unshaded)


func _yaw_to(from: Vector3, to: Vector3) -> float:
	var dx := to.x - from.x
	var dz := to.z - from.z
	if absf(dx) + absf(dz) < 0.001:
		return 0.0
	return atan2(-dx, -dz)


func _collider_cyl(parent: Node, pos: Vector3, r: float, h: float) -> void:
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
	parent.add_child(body)


func _collider_box(parent: Node, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	parent.add_child(body)


func _disc(pos: Vector2, r: float, color: Color, y: float = 0.012, segs: int = 26) -> MeshInstance3D:
	var mi := _part(self, MF.cyl_mesh(r, r, 0.024, segs), color, Vector3(pos.x, y, pos.y))
	return mi


func _reserve(x: float, z: float, r: float) -> void:
	_reserved.append(Vector3(x, r, z))


func _reserve_points() -> void:
	_reserve(0.0, -2.5, 5.0)  # árbol central
	_reserve(PORTAL_POS.x, PORTAL_POS.z, 6.4)
	for k in NPC_POS.keys():
		var p: Vector3 = NPC_POS[k]
		_reserve(p.x, p.z, 3.2)
	for s in SIGN_DATA:
		var sp: Vector3 = s["pos"]
		_reserve(sp.x, sp.z, 2.6)
	for c in Catalog.CHESTS:
		var cp: Vector3 = c["pos"]
		_reserve(cp.x, cp.z, 3.3)
	for h in HOUSE_SPOTS:
		var hp: Vector3 = h["pos"]
		_reserve(hp.x, hp.z, 5.0)
	for a in _lantern_angles():
		_reserve(sin(deg_to_rad(a)) * 10.3, cos(deg_to_rad(a)) * 10.3, 1.5)
	for i in RIVER_POINTS.size() - 1:
		var a2: Vector2 = RIVER_POINTS[i]
		var b2: Vector2 = RIVER_POINTS[i + 1]
		_reserve((a2.x + b2.x) * 0.5, (a2.y + b2.y) * 0.5, 0.5)


## Ángulos (grados) de las farolas de la plaza, elegidos para no chocar con NPCs, carteles ni casas.
func _lantern_angles() -> Array:
	return [62.0, 105.0, 132.0, 168.0, 200.0, 245.0, 285.0, 300.0]


func _river_distance(p: Vector2) -> float:
	var best := 1e9
	for i in RIVER_POINTS.size() - 1:
		var a: Vector2 = RIVER_POINTS[i]
		var b: Vector2 = RIVER_POINTS[i + 1]
		best = minf(best, _dist_to_segment(p, a, b))
	return best


# ============================================================ ENVIRONMENT ====
func _build_environment() -> void:
	var q := Quality.current()
	Quality.apply_viewport(get_viewport(), q)
	_env = EnvKit.make_environment(
		Color(0.24, 0.36, 0.74), Color(1.0, 0.7, 0.46), Color(0.92, 0.6, 0.42), Color(0.24, 0.18, 0.3),
		Color(1.0, 0.82, 0.68), 0.62, Color(1.0, 0.76, 0.6), 0.0042, 0.7
	)
	_env.tonemap_exposure = 1.08
	Quality.apply_environment(_env, q)
	EnvKit.add_world_environment(self, _env)
	_sun = EnvKit.add_sun(self, Vector3(-42.0, -38.0, 0.0), Color(1.0, 0.86, 0.68), 1.35)
	Quality.apply_light(_sun, q)


func _apply_quality() -> void:
	if _env == null:
		return
	var q := Quality.current()
	_low_q = Quality.is_low(q)
	Quality.apply_environment(_env, q)
	Quality.apply_light(_sun, q)
	Quality.apply_viewport(get_viewport(), q)


# ================================================================= GROUND ====
func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.collision_layer = 1
	ground.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 74.0
	shape.height = 1.0
	cs.shape = shape
	cs.position = Vector3(0, -0.5, 0)
	ground.add_child(cs)
	add_child(ground)
	_part(self, MF.cyl_mesh(74.0, 74.0, 1.0, 48), Color(0.3, 0.53, 0.27), Vector3(0, -0.5, 0))

	# Manchas de hierba de distintos tonos
	var tones := [Color(0.34, 0.58, 0.29), Color(0.26, 0.47, 0.25), Color(0.4, 0.62, 0.3), Color(0.3, 0.5, 0.32)]
	for i in 30:
		var ang := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(14.0, 50.0)
		var px := cos(ang) * dist
		var pz := sin(ang) * dist
		if Vector2(px, pz).distance_to(LAKE_CENTER) < 11.5 or Vector2(px, pz).distance_to(Vector2(RUINS_CENTER.x, RUINS_CENTER.z)) < 8.5:
			continue
		var r := _rng.randf_range(2.6, 5.8)
		_part(self, MF.cyl_mesh(r, r, 0.02, 14), tones[i % tones.size()], Vector3(px, 0.008, pz), Vector3(0, _rng.randf_range(0.0, TAU), 0), Vector3(1.0, 1.0, _rng.randf_range(0.72, 1.0)))

	# Florecitas alrededor de la plaza
	var flower_cols := [Color(1.0, 0.86, 0.4), Color(1.0, 0.6, 0.75), Color(0.95, 0.95, 1.0), Color(0.72, 0.6, 1.0)]
	for i in 46:
		var ang := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(11.6, 19.0)
		var fx := cos(ang) * dist
		var fz := sin(ang) * dist
		if _blocked(fx, fz, 0.4):
			continue
		var col: Color = flower_cols[i % flower_cols.size()]
		_part(self, MF.sphere_mesh(0.085, 6, 3), col, Vector3(fx, 0.12, fz), Vector3.ZERO, Vector3(1.0, 0.6, 1.0), 0.35)


func _build_paths() -> void:
	var dirt := Color(0.78, 0.65, 0.47)
	var edge := Color(0.66, 0.52, 0.36)
	_path(Vector2(0.0, 0.0), Vector2(0.0, -18.0), 3.4, dirt)
	_path(Vector2(0.0, 0.0), Vector2(40.0, 0.0), 2.9, dirt)
	_path(Vector2(0.0, 0.0), Vector2(-40.0, -2.2), 2.9, dirt)
	_path(Vector2(0.0, 0.0), Vector2(RUINS_CENTER.x, RUINS_CENTER.z), 2.8, dirt)
	# Bordes de piedra del camino a la plaza
	for i in 6:
		var z := -4.6 - float(i) * 2.4
		for sx in [-1.9, 1.9]:
			_part(self, MF.box_mesh(Vector3(0.42, 0.12, 0.9)), edge, Vector3(sx, 0.05, z))


func _path(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var mid := (from + to) * 0.5
	var diff := to - from
	var length := diff.length()
	var yaw := atan2(diff.x, diff.y)
	_part(self, MF.box_mesh(Vector3(width, 0.03, length)), color, Vector3(mid.x, 0.012, mid.y), Vector3(0, yaw, 0))


# ================================================================== PLAZA ====
func _build_plaza() -> void:
	_disc(Vector2.ZERO, 11.2, Color(0.7, 0.6, 0.55), 0.014, 30)
	_disc(Vector2.ZERO, 7.6, Color(0.8, 0.7, 0.62), 0.02, 28)
	_disc(Vector2.ZERO, 4.4, Color(0.9, 0.8, 0.7), 0.026, 24)
	_part(self, MF.torus_mesh(6.75, 7.0, 44, 4), Color(0.56, 0.46, 0.62), Vector3(0, 0.04, 0))
	_part(self, MF.torus_mesh(10.7, 11.0, 48, 4), Color(0.55, 0.45, 0.5), Vector3(0, 0.035, 0))
	# Radios decorativos de la plaza
	for i in 8:
		var ang := float(i) * TAU / 8.0 + 0.39
		var c := Color(0.6, 0.5, 0.58)
		_part(self, MF.box_mesh(Vector3(0.2, 0.02, 3.2)), c, Vector3(sin(ang) * 6.05, 0.03, cos(ang) * 6.05), Vector3(0, ang, 0))

	# Gran Árbol de la Luna en el centro
	var tree_pos := Vector3(0.0, 0.0, -2.5)
	var trunk := Color(0.36, 0.26, 0.36)
	_part(self, MF.cyl_mesh(0.72, 1.05, 3.4, 10), trunk, tree_pos + Vector3(0, 1.7, 0))
	for i in 5:
		var ang := float(i) * TAU / 5.0
		_part(self, MF.cyl_mesh(0.2, 0.42, 1.9, 7), trunk, tree_pos + Vector3(sin(ang) * 0.75, 3.15, cos(ang) * 0.75), Vector3(cos(ang) * 0.55, 0, -sin(ang) * 0.55))
	var leaf_a := Color(0.33, 0.25, 0.6)
	var leaf_b := Color(0.48, 0.3, 0.72)
	var leaf_c := Color(0.28, 0.46, 0.68)
	_part(self, MF.sphere_mesh(2.5, 12, 6), leaf_a, tree_pos + Vector3(0, 5.2, 0), Vector3.ZERO, Vector3(1.0, 0.82, 1.0))
	_part(self, MF.sphere_mesh(1.8, 10, 5), leaf_b, tree_pos + Vector3(1.9, 4.75, 0.5), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	_part(self, MF.sphere_mesh(1.7, 10, 5), leaf_c, tree_pos + Vector3(-1.85, 4.6, -0.4), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	_part(self, MF.sphere_mesh(1.45, 10, 5), leaf_b, tree_pos + Vector3(0.2, 4.35, 1.75), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	# Orbe lunar y farolillos colgantes
	_part(self, MF.sphere_mesh(0.46, 12, 6), Color(1.0, 0.93, 0.74), tree_pos + Vector3(0, 5.55, -0.3), Vector3.ZERO, Vector3.ONE, 2.6)
	_part(self, MF.torus_mesh(0.56, 0.66, 20, 4), Color(1.0, 0.82, 0.42), tree_pos + Vector3(0, 5.55, -0.3), Vector3(deg_to_rad(28.0), 0, deg_to_rad(22.0)), Vector3.ONE, 1.8)
	for i in 4:
		var ang := float(i) * TAU / 4.0 + 0.4
		var lp := tree_pos + Vector3(sin(ang) * 2.35, 3.85 + 0.25 * float(i % 2), cos(ang) * 2.35)
		_part(self, MF.cyl_mesh(0.02, 0.02, 0.8, 4), Color(0.2, 0.15, 0.3), lp + Vector3(0, 0.5, 0))
		_part(self, MF.sphere_mesh(0.2, 8, 4), Color(1.0, 0.8, 0.45), lp, Vector3.ZERO, Vector3(1.0, 1.25, 1.0), 2.4)
		if not _low_q:
			var l := EnvKit.add_omni(self, lp, Color(1.0, 0.72, 0.45), 1.1, 7.0, false)
			_flicker.append({"light": l, "base": 1.1, "speed": 2.3 + float(i) * 0.4, "phase": float(i) * 1.7})
	_collider_cyl(self, tree_pos + Vector3(0, 1.8, 0), 1.1, 3.6)
	if not _low_q:
		var moon_light := EnvKit.add_omni(self, tree_pos + Vector3(0, 4.8, 0.8), Color(0.72, 0.68, 1.0), 1.5, 13.0, false)
		moon_light.name = "MoonTreeLight"
		_flicker.append({"light": moon_light, "base": 1.5, "speed": 1.1, "phase": 0.3})
		FX.ambient(self, tree_pos + Vector3(0, 3.6, 0), Color(0.88, 0.8, 1.0), Vector3(3.2, 2.2, 3.2), 20)
		FX.ambient(self, Vector3(0, 2.6, 5), Color(1.0, 0.86, 0.5), Vector3(9.0, 1.8, 7.0), 22)

	# Farolas de la plaza
	for ad in _lantern_angles():
		var ang := deg_to_rad(float(ad))
		var p := Vector3(sin(ang) * 10.3, 0.0, cos(ang) * 10.3)
		_build_lantern(p)


func _build_lantern(p: Vector3) -> void:
	var metal := Color(0.24, 0.19, 0.3)
	_part(self, MF.box_mesh(Vector3(0.46, 0.16, 0.46)), metal, p + Vector3(0, 0.08, 0))
	_part(self, MF.cyl_mesh(0.075, 0.11, 2.6, 7), metal, p + Vector3(0, 1.38, 0))
	_part(self, MF.box_mesh(Vector3(0.44, 0.07, 0.44)), metal, p + Vector3(0, 2.78, 0))
	_part(self, MF.sphere_mesh(0.2, 9, 5), Color(1.0, 0.82, 0.46), p + Vector3(0, 2.5, 0), Vector3.ZERO, Vector3(1.0, 1.25, 1.0), 2.6)
	_part(self, MF.cyl_mesh(0.0, 0.26, 0.22, 4), metal, p + Vector3(0, 2.94, 0), Vector3(0, deg_to_rad(45.0), 0))
	_collider_cyl(self, p + Vector3(0, 1.3, 0), 0.2, 2.6)
	if not _low_q:
		var l := EnvKit.add_omni(self, p + Vector3(0, 2.4, 0), Color(1.0, 0.74, 0.44), 1.5, 9.5, false)
		_flicker.append({"light": l, "base": 1.5, "speed": 2.6 + absf(sin(p.x * 1.7)), "phase": p.z * 0.9})


# ================================================================= CASAS ====
func _build_houses() -> void:
	for hd in HOUSE_SPOTS:
		var h: Dictionary = hd
		var pos: Vector3 = h["pos"]
		_house(pos, h["wall"], h["roof"], float(h["w"]), float(h["d"]), float(h["h"]))


func _house(pos: Vector3, wall_col: Color, roof_col: Color, w: float, d: float, h: float) -> void:
	var n := Node3D.new()
	n.name = "House"
	n.position = pos
	n.rotation.y = _yaw_to(pos, Vector3.ZERO)
	add_child(n)
	var wood := Color(0.38, 0.24, 0.18)
	var wood_dark := Color(0.28, 0.18, 0.14)
	var front := -d * 0.5
	_part(n, MF.box_mesh(Vector3(w + 0.3, 0.3, d + 0.3)), Color(0.5, 0.44, 0.52), Vector3(0, 0.15, 0))
	_part(n, MF.box_mesh(Vector3(w, h, d)), wall_col, Vector3(0, 0.3 + h * 0.5, 0))
	# Zócalo de piedra
	_part(n, MF.box_mesh(Vector3(w + 0.08, 0.42, d + 0.08)), wall_col.darkened(0.22), Vector3(0, 0.51, 0))
	# Vigas decorativas
	for sx in [-1.0, 1.0]:
		_part(n, MF.box_mesh(Vector3(0.16, h, 0.14)), wood, Vector3(sx * (w * 0.5 - 0.02), 0.3 + h * 0.5, front - 0.03))
		_part(n, MF.box_mesh(Vector3(0.14, h, 0.14)), wood, Vector3(sx * (w * 0.5 + 0.02), 0.3 + h * 0.5, d * 0.5 + 0.03))
	_part(n, MF.box_mesh(Vector3(w + 0.12, 0.16, 0.14)), wood, Vector3(0, 0.3 + h - 0.08, front - 0.03))
	_part(n, MF.box_mesh(Vector3(w + 0.12, 0.14, 0.12)), wood, Vector3(0, 0.3 + h * 0.52, front - 0.03))
	var roof_h := 1.45
	_part(n, MF.prism_mesh(Vector3(w + 0.8, roof_h, d + 0.8)), roof_col, Vector3(0, 0.3 + h + roof_h * 0.5, 0))
	# Tejas escalonadas y caballete
	_part(n, MF.box_mesh(Vector3(w + 0.9, 0.14, 0.26)), roof_col.darkened(0.22), Vector3(0, 0.3 + h + 0.07, front - 0.4))
	_part(n, MF.box_mesh(Vector3(w + 0.9, 0.14, 0.26)), roof_col.darkened(0.22), Vector3(0, 0.3 + h + 0.07, d * 0.5 + 0.4))
	_part(n, MF.box_mesh(Vector3(0.18, 0.16, d + 0.86)), roof_col.lightened(0.16), Vector3(0, 0.3 + h + roof_h, 0))
	# Molduras de las ventanas
	for sx in [-1.0, 1.0]:
		var wx: float = float(sx) * (w * 0.5 - 0.68)
		var wy := 0.3 + h * 0.56
		_part(n, MF.box_mesh(Vector3(0.24, 0.66, 0.08)), wood, Vector3(wx, wy, front - 0.04))
		_part(n, MF.box_mesh(Vector3(0.56, 0.24, 0.08)), wood, Vector3(wx, wy, front - 0.04))
		_part(n, MF.box_mesh(Vector3(0.2, 0.2, 0.06)), Color(1.0, 0.86, 0.55), Vector3(wx, wy, front - 0.055), Vector3.ZERO, Vector3.ONE, 1.8)
		# Ventana lateral
		_part(n, MF.box_mesh(Vector3(0.07, 0.6, 0.62)), wood, Vector3(float(sx) * (w * 0.5 + 0.04), wy, 0.0))
		_part(n, MF.box_mesh(Vector3(0.06, 0.44, 0.46)), Color(1.0, 0.86, 0.55), Vector3(float(sx) * (w * 0.5 + 0.06), wy, 0.0), Vector3.ZERO, Vector3.ONE, 1.6)
		# Jardinera con flores bajo la ventana frontal
		_part(n, MF.box_mesh(Vector3(0.7, 0.16, 0.22)), wood_dark, Vector3(wx, wy - 0.48, front - 0.14))
		_part(n, MF.sphere_mesh(0.12, 6, 3), Color(0.32, 0.58, 0.32), Vector3(wx, wy - 0.36, front - 0.14), Vector3.ZERO, Vector3(2.6, 0.7, 1.0))
		for k in 3:
			var fc := Color(1.0, 0.62, 0.76) if (k + int(sx + 1.0)) % 2 == 0 else Color(1.0, 0.86, 0.42)
			_part(n, MF.sphere_mesh(0.075, 6, 3), fc, Vector3(wx - 0.24 + float(k) * 0.24, wy - 0.27, front - 0.16), Vector3.ZERO, Vector3(1.0, 0.7, 1.0), 0.3)
	# Puerta con marco, escalón y farolillo
	var door_col := wood.lightened(0.08)
	_part(n, MF.box_mesh(Vector3(1.12, 1.74, 0.1)), wood_dark, Vector3(0, 0.3 + 0.87, front - 0.02))
	_part(n, MF.box_mesh(Vector3(0.9, 1.58, 0.12)), door_col, Vector3(0, 0.3 + 0.79, front - 0.06))
	_part(n, MF.box_mesh(Vector3(0.08, 1.58, 0.13)), wood_dark, Vector3(0, 0.3 + 0.79, front - 0.065))
	for sx in [-1.0, 1.0]:
		_part(n, MF.sphere_mesh(0.045, 6, 3), Color(1.0, 0.82, 0.4), Vector3(float(sx) * 0.24, 0.3 + 0.82, front - 0.14), Vector3.ZERO, Vector3.ONE, 1.6)
	_part(n, MF.box_mesh(Vector3(1.35, 0.16, 0.62)), Color(0.58, 0.52, 0.6), Vector3(0, 0.08, front - 0.36))
	_part(n, MF.box_mesh(Vector3(1.12, 0.14, 0.4)), Color(0.66, 0.6, 0.68), Vector3(0, 0.22, front - 0.24))
	_part(n, MF.box_mesh(Vector3(0.3, 0.06, 0.1)), wood_dark, Vector3(0.92, 0.3 + h * 0.72, front - 0.1))
	_part(n, MF.sphere_mesh(0.13, 8, 4), Color(1.0, 0.82, 0.46), Vector3(0.92, 0.3 + h * 0.72 - 0.14, front - 0.1), Vector3.ZERO, Vector3(1.0, 1.2, 1.0), 2.4)
	if not _low_q:
		var door_light := EnvKit.add_omni(n, Vector3(0.92, 0.3 + h * 0.72 - 0.14, front - 0.55), Color(1.0, 0.76, 0.46), 1.1, 5.5, false)
		_flicker.append({"light": door_light, "base": 1.1, "speed": 2.2, "phase": pos.x + pos.z})
	# Chimenea
	_part(n, MF.box_mesh(Vector3(0.46, 1.3, 0.46)), Color(0.52, 0.38, 0.36), Vector3(w * 0.25, 0.3 + h + 0.95, d * 0.1))
	_part(n, MF.box_mesh(Vector3(0.58, 0.14, 0.58)), Color(0.4, 0.3, 0.32), Vector3(w * 0.25, 0.3 + h + 1.64, d * 0.1))
	_collider_box(n, Vector3(0, (0.3 + h + 1.2) * 0.5, 0), Vector3(w + 0.3, 0.3 + h + 1.2, d + 0.3))


# ================================================================== LAGO ====
func _build_lake() -> void:
	_disc(LAKE_CENTER, 11.4, Color(0.84, 0.76, 0.56), 0.016, 34)
	_disc(LAKE_CENTER, 10.1, Color(0.66, 0.6, 0.46), 0.022, 32)
	# Lecho del lago en anillos concéntricos: el agua es translúcida y deja ver la profundidad.
	_part(self, MF.cyl_mesh(8.95, 8.95, 0.03, 40), Color(0.22, 0.62, 0.54), Vector3(LAKE_CENTER.x, 0.046, LAKE_CENTER.y))
	_part(self, MF.cyl_mesh(7.2, 7.2, 0.03, 36), Color(0.17, 0.5, 0.62), Vector3(LAKE_CENTER.x, 0.056, LAKE_CENTER.y))
	_part(self, MF.cyl_mesh(5.4, 5.4, 0.03, 32), Color(0.12, 0.36, 0.64), Vector3(LAKE_CENTER.x + 0.8, 0.066, LAKE_CENTER.y - 0.6))
	_part(self, MF.cyl_mesh(3.4, 3.4, 0.03, 26), Color(0.08, 0.25, 0.54), Vector3(LAKE_CENTER.x + 0.8, 0.076, LAKE_CENTER.y - 0.6))
	_part(self, MF.cyl_mesh(1.6, 1.6, 0.03, 20), Color(0.06, 0.17, 0.44), Vector3(LAKE_CENTER.x + 0.8, 0.086, LAKE_CENTER.y - 0.6))
	# Piedrecitas y algas en el fondo
	for i in 12:
		var ang0 := _rng.randf_range(0.0, TAU)
		var d0 := _rng.randf_range(2.0, 7.6)
		var sp := Vector3(LAKE_CENTER.x + cos(ang0) * d0, 0.1, LAKE_CENTER.y + sin(ang0) * d0)
		var sr := _rng.randf_range(0.16, 0.34)
		_part(self, MF.sphere_mesh(sr, 7, 3), Color(0.32, 0.46, 0.6) if i % 2 == 0 else Color(0.2, 0.4, 0.46), sp, Vector3.ZERO, Vector3(1.2, 0.45, 1.0))
	# Superficie del agua (translúcida) + brillo
	_water = MeshInstance3D.new()
	_water.name = "Water"
	_water.mesh = MF.cyl_mesh(8.95, 8.95, 0.02, 44)
	_water.material_override = MF.alpha_mat(Color(0.26, 0.74, 0.97, 0.4), 0.1, true)
	_water.position = Vector3(LAKE_CENTER.x, _water_base_y, LAKE_CENTER.y)
	add_child(_water)
	var sheen := MeshInstance3D.new()
	sheen.name = "WaterSheen"
	sheen.mesh = MF.cyl_mesh(8.95, 8.95, 0.012, 44)
	sheen.material_override = MF.alpha_mat(Color(0.62, 0.92, 1.0, 0.16), 0.25, true)
	sheen.position = Vector3(LAKE_CENTER.x, _water_base_y + 0.011, LAKE_CENTER.y)
	add_child(sheen)
	# Anillo de espuma en la orilla
	_part(self, MF.torus_mesh(8.66, 8.98, 52, 4), Color(0.88, 0.97, 1.0), Vector3(LAKE_CENTER.x, _water_base_y + 0.02, LAKE_CENTER.y), Vector3.ZERO, Vector3.ONE, 0.55)
	# Nenúfares
	for i in 8:
		var ang := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(1.8, 7.2)
		var p := Vector3(LAKE_CENTER.x + cos(ang) * d, _water_base_y + 0.035, LAKE_CENTER.y + sin(ang) * d)
		var r := _rng.randf_range(0.4, 0.68)
		_part(self, MF.cyl_mesh(r, r, 0.025, 10), Color(0.3, 0.66, 0.42), p, Vector3(0, _rng.randf_range(0.0, TAU), 0))
		if i % 3 == 0:
			_part(self, MF.sphere_mesh(0.14, 7, 4), Color(1.0, 0.68, 0.82), p + Vector3(0.1, 0.1, 0.05), Vector3.ZERO, Vector3(1.0, 0.75, 1.0), 0.3)
	# Juncos en la orilla
	for i in 22:
		var ang := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(9.7, 10.6)
		var base := Vector3(LAKE_CENTER.x + cos(ang) * d, 0.0, LAKE_CENTER.y + sin(ang) * d)
		var h := _rng.randf_range(1.0, 1.9)
		for k in 3:
			var off := Vector3(_rng.randf_range(-0.28, 0.28), 0.0, _rng.randf_range(-0.28, 0.28))
			_part(self, MF.cyl_mesh(0.035, 0.05, h, 5), Color(0.3, 0.56, 0.34), base + off + Vector3(0, h * 0.5, 0), Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)))
			_part(self, MF.cyl_mesh(0.06, 0.06, 0.26, 5), Color(0.52, 0.34, 0.2), base + off + Vector3(0, h + 0.1, 0))
	# Piedras junto al agua
	for i in 10:
		var ang := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(10.2, 11.3)
		var r := _rng.randf_range(0.3, 0.62)
		_part(self, MF.sphere_mesh(r, 8, 4), Color(0.5, 0.5, 0.62), Vector3(LAKE_CENTER.x + cos(ang) * d, r * 0.25, LAKE_CENTER.y + sin(ang) * d), Vector3(0, _rng.randf_range(0.0, TAU), 0), Vector3(1.15, 0.62, 0.95))
	# Destellos y luciérnagas sobre el agua
	if not _low_q:
		FX.ambient(self, Vector3(LAKE_CENTER.x, 0.9, LAKE_CENTER.y), Color(0.78, 0.95, 1.0), Vector3(7.5, 0.5, 7.5), 16, 0.85)


## Río que baja del lago hacia el sur, vadeable, con orillas, piedras y juncos.
func _build_river() -> void:
	var mud := Color(0.52, 0.44, 0.34)
	for i in RIVER_POINTS.size() - 1:
		var a: Vector2 = RIVER_POINTS[i]
		var b: Vector2 = RIVER_POINTS[i + 1]
		var mid := (a + b) * 0.5
		var diff := b - a
		var length := diff.length() + 1.6
		var yaw := atan2(diff.x, diff.y)
		_part(self, MF.box_mesh(Vector3(RIVER_WIDTH + 3.2, 0.03, length)), Color(0.3, 0.5, 0.3), Vector3(mid.x, 0.02, mid.y), Vector3(0, yaw, 0))
		_part(self, MF.box_mesh(Vector3(RIVER_WIDTH + 1.9, 0.03, length)), mud, Vector3(mid.x, 0.032, mid.y), Vector3(0, yaw, 0))
		_part(self, MF.box_mesh(Vector3(RIVER_WIDTH + 0.3, 0.03, length)), Color(0.16, 0.44, 0.58), Vector3(mid.x, 0.05, mid.y), Vector3(0, yaw, 0))
		var surf := MeshInstance3D.new()
		surf.name = "RiverWater"
		surf.mesh = MF.box_mesh(Vector3(RIVER_WIDTH - 0.2, 0.02, length))
		surf.material_override = MF.alpha_mat(Color(0.28, 0.74, 0.96, 0.46), 0.12, true)
		surf.position = Vector3(mid.x, RIVER_Y, mid.y)
		surf.rotation = Vector3(0, yaw, 0)
		add_child(surf)
	# Piedras, juncos y flores a lo largo del río
	for i in RIVER_POINTS.size() - 1:
		var a: Vector2 = RIVER_POINTS[i]
		var b: Vector2 = RIVER_POINTS[i + 1]
		var dirv := (b - a).normalized()
		var side := Vector2(-dirv.y, dirv.x)
		var length := a.distance_to(b)
		var n := int(length / 3.2)
		for k in n:
			var t := (float(k) + 0.5) / float(n)
			var pt := a.lerp(b, t)
			var sgn := 1.0 if (k + i) % 2 == 0 else -1.0
			var rp := pt + side * sgn * (RIVER_WIDTH * 0.5 + 0.85)
			var rr := 0.28 + 0.14 * float((k + i) % 3)
			_part(self, MF.sphere_mesh(rr, 8, 4), Color(0.5, 0.5, 0.62), Vector3(rp.x, rr * 0.22, rp.y), Vector3(0, float(k) * 1.3, 0), Vector3(1.15, 0.6, 0.95))
			if k % 2 == 0:
				var bp := pt - side * sgn * (RIVER_WIDTH * 0.5 + 0.55)
				for j in 2:
					var off := Vector3(-dirv.x * 0.28 * float(j), 0.0, -dirv.y * 0.28 * float(j))
					_part(self, MF.cyl_mesh(0.03, 0.045, 1.1, 5), Color(0.3, 0.56, 0.34), Vector3(bp.x, 0.55, bp.y) + off)
					_part(self, MF.cyl_mesh(0.055, 0.055, 0.22, 5), Color(0.52, 0.34, 0.2), Vector3(bp.x, 1.16, bp.y) + off)
			else:
				var fp := pt + side * sgn * (RIVER_WIDTH * 0.5 + 0.55)
				var fcol := Color(1.0, 0.86, 0.45) if k % 4 == 1 else Color(1.0, 0.62, 0.78)
				_part(self, MF.sphere_mesh(0.09, 6, 3), fcol, Vector3(fp.x, 0.18, fp.y), Vector3.ZERO, Vector3(1.0, 0.65, 1.0), 0.3)
	if not _low_q:
		FX.ambient(self, Vector3(-16.0, 0.9, 10.0), Color(0.8, 0.96, 1.0), Vector3(3.4, 0.5, 17.0), 12, 0.8)


# ================================================================ RUINAS ====
func _build_ruins() -> void:
	var c := RUINS_CENTER
	var stone_a := Color(0.42, 0.42, 0.64)
	var stone_b := Color(0.3, 0.3, 0.5)
	var stone_c := Color(0.5, 0.48, 0.72)
	_disc(Vector2(c.x, c.z), 9.2, Color(0.24, 0.24, 0.44), 0.014, 28)
	_disc(Vector2(c.x, c.z), 7.4, Color(0.32, 0.31, 0.54), 0.02, 26)
	_disc(Vector2(c.x, c.z), 3.4, Color(0.38, 0.36, 0.62), 0.026, 20)
	# Círculo mágico
	var glow_c := Color(0.45, 0.9, 1.0)
	var glow_v := Color(0.75, 0.5, 1.0)
	_part(self, MF.torus_mesh(5.7, 5.98, 44, 4), glow_v, c + Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, 2.2)
	_part(self, MF.torus_mesh(3.15, 3.36, 36, 4), glow_c, c + Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, 2.2)
	for i in 4:
		var ang := float(i) * PI * 0.25 + 0.39
		_part(self, MF.box_mesh(Vector3(0.14, 0.025, 11.0)), glow_v, c + Vector3(0, 0.045, 0), Vector3(0, ang, 0), Vector3.ONE, 1.6)
	for i in 8:
		var ang := float(i) * TAU / 8.0
		var rp := c + Vector3(sin(ang) * 4.55, 0.055, cos(ang) * 4.55)
		_part(self, MF.prism_mesh(Vector3(0.32, 0.4, 0.08)), glow_c, rp, Vector3(deg_to_rad(-90.0), ang, 0), Vector3.ONE, 2.6)

	# Pilares en anillo (algunos rotos)
	for i in 8:
		var ang := float(i) * TAU / 8.0 + 0.2
		var p := c + Vector3(sin(ang) * 7.0, 0.0, cos(ang) * 7.0)
		var broken := i % 3 == 1
		var h := 2.2 if broken else 4.4 + 0.3 * float(i % 2)
		_part(self, MF.box_mesh(Vector3(1.35, 0.5, 1.35)), stone_b, p + Vector3(0, 0.25, 0), Vector3(0, ang, 0))
		_part(self, MF.cyl_mesh(0.44, 0.52, h, 8), stone_a if i % 2 == 0 else stone_c, p + Vector3(0, 0.5 + h * 0.5, 0), Vector3(0, ang, 0))
		if broken:
			_part(self, MF.prism_mesh(Vector3(0.5, 0.7, 0.5)), glow_c, p + Vector3(0.05, 0.5 + h + 0.2, 0), Vector3(0.2, ang, 0.15), Vector3.ONE, 2.2)
		else:
			_part(self, MF.box_mesh(Vector3(1.25, 0.4, 1.25)), stone_b, p + Vector3(0, 0.5 + h + 0.2, 0), Vector3(0, ang, 0))
			_part(self, MF.torus_mesh(0.47, 0.6, 16, 4), glow_v, p + Vector3(0, 0.5 + h * 0.72, 0), Vector3.ZERO, Vector3.ONE, 1.8)
		_collider_cyl(self, p + Vector3(0, (0.5 + h) * 0.5, 0), 0.7, 0.5 + h)

	# Obelisco central con cristal flotante
	_part(self, MF.cyl_mesh(1.05, 1.25, 0.5, 12), stone_b, c + Vector3(0, 0.25, 0))
	_part(self, MF.cyl_mesh(0.7, 0.9, 1.3, 10), stone_a, c + Vector3(0, 1.15, 0))
	_part(self, MF.box_mesh(Vector3(1.7, 0.22, 1.7)), stone_c, c + Vector3(0, 1.9, 0))
	var crystal := Node3D.new()
	crystal.position = c + Vector3(0, 3.9, 0)
	add_child(crystal)
	_part(crystal, MF.prism_mesh(Vector3(0.95, 2.1, 0.95)), Color(0.5, 0.9, 1.0), Vector3.ZERO, Vector3(0, 0.78, 0), Vector3.ONE, 2.6)
	_part(crystal, MF.prism_mesh(Vector3(0.6, 1.3, 0.6)), Color(0.85, 0.62, 1.0), Vector3(0, -1.6, 0), Vector3(PI, 0.3, 0), Vector3.ONE, 2.6)
	_part(crystal, MF.torus_mesh(1.25, 1.45, 24, 4), Color(1.0, 0.82, 0.44), Vector3.ZERO, Vector3(deg_to_rad(72.0), 0, deg_to_rad(18.0)), Vector3.ONE, 2.2)
	_floaters.append({"node": crystal, "base_y": c.y + 3.9, "amp": 0.28, "speed": 1.4, "phase": 0.0, "spin": true})
	_collider_cyl(self, c + Vector3(0, 1.1, 0), 1.15, 2.2)
	if not _low_q:
		var rl := EnvKit.add_omni(self, c + Vector3(0, 4.2, 1.5), Color(0.55, 0.72, 1.0), 2.4, 16.0, false)
		_flicker.append({"light": rl, "base": 2.4, "speed": 1.6, "phase": 1.1})
		FX.ambient(self, c + Vector3(0, 2.6, 0), Color(0.6, 0.86, 1.0), Vector3(6.0, 2.2, 6.0), 22)
	# Cristales sueltos
	for i in 7:
		var ang := float(i) * TAU / 7.0 + 0.5
		var d := 2.6 + 0.55 * float(i % 3)
		var p := c + Vector3(sin(ang) * d, 0.0, cos(ang) * d)
		var h := _rng.randf_range(0.8, 1.6)
		var col := glow_c if i % 2 == 0 else glow_v
		_part(self, MF.prism_mesh(Vector3(0.42, h, 0.42)), col, p + Vector3(0, h * 0.42, 0), Vector3(_rng.randf_range(-0.22, 0.22), ang, _rng.randf_range(-0.22, 0.22)), Vector3.ONE, 2.3)
	# Bloques caídos
	for i in 6:
		var ang := float(i) * TAU / 6.0 + 0.15
		var d := _rng.randf_range(8.0, 9.2)
		var p := c + Vector3(sin(ang) * d, 0.0, cos(ang) * d)
		_part(self, MF.box_mesh(Vector3(_rng.randf_range(0.9, 1.6), 0.5, _rng.randf_range(0.7, 1.2))), stone_b, p + Vector3(0, 0.22, 0), Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.15, 0.15)))


# ================================================== BOSQUE / NATURALEZA ====
func _blocked(x: float, z: float, margin: float = 0.0) -> bool:
	var p := Vector2(x, z)
	if p.length() > BOUNDS_RADIUS + 1.5 - margin:
		return true
	if p.length() < 13.8 + margin:
		return true
	if p.distance_to(LAKE_CENTER) < 12.0 + margin:
		return true
	if p.distance_to(Vector2(RUINS_CENTER.x, RUINS_CENTER.z)) < 9.4 + margin:
		return true
	if _river_distance(p) < RIVER_WIDTH * 0.5 + 1.7 + margin:
		return true
	if absf(x) < 3.6 + margin and z < 1.0 and z > -20.5:
		return true
	if absf(z) < 3.0 + margin and x > 11.0:
		return true
	if absf(z - 0.055 * x) < 3.0 + margin and x < -11.0:
		return true
	if _dist_to_segment(p, Vector2(6.0, -5.0), Vector2(31.5, -30.0)) < 3.0 + margin:
		return true
	for rv in _reserved:
		var rp: Vector3 = rv
		if p.distance_to(Vector2(rp.x, rp.z)) < rp.y + margin:
			return true
	return false


func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _tree_free(x: float, z: float, min_dist: float) -> bool:
	for tp in _tree_points:
		var v: Vector2 = tp
		if Vector2(x, z).distance_to(v) < min_dist:
			return false
	return true


func _build_nature() -> void:
	# Bosque Susurrante (este) + anillo exterior
	var placed := 0
	var attempts := 0
	while placed < 46 and attempts < 600:
		attempts += 1
		var ang := _rng.randf_range(0.0, TAU)
		var d := sqrt(_rng.randf_range(0.0, 1.0)) * 15.5
		var x := 31.0 + cos(ang) * d
		var z := 7.0 + sin(ang) * d
		if _blocked(x, z, 1.0) or not _tree_free(x, z, 3.1):
			continue
		var roll := _rng.randf()
		var kind := 0 if roll < 0.45 else (1 if roll < 0.82 else 2)
		_tree(Vector3(x, 0, z), _rng.randf_range(0.85, 1.3), kind)
		_tree_points.append(Vector2(x, z))
		placed += 1
	placed = 0
	attempts = 0
	while placed < 30 and attempts < 700:
		attempts += 1
		var ang := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(24.0, BOUNDS_RADIUS + 1.0)
		var x := cos(ang) * d
		var z := sin(ang) * d
		if _blocked(x, z, 1.2) or not _tree_free(x, z, 4.2):
			continue
		var roll := _rng.randf()
		var kind := 0 if roll < 0.58 else (1 if roll < 0.9 else 2)
		_tree(Vector3(x, 0, z), _rng.randf_range(0.95, 1.45), kind)
		_tree_points.append(Vector2(x, z))
		placed += 1

	# Rocas y arbustos
	var rock_cols := [Color(0.5, 0.48, 0.62), Color(0.42, 0.42, 0.55), Color(0.56, 0.52, 0.62)]
	placed = 0
	attempts = 0
	while placed < 30 and attempts < 400:
		attempts += 1
		var ang := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(14.0, BOUNDS_RADIUS)
		var x := cos(ang) * d
		var z := sin(ang) * d
		if _blocked(x, z, 0.6) or not _tree_free(x, z, 1.6):
			continue
		var r := _rng.randf_range(0.32, 0.85)
		_part(self, MF.sphere_mesh(r, 8, 4), rock_cols[placed % rock_cols.size()], Vector3(x, r * 0.22, z), Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.15, 0.15)), Vector3(1.15, 0.62, 0.95))
		if r > 0.62:
			_collider_cyl(self, Vector3(x, 0.3, z), r * 0.75, 0.7)
		placed += 1
	placed = 0
	attempts = 0
	while placed < 24 and attempts < 400:
		attempts += 1
		var ang := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(14.0, BOUNDS_RADIUS)
		var x := cos(ang) * d
		var z := sin(ang) * d
		if _blocked(x, z, 0.6) or not _tree_free(x, z, 1.4):
			continue
		var s := _rng.randf_range(0.55, 1.05)
		_part(self, MF.sphere_mesh(0.62, 8, 4), Color(0.26, 0.5, 0.28), Vector3(x, 0.3 * s, z), Vector3.ZERO, Vector3(s, s * 0.78, s))
		_part(self, MF.sphere_mesh(0.44, 8, 4), Color(0.34, 0.6, 0.32), Vector3(x + 0.45 * s, 0.24 * s, z - 0.2 * s), Vector3.ZERO, Vector3(s, s * 0.75, s))
		placed += 1

	# Luciérnagas del bosque
	if not _low_q:
		FX.ambient(self, Vector3(31, 2.6, 7), Color(0.86, 1.0, 0.55), Vector3(13.0, 2.2, 13.0), 26)
		FX.ambient(self, Vector3(-29, 1.6, -21), Color(0.6, 0.9, 1.0), Vector3(8.0, 1.2, 8.0), 14)


func _tree(pos: Vector3, s: float, kind: int) -> void:
	var trunk_col := Color(0.43, 0.29, 0.2)
	if kind == 2:
		trunk_col = Color(0.4, 0.26, 0.24)
	elif kind == 1:
		trunk_col = Color(0.38, 0.3, 0.24)
	_part(self, MF.cyl_mesh(0.26 * s, 0.4 * s, 1.9 * s, 7), trunk_col, pos + Vector3(0, 0.95 * s, 0))
	if kind == 0:
		_part(self, MF.cyl_mesh(0.0, 1.42 * s, 2.1 * s, 7), Color(0.15, 0.4, 0.3), pos + Vector3(0, 2.8 * s, 0))
		_part(self, MF.cyl_mesh(0.0, 1.1 * s, 1.9 * s, 7), Color(0.2, 0.47, 0.32), pos + Vector3(0, 4.05 * s, 0))
		_part(self, MF.cyl_mesh(0.0, 0.78 * s, 1.6 * s, 7), Color(0.26, 0.54, 0.35), pos + Vector3(0, 5.15 * s, 0))
	elif kind == 1:
		_part(self, MF.sphere_mesh(1.38 * s, 9, 5), Color(0.27, 0.54, 0.3), pos + Vector3(0, 3.25 * s, 0), Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
		_part(self, MF.sphere_mesh(1.0 * s, 8, 4), Color(0.34, 0.62, 0.32), pos + Vector3(0.82 * s, 2.8 * s, 0.3 * s))
		_part(self, MF.sphere_mesh(0.95 * s, 8, 4), Color(0.22, 0.48, 0.29), pos + Vector3(-0.74 * s, 2.95 * s, -0.36 * s))
	else:
		_part(self, MF.sphere_mesh(1.3 * s, 9, 5), Color(0.93, 0.52, 0.2), pos + Vector3(0, 3.2 * s, 0), Vector3.ZERO, Vector3(1.0, 0.88, 1.0))
		_part(self, MF.sphere_mesh(0.92 * s, 8, 4), Color(0.98, 0.7, 0.26), pos + Vector3(0.76 * s, 2.8 * s, 0.26 * s))
		_part(self, MF.sphere_mesh(0.86 * s, 8, 4), Color(0.85, 0.36, 0.22), pos + Vector3(-0.66 * s, 2.9 * s, -0.3 * s))
	_collider_cyl(self, pos + Vector3(0, 1.1 * s, 0), 0.44 * s, 2.2 * s)


# ================================================================ DECOR ====
func _build_decor() -> void:
	# Bancos de madera mirando al centro de la plaza (lejos de NPCs, carteles y farolas).
	for ad in [86.0, 118.0, 212.0]:
		var ang := deg_to_rad(float(ad))
		_bench(Vector3(sin(ang) * 9.25, 0.0, cos(ang) * 9.25), ang)
	# Macizos de arbustos con flores alrededor de la plaza y los caminos.
	var bush_spots := [Vector2(-13.2, 3.9), Vector2(5.6, 12.6), Vector2(-4.6, 12.8), Vector2(13.9, 2.7), Vector2(8.6, 12.4), Vector2(-6.4, -13.6), Vector2(8.8, -13.2)]
	for bs in bush_spots:
		var b: Vector2 = bs
		if _blocked(b.x, b.y, 0.3) or not _tree_free(b.x, b.y, 2.2):
			continue
		_bush(Vector3(b.x, 0.0, b.y), 1.0)
	# Arbustos y setas por el bosque
	var placed := 0
	var attempts := 0
	while placed < 10 and attempts < 160:
		attempts += 1
		var x := _rng.randf_range(19.0, 43.0)
		var z := _rng.randf_range(-9.0, 22.0)
		if _blocked(x, z, 0.4) or not _tree_free(x, z, 2.0):
			continue
		_bush(Vector3(x, 0.0, z), _rng.randf_range(0.72, 1.05))
		placed += 1
	placed = 0
	attempts = 0
	while placed < 16 and attempts < 220:
		attempts += 1
		var ang2 := _rng.randf_range(0.0, TAU)
		var d2 := _rng.randf_range(13.5, 30.0)
		var mx := cos(ang2) * d2
		var mz := sin(ang2) * d2
		if _blocked(mx, mz, 0.5) or not _tree_free(mx, mz, 1.4):
			continue
		_mushroom(Vector3(mx, 0.0, mz), _rng.randf_range(0.75, 1.35))
		if placed % 3 == 0:
			_mushroom(Vector3(mx + 0.34, 0.0, mz - 0.22), _rng.randf_range(0.5, 0.8))
		placed += 1
	# Flores silvestres extra por todo el mapa
	var flower_cols := [Color(1.0, 0.86, 0.4), Color(1.0, 0.6, 0.75), Color(0.95, 0.95, 1.0), Color(0.72, 0.6, 1.0), Color(1.0, 0.55, 0.4)]
	placed = 0
	attempts = 0
	while placed < 60 and attempts < 400:
		attempts += 1
		var ang3 := _rng.randf_range(0.0, TAU)
		var d3 := _rng.randf_range(13.4, 46.0)
		var fx := cos(ang3) * d3
		var fz := sin(ang3) * d3
		if _blocked(fx, fz, 0.3):
			continue
		var fc: Color = flower_cols[placed % flower_cols.size()]
		_part(self, MF.sphere_mesh(0.09, 6, 3), fc, Vector3(fx, 0.14, fz), Vector3.ZERO, Vector3(1.0, 0.65, 1.0), 0.35)
		_part(self, MF.cyl_mesh(0.02, 0.025, 0.16, 4), Color(0.24, 0.5, 0.26), Vector3(fx, 0.08, fz))
		placed += 1
	# Mariposas de colores sobre la plaza y el bosque
	if not _low_q:
		FX.ambient(self, Vector3(31.0, 1.8, 7.0), Color(1.0, 0.82, 0.5), Vector3(12.0, 1.4, 12.0), 14, 0.55)
		FX.ambient(self, Vector3(0.0, 1.6, 8.0), Color(0.92, 0.7, 1.0), Vector3(8.0, 1.2, 5.0), 12, 0.5)


func _bench(p: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.name = "Bench"
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	var wood := Color(0.62, 0.42, 0.26)
	var wood_d := Color(0.46, 0.3, 0.2)
	var metal := Color(0.22, 0.2, 0.28)
	_part(n, MF.box_mesh(Vector3(1.7, 0.1, 0.5)), wood, Vector3(0, 0.48, 0))
	_part(n, MF.box_mesh(Vector3(1.7, 0.08, 0.12)), wood_d, Vector3(0, 0.48, 0.22))
	for sx in [-1.0, 1.0]:
		_part(n, MF.box_mesh(Vector3(0.12, 0.48, 0.44)), metal, Vector3(float(sx) * 0.68, 0.24, 0))
		_part(n, MF.box_mesh(Vector3(0.12, 0.62, 0.1)), metal, Vector3(float(sx) * 0.68, 0.76, 0.24))
		_part(n, MF.box_mesh(Vector3(0.14, 0.08, 0.56)), metal, Vector3(float(sx) * 0.68, 0.52, 0.0))
	for row in 2:
		_part(n, MF.box_mesh(Vector3(1.7, 0.16, 0.08)), wood, Vector3(0, 0.68 + 0.2 * float(row), 0.27), Vector3(deg_to_rad(-8.0), 0, 0))
	_collider_box(n, Vector3(0, 0.42, 0), Vector3(1.8, 0.9, 0.62))


func _bush(p: Vector3, s: float) -> void:
	var greens := [Color(0.24, 0.48, 0.28), Color(0.3, 0.56, 0.3), Color(0.2, 0.42, 0.3)]
	_part(self, MF.sphere_mesh(0.66 * s, 9, 5), greens[_rng.randi_range(0, 2)], p + Vector3(0, 0.42 * s, 0), Vector3.ZERO, Vector3(1.0, 0.82, 1.0))
	_part(self, MF.sphere_mesh(0.48 * s, 8, 4), greens[_rng.randi_range(0, 2)], p + Vector3(0.46 * s, 0.34 * s, -0.18 * s), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
	_part(self, MF.sphere_mesh(0.44 * s, 8, 4), greens[_rng.randi_range(0, 2)], p + Vector3(-0.42 * s, 0.3 * s, 0.2 * s), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
	var cols := [Color(1.0, 0.64, 0.78), Color(1.0, 0.86, 0.45), Color(0.86, 0.76, 1.0), Color(1.0, 0.98, 0.92)]
	for i in 5:
		var fa := _rng.randf_range(0.0, TAU)
		var fd := _rng.randf_range(0.2, 0.62) * s
		var fc: Color = cols[i % cols.size()]
		_part(self, MF.sphere_mesh(0.1, 6, 3), fc, p + Vector3(cos(fa) * fd, 0.72 * s + sin(fa * 2.0) * 0.08, sin(fa) * fd), Vector3.ZERO, Vector3(1.0, 0.7, 1.0), 0.35)
	_collider_cyl(self, p + Vector3(0, 0.4, 0), 0.62 * s, 0.8)


func _mushroom(p: Vector3, s: float) -> void:
	_part(self, MF.cyl_mesh(0.07 * s, 0.1 * s, 0.34 * s, 6), Color(0.94, 0.9, 0.82), p + Vector3(0, 0.17 * s, 0))
	_part(self, MF.sphere_mesh(0.24 * s, 8, 4), Color(0.86, 0.32, 0.3), p + Vector3(0, 0.36 * s, 0), Vector3.ZERO, Vector3(1.0, 0.55, 1.0), 0.25)
	_part(self, MF.sphere_mesh(0.05 * s, 5, 3), Color(1.0, 0.96, 0.9), p + Vector3(0.1 * s, 0.47 * s, 0.06 * s), Vector3.ZERO, Vector3(1.0, 0.5, 1.0), 0.4)


# ========================================================== INTERACTUABLES ====
func _build_interactables() -> void:
	# NPCs
	for k in ["guide", "merchant", "guardian", "kitten"]:
		var p: Vector3 = NPC_POS[k]
		var it := _add_interactable("npc", k, p, {"npc": k})
		markers.append({"id": "npc_%s" % k, "pos": p, "color": Color(0.55, 0.8, 1.0) if k != "merchant" else Color(1.0, 0.82, 0.4), "size": 5.5, "shape": "dot"})
		if k == "kitten":
			it.radius = 2.6
	# Carteles
	for s in SIGN_DATA:
		var sp: Vector3 = s["pos"]
		_add_interactable("sign", str(s["zone"]), sp, {"zone": str(s["zone"])})
	# Cofres
	for i in Catalog.CHESTS.size():
		var c: Dictionary = Catalog.CHESTS[i]
		var cp: Vector3 = c["pos"]
		var opened := GameData.opened_chests.has(i)
		_add_interactable("chest", "chest_%d" % i, cp, {"index": i, "reward": int(c["reward"]), "opened": opened})
		markers.append({"id": "chest_%d" % i, "pos": cp, "color": Color(1.0, 0.84, 0.4), "size": 5.0, "shape": "square", "hidden": opened})
	# Portal
	var portal := Interactable.new()
	portal.name = "Portal"
	portal.position = PORTAL_POS
	add_child(portal)
	portal.setup("portal", "portal", {})
	interactables.append(portal)
	markers.append({"id": "portal_pos", "pos": PORTAL_POS, "color": Color(0.72, 0.48, 1.0), "size": 9.0, "shape": "ring"})
	# Orbes guía flotantes sobre los NPCs importantes
	for k in ["guide", "merchant", "guardian"]:
		var p: Vector3 = NPC_POS[k]
		var orb := Node3D.new()
		orb.position = p + Vector3(0, 2.55 if k != "guardian" else 3.15, 0)
		add_child(orb)
		_part(orb, MF.sphere_mesh(0.14, 8, 4), Color(1.0, 0.82, 0.42), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 2.6)
		_part(orb, MF.torus_mesh(0.2, 0.26, 14, 4), Color(1.0, 0.82, 0.42), Vector3.ZERO, Vector3(deg_to_rad(90.0), 0, 0), Vector3.ONE, 1.8)
		_floaters.append({"node": orb, "base_y": orb.position.y, "amp": 0.14, "speed": 2.0 + 0.3 * marker_count(), "phase": p.x, "spin": true})


func marker_count() -> int:
	return markers.size()


func _add_interactable(kind: String, id: String, pos: Vector3, data: Dictionary = {}) -> Interactable:
	var it := Interactable.new()
	it.name = "It_%s_%s" % [kind, id]
	it.position = pos
	it.rotation.y = _yaw_to(pos, Vector3.ZERO)
	add_child(it)
	it.setup(kind, id, data)
	interactables.append(it)
	return it


# ============================================================ PLAYER + HUD ====
func _build_player_and_hud() -> void:
	player = Player.new()
	player.mode = "world"
	player.fx_root = self
	player.bounds_radius = BOUNDS_RADIUS
	player.bounds_center = Vector3.ZERO
	# Cuerpos de agua: lago (vadeo en la orilla, natación en el centro) y río vadeable.
	player.water_shapes = [
		{"kind": "circle", "center": LAKE_CENTER, "radius": 8.95, "deep_radius": 5.2, "deep_offset": Vector2(0.8, -0.6), "y": WATER_Y + 0.03},
		{"kind": "segment", "a": RIVER_POINTS[0], "b": RIVER_POINTS[1], "radius": RIVER_WIDTH * 0.5, "y": RIVER_Y + 0.035, "max_depth": 0.42},
		{"kind": "segment", "a": RIVER_POINTS[1], "b": RIVER_POINTS[2], "radius": RIVER_WIDTH * 0.5, "y": RIVER_Y + 0.035, "max_depth": 0.48},
		{"kind": "segment", "a": RIVER_POINTS[2], "b": RIVER_POINTS[3], "radius": RIVER_WIDTH * 0.5, "y": RIVER_Y + 0.035, "max_depth": 0.42},
	]
	add_child(player)
	player.place_at(PLAYER_START, 0.0, 0.0)

	hud = Hud.new()
	add_child(hud)
	hud.setup(player, "world", markers, 40.0)
	hud.attack_pressed.connect(_on_attack_pressed)
	hud.dodge_pressed.connect(_on_dodge_pressed)
	hud.jump_pressed.connect(_on_jump_pressed)
	hud.potion_pressed.connect(_on_potion_pressed)
	hud.interact_pressed.connect(_interact)
	hud.dialog_action.connect(_on_dialog_action)
	hud.exit_menu_requested.connect(_go_menu)


func _on_attack_pressed() -> void:
	if player != null and not hud.is_dialog_open():
		player.try_attack()


func _on_dodge_pressed() -> void:
	if player != null and not hud.is_dialog_open():
		player.try_dodge()


func _on_jump_pressed() -> void:
	if player != null and player.alive and not _leaving and not hud.is_dialog_open():
		player.try_jump()


func _on_potion_pressed() -> void:
	if player == null or not player.alive or hud.is_dialog_open():
		return
	if GameData.potion_count() <= 0:
		hud.set_banner(Loc.t("hud_no_potion"), 1.3, UiKit.DANGER)
		AudioManager.play_sfx("click", 0.02, -10.0)
		return
	if player.hp >= player.max_hp:
		return
	if player.use_potion():
		hud.set_banner(Loc.t("hud_potion_heal"), 1.1, UiKit.GREEN)


# ============================================================ INTERACCIÓN ====
func _prompt_for(it: Interactable) -> String:
	match it.kind:
		"npc":
			var name_key := str(Interactable.NPC_NAMES.get(it.id, "npc_talk"))
			return "%s: %s" % [Loc.t("npc_talk"), Loc.t(name_key)]
		"portal":
			return Loc.t("portal_locked") if _portal_lock > 0.0 else Loc.t(it.prompt_key)
		"chest":
			return Loc.t("chest_open") if not it.used else Loc.t("chest_opened")
		_:
			return Loc.t("sign_read")


func _update_focus() -> void:
	if _leaving or player == null or not player.alive or hud == null:
		return
	if hud.is_dialog_open():
		if _focus != null:
			_focus = null
			hud.clear_interact()
		return
	var best: Interactable = null
	var best_d := 1e9
	var pp := player.global_position
	for node in interactables:
		var inter := node as Interactable
		if inter == null or not is_instance_valid(inter):
			continue
		if inter.kind == "chest" and inter.used:
			continue
		var dx := inter.global_position.x - pp.x
		var dz := inter.global_position.z - pp.z
		var d := sqrt(dx * dx + dz * dz)
		if d <= inter.radius and d < best_d:
			best = inter
			best_d = d
	if best != _focus:
		_focus = best
		if _focus == null:
			hud.clear_interact()
		else:
			hud.set_interact(_prompt_for(_focus))
	elif _focus != null and _focus.kind == "portal":
		hud.set_interact(_prompt_for(_focus))


func _interact() -> void:
	if _leaving or player == null or not player.alive or hud == null:
		return
	if hud.is_dialog_open() or hud.pause_menu.is_open():
		return
	if _focus == null or not is_instance_valid(_focus):
		return
	var it := _focus
	match it.kind:
		"npc":
			_talk_npc(it)
		"chest":
			_open_chest(it)
		"portal":
			_use_portal(it)
		"sign":
			_read_sign(it)


func _talk_npc(it: Interactable) -> void:
	var npc := it.id
	var title_text := Loc.t(str(Interactable.NPC_NAMES.get(npc, "npc_talk")))
	var body := Loc.t(str(Interactable.NPC_TEXTS.get(npc, "npc_guide_text")))
	var buttons: Array = []
	match npc:
		"merchant":
			buttons.append({"id": "shop", "text": Loc.t("npc_merchant_shop"), "kind": "primary"})
			buttons.append({"id": "close", "text": Loc.t("close"), "kind": "secondary"})
		"guardian":
			buttons.append({"id": "enter_dungeon", "text": Loc.t("npc_guardian_enter"), "kind": "primary"})
			buttons.append({"id": "close", "text": Loc.t("close"), "kind": "secondary"})
	AudioManager.play_click()
	_focus = null
	hud.show_dialog(title_text, body, buttons, "interact")


func _read_sign(it: Interactable) -> void:
	var zone := it.id
	var title_key := str(Interactable.SIGN_TITLES.get(zone, "zone_plaza"))
	var body_key := str(Interactable.SIGN_TEXTS.get(zone, "sign_plaza"))
	AudioManager.play_click()
	_focus = null
	hud.show_dialog(Loc.t(title_key), Loc.t(body_key), [], "star")


func _open_chest(it: Interactable) -> void:
	if it.used:
		return
	var idx := int(it.data.get("index", -1))
	it.set_opened()
	if idx >= 0 and not GameData.opened_chests.has(idx):
		GameData.opened_chests.append(idx)
	var reward := int(it.data.get("reward", 10))
	GameData.add_money(reward)
	GameData.save_game()
	AudioManager.play_sfx("chest", 0.03, 0.0)
	FX.gold_sparkle(self, it.global_position)
	FX.burst(self, it.global_position + Vector3(0, 0.9, 0), Color(1.0, 0.86, 0.42), 16, 3.6, 0.19, 0.6, -5.0)
	hud.set_banner(Loc.t("chest_reward") % reward, 1.8, UiKit.GOLD)
	hud.set_marker_hidden("chest_%d" % idx, true)
	_focus = null
	hud.clear_interact()


func _use_portal(_it: Interactable) -> void:
	if _portal_lock > 0.0:
		AudioManager.play_sfx("click", 0.02, -6.0)
		_focus = null
		hud.show_dialog(Loc.t("zone_plaza"), Loc.t("portal_locked"), [], "star")
		return
	_enter_dungeon()


func _enter_dungeon() -> void:
	if _leaving:
		return
	_leaving = true
	if player != null:
		player.input_enabled = false
	hud.joystick.reset()
	hud.clear_interact()
	AudioManager.play_sfx("portal", 0.0, -1.0)
	FX.ring_pulse(self, PORTAL_POS + Vector3(0, 1.2, 0), Color(0.7, 0.5, 1.0), 5.0, 0.6)
	FX.burst(self, PORTAL_POS + Vector3(0, 2.2, 0.8), Color(0.72, 0.55, 1.0), 18, 4.0, 0.2, 0.6, -2.0)
	Router.change_scene(Router.DUNGEON_PATH, {})


func _on_dialog_action(action_id: String, _payload: Variant) -> void:
	match action_id:
		"shop":
			hud.hide_dialog()
			if _leaving:
				return
			_leaving = true
			if player != null:
				player.input_enabled = false
			Router.change_scene(Router.SHOP_PATH, {"from": "world"})
		"enter_dungeon":
			hud.hide_dialog()
			_enter_dungeon()
		_:
			hud.hide_dialog()


func _go_menu() -> void:
	if _leaving:
		return
	_leaving = true
	if player != null:
		player.input_enabled = false
	Router.change_scene(Router.MENU_PATH, {})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if hud != null and not hud.is_dialog_open() and not hud.pause_menu.is_open():
			get_viewport().set_input_as_handled()
			_interact()


# ================================================================= PROCESS ====
func _process(delta: float) -> void:
	_time += delta
	if _portal_lock > 0.0:
		_portal_lock = maxf(0.0, _portal_lock - delta)
	if not _intro_done and _time > 0.9 and hud != null:
		_intro_done = true
		if _portal_lock > 0.0:
			hud.set_banner(Loc.t("portal_locked"), 2.8, UiKit.GOLD)
		else:
			hud.set_banner(Loc.t("world_welcome"), 2.8, UiKit.GOLD)
	# Luces parpadeantes
	for f in _flicker:
		var fd: Dictionary = f
		var l: OmniLight3D = fd["light"]
		if is_instance_valid(l):
			l.light_energy = float(fd["base"]) * (0.86 + 0.14 * sin(_time * float(fd["speed"]) + float(fd["phase"])))
	# Objetos flotantes
	for fl in _floaters:
		var od: Dictionary = fl
		var n: Node3D = od["node"]
		if is_instance_valid(n):
			n.position.y = float(od["base_y"]) + sin(_time * float(od["speed"]) + float(od["phase"])) * float(od["amp"])
			if bool(od.get("spin", false)):
				n.rotation.y += delta * 0.8
	# Agua
	if _water != null:
		_water.position.y = _water_base_y + sin(_time * 1.3) * 0.012
		_water.rotation.y += delta * 0.05
	# Ataque / esquiva manteniendo pulsado
	if player != null and hud != null and player.alive and not hud.is_dialog_open() and not hud.pause_menu.is_open():
		if hud.is_attack_held():
			player.try_attack()
		if hud.is_dodge_held():
			player.try_dodge()
		if hud.is_jump_held():
			player.try_jump()
	_update_focus()
