class_name Catalog
extends RefCounted
## Catálogo de datos del juego (gatos, armas, mejoras, enemigos, oleadas).

# ---------------------------------------------------------------- SKINS ----
const SKINS := [
	{"id": "classic", "name": "skin_classic", "desc": "skin_classic_desc", "price": 0,
		"fur": Color(0.98, 0.62, 0.24), "belly": Color(1.0, 0.9, 0.76), "accent": Color(0.72, 0.36, 0.12),
		"eye": Color(0.25, 0.85, 0.55), "glow": 0.0},
	{"id": "midnight", "name": "skin_midnight", "desc": "skin_midnight_desc", "price": 150,
		"fur": Color(0.16, 0.15, 0.24), "belly": Color(0.32, 0.3, 0.42), "accent": Color(0.42, 0.38, 0.58),
		"eye": Color(1.0, 0.82, 0.2), "glow": 0.0},
	{"id": "snow", "name": "skin_snow", "desc": "skin_snow_desc", "price": 150,
		"fur": Color(0.95, 0.97, 1.0), "belly": Color(1.0, 1.0, 1.0), "accent": Color(0.78, 0.86, 0.96),
		"eye": Color(0.25, 0.62, 1.0), "glow": 0.0},
	{"id": "siamese", "name": "skin_siamese", "desc": "skin_siamese_desc", "price": 220,
		"fur": Color(0.93, 0.85, 0.72), "belly": Color(0.98, 0.94, 0.86), "accent": Color(0.38, 0.26, 0.2),
		"eye": Color(0.3, 0.75, 1.0), "glow": 0.0},
	{"id": "mint", "name": "skin_mint", "desc": "skin_mint_desc", "price": 240,
		"fur": Color(0.42, 0.88, 0.72), "belly": Color(0.88, 1.0, 0.94), "accent": Color(0.16, 0.62, 0.5),
		"eye": Color(1.0, 0.9, 0.35), "glow": 0.25},
	{"id": "sakura", "name": "skin_sakura", "desc": "skin_sakura_desc", "price": 260,
		"fur": Color(1.0, 0.62, 0.76), "belly": Color(1.0, 0.9, 0.94), "accent": Color(0.85, 0.3, 0.52),
		"eye": Color(0.5, 0.9, 0.65), "glow": 0.2},
	{"id": "tiger", "name": "skin_tiger", "desc": "skin_tiger_desc", "price": 320,
		"fur": Color(1.0, 0.56, 0.16), "belly": Color(1.0, 0.93, 0.8), "accent": Color(0.2, 0.12, 0.08),
		"eye": Color(1.0, 0.85, 0.2), "glow": 0.0},
	{"id": "cosmic", "name": "skin_cosmic", "desc": "skin_cosmic_desc", "price": 500,
		"fur": Color(0.42, 0.3, 0.92), "belly": Color(0.78, 0.7, 1.0), "accent": Color(1.0, 0.85, 0.4),
		"eye": Color(0.55, 1.0, 1.0), "glow": 0.75},
]

# -------------------------------------------------------------- WEAPONS ----
const WEAPONS := [
	{"id": "katana_basic", "name": "weapon_katana_basic", "desc": "weapon_katana_basic_desc", "price": 0,
		"damage": 14, "cooldown": 0.45, "range": 2.4, "arc": 0.15, "lifesteal": 0.0, "style": "katana",
		"blade": Color(0.86, 0.9, 0.96), "glow": 0.0},
	{"id": "espada_corta", "name": "weapon_espada_corta", "desc": "weapon_espada_corta_desc", "price": 200,
		"damage": 18, "cooldown": 0.34, "range": 2.1, "arc": 0.25, "lifesteal": 0.0, "style": "short",
		"blade": Color(0.95, 0.8, 0.45), "glow": 0.1},
	{"id": "katana_elite", "name": "weapon_katana_elite", "desc": "weapon_katana_elite_desc", "price": 350,
		"damage": 25, "cooldown": 0.45, "range": 2.6, "arc": 0.1, "lifesteal": 0.0, "style": "katana",
		"blade": Color(0.35, 0.85, 1.0), "glow": 0.8},
	{"id": "garra_doble", "name": "weapon_garra_doble", "desc": "weapon_garra_doble_desc", "price": 500,
		"damage": 16, "cooldown": 0.3, "range": 2.0, "arc": 0.3, "lifesteal": 0.15, "style": "claws",
		"blade": Color(1.0, 0.45, 0.35), "glow": 0.5},
]

