extends Node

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

enum ModifierTargetType { ALL, TAG, ID }  ## Affect all effects attached to ability  ## Affects all effects that share the specified tag / tags  ## Affects a specific effect based on type

enum ModifiedStat {
  DIE,  ## Affects the amount of die sides
  ROLL,  ## Adds/Subtracts the number of rolls
  ADDEND,  ## Adds/Subtracts flat value to the roll
  MULTIPLIER,  ## Multiplies the final value
}

enum DialogContextType { INVENTORY }

enum QuestState {
  ACTIVE,
  FINISHED,
  FAILED
}

const ENEMY_OUTLINE := Color(0.9607843, 0.4627451, 0.4627451, 0.9)
const ALLY_OUTLINE := Color(0.4627451, 0.4627451, 0.9607843, 0.9)
const NEUTRAL_OUTLINE := Color(0.3, 0.9607843, 0.9607843, 0.9)
const ITEM_OUTLINE := Color(0.95, 0.95, 0.95, 0.95)