class_name Ally
extends Node3D
## Compañero felino controlado por la IA (co-op offline): sigue al jugador y,
## en la mazmorra, ataca solo al enemigo más cercano con el arma de su rol.

const FOLLOW_DIST := 2.5
const MAX_LEASH := 6.5
const ENGAGE_RANGE := 11.5

var companion: Dictionary = {}
var player: Player = null
var fx_root: Node = null
var model: CatModel = null

var _slot: int = 0
var _attack_cd: float = 0.0
var _retarget: float = 0.0
var _target: Enemy = null
var _ready_pos: bool = false
var _t: float = 0.0
var _damage_mult: float = 1.0
var _weapon: Dictionary = {}


func setup(comp: Dictionary, p_player: Player, p_fx_root: Node, slot: int = 0, damage_mult: float = 1.0) -> void:
	companion = comp
	player = p_player
	fx_root = p_fx_root
	_slot = slot
	_damage_mult = maxf(0.2, damage_mult)
	_weapon = Catalog.weapon(str(comp.get("weapon", "katana_basic")))
	model = CatModel.new()
	model.name = "AllyModel"
	add_child(model)
	model.set_skin({
		"fur": comp.get("fur", Color(0.8, 0.82, 0.96)),
		"belly": comp.get("belly", Color(0.94, 0.94, 1.0)),
		"accent": comp.get("accent", Color(0.4, 0.44, 0.82)),
		"eye": comp.get("eye", Color(1.0, 0.85, 0.3)),
		"glow": float(comp.get("glow", 0.2)),
	})
	model.set_weapon(_weapon)
	if player != null and is_instance_valid(player):
		var off := _follow_offset()
		global_position = player.global_position + off + Vector3(0, -0.3, 0)
		rotation.y = player.rotation.y
		_ready_pos = true
	_attack_cd = 0.3 + 0.18 * float(_slot)


func _follow_offset() -> Vector3:
	# Uno detrás-izquierda y otro detrás-derecha, separados del jugador y entre sí.
	var side := -1.0 if _slot % 2 == 0 else 1.0
	var back := 1.7 + 0.45 * float(_slot)
	return Vector3(side * (FOLLOW_DIST - 0.4), 0.0, back)


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _nearest_enemy(max_range: float) -> Enemy:
	if player == null or not is_instance_valid(player):
		return null
	var best: Enemy = null
	var best_score := 1e9
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e == null or not e.alive:
			continue
		var ppos := player.global_position
		# No perseguir enemigos que estén demasiado lejos del jugador.
		if _flat(e.global_position - ppos).length() > max_range:
			continue
		var d := _flat(e.global_position - global_position).length()
		if d < best_score:
			best_score = d
			best = e
	return best


func _reach() -> float:
	var special := str(_weapon.get("special", "cone"))
	if special == "projectile" or special == "nova":
		return 7.8
	if special == "dash":
		return 3.2
	return float(_weapon.get("range", 2.2)) + 0.7


