extends Node
## Comprobación de scripts, escenas, iconos y audio (se ejecuta en CI antes de exportar).
## Debe lanzarse como escena para que los autoloads estén disponibles:
##   godot --headless --path . res://tools/check_scripts.tscn


func _ready() -> void:
	var failures: Array = []
	var checked_scripts := 0
	var checked_scenes := 0

	# 1) Todos los scripts del proyecto compilan y son instanciables.
	for d in ["res://scripts/core", "res://scripts/gfx", "res://scripts/game", "res://scripts/ui"]:
		var da := DirAccess.open(d)
		if da == null:
			failures.append("No se pudo abrir el directorio %s" % d)
			continue
		for f in da.get_files():
			if f.ends_with(".gd"):
				checked_scripts += 1
				var path := "%s/%s" % [d, f]
				var res: Resource = load(path)
				if res == null or not (res is Script):
					failures.append("Script inválido: %s" % path)
				elif not (res as Script).can_instantiate():
					failures.append("Script no instanciable: %s" % path)

	# 2) Todas las escenas existen, son PackedScene y se pueden instanciar.
	var sd := DirAccess.open("res://scenes")
	if sd == null:
		failures.append("No se pudo abrir res://scenes")
	else:
		for f in sd.get_files():
			if f.ends_with(".tscn"):
				checked_scenes += 1
				var path := "res://scenes/%s" % f
				var ps: Resource = load(path)
				if ps == null or not (ps is PackedScene):
					failures.append("Escena inválida: %s" % path)
					continue
				var inst: Node = (ps as PackedScene).instantiate()
				if inst == null:
					failures.append("No se pudo instanciar: %s" % path)
				else:
					inst.free()

	# 3) Recursos imprescindibles.
	for req in [
		"res://assets/icon.png", "res://assets/icon_192.png",
		"res://assets/icon_foreground_432.png", "res://assets/icon_background_432.png",
		"res://assets/fonts/Poppins-Medium.ttf", "res://assets/fonts/Poppins-SemiBold.ttf",
		"res://assets/fonts/Poppins-Bold.ttf", "res://assets/fonts/LilitaOne-Regular.ttf",
	]:
		if not ResourceLoader.exists(req):
			failures.append("Falta recurso: %s" % req)
	for req2 in [
		"res://assets/audio/music/menu.ogg", "res://assets/audio/music/world.ogg",
		"res://assets/audio/music/dungeon.ogg",
	]:
		if not ResourceLoader.exists(req2):
			failures.append("Falta audio: %s" % req2)
	for sfx in ["attack", "damage", "buy", "portal", "chest", "click", "dodge", "victory", "levelup", "jump", "splash"]:
		var req3 := "res://assets/audio/sfx/%s.ogg" % sfx
		if not ResourceLoader.exists(req3):
			failures.append("Falta audio: %s" % req3)
	for icon_name in ["attack", "dodge", "interact", "pause", "coin", "heart", "bolt", "potion"]:
		var req4 := "res://assets/icons/%s.svg" % icon_name
		if not ResourceLoader.exists(req4):
			failures.append("Falta icono: %s" % req4)

	# 4) Autoloads y datos básicos.
	for autoload_name in ["Loc", "GameData", "AudioManager", "Router"]:
		if get_node_or_null("/root/%s" % autoload_name) == null:
			failures.append("Autoload ausente: %s" % autoload_name)
	if Catalog.SKINS.size() < 8:
		failures.append("Catálogo: se esperaban 8 gatos")
	if Catalog.WEAPONS.size() < 4:
		failures.append("Catálogo: se esperaban 4 armas")
	if Catalog.WAVES.size() != 4:
		failures.append("Catálogo: se esperaban 4 oleadas")
	if Catalog.CHESTS.size() < 5:
		failures.append("Catálogo: se esperaban al menos 5 cofres")

	# 5) Catálogo v1.2: contenido ampliado.
	if Catalog.SKINS.size() < 12:
		failures.append("Catálogo v1.2: se esperaban al menos 12 gatos (%d)" % Catalog.SKINS.size())
	if Catalog.WEAPONS.size() < 13:
		failures.append("Catálogo v1.2: se esperaban al menos 13 armas (%d)" % Catalog.WEAPONS.size())
	if Catalog.WEAPON_ROLES.size() < 6:
		failures.append("Catálogo v1.2: se esperaban al menos 6 roles (%d)" % Catalog.WEAPON_ROLES.size())
	if Catalog.PETS.size() < 5:
		failures.append("Catálogo v1.2: se esperaban al menos 5 mascotas (%d)" % Catalog.PETS.size())
	if Catalog.HOUSES.size() != 4:
		failures.append("Catálogo v1.2: se esperaban 4 casas (%d)" % Catalog.HOUSES.size())
	if Catalog.HOUSE_STYLES.size() < 4:
		failures.append("Catálogo v1.2: se esperaban 4 estilos de casa (%d)" % Catalog.HOUSE_STYLES.size())
	if Catalog.HOUSE_SLOTS != 6:
		failures.append("Catálogo v1.2: se esperaban 6 rincones por casa (%d)" % Catalog.HOUSE_SLOTS)
	if Catalog.FURNITURE.size() < 9:
		failures.append("Catálogo v1.2: se esperaban al menos 9 muebles (%d)" % Catalog.FURNITURE.size())
	if Catalog.FOODS.size() < 3:
		failures.append("Catálogo v1.2: se esperaban al menos 3 comidas (%d)" % Catalog.FOODS.size())
	if Catalog.COMPANIONS.size() < 3:
		failures.append("Catálogo v1.2: se esperaban al menos 3 compañeros (%d)" % Catalog.COMPANIONS.size())
	if Catalog.GUESTS.size() < 3:
		failures.append("Catálogo v1.2: se esperaban al menos 3 invitados (%d)" % Catalog.GUESTS.size())
	if Catalog.CHESTS.size() < 8:
		failures.append("Catálogo v1.2: se esperaban al menos 8 cofres (%d)" % Catalog.CHESTS.size())
	if Catalog.FLOORS.size() != 3:
		failures.append("Catálogo v1.2: se esperaban 3 pisos de mazmorra (%d)" % Catalog.FLOORS.size())
	if Catalog.total_waves() != 13:
		failures.append("Catálogo v1.2: se esperaban 13 oleadas totales (%d)" % Catalog.total_waves())

	# 5b) Armas: rol válido, especial válido y parámetros del especial presentes.
	var specials_ok := ["cone", "projectile", "dash", "nova"]
	var role_keys: Array = []
	for rk in Catalog.WEAPON_ROLES.keys():
		role_keys.append(str(rk))
	var weapon_ids: Array = []
	for wd in Catalog.WEAPONS:
		var w: Dictionary = wd
		var wid := str(w.get("id", ""))
		if wid == "" or weapon_ids.has(wid):
			failures.append("Arma con id vacío o duplicado: '%s'" % wid)
		weapon_ids.append(wid)
		if not role_keys.has(str(w.get("role", ""))):
			failures.append("Arma %s: rol desconocido '%s'" % [wid, str(w.get("role", ""))])
		var sp := str(w.get("special", ""))
		if not specials_ok.has(sp):
			failures.append("Arma %s: especial desconocido '%s'" % [wid, sp])
		elif sp == "projectile" and (not w.has("speed") or not w.has("splash")):
			failures.append("Arma %s: proyectil sin 'speed' o 'splash'" % wid)
		elif sp == "dash" and not w.has("dash_dist"):
			failures.append("Arma %s: embestida sin 'dash_dist'" % wid)
		elif sp == "nova" and (not w.has("nova_radius") or not w.has("nova_offset")):
			failures.append("Arma %s: nova sin 'nova_radius' o 'nova_offset'" % wid)
		if str(w.get("style", "")) == "":
			failures.append("Arma %s: sin estilo visual ('style')" % wid)
		if int(w.get("damage", 0)) <= 0 or float(w.get("cooldown", 0.0)) <= 0.0:
			failures.append("Arma %s: daño o enfriamiento inválidos" % wid)

	# 5c) Pisos: oleadas no vacías y jefe en la última oleada de cada piso.
	for fi in Catalog.FLOORS.size():
		var fl: Dictionary = Catalog.FLOORS[fi]
		var waves := Catalog.waves_for_floor(fi)
		if waves.is_empty():
			failures.append("Piso %d: sin oleadas" % (fi + 1))
		else:
			var last_wave: Dictionary = waves[waves.size() - 1]
			if not bool(last_wave.get("boss", false)):
				failures.append("Piso %d: la última oleada no tiene jefe" % (fi + 1))
		if float(fl.get("hp_mult", 0.0)) <= 0.0 or float(fl.get("money_mult", 0.0)) <= 0.0:
			failures.append("Piso %d: multiplicadores inválidos" % (fi + 1))

	# 5d) Mascotas, casas y muebles.
	var pet_ids: Array = []
	for pd in Catalog.PETS:
		var p: Dictionary = pd
		var pid := str(p.get("id", ""))
		if pid == "" or pet_ids.has(pid):
			failures.append("Mascota con id vacío o duplicado: '%s'" % pid)
		pet_ids.append(pid)
		if not ["xp", "speed", "damage", "money", "hp"].has(str(p.get("bonus", ""))):
			failures.append("Mascota %s: bonus desconocido '%s'" % [pid, str(p.get("bonus", ""))])
		if float(p.get("amount", 0.0)) <= 0.0:
			failures.append("Mascota %s: bonus no positivo" % pid)
		if int(p.get("price", 0)) <= 0:
			failures.append("Mascota %s: precio inválido" % pid)
	var furn_ids: Array = []
	for fd in Catalog.FURNITURE:
		var f: Dictionary = fd
		var fid := str(f.get("id", ""))
		if fid == "" or furn_ids.has(fid):
			failures.append("Mueble con id vacío o duplicado: '%s'" % fid)
		furn_ids.append(fid)
		if int(f.get("price", 0)) <= 0:
			failures.append("Mueble %s: precio inválido" % fid)
	var house_ids: Array = []
	for hd in Catalog.HOUSES:
		var h: Dictionary = hd
		var hid := str(h.get("id", ""))
		if hid == "" or house_ids.has(hid):
			failures.append("Casa con id vacío o duplicado: '%s'" % hid)
		house_ids.append(hid)
		var style_i := int(h.get("style", -1))
		if style_i < 0 or style_i >= Catalog.HOUSE_STYLES.size():
			failures.append("Casa %s: estilo fuera de rango (%d)" % [hid, style_i])
		if int(h.get("price", 0)) <= 0:
			failures.append("Casa %s: precio inválido" % hid)
	for fdd in Catalog.FOODS:
		var food: Dictionary = fdd
		var fbid := str(food.get("id", ""))
		if not ["speed", "damage", "xp"].has(str(food.get("buff", ""))):
			failures.append("Comida %s: mejora desconocida '%s'" % [fbid, str(food.get("buff", ""))])
		if float(food.get("duration", 0.0)) <= 0.0 or float(food.get("amount", 0.0)) <= 0.0:
			failures.append("Comida %s: duración o cantidad inválidas" % fbid)
	# Cada cofre debe estar en una zona con nombre localizado.
	var chest_zones: Array = []
	for cd in Catalog.CHESTS:
		var ch: Dictionary = cd
		var zone := str(ch.get("zone", ""))
		if zone == "":
			failures.append("Cofre sin zona")
		elif not chest_zones.has(zone):
			chest_zones.append(zone)
		if int(ch.get("reward", 0)) <= 0:
			failures.append("Cofre en '%s': recompensa inválida" % zone)

	# 6) Localización: paridad ES/EN y claves usadas por el catálogo.
	var loc_script: Script = load("res://scripts/core/loc.gd")
	if loc_script == null:
		failures.append("No se pudo cargar scripts/core/loc.gd para comprobar textos")
	else:
		var loc_consts: Dictionary = loc_script.get_script_constant_map()
		var strings_v: Variant = loc_consts.get("STRINGS", {})
		var strings: Dictionary = strings_v if strings_v is Dictionary else {}
		var es_v: Variant = strings.get("es", {})
		var en_v: Variant = strings.get("en", {})
		var es: Dictionary = es_v if es_v is Dictionary else {}
		var en: Dictionary = en_v if en_v is Dictionary else {}
		if es.is_empty() or en.is_empty():
			failures.append("Loc: faltan las tablas 'es' o 'en'")
		else:
			for k in es.keys():
				if not en.has(k):
					failures.append("Loc: falta la traducción EN de '%s'" % str(k))
				elif str(es[k]) == "":
					failures.append("Loc: texto ES vacío para '%s'" % str(k))
			for k2 in en.keys():
				if not es.has(k2):
					failures.append("Loc: falta la traducción ES de '%s'" % str(k2))
				elif str(en[k2]) == "":
					failures.append("Loc: texto EN vacío para '%s'" % str(k2))
			var required: Array = [
				"tab_pets", "party_title", "party_desc", "party_full", "party_added", "party_removed",
				"party_add_btn", "party_remove_btn",
				"house_menu", "house_furnish", "house_food", "house_guests", "house_party", "house_exit",
				"house_buy_prompt", "house_price_line", "house_enter", "house_locked", "house_bought",
				"house_welcome", "house_inside", "house_guests_title", "house_slot_n", "house_slot_empty",
				"house_place", "house_remove", "house_occupied", "house_placed", "house_removed",
				"house_pick_furniture", "house_owned_furniture", "house_food_title", "house_food_desc",
				"house_eat", "house_ate", "house_guests_desc",
				"buff_speed", "buff_damage", "buff_xp", "buff_active", "buff_none", "buff_time",
				"guest_invite", "guest_invited", "guest_already", "guest_full",
				"res_floor_reached", "res_floors", "zone_fountain",
				"stat_role", "stat_special", "stat_splash", "pet_none", "pet_none_desc",
				"special_cone", "special_projectile", "special_dash", "special_nova",
			]
			for wd2 in Catalog.WEAPONS:
				var w2: Dictionary = wd2
				required.append(str(w2.get("name", "")))
				required.append(str(w2.get("desc", "")))
				required.append("special_%s" % str(w2.get("special", "")))
			for rv in Catalog.WEAPON_ROLES.values():
				var role: Dictionary = rv
				required.append(str(role.get("name", "")))
				required.append(str(role.get("desc", "")))
			for sd in Catalog.SKINS:
				var s: Dictionary = sd
				required.append(str(s.get("name", "")))
				required.append(str(s.get("desc", "")))
			for pd2 in Catalog.PETS:
				var p2: Dictionary = pd2
				required.append(str(p2.get("name", "")))
				required.append(str(p2.get("desc", "")))
				required.append("pet_bonus_%s" % str(p2.get("bonus", "")))
			for hd2 in Catalog.HOUSES:
				var h2: Dictionary = hd2
				required.append(str(h2.get("name", "")))
				required.append(str(h2.get("desc", "")))
			for hsv in Catalog.HOUSE_STYLES:
				var hs: Dictionary = hsv
				required.append(str(hs.get("name", "")))
			for fd2 in Catalog.FURNITURE:
				var f2: Dictionary = fd2
				required.append(str(f2.get("name", "")))
				required.append(str(f2.get("desc", "")))
			for fd3 in Catalog.FOODS:
				var f3: Dictionary = fd3
				required.append(str(f3.get("name", "")))
				required.append(str(f3.get("desc", "")))
				required.append("buff_%s" % str(f3.get("buff", "")))
			for cd2 in Catalog.COMPANIONS:
				var comp: Dictionary = cd2
				required.append(str(comp.get("name", "")))
				required.append(str(comp.get("desc", "")))
			for fi2 in Catalog.FLOORS.size():
				var fl2: Dictionary = Catalog.FLOORS[fi2]
				required.append(str(fl2.get("name", "")))
				required.append(str(fl2.get("desc", "")))
			for gid in Catalog.GUESTS:
				required.append("guest_%s" % str(gid))
				required.append("guest_line_%s" % str(gid))
			for zn in ["plaza", "forest", "lake", "ruins", "market", "park", "beach"]:
				required.append("zone_%s" % zn)
				required.append("sign_%s" % zn)
			for cz in chest_zones:
				required.append("zone_%s" % str(cz))
			for tkey in Catalog.TIPS:
				required.append(str(tkey))
			var seen_req: Dictionary = {}
			for key_v in required:
				var ks := str(key_v)
				if ks == "" or seen_req.has(ks):
					continue
				seen_req[ks] = true
				if not es.has(ks) or not en.has(ks):
					failures.append("Loc: falta la clave '%s' (ES:%s EN:%s)" % [ks, str(es.has(ks)), str(en.has(ks))])

	# 7) La tienda debe incluir la pestaña de mascotas.
	var shop_script: Script = load("res://scripts/ui/shop.gd")
	if shop_script == null:
		failures.append("No se pudo cargar scripts/ui/shop.gd")
	else:
		var shop_consts: Dictionary = shop_script.get_script_constant_map()
		var tabs_v: Variant = shop_consts.get("TABS", [])
		if not (tabs_v is Array) or not (tabs_v as Array).has("pets"):
			failures.append("Tienda: la pestaña 'pets' no está en TABS")

	print("check_scripts: %d scripts, %d escenas comprobados" % [checked_scripts, checked_scenes])
	if failures.is_empty():
		print("CHECK_OK")
		get_tree().quit(0)
	else:
		for msg in failures:
			printerr("CHECK_FAIL: %s" % msg)
		print("CHECK_FAILED (%d)" % failures.size())
		get_tree().quit(1)
