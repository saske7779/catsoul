extends Node3D
## Mazmorra de las Sombras: 3 pisos con paleta, oleadas, niveles aleatorios de enemigos y jefe final.
## Cada piso se juega como escena propia pasando {"floor": n, "run": {...}} en Router.payload.

const PLAYER_START := Vector3(0.0, 0.3, 8.0)
const BOUNDS_RADIUS := 19.4

var player: Player = null
var hud: Hud = null

var _env: Environment = null
var _sun: DirectionalLight3D = null
var _boss: Enemy = null
var _floor: int = 0
var _fd: Dictionary = {}
var _waves: Array = []
var _phase: String = "intro"
var _phase_timer: float = 2.4
var _wave_index: int = 0
var _pending: Array = []
var _spawn_timer: float = 0.0
var _elapsed: float = 0.0
var _elapsed_running: bool = false
var _time: float = 0.0
var _finishing: bool = false
var _leaving: bool = false
var _victory_bonus_shown: bool = false
var _run_kills: int = 0
var _run_money_earned: int = 0
var _run_xp: int = 0
var _flicker: Array = []
var _floaters: Array = []
var _low_q: bool = false


func _ready() -> void:
	get_tree().paused = false
	_low_q = Quality.is_low(Quality.current())
	_floor = clampi(int(Router.payload.get("floor", 0)), 0, Catalog.FLOORS.size() - 1)
	_fd = Catalog.floor_data(_floor)
	_waves = Catalog.waves_for_floor(_floor)
	var prun: Dictionary = Router.payload.get("run", {}) if Router.payload.get("run", {}) is Dictionary else {}
	if not prun.is_empty():
		_run_kills = int(prun.get("kills", 0))
		_run_money_earned = int(prun.get("money_earned", 0))
		_run_xp = int(prun.get("xp", 0))
		_elapsed = float(prun.get("time", 0.0))
	_build_environment()
	_build_arena()
	_build_player_and_hud()
	AudioManager.play_music("dungeon")
	GameData.settings_changed.connect(_apply_quality)
	Router.fade_in(0.55)
	_begin_intro()


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false


# ================================================================ HELPERS ====
func _part(parent: Node, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, emission: float = 0.0, unshaded: bool = false) -> MeshInstance3D:
	return MF.part(parent, mesh, color, pos, rot, scl, emission, unshaded)


func _disc(center: Vector3, r: float, color: Color, y: float, segs: int = 30) -> void:
	_part(self, MF.cyl_mesh(r, r, 0.024, segs), color, Vector3(center.x, y, center.z))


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


func _floor_color(key: String, fallback: Color) -> Color:
	var v: Variant = _fd.get(key, fallback)
	if v is Color:
		return v as Color
	return fallback


# ============================================================ ENVIRONMENT ====
func _build_environment() -> void:
	var q := Quality.current()
	Quality.apply_viewport(get_viewport(), q)
	var c_sky := _floor_color("sky", Color(0.05, 0.06, 0.19))
	var c_hor := _floor_color("horizon", Color(0.16, 0.22, 0.48))
	var c_fog := _floor_color("fog", Color(0.14, 0.18, 0.42))
	var c_sun := _floor_color("sun", Color(0.62, 0.72, 1.0))
	var c_amb := _floor_color("ambient", Color(0.42, 0.48, 0.9))
	_env = EnvKit.make_environment(
		c_sky, c_hor, c_fog.darkened(0.35), c_sky.darkened(0.55),
		c_amb, 0.58, c_fog, 0.012, 0.9
	)
	_env.adjustment_saturation = 1.02
	Quality.apply_environment(_env, q)
	EnvKit.add_world_environment(self, _env)
	_sun = EnvKit.add_sun(self, Vector3(-52.0, 24.0, 0.0), c_sun, 0.9)
	Quality.apply_light(_sun, q)


func _apply_quality() -> void:
	if _env == null:
		return
	var q := Quality.current()
	_low_q = Quality.is_low(q)
	Quality.apply_environment(_env, q)
	Quality.apply_light(_sun, q)
	Quality.apply_viewport(get_viewport(), q)


