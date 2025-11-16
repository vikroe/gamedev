class_name EquipmentManager extends Node

signal updated_equipment

enum EquipmentSlot {
	HELMET,
	WEAPON,
	ARMOR,
	BOOTS,
}

@export var character_rig: CharacterRig = null
@onready var equipment_data: Dictionary[EquipmentSlot, Equipable] = {}
@onready var equipment_nodes: Dictionary[EquipmentSlot, Node] = {}

func _slot_requirements(_equipment: Equipable, slot: EquipmentSlot) -> bool:
	if character_rig and not character_rig.equipment_slots.has(slot):
		return false
	return true


func _equip(equipable: Equipable, slot: EquipmentSlot):
	if not _slot_requirements(equipable, slot):
		return
	
	_unequip_slot(slot)
	equipment_data.set(slot, equipable)
	updated_equipment.emit()


func _unequip_slot(slot: EquipmentSlot):
	if not equipment_data.has(slot): return
	# var equipment = equipment_data[slot]
	# TODO: Remove node from animation
	equipment_data.erase(slot)
	updated_equipment.emit()


func get_equipment_abilities() -> Array[Action]:
	var abilities: Array[Action] = []
	for slot in equipment_data.keys():
		abilities.append_array(equipment_data[slot].abilities)
	return abilities


func get_attack_ability() -> Action:
	var ability: Action = null
	if equipment_data.has(EquipmentSlot.WEAPON):
		ability = equipment_data[EquipmentSlot.WEAPON].attack_ability
	else:
		ability = owner.attack_ability
	return ability
