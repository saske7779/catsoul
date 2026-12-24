class_name Player
extends CharacterBody3D
## Jugador: gato guerrero en tercera persona con cámara, ataque cuerpo a cuerpo, esquiva y energía.

signal hp_changed(cur: int, maxv: int)
signal energy_changed(cur: float, maxv: float)
signal died

const WALK_SPEED := 6.4
const ACCEL := 42.0
const DODGE_SPEED := 17.5
const DODGE_TIME := 0.2
const DODGE_COOLDOWN := 0.5
const DODGE_COST := 25.0
const ENERGY_REGEN := 16.0
const ENERGY_DELAY := 0.85
const INVULN_TIME := 0.85
const CAM_MIN_PITCH := -1.12
const CAM_MAX_PITCH := -0.06

var max_hp: int = 100
var hp: int = 100
var max_energy: float = 100.0
var energy: float = 100.0
var mode: String = "world"
var alive: bool = true
var input_enabled: bool = true
var camera_control_enabled: bool = true
var move_input: Vector2 = Vector2.ZERO

var model: CatModel
var cam_pivot: Node3D
var camera: Camera3D
var fx_root: Node = null

var cam_yaw: float = 0.0
var cam_pitch: float = -0.42
var cam_distance: float = 6.9
var bounds_radius: float = 0.0
var bounds_center: Vector3 = Vector3.ZERO

var _attack_cd: float = 0.0
var _dodge_cd: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.ZERO
var _invuln: float = 0.0
var _energy_delay: float = 0.0
var _shake: float = 0.0
var _last_energy_sent: float = -1.0
var _last_hp_sent: int = -1
var _step_phase: float = 0.0


func _ready() -> void:
	name = "Player"
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	add_to_group("player")
	_build_body()
	refresh_stats(false)
	hp = max_hp
	energy = max_energy
	emit_signals(true)


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.55
	shape.shape = cap
	shape.position = Vector3(0, 0.8, 0)
	add_child(shape)

	model = CatModel.new()
	model.name = "CatModel"
	add_child(model)
	model.set_skin(GameData.skin_data())
	model.set_weapon(GameData.weapon_stats())

	cam_pivot = Node3D.new()
	cam_pivot.name = "CamPivot"
	cam_pivot.top_level = true
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 62.0
	camera.near = 0.1
	camera.far = 150.0
	camera.position = Vector3(0, 0.35, cam_distance)
	camera.current = true
	cam_pivot.add_child(camera)
	_update_camera(0.0)


func refresh_stats(keep_ratio: bool = true) -> void:
	var old_max_hp := max_hp
	var old_max_en := max_energy
	max_hp = GameData.max_hp()
	max_energy = float(GameData.max_energy())
	if keep_ratio and old_max_hp > 0:
		hp = clampi(hp + maxi(0, max_hp - old_max_hp), 1, max_hp)
		energy = clampf(energy + maxf(0.0, max_energy - old_max_en), 0.0, max_energy)
	hp = clampi(hp, 0, max_hp)
	energy = clampf(energy, 0.0, max_energy)
	if model != null:
		model.set_skin(GameData.skin_data())
		model.set_weapon(GameData.weapon_stats())
	emit_signals(true)


func emit_signals(force: bool = false) -> void:
	if force or hp != _last_hp_sent:
		_last_hp_sent = hp
		hp_changed.emit(hp, max_hp)
	if force or absf(energy - _last_energy_sent) > 0.4:
		_last_energy_sent = energy
		energy_changed.emit(energy, max_energy)


func rotate_camera(rel: Vector2) -> void:
	if not camera_control_enabled:
		return
	var sens := float(GameData.settings.get("camera", 1.0))
	cam_yaw -= rel.x * 0.0055 * sens
	cam_pitch = clampf(cam_pitch - rel.y * 0.004 * sens, CAM_MIN_PITCH, CAM_MAX_PITCH)


func add_shake(amount: float) -> void:
	_shake = clampf(maxf(_shake, amount), 0.0, 1.2)


func forward_flat() -> Vector3:
	return Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))


func _desired_move() -> Vector2:
	var v := Vector2.ZERO
	# Joystick táctil (x derecha, y adelante positivo)
	var jl := move_input.length()
	if jl > 0.12:
		var s := float(GameData.settings.get("joystick", 1.0))
		var jv := Vector2(clampf(move_input.x * s, -1.0, 1.0), clampf(move_input.y * s, -1.0, 1.0))
		v = jv.limit_length(1.0)
	# Teclado (Input.get_vector: x derecha, y abajo positivo)
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if kb.length() > 0.15 and jl <= 0.12:
		v = Vector2(kb.x, -kb.y)
	return v


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.6)
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if cam_pivot == null:
		return
	var off := Vector3.ZERO
	if _shake > 0.001:
		off = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.22
	var target := global_position + Vector3(0, 1.85, 0) + off
	if delta <= 0.0:
		cam_pivot.global_position = target
	else:
		cam_pivot.global_position = cam_pivot.global_position.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
	cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0.0)