# ================================================================= ARENA ====
func _build_arena() -> void:
	var c_ground := _floor_color("ground", Color(0.14, 0.15, 0.28))
	var c_outer := _floor_color("outer", Color(0.2, 0.22, 0.38))
	var c_inner := _floor_color("inner", Color(0.24, 0.26, 0.44))
	var c_core := _floor_color("core", Color(0.27, 0.29, 0.48))
	var cyan := _floor_color("accent", Color(0.42, 0.86, 1.0))
	var violet := _floor_color("accent2", Color(0.66, 0.46, 1.0))
	var pillar_col := _floor_color("pillar", Color(0.17, 0.18, 0.34))
	var pillar_dark := _floor_color("pillar_dark", Color(0.11, 0.12, 0.24))

	# Suelo
	var ground := StaticBody3D.new()
	ground.name = "ArenaFloor"
	ground.collision_layer = 1
	ground.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 34.0
	shape.height = 1.0
	cs.shape = shape
	cs.position = Vector3(0, -0.5, 0)
	ground.add_child(cs)
	add_child(ground)
	_part(self, MF.cyl_mesh(34.0, 34.0, 1.0, 40), c_ground, Vector3(0, -0.5, 0))
	_disc(Vector3.ZERO, 20.6, c_outer, 0.012, 36)
	_disc(Vector3.ZERO, 16.2, c_inner, 0.018, 32)
	_disc(Vector3.ZERO, 7.2, c_core, 0.024, 26)

	# Círculo mágico del color del piso
	_part(self, MF.torus_mesh(19.2, 19.55, 52, 4), cyan, Vector3(0, 0.042, 0), Vector3.ZERO, Vector3.ONE, 2.0)
	_part(self, MF.torus_mesh(10.2, 10.5, 40, 4), violet, Vector3(0, 0.042, 0), Vector3.ZERO, Vector3.ONE, 1.8)
	_part(self, MF.torus_mesh(3.0, 3.25, 28, 4), cyan, Vector3(0, 0.042, 0), Vector3.ZERO, Vector3.ONE, 1.8)
	for i in 4:
		_part(self, MF.box_mesh(Vector3(0.15, 0.025, 38.2)), violet, Vector3(0, 0.044, 0), Vector3(0, float(i) * PI * 0.25, 0), Vector3.ONE, 1.4)
	for i in 12:
		var ang := float(i) * TAU / 12.0 + 0.26
		_part(self, MF.prism_mesh(Vector3(0.5, 0.62, 0.1)), cyan, Vector3(sin(ang) * 16.9, 0.08, cos(ang) * 16.9), Vector3(deg_to_rad(-90.0), ang, 0), Vector3.ONE, 2.4)

	# Emblema central distinto en cada piso
	if _floor == 0:
		_part(self, MF.torus_mesh(2.0, 2.25, 30, 4), cyan, Vector3(0, 0.046, 0), Vector3.ZERO, Vector3.ONE, 2.2)
		_part(self, MF.cyl_mesh(1.45, 1.45, 0.03, 24), c_core, Vector3(0.45, 0.052, -0.3))
	elif _floor == 1:
		for i in 3:
			var rr := 1.2 + float(i) * 0.7
			_part(self, MF.torus_mesh(rr, rr + 0.16, 28, 4), cyan if i % 2 == 0 else violet, Vector3(0, 0.046 + 0.004 * float(i), 0), Vector3.ZERO, Vector3.ONE, 2.0)
	else:
		for i in 6:
			var ang2 := float(i) * TAU / 6.0
			_part(self, MF.prism_mesh(Vector3(0.5, 1.3, 0.12)), cyan if i % 2 == 0 else violet, Vector3(sin(ang2) * 2.1, 0.1, cos(ang2) * 2.1), Vector3(deg_to_rad(-90.0), ang2, 0), Vector3.ONE, 2.4)
		_part(self, MF.sphere_mesh(0.42, 10, 5), Color(1.0, 0.86, 0.5), Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(1.0, 0.8, 1.0), 2.6)

	# Pilares del anillo exterior con braseros
	for i in 14:
		var ang := float(i) * TAU / 14.0 + 0.12
		var d := 24.0
		var p := Vector3(sin(ang) * d, 0.0, cos(ang) * d)
		var h := 5.6 + 0.8 * float(i % 3)
		_part(self, MF.box_mesh(Vector3(2.3, 0.8, 2.3)), pillar_dark, p + Vector3(0, 0.4, 0), Vector3(0, ang, 0))
		_part(self, MF.cyl_mesh(0.72, 0.95, h, 8), pillar_col, p + Vector3(0, 0.8 + h * 0.5, 0), Vector3(0, ang, 0))
		_part(self, MF.box_mesh(Vector3(2.0, 0.55, 2.0)), pillar_dark, p + Vector3(0, 0.8 + h + 0.27, 0), Vector3(0, ang, 0))
		var crystal_col := violet if i % 2 == 0 else cyan
		_part(self, MF.prism_mesh(Vector3(0.55, 1.25, 0.55)), crystal_col, p + Vector3(0, 0.8 + h + 1.25, 0), Vector3(0, ang * 1.7, 0), Vector3.ONE, 2.6)
		if i % 2 == 0:
			_part(self, MF.sphere_mesh(0.34, 9, 5), cyan.lightened(0.35), p + Vector3(sin(ang) * -1.5, 2.2, cos(ang) * -1.5), Vector3.ZERO, Vector3(1.0, 1.2, 1.0), 2.8)
			if not _low_q:
				var lcol: Color = cyan.lightened(0.1) if i % 4 == 2 else violet.lightened(0.12)
				var l := EnvKit.add_omni(self, p + Vector3(0, 4.6, 0), lcol, 1.9, 17.0, false)
				_flicker.append({"light": l, "base": 1.9, "speed": 2.0 + 0.35 * float(i % 3), "phase": ang * 2.0})

	# Portón del trono (norte)
	var gate_z := -22.9
	for sx in [-1.0, 1.0]:
		_part(self, MF.box_mesh(Vector3(1.9, 1.0, 1.9)), pillar_dark, Vector3(sx * 3.1, 0.5, gate_z))
		_part(self, MF.cyl_mesh(0.62, 0.85, 5.8, 8), pillar_col, Vector3(sx * 3.1, 3.9, gate_z))
		_part(self, MF.box_mesh(Vector3(1.7, 0.6, 1.7)), pillar_dark, Vector3(sx * 3.1, 7.1, gate_z))
		_part(self, MF.prism_mesh(Vector3(0.6, 1.4, 0.6)), violet, Vector3(sx * 3.1, 8.1, gate_z), Vector3(0, 0.5, 0), Vector3.ONE, 2.8)
	_part(self, MF.box_mesh(Vector3(8.6, 0.9, 1.3)), pillar_dark, Vector3(0, 7.1, gate_z))
	_part(self, MF.box_mesh(Vector3(2.4, 1.1, 1.4)), violet.darkened(0.35), Vector3(0, 7.1, gate_z), Vector3.ZERO, Vector3.ONE, 0.8)
	_part(self, MF.prism_mesh(Vector3(1.1, 0.9, 0.3)), violet.lightened(0.35), Vector3(0, 7.1, gate_z - 0.72), Vector3(PI, 0, 0), Vector3.ONE, 2.8)
	var gate_disc := MeshInstance3D.new()
	gate_disc.mesh = MF.cyl_mesh(2.3, 2.3, 0.05, 28)
	gate_disc.material_override = MF.alpha_mat(Color(violet.r, violet.g, violet.b, 0.7), 1.6, true)
	gate_disc.position = Vector3(0, 2.75, gate_z + 0.1)
	gate_disc.rotation = Vector3(deg_to_rad(90.0), 0, 0)
	add_child(gate_disc)
	if not _low_q:
		EnvKit.add_omni(self, Vector3(0, 3.2, gate_z + 2.6), violet, 2.6, 18.0, false)

	# Cristales flotantes
	for i in 6:
		var ang := float(i) * TAU / 6.0 + 0.5
		var pos := Vector3(sin(ang) * 21.4, 3.6 + 0.5 * float(i % 2), cos(ang) * 21.4)
		var holder := Node3D.new()
		holder.position = pos
		add_child(holder)
		_part(holder, MF.prism_mesh(Vector3(0.75, 1.7, 0.75)), cyan if i % 2 == 0 else violet, Vector3.ZERO, Vector3(0.15, ang, 0.2), Vector3.ONE, 2.4)
		_floaters.append({"node": holder, "base_y": pos.y, "amp": 0.35, "speed": 1.2 + 0.2 * float(i), "phase": ang, "spin": true})

	# Partículas ambientales del piso
	if not _low_q:
		FX.ambient(self, Vector3(0, 2.6, 0), cyan.lerp(violet, 0.5), Vector3(17.0, 2.4, 17.0), 30)


