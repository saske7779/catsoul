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
	{"id": "tuxedo", "name": "skin_tuxedo", "desc": "skin_tuxedo_desc", "price": 280,
		"fur": Color(0.14, 0.14, 0.2), "belly": Color(0.96, 0.96, 1.0), "accent": Color(0.1, 0.1, 0.16),
		"eye": Color(0.45, 0.92, 0.55), "glow": 0.0},
	{"id": "calico", "name": "skin_calico", "desc": "skin_calico_desc", "price": 340,
		"fur": Color(0.98, 0.88, 0.7), "belly": Color(1.0, 0.98, 0.95), "accent": Color(0.88, 0.44, 0.22),
		"eye": Color(0.5, 0.86, 0.4), "glow": 0.0},
	{"id": "aurora", "name": "skin_aurora", "desc": "skin_aurora_desc", "price": 520,
		"fur": Color(0.4, 0.86, 0.96), "belly": Color(0.9, 0.99, 1.0), "accent": Color(0.72, 0.46, 1.0),
		"eye": Color(1.0, 0.95, 0.5), "glow": 0.55},
	{"id": "lava", "name": "skin_lava", "desc": "skin_lava_desc", "price": 660,
		"fur": Color(0.28, 0.12, 0.14), "belly": Color(0.46, 0.2, 0.12), "accent": Color(1.0, 0.48, 0.16),
		"eye": Color(1.0, 0.86, 0.3), "glow": 0.7},
]

# ---------------------------------------------------------------- MASCOTAS ----
# bonus: "xp" | "speed" | "damage" | "money" (porcentaje) o "hp" (puntos fijos)
const PETS := [
	{"id": "mochi", "name": "pet_mochi", "desc": "pet_mochi_desc", "price": 300, "kind": "kitten",
		"color": Color(1.0, 0.93, 0.86), "accent": Color(1.0, 0.68, 0.78),
		"bonus": "xp", "amount": 0.15},
	{"id": "zorro", "name": "pet_zorro", "desc": "pet_zorro_desc", "price": 420, "kind": "fox",
		"color": Color(0.96, 0.52, 0.2), "accent": Color(1.0, 0.94, 0.86),
		"bonus": "speed", "amount": 0.12},
	{"id": "lechuza", "name": "pet_lechuza", "desc": "pet_lechuza_desc", "price": 560, "kind": "owl",
		"color": Color(0.62, 0.5, 0.86), "accent": Color(1.0, 0.86, 0.5),
		"bonus": "damage", "amount": 0.12},
	{"id": "dragon", "name": "pet_dragon", "desc": "pet_dragon_desc", "price": 800, "kind": "dragon",
		"color": Color(0.3, 0.82, 0.72), "accent": Color(1.0, 0.76, 0.38),
		"bonus": "money", "amount": 0.2},
	{"id": "espiritu", "name": "pet_espiritu", "desc": "pet_espiritu_desc", "price": 1000, "kind": "spirit",
		"color": Color(0.72, 0.88, 1.0), "accent": Color(0.86, 0.76, 1.0),
		"bonus": "hp", "amount": 25.0},
]