func _physics_process(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_invuln = maxf(0.0, _invuln - delta)
	if _energy_delay > 0.0:
		_energy_delay = maxf(0.0, _energy_delay - delta)
	else:
		energy = minf(max_energy, energy + ENERGY_REGEN * delta)

	if not alive:
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, ACCEL * delta)
		velocity.y -= 24.0 * delta
		move_and_slide()
		model.set_moving(false)
		emit_signals()
		return

	var wish := Vector2.ZERO
	if input_enabled:
		wish = _desired_move()
	var fwd := forward_flat()
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var dir := right * wish.x + fwd * wish.y
	if dir.length() > 1.0:
		dir = dir.normalized()

	if _dodge_timer > 0.0:
		_dodge_timer -= delta
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
	else:
		velocity.x = move_toward(velocity.x, dir.x * WALK_SPEED, ACCEL * delta)
		velocity.z = move_toward(velocity.z, dir.z * WALK_SPEED, ACCEL * delta)
		if dir.length() > 0.05:
			var target_yaw := atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 13.0, 0.0, 1.0))

	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 24.0 * delta

	var pre_vel := Vector3(velocity.x, 0.0, velocity.z)
	move_and_slide()
	# Bloqueo de seguridad: si el jugador cae fuera del mundo, vuelve al origen.
	if global_position.y < -8.0:
		global_position = bounds_center + Vector3(0, 0.3, 0)
		velocity = Vector3.ZERO
	# Límite circular de la zona jugable.
	if bounds_radius > 0.0:
		var off := Vector3(global_position.x - bounds_center.x, 0.0, global_position.z - bounds_center.z)
		var d := off.length()
		if d > bounds_radius:
			off = off / d * bounds_radius
			global_position.x = bounds_center.x + off.x
			global_position.z = bounds_center.z + off.z

	var speed_xz := Vector2(velocity.x, velocity.z).length()
	model.set_moving(speed_xz > 0.6 and _dodge_timer <= 0.0)
	if _dodge_timer > 0.0 and speed_xz > 8.0:
		_step_phase -= delta
		if _step_phase <= 0.0:
			_step_phase = 0.045
			var root := _fx()
			if root != null:
				FX.burst(root, global_position + Vector3(0, 0.25, 0), Color(0.45, 0.9, 1.0), 5, 1.6, 0.18, 0.35, 0.5)
	if pre_vel.length() > 0.0 and _invuln > 0.0:
		model.blink(_invuln)
	emit_signals()


func _fx() -> Node:
	if fx_root != null and is_instance_valid(fx_root):
		return fx_root
	var cs := get_tree().current_scene
	if cs != null:
		return cs
	return get_parent()


func _unhandled_input(event: InputEvent) -> void:
	if not alive or not input_enabled:
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		var vp_w := get_viewport().get_visible_rect().size.x
		if drag.position.x > vp_w * 0.3:
			rotate_camera(drag.relative)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			rotate_camera(mm.relative)
	elif event.is_action_pressed("attack"):
		try_attack()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dodge"):
		try_dodge()
		get_viewport().set_input_as_handled()


func current_damage() -> int:
	var w := GameData.weapon_stats()
	return int(round(float(w["damage"]) + float(GameData.level - 1) * 1.5))


func attack_cooldown_left() -> float:
	return _attack_cd


func try_attack() -> bool:
	if not alive or not input_enabled or _attack_cd > 0.0:
		return false
	var w := GameData.weapon_stats()
	_attack_cd = float(w["cooldown"])
	var reach := float(w["range"])
	var arc := float(w["arc"])
	var dmg := current_damage()
	var lifesteal := float(w.get("lifesteal", 0.0))
	var root := _fx()
	model.play_attack()
	AudioManager.play_sfx("attack", 0.09, -2.0)
	if root != null:
		FX.slash(root, global_position + forward_flat() * 0.55, rotation.y + PI, w["blade"], reach)

	var hits := 0
	var origin := global_position
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.alive:
			continue
		var to := enemy.global_position - origin
		to.y = 0.0
		var dist := to.length()
		if dist > reach + enemy.body_radius:
			continue
		var fdot := 0.15
		if dist > 0.05:
			fdot = forward_flat().dot(to / dist)
		if fdot >= arc or dist < 1.15:
			var killed := enemy.take_damage(dmg, origin, 1.0)
			hits += 1
			if lifesteal > 0.0:
				_heal_silent(int(ceil(float(dmg) * lifesteal)))
			if killed:
				pass
	if hits > 0:
		add_shake(0.22)
		energy = minf(max_energy, energy + 4.0)
		_energy_delay = minf(_energy_delay, 0.35)
	return true


