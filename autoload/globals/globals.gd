extends Node

enum Faction {
  PLAYERS,
  GUARDS,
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
  SELF, ## can only target the caster entity
  SINGLE,  ## can target any position or single entity
  ENTITY,  ## targets single entity
  AREA,  ## targets a position and causes effects in an area
}

enum AbilitySourceType {
  EQUIPABLE,
  CHARACTER,
  CONSUMABLE
}

enum AbilityRole {
  WEAPON_ATTACK,
  CONSUMABLE,
}

enum ModifierTargetType {
  ALL,        ## Affect all effects attached to ability
  TAG,        ## Affects all effects that share the specified tag / tags
  ID          ## Affects a specific effect based on type
}

enum ModifiedStat {
  DIE,        ## Affects the amount of die sides
  ROLL,       ## Adds/Subtracts the number of rolls
  ADDEND,     ## Adds/Subtracts flat value to the roll
  MULTIPLIER, ## Multiplies the final value
}