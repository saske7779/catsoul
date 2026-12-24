extends Node
## Prueba de humo de CatSoul: instancia cada escena real (con autoloads activos),
## deja correr unos instantes y la libera. Se ejecuta sin ventana en CI:
##   godot --headless --path . res://tools/smoke_test.tscn

const CASES := [
	{"name": "splash", "path": "res://scenes/splash.tscn", "wait": 0.5, "payload": {}},
	{"name": "main_menu", "path": "res://scenes/main_menu.tscn", "wait": 0.6, "payload": {}},
	{"name": "shop_skins", "path": "res://scenes/shop.tscn", "wait": 0.4, "payload": {"from": "menu", "tab": "skins"}},
	{"name": "shop_weapons", "path": "res://scenes/shop.tscn", "wait": 0.4, "payload": {"from": "world", "tab": "weapons"}},
	{"name": "shop_upgrades", "path": "res://scenes/shop.tscn", "wait": 0.4, "payload": {"from": "world", "tab": "upgrades"}},
	{"name": "inventory", "path": "res://scenes/inventory.tscn", "wait": 0.4, "payload": {"from": "world"}},
	{"name": "settings", "path": "res://scenes/settings.tscn", "wait": 0.4, "payload": {"from": "menu"}},
	{"name": "credits", "path": "res://scenes/credits.tscn", "wait": 0.3, "payload": {"from": "menu"}},
	{"name": "results_defeat", "path": "res://scenes/results.tscn", "wait": 0.4, "payload": {"victory": false},
		"run": {"victory": false, "wave_reached": 2, "wave_total": 4, "enemies_defeated": 7, "money_earned": 40, "money_lost": 10, "xp_earned": 35, "time": 62.5, "level": 1, "levels_gained": 0}},
	{"name": "results_victory", "path": "res://scenes/results.tscn", "wait": 0.4, "payload": {"victory": true},
		"run": {"victory": true, "wave_reached": 4, "wave_total": 4, "enemies_defeated": 16, "money_earned": 210, "money_lost": 0, "xp_earned": 180, "time": 148.2, "level": 2, "levels_gained": 1}},
	{"name": "world", "path": "res://scenes/world.tscn", "wait": 1.2, "payload": {}},
	{"name": "dungeon", "path": "res://scenes/dungeon.tscn", "wait": 1.6, "payload": {}},
]


func _ready() -> void:
	await get_tree().process_frame
	var failures: Array = []
	# Calidad baja durante la prueba para que sea rápida y ligera.
	GameData.settings["quality"] = "low"
	GameData.settings_changed.emit()

	for c in CASES:
		var cd: Dictionary = c
		var case_name := str(cd.get("name", "?"))
		var path := str(cd["path"])
		Router.payload = (cd.get("payload", {}) as Dictionary).duplicate(true)
		if cd.has("run"):
			GameData.last_run = (cd["run"] as Dictionary).duplicate(true)
		print("SMOKE_BEGIN %s" % case_name)
		var ps: PackedScene = load(path)
		if ps == null:
			failures.append("%s: no se pudo cargar %s" % [case_name, path])
			continue
		var inst: Node = ps.instantiate()
		if inst == null:
			failures.append("%s: no se pudo instanciar %s" % [case_name, path])
			continue
		get_tree().root.add_child(inst)
		await get_tree().create_timer(float(cd.get("wait", 0.3))).timeout
		# En el menú, abre y cierra el diálogo de confirmación de salida.
		if case_name == "main_menu":
			for i in 2:
				var ev := InputEventAction.new()
				ev.action = "ui_cancel"
				ev.pressed = true
				Input.parse_input_event(ev)
				await get_tree().create_timer(0.25).timeout
		if is_instance_valid(inst):
			if inst.get_parent() != null:
				inst.get_parent().remove_child(inst)
			inst.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		print("SMOKE_END %s" % case_name)

	# Restaura la calidad automática (no se guarda nada en disco).
	GameData.settings["quality"] = "auto"
	GameData.settings_changed.emit()
	await get_tree().process_frame
	Router.payload = {}
	print("SMOKE_DONE cases=%d failures=%d" % [CASES.size(), failures.size()])
	if failures.is_empty():
		print("SMOKE_OK")
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("SMOKE_FAIL: %s" % f)
		get_tree().quit(1)
