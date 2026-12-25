extends Node3D
## Interior de una casa comprada: diorama caminable con 6 rincones para muebles, cocina con
## mejoras temporales, invitados y gestión del equipo (co-op offline).

const PLAYER_START := Vector3(0.0, 0.3, 3.3)
const BOUNDS_RADIUS := 17.0
const ROOM_W := 14.4
const ROOM_D := 11.2
const WALL_H := 2.95
const ROOM_CZ := -0.2
const SLOT_POS := [
	Vector3(-4.7, 0.0, -5.05), Vector3(-1.75, 0.0, -5.15), Vector3(1.75, 0.0, -5.15),
	Vector3(4.7, 0.0, -5.05), Vector3(-6.65, 0.0, -1.2), Vector3(6.65, 0.0, -1.2),
]
const SLOT_YAW := [0.0, 0.0, 0.0, 0.0, PI * 0.5, -PI * 0.5]
const GUEST_POS := [Vector3(-2.0, 0.0, 1.6), Vector3(2.0, 0.0, 1.9)]

var player: Player = null
var hud: Hud = null

var _house_id: String = ""
var _hd: Dictionary = {}
var _style: Dictionary = {}
var _env: Environment = null
var _sun: DirectionalLight3D = null
var _time: float = 0.0
var _low_q: bool = false
var _leaving: bool = false
var _furn_nodes: Array = []
var _guest_nodes: Array = []
var _pet_node: Node3D = null
var _ally_nodes: Array = []

var _ui_root: Control = null
var _panel: PanelContainer = null
var _panel_title: Label = null
var _info_label: Label = null
var _panel_list: VBoxContainer = null
var _menu_btn: Button = null
var _money_pill: PanelContainer = null
var _panel_open: bool = false
var _panel_state: String = "main"
var _panel_slot: int = 0
var _info_timer: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	_low_q = Quality.is_low(Quality.current())
	_house_id = str(Router.payload.get("id", GameData.active_house))
	if not GameData.owns_house(_house_id):
		_house_id = GameData.active_house if GameData.owns_house(GameData.active_house) else ""
		if _house_id == "" and not GameData.owned_houses.is_empty():
			_house_id = str(GameData.owned_houses[0])
		if _house_id == "":
			Router.change_scene(Router.WORLD_PATH, {})
			return
	GameData.active_house = _house_id
	_hd = Catalog.house(_house_id)
	_style = Catalog.house_style(int(_hd.get("style", 0)))
	_build_environment()
	_build_room()
	_build_pads()
	_refresh_furniture()
	_refresh_guests()
	_build_player_and_hud()
	_spawn_followers()
	_build_ui()
	AudioManager.play_music("world")
	GameData.settings_changed.connect(_apply_quality)
	GameData.changed.connect(_on_data_changed)
	Router.fade_in(0.5)
	if hud != null:
		hud.set_banner(Loc.t("house_welcome") % Loc.t(str(_hd.get("name", "house_forest_name"))), 2.6, UiKit.GOLD)


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false