# ------------------------------------------------------------- UPGRADES ----
const HEALTH_TIERS := [120, 200, 320]
const ENERGY_TIERS := [90, 150, 240]
const HEALTH_PER_TIER := 15
const ENERGY_PER_TIER := 20
const POTION_PRICE := 25
const POTION_HEAL := 45
const POTION_MAX_STACK := 9

# -------------------------------------------------------------- ENEMIES ----
const ENEMIES := {
	"slime": {
		"name": "enemy_slime", "hp": 42, "speed": 2.9, "damage": 8, "range": 1.8, "cooldown": 1.35,
		"windup": 0.45, "money": 6, "xp": 12, "radius": 0.55, "height": 1.3, "is_boss": false,
		"color": Color(0.35, 0.8, 0.45), "dark": Color(0.16, 0.45, 0.3), "knock": 1.0,
	},
	"bat": {
		"name": "enemy_bat", "hp": 26, "speed": 5.1, "damage": 6, "range": 1.7, "cooldown": 1.05,
		"windup": 0.3, "money": 8, "xp": 14, "radius": 0.45, "height": 1.5, "is_boss": false,
		"color": Color(0.62, 0.42, 0.95), "dark": Color(0.3, 0.18, 0.52), "knock": 1.3,
	},
	"golem": {
		"name": "enemy_golem", "hp": 115, "speed": 1.75, "damage": 16, "range": 2.2, "cooldown": 1.8,
		"windup": 0.7, "money": 15, "xp": 28, "radius": 0.75, "height": 2.1, "is_boss": false,
		"color": Color(0.55, 0.52, 0.6), "dark": Color(0.3, 0.28, 0.36), "knock": 0.45,
	},
	"boss": {
		"name": "enemy_boss", "hp": 430, "speed": 2.5, "damage": 20, "range": 2.9, "cooldown": 1.7,
		"windup": 0.65, "money": 80, "xp": 120, "radius": 1.05, "height": 3.0, "is_boss": true,
		"color": Color(0.36, 0.2, 0.56), "dark": Color(0.15, 0.08, 0.28), "knock": 0.12,
		"aoe": 3.4, "summon": "bat",
	},
}

# 4 oleadas; la última incluye al jefe.
const WAVES := [
	{"boss": false, "bonus": 10, "spawns": [{"type": "slime", "count": 4}]},
	{"boss": false, "bonus": 15, "spawns": [{"type": "slime", "count": 3}, {"type": "bat", "count": 3}]},
	{"boss": false, "bonus": 20, "spawns": [{"type": "golem", "count": 2}, {"type": "slime", "count": 2}, {"type": "bat", "count": 3}]},
	{"boss": true, "bonus": 40, "spawns": [{"type": "boss", "count": 1}, {"type": "bat", "count": 2}]},
]
const VICTORY_BONUS := 75
const WAVE_CLEAR_DELAY := 2.6

# ---------------------------------------------------------------- CHESTS ----
# pos: Vector3(x, y, z) — recompensa en monedas
const CHESTS := [
	{"pos": Vector3(30.0, 0.0, 16.0), "reward": 25, "zone": "forest"},
	{"pos": Vector3(-23.5, 0.0, -13.5), "reward": 30, "zone": "lake"},
	{"pos": Vector3(36.0, 0.0, -34.0), "reward": 40, "zone": "ruins"},
	{"pos": Vector3(-30.0, 0.0, 26.0), "reward": 25, "zone": "forest"},
	{"pos": Vector3(-11.0, 0.0, -10.0), "reward": 15, "zone": "plaza"},
]

const TIPS := ["tip_1", "tip_2", "tip_3", "tip_4", "tip_5", "tip_6", "tip_7"]


static func skin(id: String) -> Dictionary:
	for s in SKINS:
		if s["id"] == id:
			return s
	return SKINS[0]


static func weapon(id: String) -> Dictionary:
	for w in WEAPONS:
		if w["id"] == id:
			return w
	return WEAPONS[0]


static func enemy(type_key: String) -> Dictionary:
	return ENEMIES.get(type_key, ENEMIES["slime"])


static func xp_to_next(level: int) -> int:
	return 60 + (level - 1) * 45
