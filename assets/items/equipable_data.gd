@tool
class_name EquipableData extends ItemData

@export var abilities: Array[Ability] = []
@export var attack_ability: Ability = null

@export var accepted_slots: Array[Globals.EquipmentSlotType] = []
