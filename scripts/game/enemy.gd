class_name Enemy
extends CharacterBody3D
## Enemigo de la mazmorra con nivel aleatorio según el piso, stats escalados e IA mejorada:
## acecho en círculo, embestidas, retroceso tras atacar, golpe de área del gólem,
## fase de furia y oleadas de invocación del jefe.

signal died(enemy: Enemy)
signal summon_requested(type_key: String)

const AGENT_RADIUS := 0.5

var type_key: String = "slime"
var cfg: Dictionary = {}
var hp: int = 10
var max_hp: int = 10
var level: int = 1
var damage: int = 8
var money: int = 6
var xp: int = 12
var alive: bool = false
var body_radius: float = 0.55
var is_boss: bool = false
var model: EnemyModel

var _player: Player = null
var _fx_root: Node = null
var _state: String = "chase"
var _timer: float = 0.0
var _attack_cd: float = 0.6
var _stagger: float = 0.0
var _knock: Vector3 = Vector3.ZERO
var _orbit: float = 1.0
var _summon_cd: float = 6.0
var _t: float = 0.0
var _recover_time: float = 0.38
var _strafe: float = 0.3
var _strafe_timer: float = 0.0
var _lunge_cd: float = 2.5
var _lunge_timer: float = 0.0
var _lunge_dir: Vector3 = Vector3.ZERO
var _slam_cd: float = 4.5
var _slam: bool = false
var _enraged: bool = false
var _summons_done: int = 0


func setup(key: String, player: Player, fx_root: Node, tier_bonus: float = 0.0, floor_index: int = 0) -> void:
	type_key = key
	cfg = Catalog.enemy(key)
	is_boss = bool(cfg.get("is_boss", false))
	var fd := Catalog.floor_data(floor_index)
	# Nivel aleatorio: sube con el piso y con el bonus de dificultad del jugador.
	var lvl_min := 1 + floor_index * 2 + int(floor(float(tier_bonus) * 6.0))
	var lvl_span := 1 + floor_index + (2 if is_boss else 0)
	level = randi_range(lvl_min, lvl_min + lvl_span)
	var hp_mult := float(fd.get("hp_mult", 1.0)) * (1.0 + 0.2 * float(maxi(0, floor_index - 1)))
	var dmg_mult := float(fd.get("dmg_mult", 1.0)) * (1.0 + 0.1 * float(maxi(0, floor_index - 1)))
	var money_mult := float(fd.get("money_mult", 1.0))
	var lvl := float(level - 1)
	hp = int(round(float(cfg["hp"]) * (1.0 + 0.15 * lvl) * hp_mult * (1.0 + tier_bonus)))
	max_hp = hp
	damage = int(round(float(cfg["damage"]) * (1.0 + 0.08 * lvl) * dmg_mult * (1.0 + tier_bonus * 0.5)))
	money = int(round(float(cfg["money"]) * money_mult * (1.0 + 0.1 * lvl)))
	xp = int(round(float(cfg["xp"]) * (1.0 + 0.08 * lvl) * (1.0 + 0.2 * float(floor_index))))
	body_radius = float(cfg["radius"])
	_player = player
	_fx_root = fx_root
	_orbit = 1.0 if randf() > 0.5 else -1.0
	_strafe = randf_range(0.25, 0.75) * _orbit
	_recover_time = 0.6 if is_boss else 0.36
	_t = randf() * 10.0

	name = "Enemy_%s_L%d" % [key, level]
	collision_layer = 4
	collision_mask = 1
	add_to_group("enemies")
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = body_radius
	cap.height = float(cfg["height"])
	shape.shape = cap
	shape.position = Vector3(0, float(cfg["height"]) * 0.5, 0)
	add_child(shape)
	model = EnemyModel.new()
	model.name = "Model"
	add_child(model)
	model.setup(type_key, cfg)
	if not is_boss:
		var grow := 1.0 + minf(0.18, 0.02 * float(level - 1))
		model.scale = Vector3.ONE * grow
	alive = true
	_state = "chase"
	_timer = 0.0
	_attack_cd = 0.9 + randf() * 0.7


func display_name() -> String:
	return "%s  Nv %d" % [Loc.t(str(cfg.get("name", "enemy_slime"))), level]


func _base_speed() -> float:
	var s := float(cfg["speed"]) * (1.0 + 0.012 * float(level - 1))
	if _enraged:
		s *= 1.3
	return s


func _target_dist() -> float:
	if _player == null:
		return 999.0
	var d := _player.global_position - global_position
	d.y = 0.0
	return d.length()


