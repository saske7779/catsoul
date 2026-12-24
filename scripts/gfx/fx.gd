class_name FX
extends RefCounted
## FX — partículas, números de daño, arcos de golpe y ondas de choque.

static var _pmesh: SphereMesh = null


static func _particle_mesh() -> SphereMesh:
	if _pmesh == null:
		_pmesh = MF.sphere_mesh(0.5, 6, 3)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color.WHITE
		_pmesh.material = m
	return _pmesh


static func burst(parent: Node, pos: Vector3, color: Color, amount: int = 10, speed: float = 4.5, size: float = 0.22, lifetime: float = 0.5, gravity: float = -9.0) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	var n := int(round(float(amount) * Quality.particle_factor(Quality.current())))
	p.amount = max(3, n)
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.92
	p.randomness = 0.5
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	p.color = color
	p.mesh = _particle_mesh()
	p.emitting = true
	parent.add_child(p)
	p.global_position = pos
	parent.get_tree().create_timer(lifetime + 0.7).timeout.connect(p.queue_free)


static func poof(parent: Node, pos: Vector3, color: Color, scale: float = 1.0) -> void:
	burst(parent, pos, color, int(14 * scale), 5.0 * scale, 0.3 * scale, 0.55, -6.0)


static func heal_sparkle(parent: Node, pos: Vector3) -> void:
	burst(parent, pos + Vector3(0, 0.8, 0), Color(0.45, 1.0, 0.6), 14, 2.4, 0.2, 0.8, 2.5)


static func gold_sparkle(parent: Node, pos: Vector3) -> void:
	burst(parent, pos + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.3), 16, 3.4, 0.2, 0.7, -3.0)


static func damage_number(parent: Node, world_pos: Vector3, text: String, color: Color = Color(1, 1, 1), big: bool = false) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var l := Label3D.new()
	l.text = text
	l.font = UiKit.font_bold()
	l.font_size = 72 if big else 52
	l.pixel_size = 0.007
	l.modulate = color
	l.outline_size = 16
	l.outline_modulate = Color(0.06, 0.04, 0.12, 1.0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	parent.add_child(l)
	l.global_position = world_pos + Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.25, 0.25))
	l.scale = Vector3.ONE * (1.35 if big else 1.0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 2.0, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


static func slash(parent: Node, pos: Vector3, yaw: float, color: Color, radius: float = 1.9) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = MF.torus_mesh(0.55, 1.0, 18, 4)
	var m := MF.alpha_mat(Color(color.r, color.g, color.b, 0.9), 2.5, true)
	mi.material_override = m
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0, 1.15, 0)
	mi.rotation = Vector3(deg_to_rad(72.0), yaw, deg_to_rad(25.0))
	mi.scale = Vector3.ONE * radius * 0.45
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * radius * 0.95, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.26).set_delay(0.06)
	tw.chain().tween_callback(mi.queue_free)


## Partículas ambientales (luciérnagas, polvo mágico) que flotan en una caja.
static func ambient(parent: Node, pos: Vector3, color: Color, extents: Vector3, amount: int = 18, size: float = 1.0) -> CPUParticles3D:
	if parent == null or not is_instance_valid(parent):
		return null
	var p := CPUParticles3D.new()
	p.amount = max(4, int(round(float(amount) * Quality.particle_factor(Quality.current()))))
	p.lifetime = 6.0
	p.preprocess = 3.0
	p.randomness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, 0.12, 0)
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.55
	p.scale_amount_min = 0.08 * size
	p.scale_amount_max = 0.2 * size
	p.color = color
	p.mesh = _particle_mesh()
	parent.add_child(p)
	p.position = pos
	return p


static func ring_pulse(parent: Node, pos: Vector3, color: Color, radius: float = 3.0, duration: float = 0.6) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = MF.torus_mesh(0.86, 1.0, 28, 4)
	var m := MF.alpha_mat(Color(color.r, color.g, color.b, 0.85), 2.0, true)
	mi.material_override = m
	parent.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.15, 0)
	mi.scale = Vector3(0.3, 0.22, 0.3) * radius
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.0, 0.3, 1.0) * radius * 1.5, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)
