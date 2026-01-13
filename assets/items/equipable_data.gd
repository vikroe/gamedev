@tool
class_name EquipableData extends ItemData

@export var abilities: Array[Action] = []
@export var attack_ability: Action = null

@export var accepted_slots: Array[Globals.EquipmentSlotType] = []
