class_name Player
extends CharacterBody3D
## Jugador: gato guerrero cuadrúpedo en tercera persona con cámara, ataque, esquiva,
## salto, energía y física de agua (vadeo, natación, salpicaduras y espuma).

signal hp_changed(cur: int, maxv: int)
signal energy_changed(cur: float, maxv: float)
signal died

const WALK_SPEED := 6.4
const ACCEL := 42.0
const AIR_ACCEL := 16.0
const GRAVITY := 24.0
const JUMP_VELOCITY := 8.8
const JUMP_COOLDOWN := 0.18
const COYOTE_TIME := 0.12
const DODGE_SPEED := 17.5
const DODGE_TIME := 0.2
const DODGE_COOLDOWN := 0.5
const DODGE_COST := 25.0
const ENERGY_REGEN := 16.0
const ENERGY_DELAY := 0.85
const INVULN_TIME := 0.85
const CAM_MIN_PITCH := -1.12
const CAM_MAX_PITCH := -0.06
const SWIM_SINK := 0.5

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
var cam_distance: float = 6.6
var bounds_radius: float = 0.0
var bounds_center: Vector3 = Vector3.ZERO

## Cuerpos de agua: {"kind": "circle", "center": Vector2, "radius": r, "deep_radius": d, "deep_offset": Vector2, "y": y}
## o {"kind": "segment", "a": Vector2, "b": Vector2, "radius": r, "y": y, "max_depth": 0.55}
var water_shapes: Array = []
var in_water: bool = false
var water_depth: float = 0.0
var water_surface_y: float = 0.0
var swimming: bool = false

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
var _coyote: float = 0.0
var _jump_cd: float = 0.0
var _foam: MeshInstance3D = null
var _swim_phase: float = 0.0
var _splash_step: float = 0.0
var _anim_t: float = 0.0


func _ready() -> void:
	name = "Player"
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(46.0)
	add_to_group("player")
	_build_body()
	refresh_stats(false)
	hp = max_hp
	energy = max_energy
	emit_signals(true)


func _build_body() -> void:
	# Cápsula baja y ancha: el gato ahora camina a cuatro patas.
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.06
	shape.shape = cap
	shape.position = Vector3(0, 0.56, 0)
	add_child(shape)

	model = CatModel.new()
	model.name = "CatModel"
	add_child(model)
	model.set_skin(GameData.skin_data())
	model.set_weapon(GameData.weapon_stats())

	# Anillo de espuma que flota en la superficie cuando el gato está en el agua.
	_foam = MeshInstance3D.new()
	_foam.name = "WaterFoam"
	_foam.top_level = true
	_foam.mesh = MF.torus_mesh(0.5, 0.82, 20, 4)
	_foam.material_override = MF.alpha_mat(Color(0.86, 0.96, 1.0, 0.62), 0.5, true)
	_foam.visible = false
	add_child(_foam)

	cam_pivot = Node3D.new()
	cam_pivot.name = "CamPivot"
	cam_pivot.top_level = true
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 62.0
	camera.near = 0.1
	camera.far = 170.0
	camera.position = Vector3(0, 0.42, cam_distance)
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
	_anim_t += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.6)
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if cam_pivot == null:
		return
	var off := Vector3.ZERO
	if _shake > 0.001:
		off = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.22
	var eye_h := 1.32
	if swimming:
		eye_h = 1.02 + sin(_swim_phase * 2.2) * 0.05
	var target := global_position + Vector3(0, eye_h, 0) + off
	if delta <= 0.0:
		cam_pivot.global_position = target
	else:
		cam_pivot.global_position = cam_pivot.global_position.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
	cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0.0)


# ================================================================ AGUA ====
func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func sample_water(p: Vector3) -> Dictionary:
	var best := {"depth": 0.0, "swim": false, "y": 0.0}
	var p2 := Vector2(p.x, p.z)
	for s in water_shapes:
		var sd: Dictionary = s
		var y := float(sd.get("y", 0.06))
		if str(sd.get("kind", "circle")) == "segment":
			var a: Vector2 = sd["a"]
			var b: Vector2 = sd["b"]
			var rad := float(sd.get("radius", 1.8))
			var d := _dist_to_segment(p2, a, b)
			if d < rad:
				var k := clampf((rad - d) / (rad * 0.55), 0.0, 1.0) * float(sd.get("max_depth", 0.55))
				if k > float(best["depth"]):
					best = {"depth": k, "swim": false, "y": y}
		else:
			var c: Vector2 = sd["center"]
			var rad2 := float(sd.get("radius", 8.0))
			var deep_r := float(sd.get("deep_radius", 4.5))
			var off: Vector2 = sd.get("deep_offset", Vector2.ZERO)
			var d2 := p2.distance_to(c)
			if d2 < rad2:
				var dd := p2.distance_to(c + off)
				var dep := clampf((rad2 - d2) / maxf(0.1, rad2 - deep_r), 0.0, 1.0)
				var can_swim := dd < deep_r
				if can_swim:
					dep = 1.0
				if dep > float(best["depth"]) or (can_swim and not bool(best["swim"])):
					best = {"depth": dep, "swim": can_swim, "y": y}
	return best