# ================================================================ HELPERS ====
func _part(parent: Node, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	return MF.part(parent, mesh, color, pos, rot, scl, emission, unshaded)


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


func _style_col(key: String, fallback: Color) -> Color:
	var v: Variant = _style.get(key, fallback)
	if v is Color:
		return v as Color
	return fallback


# ============================================================ ENVIRONMENT ====
func _build_environment() -> void:
	var q := Quality.current()
	Quality.apply_viewport(get_viewport(), q)
	_env = EnvKit.make_environment(
		Color(0.2, 0.16, 0.44), Color(0.94, 0.58, 0.44), Color(0.4, 0.3, 0.36), Color(0.12, 0.1, 0.2),
		Color(1.0, 0.84, 0.68), 0.58, Color(0.86, 0.62, 0.5), 0.006, 0.75
	)
	_env.tonemap_exposure = 1.05
	Quality.apply_environment(_env, q)
	EnvKit.add_world_environment(self, _env)
	_sun = EnvKit.add_sun(self, Vector3(-48.0, 26.0, 0.0), Color(1.0, 0.86, 0.7), 1.05)
	Quality.apply_light(_sun, q)


func _apply_quality() -> void:
	if _env == null:
		return
	var q := Quality.current()
	_low_q = Quality.is_low(q)
	Quality.apply_environment(_env, q)
	Quality.apply_light(_sun, q)
	Quality.apply_viewport(get_viewport(), q)


# ================================================================== SALA ====
func _build_room() -> void:
	var wall := _style_col("wall", Color(0.93, 0.85, 0.72))
	var trim := _style_col("trim", Color(0.45, 0.3, 0.2))
	var floor_c := _style_col("floor", Color(0.62, 0.44, 0.28))
	var rug := _style_col("rug", Color(0.78, 0.34, 0.32))
	var back_z := ROOM_CZ - ROOM_D * 0.5
	var front_z := ROOM_CZ + ROOM_D * 0.5
	var half_w := ROOM_W * 0.5

	# Suelo exterior (jardín) y suelo de la casa
	_part(self, MF.cyl_mesh(46.0, 46.0, 1.0, 36), Color(0.26, 0.44, 0.26), Vector3(0, -0.9, 0))
	_collider_box(self, Vector3(0.0, -0.5, ROOM_CZ), Vector3(ROOM_W + 3.0, 1.0, ROOM_D + 3.0))
	_part(self, MF.box_mesh(Vector3(ROOM_W + 0.5, 0.2, ROOM_D + 0.5)), floor_c.darkened(0.3), Vector3(0, -0.1, ROOM_CZ))
	_part(self, MF.box_mesh(Vector3(ROOM_W, 0.04, ROOM_D)), floor_c, Vector3(0, -0.01, ROOM_CZ))
	# Tablas del suelo
	var planks := 12
	var plank_d := ROOM_D / float(planks)
	for i in planks:
		var pz := back_z + (float(i) + 0.5) * plank_d
		var pc: Color = floor_c.lightened(0.06) if i % 2 == 0 else floor_c.darkened(0.05)
		_part(self, MF.box_mesh(Vector3(ROOM_W, 0.022, plank_d - 0.045)), pc, Vector3(0, 0.011, pz))

	# Alfombra central
	_part(self, MF.box_mesh(Vector3(5.8, 0.03, 4.4)), rug.darkened(0.15), Vector3(0, 0.03, 0.1))
	_part(self, MF.box_mesh(Vector3(5.0, 0.036, 3.6)), rug, Vector3(0, 0.034, 0.1))
	_part(self, MF.box_mesh(Vector3(4.1, 0.042, 2.7)), rug.lightened(0.22), Vector3(0, 0.036, 0.1))
	_part(self, MF.box_mesh(Vector3(2.6, 0.048, 1.5)), rug.lightened(0.38), Vector3(0, 0.038, 0.1))

	# Paredes: trasera alta, laterales altas y delantera baja (corte diorama)
	var wall_parts := [
		{"pos": Vector3(0.0, WALL_H * 0.5, back_z), "size": Vector3(ROOM_W + 0.6, WALL_H, 0.3), "col": wall},
		{"pos": Vector3(-half_w, WALL_H * 0.5, ROOM_CZ), "size": Vector3(0.3, WALL_H, ROOM_D), "col": wall.darkened(0.06)},
		{"pos": Vector3(half_w, WALL_H * 0.5, ROOM_CZ), "size": Vector3(0.3, WALL_H, ROOM_D), "col": wall.darkened(0.06)},
		{"pos": Vector3(0.0, 0.32, front_z), "size": Vector3(ROOM_W + 0.3, 0.64, 0.3), "col": wall.darkened(0.1)},
	]
	for wp in wall_parts:
		var wd: Dictionary = wp
		var wpos: Vector3 = wd["pos"]
		var wsize: Vector3 = wd["size"]
		var wcol: Color = wd["col"]
		_part(self, MF.box_mesh(wsize), wcol, wpos)
		_collider_box(self, wpos, wsize)
	# Zócalos, vigas y remate superior
	_part(self, MF.box_mesh(Vector3(ROOM_W, 0.28, 0.34)), trim, Vector3(0, 0.14, back_z + 0.02))
	_part(self, MF.box_mesh(Vector3(0.34, 0.28, ROOM_D)), trim, Vector3(-half_w + 0.02, 0.14, ROOM_CZ))
	_part(self, MF.box_mesh(Vector3(0.34, 0.28, ROOM_D)), trim, Vector3(half_w - 0.02, 0.14, ROOM_CZ))
	_part(self, MF.box_mesh(Vector3(ROOM_W + 0.8, 0.2, 0.5)), trim, Vector3(0, WALL_H + 0.05, back_z))
	_part(self, MF.box_mesh(Vector3(0.5, 0.2, ROOM_D + 0.2)), trim, Vector3(-half_w, WALL_H + 0.05, ROOM_CZ))
	_part(self, MF.box_mesh(Vector3(0.5, 0.2, ROOM_D + 0.2)), trim, Vector3(half_w, WALL_H + 0.05, ROOM_CZ))
	for sx in [-1.0, 1.0]:
		_part(self, MF.box_mesh(Vector3(0.24, WALL_H, 0.36)), trim.darkened(0.12), Vector3(float(sx) * (half_w - 0.1), WALL_H * 0.5, back_z + 0.12))
		_part(self, MF.box_mesh(Vector3(0.36, WALL_H, 0.24)), trim.darkened(0.12), Vector3(float(sx) * half_w, WALL_H * 0.5, back_z + 0.1))
		_part(self, MF.box_mesh(Vector3(0.36, WALL_H, 0.24)), trim.darkened(0.12), Vector3(float(sx) * half_w, WALL_H * 0.5, front_z - 0.1))
	# Cuadro con huella sobre la pared trasera
	_part(self, MF.box_mesh(Vector3(1.5, 1.05, 0.08)), trim, Vector3(0, 2.25, back_z + 0.18))
	_part(self, MF.box_mesh(Vector3(1.28, 0.84, 0.06)), wall.lightened(0.3), Vector3(0, 2.25, back_z + 0.22))
	_part(self, MF.sphere_mesh(0.2, 10, 5), rug, Vector3(0, 2.16, back_z + 0.26), Vector3.ZERO, Vector3(1.1, 0.9, 0.35), 0.4)
	for i in 4:
		var px := -0.26 + 0.17 * float(i)
		_part(self, MF.sphere_mesh(0.075, 7, 4), rug, Vector3(px, 2.42 + 0.04 * float(i % 2), back_z + 0.26), Vector3.ZERO, Vector3(1.0, 1.0, 0.35), 0.4)

	# Plantitas decorativas junto a la fachada
	for sx2 in [-1.0, 1.0]:
		for k in 3:
			var fx := float(sx2) * (3.4 + 1.1 * float(k))
			_part(self, MF.sphere_mesh(0.28, 8, 4), Color(0.44, 0.34, 0.26), Vector3(fx, 0.12, front_z + 0.45), Vector3.ZERO, Vector3(1.0, 0.6, 0.6))
			_part(self, MF.sphere_mesh(0.2, 8, 4), [Color(1.0, 0.7, 0.8), Color(1.0, 0.88, 0.5), Color(0.72, 0.62, 1.0)][k], Vector3(fx, 0.3, front_z + 0.45), Vector3.ZERO, Vector3.ONE, 0.3)

	if not _low_q:
		EnvKit.add_omni(self, Vector3(0, 2.3, 1.2), Color(1.0, 0.86, 0.68), 0.9, 11.0, false)


func _build_pads() -> void:
	var wall := _style_col("wall", Color(0.93, 0.85, 0.72))
	var rug := _style_col("rug", Color(0.78, 0.34, 0.32))
	for i in SLOT_POS.size():
		var sp: Vector3 = SLOT_POS[i]
		var sy: float = float(SLOT_YAW[i])
		_part(self, MF.box_mesh(Vector3(1.85, 0.03, 1.35)), rug.darkened(0.2), Vector3(sp.x, 0.03, sp.z), Vector3(0, sy, 0))
		_part(self, MF.box_mesh(Vector3(1.6, 0.036, 1.1)), wall.darkened(0.12), Vector3(sp.x, 0.032, sp.z), Vector3(0, sy, 0))


# ============================================================== MUEBLES ====
func _refresh_furniture() -> void:
	for n in _furn_nodes:
		var old := n as Node
		if old != null and is_instance_valid(old):
			old.queue_free()
	_furn_nodes.clear()
	for i in Catalog.HOUSE_SLOTS:
		var fid := GameData.house_slot_item(_house_id, i)
		if fid == "":
			continue
		var sp: Vector3 = SLOT_POS[i]
		var node := Node3D.new()
		node.name = "Furn_%d_%s" % [i, fid]
		node.position = sp
		node.rotation.y = float(SLOT_YAW[i])
		add_child(node)
		_build_furniture(fid, node)
		_furn_nodes.append(node)


func _build_furniture(fid: String, n: Node3D) -> void:
	match fid:
		"sofa":
			_furn_sofa(n)
		"table":
			_furn_table(n)
		"bookshelf":
			_furn_bookshelf(n)
		"plant":
			_furn_plant(n)
		"lamp":
			_furn_lamp(n)
		"cat_tree":
			_furn_cat_tree(n)
		"fireplace":
			_furn_fireplace(n)
		"aquarium":
			_furn_aquarium(n)
		"painting":
			_furn_painting(n)


func _furn_sofa(n: Node3D) -> void:
	var trim := _style_col("trim", Color(0.45, 0.3, 0.2))
	var rug := _style_col("rug", Color(0.78, 0.34, 0.32))
	var fabric := rug.lightened(0.12)
	var fabric_d := rug.darkened(0.18)
	_part(n, MF.box_mesh(Vector3(2.1, 0.18, 0.95)), trim, Vector3(0, 0.09, 0.0))
	_part(n, MF.box_mesh(Vector3(1.9, 0.34, 0.85)), fabric, Vector3(0, 0.35, 0.02))
	_part(n, MF.box_mesh(Vector3(1.9, 0.62, 0.24)), fabric_d, Vector3(0, 0.72, -0.32))
	for sx in [-1.0, 1.0]:
		_part(n, MF.box_mesh(Vector3(0.24, 0.56, 0.9)), fabric_d, Vector3(float(sx) * 0.93, 0.5, 0.0))
		_part(n, MF.sphere_mesh(0.08, 6, 3), trim, Vector3(float(sx) * 0.86, 0.04, 0.36))
		_part(n, MF.sphere_mesh(0.08, 6, 3), trim, Vector3(float(sx) * 0.86, 0.04, -0.36))
	for cx in [-0.46, 0.46]:
		_part(n, MF.box_mesh(Vector3(0.86, 0.14, 0.72)), fabric.lightened(0.14), Vector3(float(cx), 0.55, 0.06))
	_part(n, MF.box_mesh(Vector3(0.42, 0.34, 0.14)), Color(1.0, 0.9, 0.72), Vector3(0.62, 0.76, -0.12), Vector3(0.18, -0.2, 0.15))


func _furn_table(n: Node3D) -> void:
	var trim := _style_col("trim", Color(0.45, 0.3, 0.2))
	var top := Color(0.72, 0.5, 0.3)
	_part(n, MF.cyl_mesh(0.72, 0.72, 0.09, 18), top, Vector3(0, 0.72, 0))
	_part(n, MF.cyl_mesh(0.56, 0.62, 0.06, 14), Color(1.0, 0.94, 0.86), Vector3(0, 0.68, 0))
	_part(n, MF.cyl_mesh(0.1, 0.16, 0.66, 8), trim, Vector3(0, 0.35, 0))
	_part(n, MF.cyl_mesh(0.36, 0.42, 0.07, 12), trim, Vector3(0, 0.035, 0))
	_part(n, MF.sphere_mesh(0.17, 10, 5), Color(0.94, 0.94, 1.0), Vector3(0.08, 0.92, -0.06), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	_part(n, MF.sphere_mesh(0.055, 6, 3), Color(1.0, 0.84, 0.44), Vector3(0.08, 1.08, -0.06))
	_part(n, MF.torus_mesh(0.06, 0.1, 10, 4), Color(1.0, 0.84, 0.44), Vector3(-0.36, 0.86, 0.02), Vector3(deg_to_rad(90.0), 0.0, 0.0))
	_part(n, MF.cyl_mesh(0.055, 0.045, 0.08, 8), Color(0.94, 0.94, 1.0), Vector3(0.34, 0.79, 0.26))
	_part(n, MF.sphere_mesh(0.12, 8, 4), Color(1.0, 0.72, 0.78), Vector3(-0.3, 0.84, -0.2), Vector3.ZERO, Vector3(1.0, 0.7, 1.0), 0.2)


func _furn_bookshelf(n: Node3D) -> void:
	var wood := _style_col("trim", Color(0.45, 0.3, 0.2))
	var wood_l := wood.lightened(0.14)
	_part(n, MF.box_mesh(Vector3(1.8, 2.1, 0.5)), wood, Vector3(0, 1.05, 0))
	_part(n, MF.box_mesh(Vector3(1.56, 1.86, 0.1)), wood.darkened(0.3), Vector3(0, 1.05, 0.21))
	_part(n, MF.box_mesh(Vector3(2.0, 0.16, 0.62)), wood.darkened(0.12), Vector3(0, 2.16, 0.02))
	var book_cols := [Color(0.86, 0.34, 0.34), Color(0.32, 0.62, 0.84), Color(0.94, 0.76, 0.34), Color(0.44, 0.76, 0.5), Color(0.72, 0.46, 0.86)]
	for row in 3:
		var yy := 0.42 + 0.56 * float(row)
		_part(n, MF.box_mesh(Vector3(1.56, 0.07, 0.36)), wood_l, Vector3(0, yy - 0.24, 0.15))
		for b in 5:
			var bh := 0.3 + 0.06 * float((row + b) % 3)
			var bc: Color = book_cols[(row * 2 + b) % 5]
			_part(n, MF.box_mesh(Vector3(0.19, bh, 0.3)), bc, Vector3(-0.58 + float(b) * 0.29, yy - 0.2 + bh * 0.5, 0.17), Vector3(0, 0.0, 0.05 * float(b % 2)))
	_part(n, MF.sphere_mesh(0.14, 8, 4), Color(0.5, 0.86, 0.92), Vector3(0.52, 1.9, 0.12), Vector3.ZERO, Vector3.ONE, 1.2)


func _furn_plant(n: Node3D) -> void:
	_part(n, MF.cyl_mesh(0.28, 0.2, 0.38, 10), Color(0.82, 0.46, 0.34), Vector3(0, 0.19, 0))
	_part(n, MF.torus_mesh(0.26, 0.31, 14, 4), Color(0.92, 0.6, 0.46), Vector3(0, 0.38, 0))
	_part(n, MF.cyl_mesh(0.04, 0.05, 0.5, 6), Color(0.3, 0.52, 0.3), Vector3(0, 0.6, 0))
	for i in 6:
		var ang := float(i) * TAU / 6.0
		var lc: Color = Color(0.26, 0.62, 0.34) if i % 2 == 0 else Color(0.36, 0.76, 0.42)
		_part(n, MF.sphere_mesh(0.24, 8, 4), lc, Vector3(sin(ang) * 0.26, 0.86 + 0.07 * float(i % 2), cos(ang) * 0.26), Vector3(0.3, ang, 0.2), Vector3(1.0, 0.5, 0.72))
	_part(n, MF.sphere_mesh(0.24, 8, 4), Color(0.42, 0.82, 0.48), Vector3(0, 1.1, 0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0))
	_part(n, MF.sphere_mesh(0.08, 6, 3), Color(1.0, 0.7, 0.8), Vector3(0.16, 1.26, 0.08))


func _furn_lamp(n: Node3D) -> void:
	var trim := _style_col("trim", Color(0.45, 0.3, 0.2))
	_part(n, MF.cyl_mesh(0.26, 0.3, 0.08, 12), trim, Vector3(0, 0.04, 0))
	_part(n, MF.cyl_mesh(0.04, 0.05, 1.6, 8), trim, Vector3(0, 0.86, 0))
	_part(n, MF.cyl_mesh(0.2, 0.42, 0.46, 12), Color(1.0, 0.88, 0.62), Vector3(0, 1.86, 0), Vector3.ZERO, Vector3.ONE, 1.2)
	_part(n, MF.sphere_mesh(0.16, 8, 4), Color(1.0, 0.9, 0.66), Vector3(0, 1.7, 0), Vector3.ZERO, Vector3.ONE, 2.6)
	_part(n, MF.sphere_mesh(0.06, 6, 3), Color(1.0, 0.84, 0.46), Vector3(0, 2.14, 0), Vector3.ZERO, Vector3.ONE, 2.0)
	if not _low_q:
		EnvKit.add_omni(n, Vector3(0, 1.9, 0.15), Color(1.0, 0.84, 0.58), 1.6, 6.5, false)


func _furn_cat_tree(n: Node3D) -> void:
	var beige := Color(0.88, 0.8, 0.68)
	var beige_d := Color(0.62, 0.5, 0.38)
	var rug := _style_col("rug", Color(0.78, 0.34, 0.32))
	_part(n, MF.box_mesh(Vector3(1.0, 0.14, 1.0)), beige_d, Vector3(0, 0.07, 0))
	_part(n, MF.cyl_mesh(0.12, 0.15, 1.85, 8), beige, Vector3(0, 0.98, 0))
	_part(n, MF.torus_mesh(0.14, 0.2, 14, 4), beige_d, Vector3(0, 0.64, 0))
	_part(n, MF.torus_mesh(0.14, 0.2, 14, 4), beige_d, Vector3(0, 1.3, 0))
	_part(n, MF.box_mesh(Vector3(0.86, 0.1, 0.7)), beige, Vector3(0.18, 0.88, 0.06))
	_part(n, MF.box_mesh(Vector3(0.84, 0.1, 0.82)), beige, Vector3(-0.04, 1.88, 0.0))
	_part(n, MF.box_mesh(Vector3(0.58, 0.48, 0.58)), rug, Vector3(-0.04, 2.16, 0.0))
	_part(n, MF.box_mesh(Vector3(0.3, 0.32, 0.05)), Color(0.16, 0.12, 0.14), Vector3(-0.04, 2.16, 0.3))
	_part(n, MF.sphere_mesh(0.52, 8, 4), beige_d, Vector3(-0.04, 2.5, 0.0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	_part(n, MF.cyl_mesh(0.015, 0.015, 0.4, 5), beige_d, Vector3(0.5, 1.56, 0.32))
	_part(n, MF.sphere_mesh(0.12, 8, 4), rug.lightened(0.1), Vector3(0.5, 1.32, 0.32), Vector3.ZERO, Vector3.ONE, 0.3)


func _furn_fireplace(n: Node3D) -> void:
	var stone := Color(0.62, 0.58, 0.66)
	var stone_d := Color(0.4, 0.37, 0.44)
	_part(n, MF.box_mesh(Vector3(2.0, 0.22, 0.66)), stone_d, Vector3(0, 0.11, 0))
	_part(n, MF.box_mesh(Vector3(1.76, 0.2, 0.58)), stone_d.lightened(0.12), Vector3(0, 1.62, 0))
	for sx in [-1.0, 1.0]:
		_part(n, MF.box_mesh(Vector3(0.44, 1.34, 0.52)), stone, Vector3(float(sx) * 0.68, 0.87, 0))
	_part(n, MF.box_mesh(Vector3(1.0, 1.34, 0.44)), Color(0.16, 0.12, 0.14), Vector3(0, 0.87, -0.02))
	_part(n, MF.box_mesh(Vector3(1.78, 0.34, 0.2)), stone, Vector3(0, 1.36, 0.12))
	for i in 3:
		_part(n, MF.cyl_mesh(0.09, 0.1, 0.62, 6), Color(0.34, 0.22, 0.16), Vector3(-0.18 + 0.18 * float(i), 0.42, 0.1), Vector3(deg_to_rad(90.0), 0.0, 0.2 * float(i - 1)))
	_part(n, MF.sphere_mesh(0.22, 8, 4), Color(1.0, 0.56, 0.2), Vector3(0, 0.74, 0.08), Vector3.ZERO, Vector3(0.9, 1.25, 0.6), 2.6)
	_part(n, MF.sphere_mesh(0.14, 8, 4), Color(1.0, 0.86, 0.4), Vector3(0.04, 0.82, 0.12), Vector3.ZERO, Vector3(0.85, 1.3, 0.6), 3.0)
	_part(n, MF.sphere_mesh(0.13, 8, 4), Color(0.94, 0.8, 0.44), Vector3(-0.56, 1.92, 0.04), Vector3.ZERO, Vector3.ONE, 0.4)
	_part(n, MF.box_mesh(Vector3(0.16, 0.26, 0.12)), Color(0.9, 0.88, 0.96), Vector3(0.52, 1.86, 0.04))
	_part(n, MF.box_mesh(Vector3(0.3, 0.04, 0.2)), Color(0.66, 0.42, 0.3), Vector3(-0.3, 1.74, 0.06))
	if not _low_q:
		EnvKit.add_omni(n, Vector3(0, 0.98, 0.66), Color(1.0, 0.62, 0.32), 2.0, 7.0, false)


func _furn_aquarium(n: Node3D) -> void:
	_part(n, MF.box_mesh(Vector3(1.7, 0.52, 0.62)), Color(0.42, 0.32, 0.34), Vector3(0, 0.26, 0))
	_part(n, MF.box_mesh(Vector3(1.78, 0.08, 0.68)), Color(0.3, 0.22, 0.26), Vector3(0, 0.56, 0))
	var tank := MeshInstance3D.new()
	tank.mesh = MF.box_mesh(Vector3(1.5, 0.86, 0.5))
	tank.material_override = MF.alpha_mat(Color(0.3, 0.74, 0.94, 0.34), 0.08, true)
	tank.position = Vector3(0, 1.06, 0)
	n.add_child(tank)
	for sx in [-1.0, 1.0]:
		_part(n, MF.box_mesh(Vector3(0.07, 0.94, 0.56)), Color(0.88, 0.86, 0.94), Vector3(float(sx) * 0.78, 1.06, 0))
	_part(n, MF.box_mesh(Vector3(1.62, 0.08, 0.56)), Color(0.88, 0.86, 0.94), Vector3(0, 1.55, 0))
	_part(n, MF.box_mesh(Vector3(1.42, 0.08, 0.44)), Color(0.86, 0.76, 0.56), Vector3(0, 0.66, 0))
	for i in 3:
		var fx := -0.45 + 0.45 * float(i)
		var fc: Color = Color(1.0, 0.62, 0.3) if i % 2 == 0 else Color(1.0, 0.86, 0.4)
		_part(n, MF.sphere_mesh(0.11, 8, 4), fc, Vector3(fx, 0.96 + 0.14 * float(i), 0.04), Vector3.ZERO, Vector3(1.5, 0.85, 0.6), 0.3)
	_part(n, MF.cyl_mesh(0.03, 0.05, 0.5, 5), Color(0.3, 0.7, 0.4), Vector3(0.56, 0.88, -0.1))
	_part(n, MF.sphere_mesh(0.12, 7, 4), Color(0.34, 0.74, 0.44), Vector3(0.68, 0.92, 0.0), Vector3(0.3, 0.0, 0.3))
	if not _low_q:
		EnvKit.add_omni(n, Vector3(0, 1.1, 0.55), Color(0.45, 0.82, 1.0), 1.0, 4.5, false)


func _furn_painting(n: Node3D) -> void:
	var trim := _style_col("trim", Color(0.45, 0.3, 0.2))
	_part(n, MF.box_mesh(Vector3(1.34, 1.0, 0.12)), trim.lightened(0.35), Vector3(0, 1.62, -0.42))
	_part(n, MF.box_mesh(Vector3(1.16, 0.82, 0.1)), Color(0.18, 0.16, 0.42), Vector3(0, 1.62, -0.36))
	_part(n, MF.cyl_mesh(0.21, 0.21, 0.04, 16), Color(1.0, 0.9, 0.6), Vector3(0.24, 1.78, -0.3), Vector3(deg_to_rad(90.0), 0.0, 0.0), Vector3.ONE, 1.8)
	_part(n, MF.cyl_mesh(0.07, 0.1, 0.46, 7), Color(0.42, 0.3, 0.34), Vector3(-0.2, 1.48, -0.3), Vector3(deg_to_rad(90.0), 0.0, 0.0))
	_part(n, MF.sphere_mesh(0.28, 8, 4), Color(0.6, 0.42, 0.86), Vector3(-0.2, 1.8, -0.3), Vector3.ZERO, Vector3(1.1, 1.0, 0.18), 0.5)
	for i in 4:
		_part(n, MF.sphere_mesh(0.045, 6, 3), Color(1.0, 0.9, 0.6), Vector3(-0.42 + 0.14 * float(i), 1.38 + 0.2 * float(i % 2), -0.28), Vector3.ZERO, Vector3.ONE, 1.6)
	_part(n, MF.sphere_mesh(0.1, 8, 4), Color(1.0, 0.86, 0.5), Vector3(0, 2.2, -0.4), Vector3.ZERO, Vector3.ONE, 1.8)


# ============================================================= INVITADOS ====
func _refresh_guests() -> void:
	for n in _guest_nodes:
		var old := n as Node
		if old != null and is_instance_valid(old):
			old.queue_free()
	_guest_nodes.clear()
	var gs := GameData.guests_in(_house_id)
	for i in mini(gs.size(), GUEST_POS.size()):
		var gid := str(gs[i])
		var gp: Vector3 = GUEST_POS[i]
		var it := Interactable.new()
		it.name = "Guest_%s" % gid
		it.position = gp
		add_child(it)
		it.setup("npc", gid, {"npc": gid})
		_guest_nodes.append(it)


# ============================================================ PLAYER + HUD ====
func _build_player_and_hud() -> void:
	player = Player.new()
	player.mode = "world"
	player.fx_root = self
	player.bounds_radius = BOUNDS_RADIUS
	player.bounds_center = Vector3(0.0, 0.0, ROOM_CZ)
	add_child(player)
	player.place_at(PLAYER_START, 0.0, 0.0)

	hud = Hud.new()
	add_child(hud)
	hud.setup(player, "world", [], 12.0)
	hud.attack_pressed.connect(_on_attack_pressed)
	hud.dodge_pressed.connect(_on_dodge_pressed)
	hud.jump_pressed.connect(_on_jump_pressed)
	hud.potion_pressed.connect(_on_potion_pressed)
	hud.restart_requested.connect(_on_pause_restart)
	hud.exit_world_requested.connect(_on_exit_to_world)
	hud.exit_menu_requested.connect(_on_exit_to_menu)


func _on_attack_pressed() -> void:
	if player != null and not _panel_open and not _leaving:
		player.try_attack()


func _on_dodge_pressed() -> void:
	if player != null and not _panel_open and not _leaving:
		player.try_dodge()


func _on_jump_pressed() -> void:
	if player != null and player.alive and not _panel_open and not _leaving:
		player.try_jump()


func _on_potion_pressed() -> void:
	if player == null or not player.alive or _panel_open or _leaving:
		return
	if GameData.potion_count() <= 0:
		hud.set_banner(Loc.t("hud_no_potion"), 1.3, UiKit.DANGER)
		AudioManager.play_sfx("click", 0.02, -10.0)
		return
	if player.hp >= player.max_hp:
		return
	if player.use_potion():
		hud.set_banner(Loc.t("hud_potion_heal"), 1.1, UiKit.GREEN)


func _spawn_followers() -> void:
	_clear_followers()
	if player == null:
		return
	var pid := GameData.equipped_pet
	if pid != "" and not Catalog.pet(pid).is_empty():
		var pet := PetFollower.new()
		pet.name = "PetFollower"
		add_child(pet)
		pet.setup(player, pid)
		pet.global_position = player.global_position + Vector3(-1.25, 0.0, 1.4)
		_pet_node = pet
	var slot := 0
	for cid in GameData.party:
		var comp := Catalog.companion(str(cid))
		if comp.is_empty():
			continue
		var ally := Ally.new()
		ally.name = "Ally_%s" % str(cid)
		add_child(ally)
		ally.setup(comp, player, self, slot, 1.0)
		ally.global_position = player.global_position + Vector3(-2.2 + 1.4 * float(slot), 0.0, 1.8)
		_ally_nodes.append(ally)
		slot += 1


func _clear_followers() -> void:
	if _pet_node != null and is_instance_valid(_pet_node):
		_pet_node.queue_free()
	_pet_node = null
	for n in _ally_nodes:
		var an := n as Node
		if an != null and is_instance_valid(an):
			an.queue_free()
	_ally_nodes.clear()


# ================================================================== UI ====
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HouseLayer"
	layer.layer = 30
	add_child(layer)

	_ui_root = Control.new()
	_ui_root.name = "HouseUi"
	_ui_root.theme = UiKit.theme()
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui_root)
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Botón flotante para abrir el panel de la casa
	_menu_btn = UiKit.button("  %s" % Loc.t("house_menu"), "primary", 22, Vector2(176, 54))
	_menu_btn.name = "HouseMenuButton"
	_menu_btn.focus_mode = Control.FOCUS_NONE
	_menu_btn.size = Vector2(176, 54)
	_ui_root.add_child(_menu_btn)
	_menu_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_menu_btn.offset_left = -88
	_menu_btn.offset_top = 18
	_menu_btn.offset_right = 88
	_menu_btn.offset_bottom = 72
	_menu_btn.pressed.connect(_open_panel)
	var micon := UiKit.icon("paw", 24, UiKit.TEXT)
	micon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_btn.add_child(micon)
	micon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	micon.offset_left = 16
	micon.offset_top = -12
	micon.offset_right = 40
	micon.offset_bottom = 12

	_money_pill = UiKit.pill("coin", str(GameData.money), UiKit.GOLD, 22)
	_ui_root.add_child(_money_pill)
	_money_pill.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_money_pill.offset_left = 24
	_money_pill.offset_top = 20
	_money_pill.offset_right = 150
	_money_pill.offset_bottom = 64

	# Panel lateral derecho
	_panel = UiKit.panel(20, 18, Color(0.1, 0.075, 0.2, 0.97), 24, UiKit.BORDER, 2)
	_panel.name = "HousePanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui_root.add_child(_panel)
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -492
	_panel.offset_right = -20
	_panel.offset_top = 18
	_panel.offset_bottom = -18

	var pv := UiKit.vbox(8)
	_panel.add_child(pv)
	var head := UiKit.hbox(8)
	pv.add_child(head)
	_panel_title = UiKit.label("", 27, UiKit.TEXT, "bold")
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.clip_text = true
	head.add_child(_panel_title)
	var pclose := UiKit.button("✕", "ghost", 22, Vector2(46, 42))
	pclose.focus_mode = Control.FOCUS_NONE
	pclose.pressed.connect(_close_panel)
	head.add_child(pclose)

	_info_label = UiKit.wrap_label("", 17, UiKit.MUTED, "reg")
	_info_label.custom_minimum_size = Vector2(0, 0)
	pv.add_child(_info_label)

	var scroll := ScrollContainer.new()
	scroll.name = "HousePanelScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	pv.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	scroll.add_child(margin)
	_panel_list = UiKit.vbox(8)
	_panel_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(_panel_list)

	_panel.visible = false
	_ui_root.visible = true


func _make_btn(text: String, kind: String, cb: Callable, h: float = 48.0, font_size: int = 20) -> Button:
	var b := UiKit.button(text, kind, font_size, Vector2(0, h))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _open_panel() -> void:
	if _leaving or _panel_open:
		return
	if hud != null and hud.pause_menu.is_open():
		return
	AudioManager.play_click()
	_panel_open = true
	_panel.visible = true
	_menu_btn.visible = false
	if player != null:
		player.input_enabled = false
	if hud != null:
		hud.joystick.reset()
	_set_state("main")


func _close_panel() -> void:
	if not _panel_open:
		return
	AudioManager.play_click()
	_panel_open = false
	_panel.visible = false
	_menu_btn.visible = true
	if player != null and not _leaving:
		player.input_enabled = true


func _set_state(state: String) -> void:
	_panel_state = state
	_refresh_panel()


func _refresh_panel() -> void:
	if _panel == null or not is_instance_valid(_panel):
		return
	_update_info()
	for ch in _panel_list.get_children():
		_panel_list.remove_child(ch)
		ch.queue_free()
	match _panel_state:
		"furniture":
			_build_furniture_state()
		"slot":
			_build_slot_state()
		"food":
			_build_food_state()
		"guests":
			_build_guests_state()
		"party":
			_build_party_state()
		_:
			_build_main_state()


func _update_money() -> void:
	if _money_pill != null and is_instance_valid(_money_pill):
		UiKit.set_pill_text(_money_pill, str(GameData.money))


func _buff_line() -> String:
	var fb := GameData.active_food_buff()
	if fb.is_empty():
		return Loc.t("buff_none")
	var secs := int(ceil(GameData.food_seconds_left()))
	var secs_i := maxi(0, secs)
	var t := Loc.t("buff_time") % [secs_i / 60, secs_i % 60]
	return Loc.t("buff_active") % [Loc.t("buff_%s" % str(fb.get("buff", ""))), t]


func _update_info() -> void:
	_update_money()
	if _info_label == null or not is_instance_valid(_info_label):
		return
	var text := ""
	match _panel_state:
		"furniture":
			var count := 0
			for i in Catalog.HOUSE_SLOTS:
				if GameData.house_slot_item(_house_id, i) != "":
					count += 1
			text = Loc.t("house_owned_furniture") % count
		"slot":
			var sn := Loc.t("house_slot_n") % (_panel_slot + 1)
			var cur := GameData.house_slot_item(_house_id, _panel_slot)
			if cur == "":
				text = Loc.t("house_pick_furniture") % sn
			else:
				var cf := Catalog.furniture(cur)
				text = "%s — %s" % [Loc.t(str(cf.get("name", ""))), Loc.t(str(cf.get("desc", "")))]
		"food":
			text = "%s\n%s" % [Loc.t("house_food_desc"), _buff_line()]
		"guests":
			var glines: Array = [Loc.t("house_guests_desc")]
			for gid in GameData.guests_in(_house_id):
				var gk := str(gid)
				glines.append("%s: «%s»" % [Loc.t("guest_%s" % gk), Loc.t("guest_line_%s" % gk)])
			text = "\n".join(glines)
		"party":
			text = Loc.t("party_desc")
		_:
			text = _buff_line()
	_info_label.text = text


func _add_back_row() -> void:
	_panel_list.add_child(UiKit.spacer(2))
	var row := UiKit.hbox(8)
	_panel_list.add_child(row)
	var back := _make_btn(Loc.t("back"), "secondary", _on_back_pressed, 46.0, 19)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)


func _on_back_pressed() -> void:
	AudioManager.play_click()
	match _panel_state:
		"slot":
			_set_state("furniture")
		_:
			_set_state("main")


func _build_main_state() -> void:
	var hname := Loc.t(str(_hd.get("name", "house_forest_name")))
	var style_name := Loc.t(str(_style.get("name", "hstyle_warm")))
	_panel_title.text = hname
	_panel_list.add_child(UiKit.wrap_label("%s  ·  %s" % [style_name, Loc.t("house_inside")], 16, UiKit.MUTED, "reg"))
	_panel_list.add_child(_make_btn(Loc.t("house_furnish"), "primary", _on_main_action.bind("furniture"), 52.0, 21))
	_panel_list.add_child(_make_btn(Loc.t("house_food"), "gold", _on_main_action.bind("food"), 52.0, 21))
	_panel_list.add_child(_make_btn(Loc.t("house_guests"), "teal", _on_main_action.bind("guests"), 52.0, 21))
	_panel_list.add_child(_make_btn(Loc.t("house_party"), "secondary", _on_main_action.bind("party"), 52.0, 21))
	_panel_list.add_child(_make_btn(Loc.t("house_exit"), "danger", _exit_to_world, 52.0, 21))
	_panel_list.add_child(_make_btn(Loc.t("close"), "ghost", _close_panel, 46.0, 19))


func _on_main_action(state: String) -> void:
	AudioManager.play_click()
	_set_state(state)


func _build_furniture_state() -> void:
	_panel_title.text = Loc.t("house_furnish")
	for i in Catalog.HOUSE_SLOTS:
		var sn := Loc.t("house_slot_n") % (i + 1)
		var cur := GameData.house_slot_item(_house_id, i)
		var label := "%s  ·  %s" % [sn, Loc.t("house_slot_empty")]
		var kind := "secondary"
		if cur != "":
			var cf := Catalog.furniture(cur)
			label = "%s  ·  %s" % [sn, Loc.t(str(cf.get("name", "")))]
			kind = "teal"
		_panel_list.add_child(_make_btn(label, kind, _on_pick_slot.bind(i), 50.0, 20))
	_add_back_row()


func _on_pick_slot(slot: int) -> void:
	AudioManager.play_click()
	_panel_slot = slot
	_set_state("slot")


func _build_slot_state() -> void:
	var sn := Loc.t("house_slot_n") % (_panel_slot + 1)
	_panel_title.text = sn
	var cur := GameData.house_slot_item(_house_id, _panel_slot)
	if cur != "":
		_panel_list.add_child(_make_btn("%s  %s" % [Loc.t("house_remove"), "· %s" % Loc.t(str(Catalog.furniture(cur).get("name", "")))], "danger", _on_remove_furn, 48.0, 19))
	for i in Catalog.FURNITURE.size():
		var f: Dictionary = Catalog.FURNITURE[i]
		var fid := str(f["id"])
		var price := int(f["price"])
		_panel_list.add_child(UiKit.wrap_label("%s — %s" % [Loc.t(str(f["name"])), Loc.t(str(f["desc"]))], 15, UiKit.MUTED, "reg"))
		var bkind := "primary" if GameData.can_afford(price) and cur == "" else ("ghost" if cur == "" else "ghost")
		var btn := _make_btn("%s  ·  %d" % [Loc.t(str(f["name"])), price], bkind, _on_buy_furn.bind(fid), 46.0, 19)
		btn.disabled = cur != ""
		_panel_list.add_child(btn)
	_add_back_row()


func _on_buy_furn(fid: String) -> void:
	if _leaving:
		return
	var res := GameData.buy_furniture(_house_id, _panel_slot, fid)
	match res:
		"ok":
			AudioManager.play_sfx("buy", 0.02, -2.0)
			hud.set_banner(Loc.t("house_placed"), 1.4, UiKit.GREEN)
			_fx_at_slot(_panel_slot, Color(1.0, 0.86, 0.5))
			_refresh_furniture()
			_set_state("furniture")
		"occupied":
			AudioManager.play_sfx("click", 0.02, -8.0)
			hud.set_banner(Loc.t("house_occupied"), 1.6, UiKit.DANGER)
		"no_money":
			AudioManager.play_sfx("click", 0.02, -9.0)
			hud.set_banner(Loc.t("not_enough"), 1.6, UiKit.DANGER)
		_:
			pass


func _on_remove_furn() -> void:
	if _leaving:
		return
	var removed := GameData.remove_furniture(_house_id, _panel_slot)
	if removed == "":
		return
	var furn := Catalog.furniture(removed)
	var refund := maxi(0, int(furn.get("price", 0)) / 2)
	AudioManager.play_sfx("buy", 0.08, -6.0)
	hud.set_banner(Loc.t("house_removed") % refund, 1.6, UiKit.GOLD)
	_fx_at_slot(_panel_slot, Color(0.8, 0.86, 1.0))
	_refresh_furniture()
	_set_state("slot")


func _fx_at_slot(slot: int, color: Color) -> void:
	if slot < 0 or slot >= SLOT_POS.size():
		return
	var sp: Vector3 = SLOT_POS[slot]
	FX.burst(self, sp + Vector3(0.0, 0.9, 0.3), color, 14, 3.2, 0.18, 0.55, -4.0)


func _build_food_state() -> void:
	_panel_title.text = Loc.t("house_food_title")
	for i in Catalog.FOODS.size():
		var f: Dictionary = Catalog.FOODS[i]
		var fid := str(f["id"])
		var price := int(f["price"])
		_panel_list.add_child(UiKit.wrap_label("%s — %s" % [Loc.t(str(f["name"])), Loc.t(str(f["desc"]))], 15, UiKit.MUTED, "reg"))
		var bkind := "primary" if GameData.can_afford(price) else "ghost"
		_panel_list.add_child(_make_btn(Loc.t("house_eat") % price, bkind, _on_cook.bind(fid), 46.0, 19))
	_add_back_row()


func _on_cook(fid: String) -> void:
	if _leaving:
		return
	var ok := GameData.apply_food(fid)
	if ok:
		AudioManager.play_sfx("levelup", 0.06, -5.0)
		hud.set_banner(Loc.t("house_ate"), 1.8, UiKit.GREEN)
		if player != null:
			FX.heal_sparkle(self, player.global_position)
	else:
		AudioManager.play_sfx("click", 0.02, -9.0)
		hud.set_banner(Loc.t("not_enough"), 1.6, UiKit.DANGER)
	_refresh_panel()


func _build_guests_state() -> void:
	_panel_title.text = Loc.t("house_guests_title")
	var gs := GameData.guests_in(_house_id)
	for i in Catalog.GUESTS.size():
		var gid := str(Catalog.GUESTS[i])
		var gname := Loc.t("guest_%s" % gid)
		if gs.has(gid):
			var b := _make_btn("%s  ✓" % gname, "ghost", _close_panel, 48.0, 20)
			b.disabled = true
			_panel_list.add_child(b)
		else:
			_panel_list.add_child(_make_btn("%s  ·  %s" % [Loc.t("guest_invite"), gname], "teal", _on_invite_guest.bind(gid), 48.0, 20))
	_add_back_row()


func _on_invite_guest(gid: String) -> void:
	if _leaving:
		return
	var res := GameData.invite_guest(_house_id, gid)
	match res:
		"ok":
			AudioManager.play_sfx("levelup", 0.06, -6.0)
			hud.set_banner(Loc.t("guest_invited") % Loc.t("guest_%s" % gid), 1.8, UiKit.TEAL)
			_refresh_guests()
		"already":
			AudioManager.play_sfx("click", 0.02, -8.0)
			hud.set_banner(Loc.t("guest_already") % Loc.t("guest_%s" % gid), 1.6, UiKit.MUTED)
		"full":
			AudioManager.play_sfx("click", 0.02, -8.0)
			hud.set_banner(Loc.t("guest_full"), 1.8, UiKit.DANGER)
		_:
			pass
	_refresh_panel()


func _build_party_state() -> void:
	_panel_title.text = Loc.t("party_title")
	for i in Catalog.COMPANIONS.size():
		var comp: Dictionary = Catalog.COMPANIONS[i]
		var cid := str(comp["id"])
		var cname := Loc.t(str(comp["name"]))
		var in_party := GameData.party.has(cid)
		_panel_list.add_child(UiKit.wrap_label("%s — %s" % [cname, Loc.t(str(comp["desc"]))], 15, UiKit.MUTED, "reg"))
		var text := (Loc.t("party_remove_btn") % cname) if in_party else (Loc.t("party_add_btn") % cname)
		_panel_list.add_child(_make_btn(text, "danger" if in_party else "teal", _on_toggle_companion.bind(cid), 46.0, 19))
	_add_back_row()


func _on_toggle_companion(cid: String) -> void:
	if _leaving:
		return
	var res := GameData.toggle_companion(cid)
	match res:
		"added":
			AudioManager.play_sfx("levelup", 0.08, -6.0)
			hud.set_banner(Loc.t("party_added"), 1.4, UiKit.TEAL)
		"removed":
			AudioManager.play_sfx("click", 0.02, -6.0)
			hud.set_banner(Loc.t("party_removed"), 1.4, UiKit.MUTED)
		"full":
			AudioManager.play_sfx("click", 0.02, -8.0)
			hud.set_banner(Loc.t("party_full"), 1.8, UiKit.DANGER)
			return
		_:
			return
	_spawn_followers()
	_refresh_panel()


# ============================================================== SALIDAS ====
func _exit_to_world() -> void:
	if _leaving:
		return
	if hud != null and hud.pause_menu.is_open():
		return
	_leaving = true
	AudioManager.play_click()
	if player != null:
		player.input_enabled = false
	if hud != null:
		hud.joystick.reset()
	Router.change_scene(Router.WORLD_PATH, {})


func _on_exit_to_world() -> void:
	_exit_to_world()


func _on_pause_restart() -> void:
	if _leaving:
		return
	_leaving = true
	Router.change_scene(Router.HOUSE_PATH, {"id": _house_id})


func _on_exit_to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	Router.change_scene(Router.MENU_PATH, {})


func _on_data_changed() -> void:
	_update_info()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _panel_open:
		if hud != null and hud.pause_menu.is_open():
			return
		get_viewport().set_input_as_handled()
		_close_panel()


func _process(delta: float) -> void:
	_time += delta
	_info_timer += delta
	if _panel_open and _info_timer >= 1.0:
		_info_timer = 0.0
		if _panel_state == "food" or _panel_state == "main":
			_update_info()
