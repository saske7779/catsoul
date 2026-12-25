extends Node
## GameData — progreso y ajustes persistentes en user://save.json (autoload).

signal changed
signal settings_changed
signal leveled_up(new_level: int)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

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
	return 100 + (level - 1) * 6 + health_tier * Catalog.HEALTH_PER_TIER


func max_energy() -> int:
	return 100 + energy_tier * Catalog.ENERGY_PER_TIER


func weapon_stats() -> Dictionary:
	return Catalog.weapon(equipped_weapon)


## Multiplicadores (los sobrescriben las mascotas y la comida en versiones posteriores).
func speed_multiplier() -> float:
	return 1.0


func damage_multiplier() -> float:
	return 1.0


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
