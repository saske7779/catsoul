extends Node
## GameData — progreso y ajustes persistentes en user://save.json (autoload).

signal changed
signal settings_changed
signal leveled_up(new_level: int)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2

var money: int = 60
var level: int = 1
var xp: int = 0
var inventory: Dictionary = {"potion": 1}
var owned_skins: Array = ["classic"]
var owned_weapons: Array = ["katana_basic"]
var equipped_skin: String = "classic"
var equipped_weapon: String = "katana_basic"
var health_tier: int = 0
var energy_tier: int = 0
var opened_chests: Array = []
var dungeon_best_wave: int = 0
var dungeon_clears: int = 0
var dungeon_best_time: float = 0.0
var total_kills: int = 0
var total_money_earned: int = 0
# ---- Mascotas ----
var owned_pets: Array = []
var equipped_pet: String = ""
# ---- Casas ----
var owned_houses: Array = []
var active_house: String = ""
var house_furniture: Dictionary = {}
var house_guests: Dictionary = {}
# ---- Comida (mejora temporal) ----
var food_buff: Dictionary = {}
# ---- Compañeros (multijugador offline) ----
var party: Array = []
var settings: Dictionary = {
	"quality": "auto",
	"music": 0.7,
	"sfx": 0.85,
	"joystick": 1.0,
	"camera": 1.0,
	"lang": "es",
}

## Datos de la última partida en la mazmorra (no se guardan en disco).
var last_run: Dictionary = {}


func _ready() -> void:
	load_game()
	Loc.set_lang(str(settings.get("lang", "es")))


func default_state() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"money": 60,
		"level": 1,
		"xp": 0,
		"inventory": {"potion": 1},
		"owned_skins": ["classic"],
		"owned_weapons": ["katana_basic"],
		"equipped_skin": "classic",
		"equipped_weapon": "katana_basic",
		"health_tier": 0,
		"energy_tier": 0,
		"opened_chests": [],
		"dungeon_best_wave": 0,
		"dungeon_clears": 0,
		"dungeon_best_time": 0.0,
		"total_kills": 0,
		"total_money_earned": 0,
		"owned_pets": [],
		"equipped_pet": "",
		"owned_houses": [],
		"active_house": "",
		"house_furniture": {},
		"house_guests": {},
		"food_buff": {},
		"party": [],
		"settings": {
			"quality": "auto", "music": 0.7, "sfx": 0.85,
			"joystick": 1.0, "camera": 1.0, "lang": "es",
		},
	}