# ============================================================ PLAYER + HUD ====
func _build_player_and_hud() -> void:
	player = Player.new()
	player.mode = "dungeon"
	player.fx_root = self
	player.bounds_radius = BOUNDS_RADIUS
	player.bounds_center = Vector3.ZERO
	add_child(player)
	player.place_at(PLAYER_START, 0.0, 0.0)
	player.died.connect(_on_player_died)
	_spawn_companions()

	hud = Hud.new()
	add_child(hud)
	hud.setup(player, "dungeon", [], 30.0)
	hud.attack_pressed.connect(_on_attack_pressed)
	hud.dodge_pressed.connect(_on_dodge_pressed)
	hud.jump_pressed.connect(_on_jump_pressed)
	hud.potion_pressed.connect(_on_potion_pressed)
	hud.restart_requested.connect(_on_pause_restart)
	hud.exit_world_requested.connect(_on_pause_world)
	hud.exit_menu_requested.connect(_on_pause_menu)


func _spawn_companions() -> void:
	# Mascota equipada y compañeros del equipo (co-op offline).
	if GameData.equipped_pet != "":
		var pet := PetFollower.new()
		pet.name = "PetFollower"
		add_child(pet)
		pet.setup(player, GameData.equipped_pet)
	var idx := 0
	# Los aliados escalan con el arma del jugador, su nivel y el piso de la mazmorra.
	var mult := (0.8 + 0.55 * float(player.current_damage()) / 20.0) * (1.0 + 0.32 * float(_floor))
	for cid in GameData.party:
		var comp := Catalog.companion(str(cid))
		if comp.is_empty():
			continue
		var ally := Ally.new()
		ally.name = "Ally_%s" % str(cid)
		add_child(ally)
		ally.setup(comp, player, self, idx, mult)
		idx += 1