func _process(delta: float) -> void:
	if model == null:
		return
	if player == null or not is_instance_valid(player) or not player.alive:
		model.set_moving(false)
		return
	_t += delta
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_retarget -= delta
	if _target != null and (not is_instance_valid(_target) or not _target.alive):
		_target = null
	if _target == null and _retarget <= 0.0:
		_retarget = 0.35
		_target = _nearest_enemy(ENGAGE_RANGE)

	var ppos := player.global_position
	var cur := global_position
	var goal := ppos + _follow_offset().rotated(Vector3.UP, player.rotation.y)
	var face_yaw := rotation.y
	var want_move := true
	var engaged := false

	if _target != null and is_instance_valid(_target) and _target.alive:
		var tp := _target.global_position
		if _flat(tp - ppos).length() <= ENGAGE_RANGE + 1.5:
			engaged = true
			var to_t := _flat(tp - cur)
			var dist_t := to_t.length()
			var reach := _reach()
			if dist_t > 0.05:
				face_yaw = atan2(-to_t.x, -to_t.z)
			if dist_t > reach * 0.82:
				goal = tp - to_t.normalized() * (reach * 0.7)
				# Sin alejarse demasiado del jugador.
				var from_player := _flat(goal - ppos)
				if from_player.length() > MAX_LEASH:
					goal = ppos + from_player.normalized() * MAX_LEASH
			else:
				want_move = false
				goal = cur
				_attack_target(tp, reach, dist_t)

	if not _ready_pos:
		global_position = Vector3(goal.x, maxf(0.0, goal.y - 0.3), goal.z)
		_ready_pos = true

	var flat_cur := Vector3(cur.x, 0.0, cur.z)
	var flat_goal := Vector3(goal.x, 0.0, goal.z)
	var dist_goal := flat_cur.distance_to(flat_goal)
	if dist_goal > 18.0:
		global_position = Vector3(flat_goal.x, maxf(0.0, ppos.y - 0.3), flat_goal.z)
		rotation.y = face_yaw
		model.set_moving(false)
		return

	var speed := 7.6 if engaged else 6.6
	var step := speed * delta
	if want_move and dist_goal > 0.35:
		var dir := (flat_goal - flat_cur).normalized()
		var nx := cur.x + dir.x * minf(step, dist_goal)
		var nz := cur.z + dir.z * minf(step, dist_goal)
		if player.bounds_radius > 0.0:
			var c := player.bounds_center
			var offb := Vector2(nx - c.x, nz - c.z)
			var limit := player.bounds_radius + 0.4
			if offb.length() > limit:
				offb = offb.normalized() * limit
				nx = c.x + offb.x
				nz = c.z + offb.y
		global_position = Vector3(nx, lerpf(cur.y, maxf(0.0, ppos.y - 0.3), clampf(delta * 8.0, 0.0, 1.0)), nz)
		if not engaged:
			face_yaw = atan2(-dir.x, -dir.z)
		model.set_moving(true)
	else:
		global_position = Vector3(cur.x, lerpf(cur.y, maxf(0.0, ppos.y - 0.3), clampf(delta * 8.0, 0.0, 1.0)), cur.z)
		model.set_moving(false)

	if want_move and dist_goal > 0.35 and not engaged and rotation.y != face_yaw:
		rotation.y = lerp_angle(rotation.y, face_yaw, clampf(delta * 11.0, 0.0, 1.0))
	elif engaged:
		rotation.y = lerp_angle(rotation.y, face_yaw, clampf(delta * 14.0, 0.0, 1.0))


func _attack_target(tp: Vector3, reach: float, dist_t: float) -> void:
	if _attack_cd > 0.0 or _target == null or not is_instance_valid(_target) or not _target.alive:
		return
	if dist_t > reach + 0.9:
		return
	_attack_cd = maxf(0.12, float(companion.get("cooldown", 0.8)))
	model.play_attack()
	var base_dmg := float(companion.get("damage", 8)) * _damage_mult
	var dmg := maxi(1, int(round(base_dmg)))
	_target.take_damage(dmg, global_position, 0.85)
	var col: Color = _weapon.get("blade", Color(0.9, 0.86, 1.0))
	AudioManager.play_sfx("attack", 0.26 + 0.07 * float(_slot), -9.0)
	var root := fx_root
	if root == null or not is_instance_valid(root):
		root = get_parent()
	if root == null:
		return
	var special := str(_weapon.get("special", "cone"))
	if special == "projectile" or special == "nova":
		FX.burst(root, tp + Vector3(0, 0.9, 0), col, 8, 3.0, 0.16, 0.32, -1.0)
		FX.ring_pulse(root, Vector3(tp.x, 0.08, tp.z), col, 1.35 if special == "projectile" else 2.1, 0.3)
	else:
		var dir_to := _flat(tp - global_position)
		if dir_to.length() < 0.05:
			dir_to = Vector3(0, 0, -1)
		FX.slash(root, global_position + dir_to.normalized() * 0.9 + Vector3(0, 0.3, 0), rotation.y + PI, col, 2.0)