func _assign(d: Dictionary) -> void:
	money = max(0, int(d.get("money", 60)))
	level = max(1, int(d.get("level", 1)))
	xp = max(0, int(d.get("xp", 0)))
	var inv: Dictionary = d.get("inventory", {})
	inventory = {"potion": clampi(int(inv.get("potion", 0)), 0, Catalog.POTION_MAX_STACK)}
	owned_skins = _clean_ids(d.get("owned_skins", ["classic"]), _skin_ids(), ["classic"])
	owned_weapons = _clean_ids(d.get("owned_weapons", ["katana_basic"]), _weapon_ids(), ["katana_basic"])
	equipped_skin = str(d.get("equipped_skin", "classic"))
	if not owned_skins.has(equipped_skin):
		equipped_skin = "classic"
	equipped_weapon = str(d.get("equipped_weapon", "katana_basic"))
	if not owned_weapons.has(equipped_weapon):
		equipped_weapon = "katana_basic"
	health_tier = clampi(int(d.get("health_tier", 0)), 0, Catalog.HEALTH_TIERS.size())
	energy_tier = clampi(int(d.get("energy_tier", 0)), 0, Catalog.ENERGY_TIERS.size())
	var chests: Array = []
	for c in d.get("opened_chests", []):
		chests.append(int(c))
	opened_chests = chests
	dungeon_best_wave = max(0, int(d.get("dungeon_best_wave", 0)))
	dungeon_clears = max(0, int(d.get("dungeon_clears", 0)))
	dungeon_best_time = max(0.0, float(d.get("dungeon_best_time", 0.0)))
	total_kills = max(0, int(d.get("total_kills", 0)))
	total_money_earned = max(0, int(d.get("total_money_earned", 0)))

	# ---- Mascotas ----
	owned_pets = _clean_ids(d.get("owned_pets", []), _pet_ids(), [])
	equipped_pet = str(d.get("equipped_pet", ""))
	if not owned_pets.has(equipped_pet):
		equipped_pet = ""

	# ---- Casas ----
	owned_houses = _clean_ids(d.get("owned_houses", []), _house_ids(), [])
	active_house = str(d.get("active_house", ""))
	if not owned_houses.has(active_house):
		active_house = str(owned_houses[0]) if owned_houses.size() > 0 else ""
	house_furniture = {}
	var hf: Dictionary = d.get("house_furniture", {})
	for hid in hf.keys():
		var hkey := str(hid)
		if not _house_ids().has(hkey):
			continue
		var slots: Array = []
		var raw: Variant = hf[hid]
		if raw is Array:
			for it in raw:
				var sid := str(it)
				if sid != "" and Catalog.furniture(sid).is_empty():
					sid = ""
				slots.append(sid)
		while slots.size() < Catalog.HOUSE_SLOTS:
			slots.append("")
		house_furniture[hkey] = slots.slice(0, Catalog.HOUSE_SLOTS)
	house_guests = {}
	var hg: Dictionary = d.get("house_guests", {})
	for gid in hg.keys():
		var gkey2 := str(gid)
		if not _house_ids().has(gkey2):
			continue
		var glist: Array = []
		var rawg: Variant = hg[gid]
		if rawg is Array:
			for g in rawg:
				var gs := str(g)
				if Catalog.GUESTS.has(gs) and not glist.has(gs) and glist.size() < 2:
					glist.append(gs)
		house_guests[gkey2] = glist

	# ---- Comida ----
	food_buff = {}
	var fb: Dictionary = d.get("food_buff", {})
	if not fb.is_empty() and float(fb.get("until", 0.0)) > Time.get_unix_time_from_system():
		food_buff = {
			"buff": str(fb.get("buff", "speed")),
			"amount": clampf(float(fb.get("amount", 0.0)), 0.0, 2.0),
			"until": float(fb.get("until", 0.0)),
		}

	# ---- Compañeros ----
	var party_out: Array = []
	var raw_party: Variant = d.get("party", [])
	if raw_party is Array:
		for p in raw_party:
			var ps := str(p)
			if not Catalog.companion(ps).is_empty() and not party_out.has(ps) and party_out.size() < 2:
				party_out.append(ps)
	party = party_out

	var st: Dictionary = d.get("settings", {})
	var q := str(st.get("quality", "auto"))
	if not ["auto", "low", "medium", "high"].has(q):
		q = "auto"
	var lg := str(st.get("lang", "es"))
	if not ["es", "en"].has(lg):
		lg = "es"
	settings = {
		"quality": q,
		"music": clampf(float(st.get("music", 0.7)), 0.0, 1.0),
		"sfx": clampf(float(st.get("sfx", 0.85)), 0.0, 1.0),
		"joystick": clampf(float(st.get("joystick", 1.0)), 0.4, 2.0),
		"camera": clampf(float(st.get("camera", 1.0)), 0.3, 2.5),
		"lang": lg,
	}


func _skin_ids() -> Array:
	var out: Array = []
	for s in Catalog.SKINS:
		out.append(s["id"])
	return out


func _weapon_ids() -> Array:
	var out: Array = []
	for w in Catalog.WEAPONS:
		out.append(w["id"])
	return out


func _pet_ids() -> Array:
	var out: Array = []
	for p in Catalog.PETS:
		out.append(p["id"])
	return out


func _house_ids() -> Array:
	var out: Array = []
	for h in Catalog.HOUSES:
		out.append(h["id"])
	return out


func _clean_ids(raw: Variant, valid: Array, required: Array) -> Array:
	var out: Array = []
	if raw is Array:
		for v in raw:
			var s := str(v)
			if valid.has(s) and not out.has(s):
				out.append(s)
	for r in required:
		if not out.has(r):
			out.append(r)
	return out