func _on_attack_pressed() -> void:
	if player != null and player.alive:
		player.try_attack()


func _on_dodge_pressed() -> void:
	if player != null and player.alive:
		player.try_dodge()


func _on_jump_pressed() -> void:
	if player != null and player.alive and not _finishing:
		player.try_jump()


func _on_potion_pressed() -> void:
	if player == null or not player.alive:
		return
	if GameData.potion_count() <= 0:
		hud.set_banner(Loc.t("hud_no_potion"), 1.3, UiKit.DANGER)
		AudioManager.play_sfx("click", 0.02, -10.0)
		return
	if player.hp >= player.max_hp:
		return
	if player.use_potion():
		hud.set_banner(Loc.t("hud_potion_heal"), 1.1, UiKit.GREEN)


func _on_pause_restart() -> void:
	if _leaving:
		return
	_leaving = true
	Router.change_scene(Router.DUNGEON_PATH, {"floor": _floor})


func _on_pause_world() -> void:
	if _leaving:
		return
	_leaving = true
	var was_defeat := _phase == "defeat"
	Router.change_scene(Router.WORLD_PATH, {"from_defeat": was_defeat})


func _on_pause_menu() -> void:
	if _leaving:
		return
	_leaving = true
	Router.change_scene(Router.MENU_PATH, {})


# ================================================================== OLEADAS ====
func _begin_intro() -> void:
	_phase = "intro"
	_phase_timer = 2.4
	var fname := Loc.t(str(_fd.get("name", "floor_1_name")))
	hud.set_banner("%s  ·  %s" % [fname, Loc.t("dg_start_hint")], 2.2, UiKit.GOLD)


func _tier_bonus() -> float:
	return clampf(0.05 * float(GameData.level - 1) + 0.04 * float(GameData.dungeon_clears), 0.0, 0.6)


