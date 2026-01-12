@tool
class_name EquipableData extends ItemData

@export var abilities: Array[Action] = []
@export var attack_ability: Action = null

# TODO: Fix circular dependency!
@export var accepted_slots: Array[EquipmentManager.EquipmentSlotType] = []
