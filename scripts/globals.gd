extends Node

enum EquipmentSlotType {
	HELMET,
	WEAPON,
	GLOVES,
	ARMOR,
	BOOTS,
}


enum AbilityTargetType {	## Selects the target type
	SINGLE, 		        ## can target any position or single entity
	ENTITY, 		        ## targets single entity
	AREA,			        ## targets a position and causes effects in an area
}


class AbilityEntry extends RefCounted:
	var id: String
	var action: Action
	var source_item: EquipableData # or EquipableInstance later
	var source_slot: int # EquipmentSlotType, optional