func _start_wave(i: int) -> void:
	_wave_index = i
	var wave: Dictionary = _waves[i]
	_pending = []
	for group in wave.get("spawns", []):
		var gd: Dictionary = group
		for k in int(gd.get("count", 1)):
			_pending.append(str(gd.get("type", "slime")))
	_spawn_timer = 0.55
	_phase = "spawning"
	_elapsed_running = true
	if bool(wave.get("boss", false)):
		hud.set_banner(Loc.t("dg_boss_incoming"), 2.4, Color(1.0, 0.55, 0.6))
		AudioManager.play_sfx("portal", 0.0, -4.0)
	else:
		hud.set_banner("%s  ·  %s" % [Loc.t("dg_wave") % [i + 1, _waves.size()], Loc.t(str(_fd.get("name", "floor_1_name")))], 1.8, UiKit.TEXT)


func _too_close_to_enemy(p: Vector3, min_dist: float) -> bool:
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e != null and e.alive:
			var d := Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length()
			if d < min_dist:
				return true
	return false


func _spawn_pos_for(type_key: String) -> Vector3:
	if type_key == "boss":
		return Vector3(0.0, 0.1, -10.0)
	for attempt in 28:
		var ang := randf_range(0.0, TAU)
		var d := randf_range(10.0, 15.5)
		var p := Vector3(cos(ang) * d, 0.1, sin(ang) * d)
		if player != null and p.distance_to(player.global_position) < 6.8:
			continue
		if _too_close_to_enemy(p, 2.0):
			continue
		return p
	return Vector3(randf_range(-12.0, 12.0), 0.1, -13.0)