# -------------------------------------------------------------- WEAPONS ----
# Roles (clases) de gato guerrero. Cada arma pertenece a un rol y tiene su propio
# estilo visual ("style") y su ataque especial ("special"):
#   cone       tajo cuerpo a cuerpo en cono (daño, alcance y arco propios)
#   projectile lanza un proyectil mágico/arrojadizo que explota en área ("splash")
#   dash       embestida con hoja: corta a todos los enemigos del recorrido
#   nova       estallido mágico en círculo delante del gato ("nova_radius", "nova_offset")
const WEAPON_ROLES := {
	"swordsman": {"name": "role_swordsman", "desc": "role_swordsman_desc", "color": Color(0.55, 0.82, 1.0)},
	"ninja": {"name": "role_ninja", "desc": "role_ninja_desc", "color": Color(0.68, 0.55, 1.0)},
	"mage": {"name": "role_mage", "desc": "role_mage_desc", "color": Color(0.86, 0.56, 1.0)},
	"berserker": {"name": "role_berserker", "desc": "role_berserker_desc", "color": Color(1.0, 0.5, 0.35)},
	"knight": {"name": "role_knight", "desc": "role_knight_desc", "color": Color(1.0, 0.84, 0.46)},
	"beast": {"name": "role_beast", "desc": "role_beast_desc", "color": Color(1.0, 0.72, 0.42)},
}
const WEAPONS := [
	# ---- Espadachín ----
	{"id": "katana_basic", "name": "weapon_katana_basic", "desc": "weapon_katana_basic_desc", "price": 0, "role": "swordsman",
		"damage": 14, "cooldown": 0.45, "range": 2.4, "arc": 0.15, "lifesteal": 0.0, "style": "katana", "special": "cone",
		"blade": Color(0.86, 0.9, 0.96), "glow": 0.0},
	{"id": "espada_corta", "name": "weapon_espada_corta", "desc": "weapon_espada_corta_desc", "price": 200, "role": "swordsman",
		"damage": 18, "cooldown": 0.34, "range": 2.1, "arc": 0.25, "lifesteal": 0.0, "style": "short", "special": "cone",
		"blade": Color(0.95, 0.8, 0.45), "glow": 0.1},
	{"id": "katana_elite", "name": "weapon_katana_elite", "desc": "weapon_katana_elite_desc", "price": 350, "role": "swordsman",
		"damage": 25, "cooldown": 0.45, "range": 2.6, "arc": 0.1, "lifesteal": 0.0, "style": "katana", "special": "cone",
		"blade": Color(0.35, 0.85, 1.0), "glow": 0.8},
	# ---- Ninja ----
	{"id": "tanto_ninja", "name": "weapon_tanto_ninja", "desc": "weapon_tanto_ninja_desc", "price": 300, "role": "ninja",
		"damage": 13, "cooldown": 0.22, "range": 2.0, "arc": 0.45, "lifesteal": 0.05, "style": "tanto", "special": "cone",
		"blade": Color(0.78, 0.86, 1.0), "glow": 0.25},
	{"id": "shuriken_fulgor", "name": "weapon_shuriken_fulgor", "desc": "weapon_shuriken_fulgor_desc", "price": 450, "role": "ninja",
		"damage": 15, "cooldown": 0.4, "range": 14.0, "arc": 0.1, "lifesteal": 0.0, "style": "shuriken", "special": "projectile",
		"speed": 26.0, "splash": 1.3, "blade": Color(0.72, 0.95, 1.0), "glow": 0.6},
	{"id": "hoja_sombra", "name": "weapon_hoja_sombra", "desc": "weapon_hoja_sombra_desc", "price": 680, "role": "ninja",
		"damage": 23, "cooldown": 0.32, "range": 2.3, "arc": 0.5, "lifesteal": 0.08, "style": "tanto", "special": "dash",
		"dash_dist": 4.2, "blade": Color(0.66, 0.4, 1.0), "glow": 0.8},
	# ---- Mago ----
	{"id": "baston_arcano", "name": "weapon_baston_arcano", "desc": "weapon_baston_arcano_desc", "price": 380, "role": "mage",
		"damage": 22, "cooldown": 0.6, "range": 15.0, "arc": 0.1, "lifesteal": 0.0, "style": "staff", "special": "projectile",
		"speed": 21.0, "splash": 2.0, "blade": Color(0.76, 0.52, 1.0), "glow": 0.9},
	{"id": "varita_estelar", "name": "weapon_varita_estelar", "desc": "weapon_varita_estelar_desc", "price": 560, "role": "mage",
		"damage": 15, "cooldown": 0.27, "range": 13.0, "arc": 0.1, "lifesteal": 0.0, "style": "wand", "special": "projectile",
		"speed": 27.0, "splash": 1.1, "blade": Color(0.52, 0.92, 1.0), "glow": 0.8},
	{"id": "orbe_lunar", "name": "weapon_orbe_lunar", "desc": "weapon_orbe_lunar_desc", "price": 800, "role": "mage",
		"damage": 34, "cooldown": 0.95, "range": 10.5, "arc": 0.1, "lifesteal": 0.0, "style": "orb", "special": "nova",
		"nova_radius": 4.2, "nova_offset": 4.0, "blade": Color(1.0, 0.86, 0.5), "glow": 1.0},
	# ---- Bárbaro ----
	{"id": "hacha_berserker", "name": "weapon_hacha_berserker", "desc": "weapon_hacha_berserker_desc", "price": 460, "role": "berserker",
		"damage": 33, "cooldown": 0.72, "range": 2.5, "arc": 0.25, "lifesteal": 0.2, "style": "axe", "special": "cone",
		"blade": Color(1.0, 0.5, 0.32), "glow": 0.35},
	{"id": "mandoble", "name": "weapon_mandoble", "desc": "weapon_mandoble_desc", "price": 620, "role": "berserker",
		"damage": 29, "cooldown": 0.6, "range": 3.0, "arc": 0.05, "lifesteal": 0.0, "style": "greatsword", "special": "cone",
		"blade": Color(0.9, 0.94, 1.0), "glow": 0.3},
	# ---- Caballero ----
	{"id": "lanza_real", "name": "weapon_lanza_real", "desc": "weapon_lanza_real_desc", "price": 540, "role": "knight",
		"damage": 23, "cooldown": 0.5, "range": 3.6, "arc": 0.3, "lifesteal": 0.0, "style": "spear", "special": "cone",
		"blade": Color(1.0, 0.84, 0.46), "glow": 0.4},
	# ---- Felino (garras) ----
	{"id": "garra_doble", "name": "weapon_garra_doble", "desc": "weapon_garra_doble_desc", "price": 500, "role": "beast",
		"damage": 16, "cooldown": 0.3, "range": 2.0, "arc": 0.3, "lifesteal": 0.15, "style": "claws", "special": "cone",
		"blade": Color(1.0, 0.45, 0.35), "glow": 0.5},
]

