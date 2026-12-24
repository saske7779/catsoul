class_name Enemy
extends CharacterBody3D
## Enemigo instanciado en la mazmorra: persecución, aviso de ataque, golpe y aturdimiento.

signal died(enemy: Enemy)
signal summon_requested(type_key: String)

const AGENT_RADIUS := 0.5

var type_key: String = "slime"
var cfg: Dictionary = {}
var hp: int = 10
var max_hp: int = 10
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
var _summon_cd: float = 9.0
var _t: float = 0.0
var _recover_time: float = 0.38
var _facing_yaw: float = 0.0


func setup(key: String, player: Player, fx_root: Node, tier_bonus: float = 0.0) -> void:
	type_key = key
	cfg = Catalog.enemy(key)
	hp = int(round(float(cfg["hp"]) * (1.0 + tier_bonus)))
	max_hp = hp
	body_radius = float(cfg["radius"])
	is_boss = bool(cfg.get("is_boss", false))
	_player = player
	_fx_root = fx_root
	_orbit = 1.0 if randf() > 0.5 else -1.0
	_recover_time = 0.62 if is_boss else 0.38
	_t = randf() * 10.0

	name = "Enemy_%s" % key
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
	if is_boss:
		scale = Vector3.ONE * 1.0
	alive = true
	_state = "chase"
	_timer = 0.0
	_attack_cd = 0.9 + randf() * 0.5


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
	var speed := float(cfg["speed"])
	var reach := float(cfg["range"])
	var move_vec := Vector3.ZERO

	match _state:
		"stagger":
			_stagger -= delta
			velocity.x = _knock.x
			velocity.z = _knock.z
			_knock = _knock.move_toward(Vector3.ZERO, 34.0 * delta)
			if _stagger <= 0.0:
				_state = "chase"
			move_and_slide()
			return
		"chase":
			model.set_chasing(true)
			if dist > reach * 0.82:
				var side := Vector3(-dir_to.z, 0.0, dir_to.x) * _orbit
				var steer := (dir_to + side * 0.28).normalized()
				move_vec = steer * speed
			else:
				move_vec = dir_to * speed * 0.15
			_face(dir_to, delta)
			if dist <= reach * 0.92 and _attack_cd <= 0.0:
				_begin_windup()
		"windup":
			move_vec = dir_to * speed * 0.18
			_face(dir_to, delta)
			_timer -= delta
			if _timer <= 0.0:
				_execute_attack(dist)
		"recover":
			_face(dir_to, delta * 0.6)
			_timer -= delta
			if _timer <= 0.0:
				_state = "chase"

	velocity.x = move_vec.x
	velocity.z = move_vec.z
	move_and_slide()

	# El jefe invoca murciélagos cuando pierde vida.
	if is_boss:
		_summon_cd -= delta
		if _summon_cd <= 0.0 and hp < max_hp * 0.75 and hp > 0:
			_summon_cd = 11.0
			summon_requested.emit("bat")


func _begin_windup() -> void:
	_state = "windup"
	_timer = float(cfg["windup"])
	model.windup(_timer)
	if is_boss:
		var root := _fx()
		if root != null:
			FX.ring_pulse(root, global_position, Color(1.0, 0.3, 0.25), float(cfg.get("aoe", 3.4)), _timer)


func _execute_attack(dist: float) -> void:
	model.clear_windup()
	model.play_attack()
	var root := _fx()
	if is_boss:
		var aoe := float(cfg.get("aoe", 3.4))
		if root != null:
			FX.ring_pulse(root, global_position, Color(1.0, 0.32, 0.22), aoe * 1.25, 0.45)
		AudioManager.play_sfx("attack", 0.0, -2.0)
		if _player != null and _player.alive:
			if dist <= aoe:
				_player.take_damage(int(cfg["damage"]), global_position)
			elif dist <= aoe + 0.9:
				_player.take_damage(int(round(float(cfg["damage"]) * 0.5)), global_position)
	else:
		if root != null:
			FX.slash(root, global_position + Vector3(0, float(cfg["height"]) * 0.25 - 1.15, 0) + global_transform.basis.z * -0.4, rotation.y + PI, cfg["color"], float(cfg["range"]) * 0.85)
		AudioManager.play_sfx("attack", 0.1, -6.0)
		if _player != null and _player.alive and dist <= float(cfg["range"]) + 0.65:
			_player.take_damage(int(cfg["damage"]), global_position)
	_state = "recover"
	_timer = _recover_time
	_attack_cd = float(cfg["cooldown"])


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