func load_game() -> void:
	var defaults := default_state()
	if not FileAccess.file_exists(SAVE_PATH):
		_assign(defaults)
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		_assign(defaults)
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_assign(parsed)
	else:
		_assign(defaults)


func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"money": money,
		"level": level,
		"xp": xp,
		"inventory": inventory,
		"owned_skins": owned_skins,
		"owned_weapons": owned_weapons,
		"equipped_skin": equipped_skin,
		"equipped_weapon": equipped_weapon,
		"health_tier": health_tier,
		"energy_tier": energy_tier,
		"opened_chests": opened_chests,
		"dungeon_best_wave": dungeon_best_wave,
		"dungeon_clears": dungeon_clears,
		"dungeon_best_time": dungeon_best_time,
		"total_kills": total_kills,
		"total_money_earned": total_money_earned,
		"owned_pets": owned_pets,
		"equipped_pet": equipped_pet,
		"owned_houses": owned_houses,
		"active_house": active_house,
		"house_furniture": house_furniture,
		"house_guests": house_guests,
		"food_buff": food_buff,
		"party": party,
		"settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("No se pudo guardar la partida: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func reset_progress() -> void:
	var keep_lang := str(settings.get("lang", "es"))
	_assign(default_state())
	settings["lang"] = keep_lang
	last_run = {}
	save_game()
	changed.emit()
	settings_changed.emit()


# ------------------------------------------------------------ ECONOMY ----
func add_money(amount: int) -> void:
	if amount == 0:
		return
	money = max(0, money + amount)
	if amount > 0:
		total_money_earned += amount
	changed.emit()


func can_afford(cost: int) -> bool:
	return money >= cost


func spend(cost: int) -> bool:
	if money < cost:
		return false
	money -= cost
	changed.emit()
	return true


func add_xp(amount: int) -> int:
	var gained := 0
	xp += max(0, amount)
	while xp >= Catalog.xp_to_next(level):
		xp -= Catalog.xp_to_next(level)
		level += 1
		gained += 1
		money += 20
		total_money_earned += 20
		leveled_up.emit(level)
	changed.emit()
	return gained


func xp_progress() -> float:
	return clampf(float(xp) / float(Catalog.xp_to_next(level)), 0.0, 1.0)


func max_hp() -> int:
	return 100 + (level - 1) * 6 + health_tier * Catalog.HEALTH_PER_TIER + int(round(bonus_hp()))


func max_energy() -> int:
	return 100 + energy_tier * Catalog.ENERGY_PER_TIER


func weapon_stats() -> Dictionary:
	return Catalog.weapon(equipped_weapon)


# ------------------------------------------------------ BONIFICACIONES ----
func pet_data() -> Dictionary:
	if equipped_pet == "":
		return {}
	return Catalog.pet(equipped_pet)


## Bonus de la mascota equipada para "xp", "speed", "damage" o "money" (0.0 si no aplica).
func pet_bonus(kind: String) -> float:
	var pd := pet_data()
	if pd.is_empty():
		return 0.0
	if str(pd.get("bonus", "")) == kind:
		return float(pd.get("amount", 0.0))
	return 0.0


## Puntos fijos de vida extra de la mascota (espíritu).
func bonus_hp() -> float:
	return pet_bonus("hp")


## Devuelve la mejora de comida activa {"buff","amount","until"} o {} si no hay.
func active_food_buff() -> Dictionary:
	if food_buff.is_empty():
		return {}
	if float(food_buff.get("until", 0.0)) <= Time.get_unix_time_from_system():
		food_buff = {}
		return {}
	return food_buff


func food_seconds_left() -> float:
	var fb := active_food_buff()
	if fb.is_empty():
		return 0.0
	return maxf(0.0, float(fb.get("until", 0.0)) - Time.get_unix_time_from_system())


func food_multiplier(kind: String) -> float:
	var fb := active_food_buff()
	if not fb.is_empty() and str(fb.get("buff", "")) == kind:
		return 1.0 + float(fb.get("amount", 0.0))
	return 1.0