func _spawn_enemy(type_key: String, pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup(type_key, player, self, _tier_bonus(), _floor)
	add_child(e)
	e.global_position = Vector3(pos.x, pos.y, pos.z)
	if type_key != "boss":
		var to_p := Vector3(0, 0, 0) - e.global_position
		if player != null:
			to_p = player.global_position - e.global_position
		e.rotation.y = atan2(-to_p.x, -to_p.z)
	e.died.connect(_on_enemy_died)
	e.summon_requested.connect(_on_enemy_summon)
	hud.register_enemy(e, e.is_boss)
	if e.is_boss:
		_boss = e
		hud.show_boss(e.display_name())
		FX.ring_pulse(self, e.global_position, Color(1.0, 0.35, 0.45), 5.0, 0.8)
		FX.poof(self, e.global_position + Vector3(0, 1.4, 0), _floor_color("accent2", Color(0.5, 0.3, 0.9)), 2.0)
	else:
		FX.ring_pulse(self, e.global_position, _floor_color("accent", Color(0.66, 0.5, 1.0)), 2.2, 0.55)
		FX.poof(self, e.global_position + Vector3(0, 0.7, 0), e.cfg.get("color", Color(0.6, 0.5, 1.0)), 0.9)
	return e


func _alive_count() -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e != null and e.alive:
			n += 1
	return n


func _on_enemy_summon(type_key: String) -> void:
	if _finishing or _phase == "victory" or _phase == "defeat" or _phase == "done" or _phase == "floor_clear":
		return
	if _alive_count() >= 9:
		return
	var center := Vector3(0, 0, -8)
	if _boss != null and is_instance_valid(_boss):
		center = _boss.global_position
	for k in 2:
		var ang := randf_range(0.0, TAU)
		var p := center + Vector3(cos(ang) * 4.6, 0.1, sin(ang) * 4.6)
		p.x = clampf(p.x, -16.0, 16.0)
		p.z = clampf(p.z, -16.0, 16.0)
		_spawn_enemy(type_key, p)


func _on_enemy_died(e: Enemy) -> void:
	_run_kills += 1
	var money := int(round(float(e.money) * GameData.money_multiplier()))
	var xp := int(round(float(e.xp) * GameData.xp_multiplier()))
	_run_money_earned += money
	_run_xp += xp
	GameData.add_money(money)
	if e.is_boss:
		if _boss == e:
			_boss = null
		hud.hide_boss()


func _on_wave_cleared() -> void:
	var wave: Dictionary = _waves[_wave_index]
	var bonus := int(round(float(wave.get("bonus", 0)) * GameData.money_multiplier()))
	if bonus > 0:
		_run_money_earned += bonus
		GameData.add_money(bonus)
	if _wave_index >= _waves.size() - 1:
		if _floor < Catalog.FLOORS.size() - 1:
			_begin_next_floor()
		else:
			_begin_victory()
		return
	hud.set_banner("%s  +%d" % [Loc.t("dg_wave_clear"), bonus], 1.7, UiKit.GREEN)
	AudioManager.play_sfx("levelup", 0.02, -6.0)
	_phase = "clear_wait"
	_phase_timer = Catalog.WAVE_CLEAR_DELAY


## Última oleada del piso superada: se abre el portal al siguiente piso.
func _begin_next_floor() -> void:
	_phase = "floor_clear"
	_phase_timer = 2.8
	_elapsed_running = false
	var next_fd := Catalog.floor_data(_floor + 1)
	var next_name := Loc.t(str(next_fd.get("name", "floor_2_name")))
	hud.set_banner("%s  ·  %s" % [Loc.t("dg_floor_clear") % (_floor + 1), Loc.t("dg_next_floor") % next_name], 2.6, UiKit.GOLD)
	AudioManager.play_sfx("levelup", 0.0, -2.0)
	AudioManager.play_sfx("portal", 0.0, -3.0)
	if player != null:
		player.input_enabled = false
		player.model.celebrate()
	hud.joystick.reset()
	hud.clear_interact()
	hud.hide_boss()
	if player != null:
		FX.ring_pulse(self, player.global_position, UiKit.GOLD, 4.5, 0.85)
		FX.gold_sparkle(self, player.global_position)
		FX.burst(self, player.global_position + Vector3(0, 1.4, 0), _floor_color("accent", Color(0.7, 0.6, 1.0)), 22, 4.6, 0.22, 0.8, -3.0)


func _go_next_floor() -> void:
	if _leaving or _finishing:
		return
	_leaving = true
	var run := {
		"kills": _run_kills,
		"money_earned": _run_money_earned,
		"xp": _run_xp,
		"time": _elapsed,
	}
	Router.change_scene(Router.DUNGEON_PATH, {"floor": mini(_floor + 1, Catalog.FLOORS.size() - 1), "run": run})


func _begin_victory() -> void:
	_phase = "victory"
	_phase_timer = 3.0
	_elapsed_running = false
	_victory_bonus_shown = false
	_run_money_earned += Catalog.VICTORY_BONUS
	GameData.add_money(Catalog.VICTORY_BONUS)
	if player != null:
		player.input_enabled = false
		player.model.celebrate()
	hud.joystick.reset()
	hud.clear_interact()
	hud.hide_boss()
	hud.set_banner(Loc.t("dg_victory"), 2.4, UiKit.GOLD)
	AudioManager.play_sfx("victory", 0.0, 0.0)
	if player != null:
		FX.gold_sparkle(self, player.global_position)
		FX.ring_pulse(self, player.global_position, UiKit.GOLD, 4.0, 0.8)
		FX.burst(self, player.global_position + Vector3(0, 1.5, 0), Color(1.0, 0.85, 0.4), 26, 5.0, 0.22, 0.9, -3.0)


func _on_player_died() -> void:
	if _phase == "victory" or _phase == "defeat" or _phase == "done" or _phase == "floor_clear" or _finishing:
		return
	_phase = "defeat"
	_phase_timer = 2.3
	_elapsed_running = false
	hud.hide_boss()
	hud.joystick.reset()
	hud.clear_interact()
	hud.set_banner(Loc.t("dg_defeat"), 2.0, Color(1.0, 0.48, 0.55))
	AudioManager.play_sfx("damage", 0.0, 0.0)


func _finish(victory: bool) -> void:
	if _finishing:
		return
	_finishing = true
	_phase = "done"
	if hud != null:
		hud.clear_interact()
		hud.joystick.reset()
	if player != null:
		player.input_enabled = false
	var waves_before := 0
	for fi in _floor:
		waves_before += Catalog.waves_for_floor(fi).size()
	var wave_total := Catalog.total_waves()
	var wave_reached := wave_total if victory else clampi(waves_before + _wave_index + 1, 1, wave_total)
	var floors_total := Catalog.FLOORS.size()
	var floor_reached := floors_total if victory else _floor + 1
	var money_lost := 0
	if not victory:
		money_lost = int(floor(float(_run_money_earned) * 0.25))
		if money_lost > 0:
			GameData.add_money(-money_lost)
	var prev_best_wave := GameData.dungeon_best_wave
	var new_record := false
	if wave_reached > prev_best_wave:
		GameData.dungeon_best_wave = wave_reached
		new_record = true
	if victory:
		GameData.dungeon_clears += 1
		if GameData.dungeon_best_time <= 0.0 or _elapsed < GameData.dungeon_best_time:
			GameData.dungeon_best_time = _elapsed
			new_record = true
	GameData.total_kills += _run_kills
	var levels_gained := GameData.add_xp(_run_xp)
	GameData.save_game()
	GameData.last_run = {
		"victory": victory,
		"wave_reached": wave_reached,
		"wave_total": wave_total,
		"floor_reached": floor_reached,
		"floors_total": floors_total,
		"floor_index": _floor,
		"floor_name_key": str(_fd.get("name", "floor_1_name")),
		"kills": _run_kills,
		"money_earned": _run_money_earned,
		"money_lost": money_lost,
		"xp_earned": _run_xp,
		"time": _elapsed,
		"level": GameData.level,
		"levels_gained": levels_gained,
		"record": new_record,
		"clears": GameData.dungeon_clears,
	}
	Router.change_scene(Router.RESULTS_PATH, {"victory": victory})


# ================================================================= PROCESS ====
func _process(delta: float) -> void:
	_time += delta
	if _elapsed_running and not _finishing:
		_elapsed += delta

	match _phase:
		"intro":
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				_start_wave(0)
		"spawning":
			_spawn_timer -= delta
			if _spawn_timer <= 0.0 and not _finishing:
				if _pending.is_empty():
					_phase = "fighting"
				else:
					var key := str(_pending.pop_front())
					_spawn_enemy(key, _spawn_pos_for(key))
					_spawn_timer = 1.0 if key == "boss" else 0.42
		"fighting":
			if _pending.is_empty() and _alive_count() == 0 and not _finishing:
				_on_wave_cleared()
		"clear_wait":
			_phase_timer -= delta
			if _phase_timer <= 0.0 and not _finishing:
				_start_wave(_wave_index + 1)
		"floor_clear":
			_phase_timer -= delta
			if _phase_timer <= 0.0 and not _finishing:
				_go_next_floor()
		"victory":
			_phase_timer -= delta
			if not _victory_bonus_shown and _phase_timer <= 1.5:
				_victory_bonus_shown = true
				if hud != null:
					hud.set_banner(Loc.t("dg_bonus") % Catalog.VICTORY_BONUS, 1.8, UiKit.GREEN)
			if _phase_timer <= 0.0:
				_finish(true)
		"defeat":
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				_finish(false)

	# Barra del jefe
	if _boss != null and is_instance_valid(_boss) and _boss.alive and hud != null:
		hud.update_boss(float(_boss.hp) / float(maxi(1, _boss.max_hp)))
	# Luces parpadeantes
	for f in _flicker:
		var fd: Dictionary = f
		var l: OmniLight3D = fd["light"]
		if is_instance_valid(l):
			l.light_energy = float(fd["base"]) * (0.85 + 0.15 * sin(_time * float(fd["speed"]) + float(fd["phase"])))
	# Cristales flotantes
	for fl in _floaters:
		var od: Dictionary = fl
		var n: Node3D = od["node"]
		if is_instance_valid(n):
			n.position.y = float(od["base_y"]) + sin(_time * float(od["speed"]) + float(od["phase"])) * float(od["amp"])
			if bool(od.get("spin", false)):
				n.rotation.y += delta * 0.7
	# Ataque / esquiva manteniendo pulsado
	if player != null and hud != null and player.alive and not _finishing and not hud.pause_menu.is_open():
		if hud.is_attack_held():
			player.try_attack()
		if hud.is_dodge_held():
			player.try_dodge()
		if hud.is_jump_held():
			player.try_jump()