func try_dodge() -> bool:
	if not alive or not input_enabled or _dodge_cd > 0.0 or energy < DODGE_COST:
		return false
	var wish := _desired_move()
	var fwd := forward_flat()
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var dir := right * wish.x + fwd * wish.y
	if dir.length() < 0.1:
		dir = -global_transform.basis.z
		dir.y = 0.0
	dir = dir.normalized()
	_dodge_dir = dir
	_dodge_timer = DODGE_TIME
	_dodge_cd = DODGE_COOLDOWN
	_invuln = maxf(_invuln, DODGE_TIME + 0.14)
	energy = maxf(0.0, energy - DODGE_COST)
	_energy_delay = ENERGY_DELAY
	model.blink(_invuln)
	AudioManager.play_sfx("dodge", 0.06, -2.0)
	var root := _fx()
	if root != null:
		FX.burst(root, global_position + Vector3(0, 0.3, 0), Color(0.45, 0.9, 1.0), 10, 3.2, 0.2, 0.4, 0.5)
	return true


func is_invulnerable() -> bool:
	return _invuln > 0.0


func take_damage(amount: int, from_pos: Vector3 = Vector3.ZERO) -> bool:
	if not alive or mode == "world" or _invuln > 0.0 or amount <= 0:
		return false
	hp = maxi(0, hp - amount)
	_invuln = INVULN_TIME
	model.blink(INVULN_TIME)
	add_shake(0.55)
	AudioManager.play_sfx("damage", 0.08, 0.0)
	var root := _fx()
	if root != null:
		FX.damage_number(root, global_position + Vector3(0, 2.0, 0), "-%d" % amount, Color(1.0, 0.38, 0.42))
		FX.burst(root, global_position + Vector3(0, 1.0, 0), Color(1.0, 0.35, 0.4), 8, 3.6, 0.2, 0.4, -6.0)
	if from_pos != Vector3.ZERO and not from_pos.is_equal_approx(global_position):
		var away := global_position - from_pos
		away.y = 0.0
		if away.length() > 0.05:
			away = away.normalized()
			velocity.x = away.x * 6.5
			velocity.z = away.z * 6.5
	emit_signals(true)
	if hp <= 0:
		_die()
	return true


func _die() -> void:
	if not alive:
		return
	alive = false
	input_enabled = false
	_dodge_timer = 0.0
	velocity = Vector3.ZERO
	model.set_moving(false)
	if model != null:
		model.visible = true
	died.emit()


func _heal_silent(amount: int) -> void:
	if amount <= 0 or not alive:
		return
	hp = mini(max_hp, hp + amount)
	emit_signals(true)


func heal(amount: int, show_fx: bool = true) -> void:
	if not alive or amount <= 0:
		return
	hp = mini(max_hp, hp + amount)
	if show_fx:
		var root := _fx()
		if root != null:
			FX.heal_sparkle(root, global_position)
			FX.damage_number(root, global_position + Vector3(0, 2.0, 0), "+%d" % amount, Color(0.45, 1.0, 0.6))
	emit_signals(true)


func use_potion() -> bool:
	if not alive or hp >= max_hp:
		return false
	if not GameData.consume_potion():
		return false
	heal(Catalog.POTION_HEAL)
	AudioManager.play_sfx("levelup", 0.02, -9.0)
	return true


func restore_full() -> void:
	refresh_stats(false)
	hp = max_hp
	energy = max_energy
	alive = true
	emit_signals(true)


func place_at(pos: Vector3, yaw: float = 0.0, cam_y: float = 0.0) -> void:
	global_position = pos
	rotation.y = yaw
	velocity = Vector3.ZERO
	cam_yaw = cam_y
	_invuln = 0.0
	_dodge_timer = 0.0
	_attack_cd = 0.0
	_dodge_cd = 0.0
	_update_camera(0.0)


func level_up_bonus() -> void:
	refresh_stats(true)
	heal(int(max_hp * 0.25), true)
	energy = max_energy
	model.celebrate()
	emit_signals(true)