func apply_food(food_id: String) -> bool:
	var f := Catalog.food(food_id)
	if f.is_empty():
		return false
	if not spend(int(f["price"])):
		return false
	var now := Time.get_unix_time_from_system()
	food_buff = {
		"buff": str(f["buff"]),
		"amount": float(f["amount"]),
		"until": now + float(f["duration"]),
	}
	save_game()
	changed.emit()
	return true


func speed_multiplier() -> float:
	return 1.0 + pet_bonus("speed") + (food_multiplier("speed") - 1.0)


func damage_multiplier() -> float:
	return 1.0 + pet_bonus("damage") + (food_multiplier("damage") - 1.0)


func xp_multiplier() -> float:
	return 1.0 + pet_bonus("xp") + (food_multiplier("xp") - 1.0)


func money_multiplier() -> float:
	return 1.0 + pet_bonus("money")


func skin_data() -> Dictionary:
	return Catalog.skin(equipped_skin)


func potion_count() -> int:
	return int(inventory.get("potion", 0))


# --------------------------------------------------------------- SHOP ----
## Devuelve "ok", "owned" o "no_money".
func buy_skin(id: String) -> String:
	if owned_skins.has(id):
		return "owned"
	var s := Catalog.skin(id)
	var price := int(s["price"])
	if not spend(price):
		return "no_money"
	owned_skins.append(id)
	save_game()
	changed.emit()
	return "ok"


func buy_weapon(id: String) -> String:
	if owned_weapons.has(id):
		return "owned"
	var w := Catalog.weapon(id)
	var price := int(w["price"])
	if not spend(price):
		return "no_money"
	owned_weapons.append(id)
	save_game()
	changed.emit()
	return "ok"


func equip_skin(id: String) -> void:
	if owned_skins.has(id):
		equipped_skin = id
		save_game()
		changed.emit()


func equip_weapon(id: String) -> void:
	if owned_weapons.has(id):
		equipped_weapon = id
		save_game()
		changed.emit()


## Devuelve "ok", "owned" o "no_money".
func buy_pet(id: String) -> String:
	if owned_pets.has(id):
		return "owned"
	var p := Catalog.pet(id)
	if p.is_empty():
		return "no_money"
	if not spend(int(p["price"])):
		return "no_money"
	owned_pets.append(id)
	save_game()
	changed.emit()
	return "ok"


## Equipa una mascota ("" para desequipar).
func equip_pet(id: String) -> void:
	if id == "" or owned_pets.has(id):
		equipped_pet = id
		save_game()
		changed.emit()


func health_price() -> int:
	if health_tier >= Catalog.HEALTH_TIERS.size():
		return -1
	return int(Catalog.HEALTH_TIERS[health_tier])


func energy_price() -> int:
	if energy_tier >= Catalog.ENERGY_TIERS.size():
		return -1
	return int(Catalog.ENERGY_TIERS[energy_tier])


## Devuelve "ok", "max" o "no_money".
func buy_health_tier() -> String:
	var price := health_price()
	if price < 0:
		return "max"
	if not spend(price):
		return "no_money"
	health_tier += 1
	save_game()
	changed.emit()
	return "ok"


func buy_energy_tier() -> String:
	var price := energy_price()
	if price < 0:
		return "max"
	if not spend(price):
		return "no_money"
	energy_tier += 1
	save_game()
	changed.emit()
	return "ok"


## Devuelve "ok", "full" o "no_money".
func buy_potion() -> String:
	if potion_count() >= Catalog.POTION_MAX_STACK:
		return "full"
	if not spend(Catalog.POTION_PRICE):
		return "no_money"
	inventory["potion"] = potion_count() + 1
	save_game()
	changed.emit()
	return "ok"


func consume_potion() -> bool:
	if potion_count() <= 0:
		return false
	inventory["potion"] = potion_count() - 1
	save_game()
	changed.emit()
	return true


# --------------------------------------------------------------- CASAS ----
func owns_house(id: String) -> bool:
	return owned_houses.has(id)


