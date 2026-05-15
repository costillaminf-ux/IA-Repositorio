class_name Globals
extends Node

enum Element { PHYSICAL, FIRE, ICE, LIGHTNING, HOLY, DARK, POISON, ARCANE }
enum DamageType { PHYSICAL, MAGICAL, PURE }
enum WeaponType { SWORD, AXE, SPEAR, DAGGER, STAFF, BOW, SHIELD, TOME, FLAIL, SCEPTER }
enum ArmorType { CLOTH, LEATHER, MAIL, PLATE }
enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, MYTHIC }
enum EntityState { IDLE, MOVING, ATTACKING, CASTING, BLOCKING, DODGING, STUNNED, DEAD }
enum Profession { MINING, WOODCUTTING, FARMING, ALCHEMY, BLACKSMITHING, TAILORING, ENCHANTING, COOKING }
enum Weather { CLEAR, CLOUDY, RAIN, STORM, SNOW, FOG }
enum Faction { NONE, LIGHTBRINGERS, SHADOWBORN, ARCANE_ORDER, WILDHUNTERS, IRONCLAD }
enum RegionType { FOREST, DESERT, MOUNTAIN, SWAMP, TUNDRA, VOLCANIC, OCEAN, PLAINS, DUNGEON, TOWN }

const MAX_LEVEL = 999
const MAX_ATTRIBUTE_POINTS = 99999
const EXP_CURVE_BASE = 1.5
const LEVEL_STAT_BONUS = 5
const ATTRIBUTE_SCALE = 0.02
const GRAVITY_SCALE = Vector3(0, -9.8, 0)
const TILE_SIZE = 1.0
const ORTHO_SIZE = 10.0
const CHUNK_SIZE = 64
const VIEW_DISTANCE = 6
const MAX_PLAYERS = 64
const TICK_RATE = 20
const DODGE_COOLDOWN = 0.8
const DODGE_DURATION = 0.25
const DODGE_SPEED_MULTIPLIER = 3.0
const BLOCK_DAMAGE_REDUCTION = 0.6
const CRIT_MULTIPLIER_BASE = 1.5
const WEAPON_TIER_MULTIPLIERS = [1.0, 1.25, 1.5, 1.8, 2.2, 2.7, 3.5, 5.0]

static func exp_for_level(level: int) -> int:
	return int(pow(level, EXP_CURVE_BASE) * 100)

static func attribute_bonus(value: int) -> float:
	return value * ATTRIBUTE_SCALE

static func damage_after_defense(raw_damage: float, defense: float) -> float:
	var reduction = defense / (defense + 500.0)
	return raw_damage * (1.0 - reduction)