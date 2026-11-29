class_name Globals extends Object

enum Faction { PLAYERS, GUARDS, TRADER, NUM_FACTIONS }

enum FactionRelationship {
  NEUTRAL,
  ENEMY,
  ALLY,
}

enum ItemType {
  MISC,
  WEAPON,
  CONSUMABLE,
}

enum EquipmentSlotType {
  HELMET,
  WEAPON,
  GLOVES,
  ARMOR,
  BOOTS,
}

enum WeaponType {
  UNARMED,
  ONE_HANDED_MELEE,
  TWO_HANDED_MELEE,
  ONE_HANDED_RANGED,
  TWO_HANDED_RANGED,
}

enum AbilityTargetType {  ## Selects the target type
  SELF,  ## can only target the caster entity
  SINGLE,  ## can target any position or single entity
  ENTITY,  ## targets single entity
  AREA,  ## targets a position and causes effects in an area
}

enum AbilitySourceType { EQUIPABLE, CHARACTER, CONSUMABLE }

enum AbilityRole {
  WEAPON_ATTACK,
  KIT,
}

enum ModifierTargetType { ALL, TAG, ID }

enum ModifiedStat {
  DIE,  ## Affects the amount of die sides
  ROLL,  ## Adds/Subtracts the number of rolls
  ADDEND,  ## Adds/Subtracts flat value to the roll
  MULTIPLIER,  ## Multiplies the final value
}

enum DialogContextType { INVENTORY, JOURNAL }

enum QuestState { ACTIVE, FINISHED, FAILED }

const EQUIPMENT_SLOT_TYPE_NAME := {
  EquipmentSlotType.HELMET: "Head",
  EquipmentSlotType.ARMOR: "Body",
  EquipmentSlotType.GLOVES: "Arms",
  EquipmentSlotType.BOOTS: "Legs",
  EquipmentSlotType.WEAPON: "Weapon",
}

const WEAPON_TYPE_STANCE := {
  WeaponType.UNARMED: "unarmed",
  WeaponType.ONE_HANDED_MELEE: "1h_melee",
  WeaponType.TWO_HANDED_RANGED: "rifle",
}

const ENEMY_OUTLINE := Color(0.9607843, 0.4627451, 0.4627451, 0.9)
const ALLY_OUTLINE := Color(0.4627451, 0.4627451, 0.9607843, 0.9)
const NEUTRAL_OUTLINE := Color(0.3, 0.9607843, 0.9607843, 0.9)
const ITEM_OUTLINE := Color(0.95, 0.95, 0.95, 0.95)