func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 9.0, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_t += delta
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_lunge_cd = maxf(0.0, _lunge_cd - delta)
	_slam_cd = maxf(0.0, _slam_cd - delta)
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(0.9, 2.2)
		_strafe = randf_range(0.2, 0.85) * _orbit
		if randf() < 0.3:
			_orbit = -_orbit

	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 24.0 * delta

	if _player == null or not _player.alive:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		move_and_slide()
		model.set_chasing(false)
		return

	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var dir_to := to_player / dist if dist > 0.001 else Vector3.ZERO
	var speed := _base_speed()
	var reach := float(cfg["range"])
	var side := Vector3(-dir_to.z, 0.0, dir_to.x) * _orbit
	var move_vec := Vector3.ZERO

	match _state:
		"stagger":
			_stagger -= delta
			velocity.x = _knock.x
			velocity.z = _knock.z
			_knock = _knock.move_toward(Vector3.ZERO, 34.0 * delta)
			if _stagger <= 0.0:
				_state = "chase"
			_update_boss(delta)
			move_and_slide()
			return
		"lunge":
			# Embestida rápida hacia delante (limo y murciélago).
			_lunge_timer -= delta
			move_vec = _lunge_dir * speed * 2.35
			_face(_lunge_dir, delta)
			if _lunge_timer <= 0.0:
				_state = "chase"
				_attack_cd = maxf(_attack_cd, 0.35)
		"retreat":
			# Retrocede en círculo tras atacar para volver a embestir.
			_timer -= delta
			move_vec = (-dir_to * 0.7 + side * 0.7).normalized() * speed * 0.9
			_face(dir_to, delta)
			if _timer <= 0.0:
				_state = "chase"
		"chase":
			model.set_chasing(true)
			if dist > reach * 0.82:
				var steer := (dir_to + side * _strafe).normalized()
				move_vec = steer * speed
			else:
				# Demasiado cerca: rodea al jugador en vez de quedarse quieto.
				move_vec = (-dir_to * 0.25 + side * 0.6).normalized() * speed * 0.62
			_face(dir_to, delta)
			if (type_key == "slime" or type_key == "bat") and _lunge_cd <= 0.0 and dist > reach + 0.7 and dist < reach + 3.6 and _strafe_timer > 0.0:
				_state = "lunge"
				_lunge_dir = dir_to
				_lunge_timer = 0.3
				_lunge_cd = randf_range(2.4, 3.8)
			elif dist <= reach * 0.92 and _attack_cd <= 0.0:
				_begin_windup(dist)
		"windup":
			move_vec = dir_to * speed * 0.16
			_face(dir_to, delta)
			_timer -= delta
			if _timer <= 0.0:
				_execute_attack(dist)
		"recover":
			_face(dir_to, delta * 0.6)
			_timer -= delta
			if _timer <= 0.0:
				_state = "chase"

	# Separación entre enemigos para no amontonarse.
	if _state == "chase" or _state == "retreat" or _state == "lunge":
		move_vec += _separation() * 3.4

	velocity.x = move_vec.x
	velocity.z = move_vec.z
	move_and_slide()
	_update_boss(delta)


func _separation() -> Vector3:
	var push := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("enemies"):
		var other := node as Enemy
		if other == null or other == self or not other.alive:
			continue
		var dv := global_position - other.global_position
		dv.y = 0.0
		var dl := dv.length()
		var min_d := body_radius + other.body_radius + 0.4
		if dl < min_d and dl > 0.001:
			push += dv / dl * (min_d - dl)
	return push


func _update_boss(delta: float) -> void:
	if not is_boss:
		return
	var ratio := float(hp) / float(maxi(1, max_hp))
	if not _enraged and ratio < 0.35:
		_enraged = true
		_orbit = -_orbit
		var root0 := _fx()
		if root0 != null:
			FX.ring_pulse(root0, global_position, Color(1.0, 0.3, 0.2), float(cfg.get("aoe", 3.4)) * 1.6, 0.7)
			FX.burst(root0, global_position + Vector3(0, 1.5, 0), Color(1.0, 0.4, 0.3), 20, 4.5, 0.24, 0.6, -4.0)
	# Invoca refuerzos en tres umbrales de vida (75 %, 50 % y 25 %).
	_summon_cd -= delta
	var limits := [0.8, 0.55, 0.3]
	if _summons_done < limits.size() and ratio < float(limits[_summons_done]) and _summon_cd <= 0.0 and hp > 0:
		_summon_cd = 6.0
		_summons_done += 1
		summon_requested.emit("slime" if _summons_done == 2 else "bat")


