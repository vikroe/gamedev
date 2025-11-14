class_name EquipmentManager extends Node

enum EquipmentSlot {
	HELMET,
	WEAPON,
	ARMOR,
	BOOTS,
}

var equipment_data: Dictionary[EquipmentSlot, Equipable] = {}
var equipment_nodes: Dictionary[EquipmentSlot, Node] = {}

func _ready():
	pass


func _equip(equipable: Equipable, slot: EquipmentSlot):
	_unequip_slot(slot)
	equipment_data.set(slot, equipable)


func _unequip_slot(slot: EquipmentSlot):
	if not equipment_data.has(slot): return
	# var equipment = equipment_data[slot]
	# TODO: Remove node from animation
	equipment_data.erase(slot)


func get_equipment_abilities() -> Array[Action]:
	var abilities: Array[Action] = []
	for slot in equipment_data.keys():
		match slot:
			EquipmentSlot.WEAPON:
				abilities.append_array(equipment_data[slot].abilities)
			_:
				continue
	return abilities


func get_attack_ability() -> Action:
	var ability: Action = null
	if equipment_data.has(EquipmentSlot.WEAPON):
		ability = equipment_data[EquipmentSlot.WEAPON].attack_ability
	else:
		ability = owner.attack_ability
	return ability