func house_price(id: String) -> int:
	return int(Catalog.house(id).get("price", 0))


## Devuelve "ok", "owned" o "no_money".
func buy_house(id: String) -> String:
	if owned_houses.has(id):
		return "owned"
	var h := Catalog.house(id)
	if str(h.get("id", "")) != id:
		return "no_money"
	if not spend(int(h["price"])):
		return "no_money"
	owned_houses.append(id)
	if not house_furniture.has(id):
		house_furniture[id] = _empty_slots()
	active_house = id
	save_game()
	changed.emit()
	return "ok"


func _empty_slots() -> Array:
	var slots: Array = []
	for i in Catalog.HOUSE_SLOTS:
		slots.append("")
	return slots


## Lista de muebles (ids o "") de una casa, siempre de longitud HOUSE_SLOTS.
func house_slots(house_id: String) -> Array:
	if not house_furniture.has(house_id):
		house_furniture[house_id] = _empty_slots()
	var slots: Array = house_furniture[house_id]
	while slots.size() < Catalog.HOUSE_SLOTS:
		slots.append("")
	return slots


func house_slot_item(house_id: String, slot: int) -> String:
	var slots := house_slots(house_id)
	if slot < 0 or slot >= slots.size():
		return ""
	return str(slots[slot])


## Devuelve "ok", "occupied", "no_money" o "bad".
func buy_furniture(house_id: String, slot: int, furn_id: String) -> String:
	if not owned_houses.has(house_id):
		return "bad"
	if slot < 0 or slot >= Catalog.HOUSE_SLOTS:
		return "bad"
	var furn := Catalog.furniture(furn_id)
	if furn.is_empty():
		return "bad"
	var slots := house_slots(house_id)
	if str(slots[slot]) != "":
		return "occupied"
	if not spend(int(furn["price"])):
		return "no_money"
	slots[slot] = furn_id
	house_furniture[house_id] = slots
	save_game()
	changed.emit()
	return "ok"


## Quita el mueble de un slot y devuelve la mitad de su precio. Devuelve el id quitado o "".
func remove_furniture(house_id: String, slot: int) -> String:
	if not owned_houses.has(house_id):
		return ""
	var slots := house_slots(house_id)
	if slot < 0 or slot >= slots.size():
		return ""
	var fid := str(slots[slot])
	if fid == "":
		return ""
	slots[slot] = ""
	house_furniture[house_id] = slots
	var furn := Catalog.furniture(fid)
	if not furn.is_empty():
		add_money(maxi(0, int(furn["price"]) / 2))
	save_game()
	changed.emit()
	return fid


## Devuelve la lista de invitados (ids de GUESTS) que están en la casa.
func guests_in(house_id: String) -> Array:
	if not house_guests.has(house_id):
		house_guests[house_id] = []
	var g: Array = house_guests[house_id]
	return g


## Devuelve "ok", "already", "full" o "bad".
func invite_guest(house_id: String, guest_id: String) -> String:
	if not owned_houses.has(house_id) or not Catalog.GUESTS.has(guest_id):
		return "bad"
	var g := guests_in(house_id)
	if g.has(guest_id):
		return "already"
	if g.size() >= 2:
		return "full"
	g.append(guest_id)
	house_guests[house_id] = g
	save_game()
	changed.emit()
	return "ok"


# ------------------------------------------------- COMPAÑEROS (CO-OP) ----
## Devuelve "added", "removed" o "full".
func toggle_companion(id: String) -> String:
	if Catalog.companion(id).is_empty():
		return "full"
	if party.has(id):
		party.erase(id)
		save_game()
		changed.emit()
		return "removed"
	if party.size() >= 2:
		return "full"
	party.append(id)
	save_game()
	changed.emit()
	return "added"


# ----------------------------------------------------------- SETTINGS ----
func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	if key == "lang":
		Loc.set_lang(str(value))
	settings_changed.emit()
	save_game()


func quality_setting() -> String:
	return str(settings.get("quality", "auto"))


func save_settings() -> void:
	save_game()
	settings_changed.emit()