func _on_enter_water() -> void:
	var root := _fx()
	if root != null:
		var wy := water_surface_y + 0.04
		FX.burst(root, Vector3(global_position.x, wy, global_position.z), Color(0.84, 0.95, 1.0), 16, 3.4, 0.17, 0.55, -13.0)
		FX.ring_pulse(root, Vector3(global_position.x, wy - 0.08, global_position.z), Color(0.8, 0.95, 1.0), 1.6, 0.55)
	AudioManager.play_sfx("splash", 0.08, -2.0)


func _on_exit_water() -> void:
	var root := _fx()
	if root != null:
		var wy := water_surface_y + 0.04
		FX.burst(root, Vector3(global_position.x, wy, global_position.z), Color(0.84, 0.95, 1.0), 8, 2.2, 0.14, 0.42, -12.0)
	AudioManager.play_sfx("splash", 0.05, -8.0)


func _update_water_fx(delta: float, speed_xz: float) -> void:
	if _foam != null:
		_foam.visible = in_water and water_depth > 0.04
		if _foam.visible:
			_foam.global_position = Vector3(global_position.x, water_surface_y + 0.035, global_position.z)
			var w := 0.18 * water_depth
			var s := 0.86 + 0.08 * sin(_anim_t * 3.4) + w
			_foam.scale = Vector3(s, 1.0, s * (1.25 if swimming else 1.0))
	if in_water and speed_xz > 1.1:
		_splash_step -= delta
		if _splash_step <= 0.0:
			_splash_step = 0.36 if swimming else 0.19
			var root := _fx()
			if root != null:
				var wy := water_surface_y + 0.04
				var col := Color(0.86, 0.96, 1.0)
				if swimming:
					FX.burst(root, Vector3(global_position.x, wy, global_position.z), col, 7, 2.6, 0.14, 0.45, -12.0)
				else:
					FX.burst(root, Vector3(global_position.x, wy, global_position.z), col, 4, 1.9, 0.11, 0.38, -12.0)


func is_in_water() -> bool:
	return in_water


func is_swimming() -> bool:
	return swimming


# ============================================================== FÍSICA ====
func _physics_process(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_invuln = maxf(0.0, _invuln - delta)
	_jump_cd = maxf(0.0, _jump_cd - delta)
	if _energy_delay > 0.0:
		_energy_delay = maxf(0.0, _energy_delay - delta)
	else:
		energy = minf(max_energy, energy + ENERGY_REGEN * delta)

	var on_floor := is_on_floor()
	if on_floor:
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(0.0, _coyote - delta)

	if not alive:
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, ACCEL * delta)
		velocity.y -= GRAVITY * delta
		move_and_slide()
		collision_mask = 1
		swimming = false
		in_water = false
		water_depth = 0.0
		model.set_moving(false)
		model.set_swimming(false)
		model.set_airborne(not is_on_floor())
		if _foam != null:
			_foam.visible = false
		emit_signals()
		return

	# ---- Muestreo del agua en la posición actual ----
	var wsample := sample_water(global_position)
	var new_depth := clampf(float(wsample["depth"]), 0.0, 1.0)
	var new_swim := bool(wsample["swim"]) and new_depth > 0.5
	var now_in_water := new_depth > 0.03
	if now_in_water != in_water:
		water_surface_y = float(wsample["y"])
		if now_in_water:
			_on_enter_water()
		else:
			_on_exit_water()
	in_water = now_in_water
	water_depth = new_depth
	swimming = new_swim
	if in_water:
		water_surface_y = float(wsample["y"])

	var wish := Vector2.ZERO
	if input_enabled:
		wish = _desired_move()
	var fwd := forward_flat()
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var dir := right * wish.x + fwd * wish.y
	if dir.length() > 1.0:
		dir = dir.normalized()

	# Velocidad según el medio: seco, vadeo o natación.
	var speed_mult := lerpf(1.0, 0.58, water_depth)
	if swimming:
		speed_mult = 0.74
	var max_speed := WALK_SPEED * speed_mult * GameData.speed_multiplier()

	if _dodge_timer > 0.0:
		_dodge_timer -= delta
		var d_mult := (0.62 if swimming else 1.0) * (1.0 - 0.22 * water_depth)
		velocity.x = _dodge_dir.x * DODGE_SPEED * d_mult
		velocity.z = _dodge_dir.z * DODGE_SPEED * d_mult
	else:
		var acc := ACCEL if (on_floor or in_water) else AIR_ACCEL
		velocity.x = move_toward(velocity.x, dir.x * max_speed, acc * delta)
		velocity.z = move_toward(velocity.z, dir.z * max_speed, acc * delta)
		if dir.length() > 0.05 and swimming:
			var target_yaw_sw := atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw_sw, clampf(delta * 9.0, 0.0, 1.0))
		elif dir.length() > 0.05:
			var target_yaw := atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 13.0, 0.0, 1.0))

	# ---- Vertical: salto, gravedad, flotación ----
	if swimming:
		_swim_phase += delta
		# Sin colisión con el fondo mientras nada: el cuerpo se hunde hasta quedar medio sumergido.
		collision_mask = 0
		var float_y := water_surface_y - SWIM_SINK + sin(_swim_phase * 2.2) * 0.045
		velocity.y = clampf((float_y - global_position.y) * 7.5, -4.0, 3.5)
	elif collision_mask == 0:
		# Acabamos de salir de la zona profunda: emergemos suavemente hasta la orilla.
		velocity.y = 3.4
		if global_position.y >= -0.02:
			collision_mask = 1
	elif on_floor:
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta * (0.84 if in_water else 1.0)
		velocity.y = maxf(velocity.y, -24.0)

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

	# El fondo de la zona de agua profunda nunca debe expulsar al jugador del mapa.
	if swimming and global_position.y < water_surface_y - 1.2:
		global_position.y = water_surface_y - SWIM_SINK
		velocity.y = 0.0

	var speed_xz := Vector2(velocity.x, velocity.z).length()
	model.set_moving(speed_xz > 0.6 and _dodge_timer <= 0.0)
	model.set_swimming(swimming)
	model.set_airborne((not is_on_floor()) and not swimming and _coyote <= 0.0)
	_update_water_fx(delta, speed_xz)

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
	elif event.is_action_pressed("jump"):
		try_jump()
		get_viewport().set_input_as_handled()


