extends Node

enum Faction {
  Players,
  Guards,
}

enum EquipmentSlotType {
  HELMET,
  WEAPON,
  GLOVES,
  ARMOR,
  BOOTS,
}

enum AbilityTargetType {  ## Selects the target type
  SINGLE,         ## can target any position or single entity
  ENTITY,         ## targets single entity
  AREA,          ## targets a position and causes effects in an area
}

enum AbilitySourceType {
  EQUIPABLE,
  CHARACTER,
}

enum AbilityRole {
  WEAPON_ATTACK,
}