func _begin_windup(dist: float) -> void:
	_state = "windup"
	_slam = false
	_timer = float(cfg["windup"])
	if _enraged:
		_timer *= 0.82
	model.windup(_timer)
	if type_key == "golem" and _slam_cd <= 0.0 and dist < 3.1:
		_slam = true
		_slam_cd = 5.5
		_timer = 0.72
		model.clear_windup()
		model.windup(_timer)
		var root_g := _fx()
		if root_g != null:
			FX.ring_pulse(root_g, global_position, Color(0.8, 0.7, 0.5), 2.8, _timer)
	if is_boss:
		var root := _fx()
		if root != null:
			FX.ring_pulse(root, global_position, Color(1.0, 0.3, 0.25), float(cfg.get("aoe", 3.4)), _timer)


func _execute_attack(dist: float) -> void:
	model.clear_windup()
	model.play_attack()
	var root := _fx()
	var aoe_mode := is_boss or _slam
	if aoe_mode:
		var aoe := float(cfg.get("aoe", 3.4)) if is_boss else 2.7
		if root != null:
			FX.ring_pulse(root, global_position, Color(1.0, 0.32, 0.22), aoe * 1.25, 0.45)
		AudioManager.play_sfx("attack", -0.1, -2.0)
		if _player != null and _player.alive:
			if dist <= aoe:
				_player.take_damage(damage, global_position)
			elif dist <= aoe + 0.9:
				_player.take_damage(int(round(float(damage) * 0.5)), global_position)
		_slam = false
	else:
		if root != null:
			FX.slash(root, global_position + Vector3(0, float(cfg["height"]) * 0.25 - 1.15, 0) + global_transform.basis.z * -0.4, rotation.y + PI, cfg["color"], float(cfg["range"]) * 0.85)
		AudioManager.play_sfx("attack", 0.1, -6.0)
		if _player != null and _player.alive and dist <= float(cfg["range"]) + 0.65:
			_player.take_damage(damage, global_position)
	# IA: a veces retrocede tras atacar (murciélagos casi siempre).
	var retreat_chance := 0.3
	if type_key == "bat":
		retreat_chance = 0.6
	elif type_key == "golem":
		retreat_chance = 0.0
	if not is_boss and randf() < retreat_chance:
		_state = "retreat"
		_timer = randf_range(0.55, 1.05)
	else:
		_state = "recover"
		_timer = _recover_time
	_attack_cd = float(cfg["cooldown"]) * (0.72 if _enraged else 1.0)


func _fx() -> Node:
	if _fx_root != null and is_instance_valid(_fx_root):
		return _fx_root
	return get_parent()


## Devuelve true si el golpe mata al enemigo.
func take_damage(amount: int, from_pos: Vector3, knock_scale: float = 1.0) -> bool:
	if not alive:
		return false
	hp -= amount
	var root := _fx()
	var col: Color = cfg.get("color", Color(0.5, 0.9, 0.6))
	AudioManager.play_sfx("damage", 0.12, -4.0)
	if root != null:
		FX.damage_number(root, global_position + Vector3(0, float(cfg["height"]) * 0.9, 0), str(amount), Color(1.0, 0.95, 0.55) if amount >= 20 else Color(1, 1, 1), amount >= 20)
		FX.burst(root, global_position + Vector3(0, float(cfg["height"]) * 0.55, 0), col.lightened(0.25), 8, 3.6, 0.2, 0.38, -6.0)
	model.hit_react()
	if hp <= 0:
		_die(from_pos)
		return true
	# Retroceso y posible interrupción del ataque
	var away := global_position - from_pos
	away.y = 0.0
	if away.length() < 0.01:
		away = Vector3(0, 0, 1)
	away = away.normalized()
	var k := 7.5 * knock_scale * float(cfg.get("knock", 1.0))
	if _state == "windup":
		model.clear_windup()
		_slam = false
		_state = "chase"
		_attack_cd = maxf(_attack_cd, 0.5)
	if _state != "recover":
		_state = "stagger"
		_stagger = 0.05 if is_boss else 0.17
		_knock = away * k
		velocity.x = _knock.x
		velocity.z = _knock.z
	return false


func _die(from_pos: Vector3) -> void:
	if not alive:
		return
	alive = false
	_state = "dead"
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	var root := _fx()
	var col: Color = cfg.get("color", Color(0.5, 0.9, 0.6))
	if root != null:
		FX.poof(root, global_position + Vector3(0, float(cfg["height"]) * 0.5, 0), col, 1.5 if is_boss else 1.0)
		if is_boss:
			FX.ring_pulse(root, global_position, Color(1.0, 0.8, 0.3), 5.0, 0.8)
			FX.gold_sparkle(root, global_position)
	if is_boss:
		AudioManager.play_sfx("chest", 0.2, -7.0)
	died.emit(self)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(model, "scale", Vector3(0.05, 0.05, 0.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(model, "position:y", 0.6, 0.35)
	tw.chain().tween_callback(queue_free)
