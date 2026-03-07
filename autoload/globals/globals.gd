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
}

enum AbilityRole {
  WEAPON_ATTACK,
  CONSUMABLE,
}