# ------------------------------------------------- COMPAÑEROS (CO-OP LOCAL) ----
# Gatos aliados controlados por la IA que acompañan al jugador (multijugador offline).
const COMPANIONS := [
	{"id": "luna", "name": "comp_luna", "desc": "comp_luna_desc", "damage": 8, "cooldown": 0.72, "weapon": "katana_basic",
		"fur": Color(0.8, 0.82, 0.96), "belly": Color(0.94, 0.94, 1.0), "accent": Color(0.4, 0.44, 0.82), "eye": Color(1.0, 0.85, 0.3), "glow": 0.25},
	{"id": "trueno", "name": "comp_trueno", "desc": "comp_trueno_desc", "damage": 11, "cooldown": 0.95, "weapon": "espada_corta",
		"fur": Color(0.3, 0.34, 0.48), "belly": Color(0.84, 0.86, 0.94), "accent": Color(1.0, 0.78, 0.3), "eye": Color(0.4, 0.9, 1.0), "glow": 0.35},
	{"id": "canela", "name": "comp_canela", "desc": "comp_canela_desc", "damage": 7, "cooldown": 0.82, "weapon": "garra_doble",
		"fur": Color(0.86, 0.56, 0.34), "belly": Color(1.0, 0.9, 0.78), "accent": Color(0.5, 0.3, 0.2), "eye": Color(0.5, 0.95, 0.5), "glow": 0.0},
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

# Oleadas del piso 1 (4 oleadas; la última incluye al jefe).
const WAVES := [
	{"boss": false, "bonus": 10, "spawns": [{"type": "slime", "count": 4}]},
	{"boss": false, "bonus": 15, "spawns": [{"type": "slime", "count": 3}, {"type": "bat", "count": 3}]},
	{"boss": false, "bonus": 20, "spawns": [{"type": "golem", "count": 2}, {"type": "slime", "count": 2}, {"type": "bat", "count": 3}]},
	{"boss": true, "bonus": 40, "spawns": [{"type": "boss", "count": 1}, {"type": "bat", "count": 2}]},
]
# Oleadas de los pisos 2 y 3 (se indexan por piso - 1).
const WAVES_FLOOR_2 := [
	{"boss": false, "bonus": 16, "spawns": [{"type": "bat", "count": 4}, {"type": "slime", "count": 2}]},
	{"boss": false, "bonus": 22, "spawns": [{"type": "golem", "count": 2}, {"type": "bat", "count": 3}]},
	{"boss": false, "bonus": 28, "spawns": [{"type": "slime", "count": 4}, {"type": "golem", "count": 2}]},
	{"boss": true, "bonus": 55, "spawns": [{"type": "boss", "count": 1}, {"type": "golem", "count": 1}, {"type": "bat", "count": 2}]},
]
const WAVES_FLOOR_3 := [
	{"boss": false, "bonus": 22, "spawns": [{"type": "bat", "count": 4}, {"type": "golem", "count": 1}]},
	{"boss": false, "bonus": 28, "spawns": [{"type": "slime", "count": 4}, {"type": "bat", "count": 3}]},
	{"boss": false, "bonus": 34, "spawns": [{"type": "golem", "count": 3}, {"type": "slime", "count": 2}]},
	{"boss": false, "bonus": 40, "spawns": [{"type": "bat", "count": 4}, {"type": "golem", "count": 2}]},
	{"boss": true, "bonus": 70, "spawns": [{"type": "boss", "count": 1}, {"type": "golem", "count": 2}, {"type": "bat", "count": 2}]},
]

# Pisos de la mazmorra: paleta visual y multiplicadores de enemigos/recompensas.
const FLOORS := [
	{
		"name": "floor_1_name", "desc": "floor_1_desc",
		"hp_mult": 1.0, "dmg_mult": 1.0, "money_mult": 1.0,
		"sky": Color(0.05, 0.06, 0.19), "horizon": Color(0.16, 0.22, 0.48), "fog": Color(0.14, 0.18, 0.42),
		"ground": Color(0.14, 0.15, 0.28), "outer": Color(0.2, 0.22, 0.38), "inner": Color(0.24, 0.26, 0.44), "core": Color(0.27, 0.29, 0.48),
		"accent": Color(0.42, 0.86, 1.0), "accent2": Color(0.66, 0.46, 1.0),
		"pillar": Color(0.17, 0.18, 0.34), "pillar_dark": Color(0.11, 0.12, 0.24),
		"sun": Color(0.62, 0.72, 1.0), "ambient": Color(0.42, 0.48, 0.9),
	},
	{
		"name": "floor_2_name", "desc": "floor_2_desc",
		"hp_mult": 1.5, "dmg_mult": 1.25, "money_mult": 1.6,
		"sky": Color(0.02, 0.1, 0.14), "horizon": Color(0.1, 0.4, 0.42), "fog": Color(0.08, 0.3, 0.32),
		"ground": Color(0.1, 0.2, 0.22), "outer": Color(0.14, 0.28, 0.3), "inner": Color(0.18, 0.34, 0.34), "core": Color(0.22, 0.4, 0.38),
		"accent": Color(0.4, 1.0, 0.82), "accent2": Color(0.3, 0.72, 1.0),
		"pillar": Color(0.12, 0.26, 0.28), "pillar_dark": Color(0.08, 0.16, 0.18),
		"sun": Color(0.6, 1.0, 0.9), "ambient": Color(0.42, 0.82, 0.8),
	},
	{
		"name": "floor_3_name", "desc": "floor_3_desc",
		"hp_mult": 2.1, "dmg_mult": 1.5, "money_mult": 2.4,
		"sky": Color(0.16, 0.04, 0.05), "horizon": Color(0.55, 0.18, 0.1), "fog": Color(0.4, 0.12, 0.08),
		"ground": Color(0.22, 0.12, 0.12), "outer": Color(0.32, 0.16, 0.14), "inner": Color(0.4, 0.2, 0.16), "core": Color(0.48, 0.26, 0.18),
		"accent": Color(1.0, 0.62, 0.26), "accent2": Color(1.0, 0.32, 0.36),
		"pillar": Color(0.28, 0.14, 0.14), "pillar_dark": Color(0.16, 0.08, 0.08),
		"sun": Color(1.0, 0.72, 0.5), "ambient": Color(0.9, 0.5, 0.42),
	},
]
const VICTORY_BONUS := 75
const WAVE_CLEAR_DELAY := 2.6

# ----------------------------------------------------------------- CASAS ----
const HOUSE_STYLES := [
	{"name": "hstyle_warm", "wall": Color(0.93, 0.85, 0.72), "trim": Color(0.45, 0.3, 0.2), "floor": Color(0.62, 0.44, 0.28), "rug": Color(0.78, 0.34, 0.32)},
	{"name": "hstyle_moon", "wall": Color(0.78, 0.74, 0.94), "trim": Color(0.3, 0.24, 0.5), "floor": Color(0.42, 0.36, 0.56), "rug": Color(0.4, 0.56, 0.86)},
	{"name": "hstyle_garden", "wall": Color(0.8, 0.9, 0.76), "trim": Color(0.26, 0.46, 0.32), "floor": Color(0.66, 0.5, 0.32), "rug": Color(0.88, 0.62, 0.36)},
	{"name": "hstyle_sakura", "wall": Color(0.96, 0.8, 0.84), "trim": Color(0.6, 0.3, 0.42), "floor": Color(0.58, 0.42, 0.36), "rug": Color(0.92, 0.5, 0.66)},
]
const HOUSES := [
	{"id": "forest", "name": "house_forest_name", "desc": "house_forest_desc", "price": 1200, "style": 0},
	{"id": "moon", "name": "house_moon_name", "desc": "house_moon_desc", "price": 1800, "style": 1},
	{"id": "garden", "name": "house_garden_name", "desc": "house_garden_desc", "price": 2600, "style": 2},
	{"id": "sakura", "name": "house_sakura_name", "desc": "house_sakura_desc", "price": 3600, "style": 3},
]
const HOUSE_SLOTS := 6
const FURNITURE := [
	{"id": "sofa", "name": "furn_sofa", "desc": "furn_sofa_desc", "price": 180},
	{"id": "table", "name": "furn_table", "desc": "furn_table_desc", "price": 160},
	{"id": "bookshelf", "name": "furn_bookshelf", "desc": "furn_bookshelf_desc", "price": 140},
	{"id": "plant", "name": "furn_plant", "desc": "furn_plant_desc", "price": 70},
	{"id": "lamp", "name": "furn_lamp", "desc": "furn_lamp_desc", "price": 90},
	{"id": "cat_tree", "name": "furn_cat_tree", "desc": "furn_cat_tree_desc", "price": 220},
	{"id": "fireplace", "name": "furn_fireplace", "desc": "furn_fireplace_desc", "price": 260},
	{"id": "aquarium", "name": "furn_aquarium", "desc": "furn_aquarium_desc", "price": 320},
	{"id": "painting", "name": "furn_painting", "desc": "furn_painting_desc", "price": 200},
]
const FOODS := [
	{"id": "soup", "name": "food_soup", "desc": "food_soup_desc", "price": 30, "buff": "speed", "amount": 0.2, "duration": 300.0},
	{"id": "stew", "name": "food_stew", "desc": "food_stew_desc", "price": 40, "buff": "damage", "amount": 0.25, "duration": 300.0},
	{"id": "cake", "name": "food_cake", "desc": "food_cake_desc", "price": 55, "buff": "xp", "amount": 0.3, "duration": 300.0},
]
const GUESTS := ["guide", "merchant", "guardian"]

# ---------------------------------------------------------------- CHESTS ----
# pos: Vector3(x, y, z) — recompensa en monedas
const CHESTS := [
	{"pos": Vector3(30.0, 0.0, 16.0), "reward": 25, "zone": "forest"},
	{"pos": Vector3(-23.5, 0.0, -13.5), "reward": 30, "zone": "lake"},
	{"pos": Vector3(36.0, 0.0, -34.0), "reward": 40, "zone": "ruins"},
	{"pos": Vector3(-30.0, 0.0, 26.0), "reward": 25, "zone": "forest"},
	{"pos": Vector3(3.6, 0.0, 12.8), "reward": 15, "zone": "plaza"},
	{"pos": Vector3(29.6, 0.0, 30.4), "reward": 35, "zone": "market"},
	{"pos": Vector3(-26.2, 0.0, 22.0), "reward": 40, "zone": "park"},
	{"pos": Vector3(43.0, 0.0, 21.5), "reward": 45, "zone": "beach"},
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


static func weapon_role(id: String) -> Dictionary:
	var w := weapon(id)
	var key := str(w.get("role", "swordsman"))
	return WEAPON_ROLES.get(key, WEAPON_ROLES["swordsman"])


static func pet(id: String) -> Dictionary:
	for p in PETS:
		if p["id"] == id:
			return p
	return {}


static func house(id: String) -> Dictionary:
	for h in HOUSES:
		if h["id"] == id:
			return h
	return HOUSES[0]


static func house_style(style_index: int) -> Dictionary:
	return HOUSE_STYLES[clampi(style_index, 0, HOUSE_STYLES.size() - 1)]


static func furniture(id: String) -> Dictionary:
	for f in FURNITURE:
		if f["id"] == id:
			return f
	return {}


static func food(id: String) -> Dictionary:
	for f in FOODS:
		if f["id"] == id:
			return f
	return {}


static func companion(id: String) -> Dictionary:
	for c in COMPANIONS:
		if c["id"] == id:
			return c
	return {}


static func floor_index_count() -> int:
	return FLOORS.size()


static func floor_data(floor_index: int) -> Dictionary:
	return FLOORS[clampi(floor_index, 0, FLOORS.size() - 1)]


static func waves_for_floor(floor_index: int) -> Array:
	match floor_index:
		1:
			return WAVES_FLOOR_2
		2:
			return WAVES_FLOOR_3
		_:
			return WAVES


static func total_waves() -> int:
	var n := WAVES.size()
	for i in range(1, FLOORS.size()):
		n += waves_for_floor(i).size()
	return n


static func xp_to_next(level: int) -> int:
	return 60 + (level - 1) * 45