func current_damage() -> int:
	var w := GameData.weapon_stats()
	var base := float(w["damage"]) + float(GameData.level - 1) * 1.5
	return int(round(base * GameData.damage_multiplier()))


func attack_cooldown_left() -> float:
	return _attack_cd


func try_attack() -> bool:
	if not alive or not input_enabled or _attack_cd > 0.0:
		return false
	var w := GameData.weapon_stats()
	_attack_cd = float(w["cooldown"])
	var reach := float(w["range"]) + 0.2
	var arc := float(w["arc"])
	var dmg := current_damage()
	var lifesteal := float(w.get("lifesteal", 0.0))
	var root := _fx()
	model.play_attack()
	AudioManager.play_sfx("attack", 0.09, -2.0)
	if root != null:
		var blade_col: Color = w["blade"]
		FX.slash(root, global_position + forward_flat() * 0.7 + Vector3(0, 0.25, 0), rotation.y + PI, blade_col, reach)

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
		if fdot >= arc or dist < 1.25:
			enemy.take_damage(dmg, origin, 1.0)
			hits += 1
			if lifesteal > 0.0:
				_heal_silent(int(ceil(float(dmg) * lifesteal)))
	if hits > 0:
		add_shake(0.22)
		energy = minf(max_energy, energy + 4.0)
		_energy_delay = minf(_energy_delay, 0.35)
	return true


func try_jump() -> bool:
	if not alive or not input_enabled or _jump_cd > 0.0 or swimming:
		return false
	if _coyote <= 0.0:
		return false
	_coyote = 0.0
	_jump_cd = JUMP_COOLDOWN
	var boost := 1.0 - 0.22 * clampf(water_depth, 0.0, 1.0)
	velocity.y = JUMP_VELOCITY * boost
	model.play_jump()
	model.set_airborne(true)
	AudioManager.play_sfx("jump", 0.05, -4.0)
	var root := _fx()
	if root != null:
		FX.burst(root, global_position + Vector3(0, 0.08, 0), Color(0.86, 0.82, 1.0), 6, 2.2, 0.14, 0.32, -2.0)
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
		FX.damage_number(root, global_position + Vector3(0, 1.6, 0), "-%d" % amount, Color(1.0, 0.38, 0.42))
		FX.burst(root, global_position + Vector3(0, 0.8, 0), Color(1.0, 0.35, 0.4), 8, 3.6, 0.2, 0.4, -6.0)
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
	collision_mask = 1
	swimming = false
	in_water = false
	water_depth = 0.0
	model.set_moving(false)
	model.set_swimming(false)
	model.set_airborne(false)
	if _foam != null:
		_foam.visible = false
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
			FX.damage_number(root, global_position + Vector3(0, 1.6, 0), "+%d" % amount, Color(0.45, 1.0, 0.6))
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
	_jump_cd = 0.0
	_coyote = 0.0
	collision_mask = 1
	swimming = false
	in_water = false
	water_depth = 0.0
	if model != null:
		model.set_swimming(false)
		model.set_airborne(false)
	if _foam != null:
		_foam.visible = false
	_update_camera(0.0)


func level_up_bonus() -> void:
	refresh_stats(true)
	heal(int(max_hp * 0.25), true)
	energy = max_energy
	model.celebrate()
	emit_signals(true)
