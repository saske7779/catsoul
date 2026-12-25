extends Node
## Prueba de humo de CatSoul: instancia cada escena real (con autoloads activos),
## deja correr unos instantes, ejecuta acciones opcionales y la libera. Se ejecuta sin ventana en CI:
##   godot --headless --path . res://tools/smoke_test.tscn

const CASES := [
	{"name": "splash", "path": "res://scenes/splash.tscn", "wait": 0.5, "payload": {}},
	{"name": "main_menu", "path": "res://scenes/main_menu.tscn", "wait": 0.6, "payload": {}},
	{"name": "shop_skins", "path": "res://scenes/shop.tscn", "wait": 0.4, "payload": {"from": "menu", "tab": "skins"}},
	{"name": "shop_weapons", "path": "res://scenes/shop.tscn", "wait": 0.4, "payload": {"from": "world", "tab": "weapons"},
		"setup": "loadout",
		"actions": [
			{"click_card": "weapon:mandoble", "wait_after": 0.15},
			{"click_card": "weapon:orbe_lunar", "wait_after": 0.15},
		],
		"expect": {"_tab": "weapons", "_selected_weapon": "orbe_lunar"}},
	{"name": "shop_pets", "path": "res://scenes/shop.tscn", "wait": 0.4, "payload": {"from": "menu", "tab": "pets"},
		"setup": "loadout",
		"actions": [
			{"click_card": "pet:zorro", "wait_after": 0.15},
			{"click_card": "pet:lechuza", "wait_after": 0.15},
			{"click_card": "pet:", "wait_after": 0.15},
		],
		"expect": {"_tab": "pets", "_selected_pet": ""}},
	{"name": "shop_upgrades", "path": "res://scenes/shop.tscn", "wait": 0.4, "payload": {"from": "world", "tab": "upgrades"}},
	{"name": "inventory", "path": "res://scenes/inventory.tscn", "wait": 0.4, "payload": {"from": "world"}, "setup": "inventory"},
	{"name": "settings", "path": "res://scenes/settings.tscn", "wait": 0.4, "payload": {"from": "menu"}},
	{"name": "credits", "path": "res://scenes/credits.tscn", "wait": 0.3, "payload": {"from": "menu"}},
	{"name": "results_defeat", "path": "res://scenes/results.tscn", "wait": 0.4, "payload": {"victory": false},
		"run": {"victory": false, "wave_reached": 2, "wave_total": 13, "floor_reached": 1, "floors_total": 3, "enemies_defeated": 7, "money_earned": 40, "money_lost": 10, "xp_earned": 35, "time": 62.5, "level": 1, "levels_gained": 0}},
	{"name": "results_victory", "path": "res://scenes/results.tscn", "wait": 0.4, "payload": {"victory": true},
		"run": {"victory": true, "wave_reached": 13, "wave_total": 13, "floor_reached": 3, "floors_total": 3, "enemies_defeated": 40, "money_earned": 520, "money_lost": 0, "xp_earned": 460, "time": 388.2, "level": 4, "levels_gained": 1}},
	{"name": "world", "path": "res://scenes/world.tscn", "wait": 1.2, "payload": {}, "setup": "followers",
		"actions": [
			{"call": "_show_party_dialog", "args": [], "wait_after": 0.2},
			{"call": "_on_dialog_action", "args": ["party", null], "wait_after": 0.2},
			{"call": "_on_dialog_action", "args": ["close", null], "wait_after": 0.15},
		],
		"expect_nodes": ["PetFollower", "Ally_luna", "Ally_trueno"]},
	{"name": "dungeon", "path": "res://scenes/dungeon.tscn", "wait": 1.6, "payload": {}, "expect": {"_floor": 0}},
	{"name": "dungeon_floor2", "path": "res://scenes/dungeon.tscn", "wait": 1.6,
		"payload": {"floor": 1, "run": {"kills": 5, "money_earned": 30, "xp": 25, "time": 40.0}}, "setup": "followers",
		"expect": {"_floor": 1}, "expect_nodes": ["PetFollower", "Ally_luna", "Ally_trueno"]},
	{"name": "dungeon_floor3", "path": "res://scenes/dungeon.tscn", "wait": 1.6, "payload": {"floor": 2}, "expect": {"_floor": 2}},
	{"name": "house_forest", "path": "res://scenes/house.tscn", "wait": 0.8, "payload": {"id": "forest"}, "setup": "house_a",
		"actions": [
			{"call": "_open_panel", "args": [], "wait_after": 0.15},
			{"call": "_set_state", "args": ["furniture"], "wait_after": 0.15},
			{"call": "_on_pick_slot", "args": [2], "wait_after": 0.15},
			{"call": "_set_state", "args": ["slot"], "wait_after": 0.15},
			{"call": "_set_state", "args": ["food"], "wait_after": 0.15},
			{"call": "_set_state", "args": ["guests"], "wait_after": 0.15},
			{"call": "_set_state", "args": ["party"], "wait_after": 0.15},
			{"call": "_set_state", "args": ["main"], "wait_after": 0.15},
			{"call": "_close_panel", "args": [], "wait_after": 0.15},
		],
		"expect": {"_house_id": "forest", "_panel_open": false},
		"expect_nodes": ["PetFollower", "Ally_luna", "Guest_guide", "Guest_merchant"]},
	{"name": "house_sakura", "path": "res://scenes/house.tscn", "wait": 0.8, "payload": {"id": "sakura"}, "setup": "house_b",
		"actions": [
			{"call": "_open_panel", "args": [], "wait_after": 0.15},
			{"call": "_set_state", "args": ["furniture"], "wait_after": 0.15},
			{"call": "_on_pick_slot", "args": [3], "wait_after": 0.15},
			{"call": "_on_back_pressed", "args": [], "wait_after": 0.15},
			{"call": "_set_state", "args": ["guests"], "wait_after": 0.15},
			{"call": "_set_state", "args": ["food"], "wait_after": 0.15},
			{"call": "_set_state", "args": ["party"], "wait_after": 0.15},
			{"call": "_close_panel", "args": [], "wait_after": 0.15},
		],
		"expect": {"_house_id": "sakura", "_panel_open": false},
		"expect_nodes": ["Guest_guide"]},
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
		var setup_name := str(cd.get("setup", ""))
		Router.payload = (cd.get("payload", {}) as Dictionary).duplicate(true)
		if cd.has("run"):
			GameData.last_run = (cd["run"] as Dictionary).duplicate(true)
		_apply_setup(setup_name)
		print("SMOKE_BEGIN %s" % case_name)
		var ps: PackedScene = load(path)
		if ps == null:
			failures.append("%s: no se pudo cargar %s" % [case_name, path])
			_clear_setup(setup_name)
			continue
		var inst: Node = ps.instantiate()
		if inst == null:
			failures.append("%s: no se pudo instanciar %s" % [case_name, path])
			_clear_setup(setup_name)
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
		# Acciones opcionales (llamadas a métodos de la escena o clics en tarjetas).
		var actions_v: Variant = cd.get("actions", [])
		if actions_v is Array and is_instance_valid(inst):
			for act_v in (actions_v as Array):
				var act: Dictionary = act_v
				if not is_instance_valid(inst):
					break
				if act.has("click_card"):
					var mbev := InputEventMouseButton.new()
					mbev.button_index = MOUSE_BUTTON_LEFT
					mbev.pressed = true
					inst.callv("_on_card_input", [mbev, str(act["click_card"])])
				elif act.has("call"):
					var args_v: Variant = act.get("args", [])
					var call_args: Array = []
					if args_v is Array:
						call_args = args_v as Array
					inst.callv(str(act["call"]), call_args)
				await get_tree().create_timer(float(act.get("wait_after", 0.2))).timeout
		# Comprobaciones opcionales de nodos y propiedades.
		if is_instance_valid(inst):
			var exp_nodes_v: Variant = cd.get("expect_nodes", [])
			if exp_nodes_v is Array:
				for nv in (exp_nodes_v as Array):
					var node_name := str(nv)
					if inst.get_node_or_null(node_name) == null:
						failures.append("%s: falta el nodo '%s'" % [case_name, node_name])
			var exp_v: Variant = cd.get("expect", {})
			if exp_v is Dictionary:
				for prop_v in (exp_v as Dictionary).keys():
					var prop := str(prop_v)
					var want: Variant = (exp_v as Dictionary)[prop_v]
					var got: Variant = inst.get(prop)
					if got != want:
						failures.append("%s: %s = %s (se esperaba %s)" % [case_name, prop, str(got), str(want)])
		if is_instance_valid(inst):
			if inst.get_parent() != null:
				inst.get_parent().remove_child(inst)
			inst.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		_clear_setup(setup_name)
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


# ============================================================ DATOS DE PRUEBA ====
func _reset_data() -> void:
	var keep_settings: Dictionary = GameData.settings.duplicate(true)
	GameData._assign(GameData.default_state())
	GameData.settings = keep_settings
	GameData.last_run = {}
	GameData.changed.emit()
	GameData.settings_changed.emit()


func _active_food(buff_name: String, amount: float) -> Dictionary:
	return {"buff": buff_name, "amount": amount, "until": Time.get_unix_time_from_system() + 600.0}


func _apply_setup(setup_name: String) -> void:
	if setup_name == "":
		return
	_reset_data()
	match setup_name:
		"loadout":
			GameData.money = 5000
			GameData.owned_skins = ["classic", "aurora", "tuxedo", "lava"]
			GameData.owned_weapons = ["katana_basic", "tanto_ninja", "shuriken_fulgor", "hoja_sombra", "baston_arcano", "varita_estelar", "orbe_lunar", "hacha_berserker", "mandoble", "lanza_real", "garra_doble"]
			GameData.equipped_weapon = "katana_basic"
			GameData.owned_pets = ["mochi", "zorro", "espiritu"]
			GameData.equipped_pet = "mochi"
		"inventory":
			GameData.money = 3250
			GameData.owned_skins = ["classic", "aurora", "lava"]
			GameData.equipped_skin = "aurora"
			GameData.owned_weapons = ["katana_basic", "baston_arcano", "orbe_lunar", "hoja_sombra"]
			GameData.equipped_weapon = "baston_arcano"
			GameData.owned_pets = ["mochi", "lechuza"]
			GameData.equipped_pet = "lechuza"
			GameData.party = ["luna", "trueno"]
			GameData.food_buff = _active_food("damage", 0.25)
			GameData.dungeon_best_wave = 8
		"followers":
			GameData.owned_pets = ["zorro"]
			GameData.equipped_pet = "zorro"
			GameData.party = ["luna", "trueno"]
		"house_a":
			GameData.money = 3000
			GameData.owned_houses = ["forest"]
			GameData.active_house = "forest"
			GameData.house_furniture = {"forest": ["sofa", "table", "bookshelf", "plant", "lamp", "cat_tree"]}
			GameData.house_guests = {"forest": ["guide", "merchant"]}
			GameData.owned_pets = ["mochi"]
			GameData.equipped_pet = "mochi"
			GameData.party = ["luna"]
			GameData.owned_weapons = ["katana_basic", "hacha_berserker"]
			GameData.equipped_weapon = "hacha_berserker"
		"house_b":
			GameData.money = 900
			GameData.owned_houses = ["forest", "sakura"]
			GameData.active_house = "sakura"
			GameData.house_furniture = {
				"forest": ["sofa", "", "", "", "", ""],
				"sakura": ["fireplace", "aquarium", "painting", "", "sofa", "table"],
			}
			GameData.house_guests = {"sakura": ["guide"]}
			GameData.food_buff = _active_food("xp", 0.3)
			GameData.owned_pets = ["espiritu"]
			GameData.equipped_pet = "espiritu"
			GameData.party = ["canela"]
	GameData.changed.emit()


func _clear_setup(setup_name: String) -> void:
	if setup_name == "":
		return
	_reset_data()
