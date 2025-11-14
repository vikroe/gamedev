class_name Equipable extends Item

@export var abilities: Array[Action] = []
@export var attack_ability: Action = null

# TODO: Fix circular dependency!
@export var accepted_slots: Array[EquipmentManager.EquipmentSlot] = []
