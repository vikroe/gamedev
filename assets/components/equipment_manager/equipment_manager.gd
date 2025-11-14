class_name EquipmentManager extends Node

enum EquipmentSlot {
	HELMET,
	WEAPON,
	ARMOR,
	BOOTS,
}

var equipment_slots: Dictionary[EquipmentSlot, Equipable] = {}

func _ready():
	pass


func _equip(equipable: Equipable, slot: EquipmentSlot):
	_unequip_slot(slot)
	equipment_slots[slot] = equipable


func _unequip_slot(slot: EquipmentSlot):
	if not equipment_slots.has(slot): return
	# var equipment = equipment_slots[slot]
	# Remove node from 
	equipment_slots.erase(slot)
