class_name PetFollower
extends Node3D
## Mascota equipada que sigue al jugador por el mundo y la mazmorra.

var player: Player = null
var pet: Dictionary = {}

var _model: PetModel = null
var _t: float = 0.0
var _offset_x: float = 1.25
var _offset_z: float = 1.55
var _ready_pos: bool = false


func setup(p_player: Player, pet_id: String) -> void:
	player = p_player
	pet = Catalog.pet(pet_id)
	if pet.is_empty():
		return
	_model = PetModel.new()
	_model.name = "PetModel"
	add_child(_model)
	_model.setup(pet)
	# Las mascotas voladoras flotan un poco más alto y a un lado.
	if str(pet.get("kind", "")) == "owl":
		_offset_x = 1.5
		_offset_z = 1.1
	_place_initial()


func _place_initial() -> void:
	if player == null or not is_instance_valid(player):
		return
	global_position = player.global_position + Vector3(_offset_x, -0.3, _offset_z)
	_ready_pos = true


func _process(delta: float) -> void:
	if _model == null or player == null or not is_instance_valid(player):
		return
	_t += delta
	var ppos := player.global_position
	var yaw := player.rotation.y
	var off := Vector3(_offset_x, 0.0, _offset_z).rotated(Vector3.UP, yaw)
	var target := ppos + off
	# En la mazmorra la mascota se queda un poco más cerca para no cruzarse con los enemigos.
	var cur := global_position
	var flat_cur := Vector3(cur.x, 0.0, cur.z)
	var flat_tgt := Vector3(target.x, 0.0, target.z)
	if not _ready_pos:
		_place_initial()
		return
	var dist := flat_cur.distance_to(flat_tgt)
	if dist > 16.0:
		global_position = Vector3(target.x, cur.y, target.z)
		_ready_pos = true
		return
	var k := 1.0 - exp(-delta * 6.0)
	var nx := lerpf(cur.x, target.x, k)
	var nz := lerpf(cur.z, target.z, k)
	# Límite circular del mundo si el jugador lo tiene.
	if player.bounds_radius > 0.0:
		var c := player.bounds_center
		var offc := Vector2(nx - c.x, nz - c.z)
		var limit := player.bounds_radius + 0.5
		if offc.length() > limit:
			offc = offc.normalized() * limit
			nx = c.x + offc.x
			nz = c.z + offc.y
	var ground_y := maxf(0.0, ppos.y - 0.3)
	global_position = Vector3(nx, lerpf(cur.y, ground_y, k), nz)
	# Orientación: mira hacia donde se mueve o hacia delante como el jugador.
	var moved := Vector2(nx - cur.x, nz - cur.z)
	if moved.length() > 0.004:
		var target_yaw := atan2(-moved.x, -moved.y)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 9.0, 0.0, 1.0))
	else:
		rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 5.0, 0.0, 1.0))
	_model.set_moving(dist > 1.5)
