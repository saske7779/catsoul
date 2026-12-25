class_name PreviewStage
extends SubViewportContainer
## Escenario de vista previa 3D: muestra al gato con su skin y arma, girando o arrastrando.

var cat: CatModel = null
var turntable: Node3D = null
var auto_rotate: bool = true
var auto_speed: float = 0.42

var _built: bool = false
var _dragging: bool = false
var _hold_off: float = 0.0
var _time: float = 0.0
var _ring: MeshInstance3D = null
var _pending_skin: Dictionary = {}
var _pending_weapon: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	stretch = true
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	if custom_minimum_size.x < 100.0:
		custom_minimum_size = Vector2(380, 380)
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	var vp := SubViewport.new()
	vp.name = "PreviewViewport"
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.gui_disable_input = true
	vp.handle_input_locally = false
	vp.msaa_3d = Viewport.MSAA_2X if Quality.current() == "high" else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.7, 0.96)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	env.fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38.0, -34.0, 0.0)
	key.light_color = Color(1.0, 0.9, 0.78)
	key.light_energy = 1.2
	key.shadow_enabled = false
	vp.add_child(key)

	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.9, 2.4, -1.8)
	rim.light_color = Color(0.62, 0.5, 1.0)
	rim.light_energy = 2.8
	rim.omni_range = 8.0
	vp.add_child(rim)

	var fill := OmniLight3D.new()
	fill.position = Vector3(2.0, 1.5, 2.4)
	fill.light_color = Color(0.52, 0.85, 1.0)
	fill.light_energy = 1.3
	fill.omni_range = 7.0
	vp.add_child(fill)

	var cam := Camera3D.new()
	cam.fov = 33.0
	cam.near = 0.1
	cam.far = 30.0
	cam.position = Vector3(0.0, 1.08, 3.05)
	cam.current = true
	vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.58, 0.0))

	turntable = Node3D.new()
	turntable.name = "Turntable"
	turntable.rotation.y = 0.55
	vp.add_child(turntable)

	# Pedestal
	MF.part(turntable, MF.cyl_mesh(1.22, 1.4, 0.2, 30), Color(0.2, 0.16, 0.38), Vector3(0, -0.12, 0))
	MF.part(turntable, MF.cyl_mesh(0.86, 1.08, 0.12, 26), Color(0.32, 0.26, 0.56), Vector3(0, 0.02, 0))
	_ring = MF.part(turntable, MF.torus_mesh(1.2, 1.36, 34, 4), UiKit.ACCENT, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, 1.1)
	MF.part(turntable, MF.torus_mesh(0.82, 0.9, 26, 4), Color(0.55, 0.86, 1.0), Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, 1.4)

	cat = CatModel.new()
	cat.name = "PreviewCat"
	cat.position = Vector3(0, 0.08, 0)
	cat.scale = Vector3.ONE * 1.14
	turntable.add_child(cat)
	cat.set_moving(true)
	_apply()


func _apply() -> void:
	if not _built or cat == null:
		return
	if not _pending_skin.is_empty():
		cat.set_skin(_pending_skin)
	if not _pending_weapon.is_empty():
		cat.set_weapon(_pending_weapon)


## Actualiza la vista previa con una skin y un arma del catálogo.
func set_preview(skin: Dictionary, weapon: Dictionary) -> void:
	_pending_skin = skin
	_pending_weapon = weapon
	_apply()


func reset_rotation() -> void:
	if turntable != null:
		turntable.rotation.y = 0.55


func _process(delta: float) -> void:
	if not _built or turntable == null:
		return
	_time += delta
	if _hold_off > 0.0:
		_hold_off = maxf(0.0, _hold_off - delta)
	elif auto_rotate and not _dragging:
		turntable.rotation.y += auto_speed * delta
	if _ring != null:
		var s := 1.0 + 0.022 * sin(_time * 3.0)
		_ring.scale = Vector3(s, 1.0, s)


func _gui_input(event: InputEvent) -> void:
	if turntable == null:
		return
	var mobile := OS.has_feature("mobile")
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		_dragging = st.pressed
		if not st.pressed:
			_hold_off = 1.8
		accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		turntable.rotation.y += sd.relative.x * 0.012
		_dragging = true
		_hold_off = 2.0
		accept_event()
	elif not mobile and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if not mb.pressed:
				_hold_off = 1.8
			accept_event()
	elif not mobile and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			turntable.rotation.y += mm.relative.x * 0.012
			_hold_off = 2.0
			accept_event()
