class_name EquipmentManager extends Node

signal equipment_updated

@export var character_rig: CharacterRig = null
@onready var equipment_data: Dictionary[Globals.EquipmentSlotType, EquipableData] = {}
@onready var equipment_nodes: Dictionary[Globals.EquipmentSlotType, Node] = {}

func _slot_requirements(_equipment: EquipableData, slot: Globals.EquipmentSlotType) -> bool:
	if character_rig and not character_rig.equipment_slots.has(slot):
		return false
	return true


func get_allowed_slots() -> Array[Globals.EquipmentSlotType]:
	if not character_rig: return []
	return character_rig.equipment_slots.keys()


func equip(equipable: EquipableData, slot: Globals.EquipmentSlotType, item: Item = null):
	if not _slot_requirements(equipable, slot):
		return
	
	_unequip_slot(slot)

	if not equipable:
		return

	equipment_data.set(slot, equipable)
	
	# TODO: Update animation on different equip
	if character_rig:
		var attachment := character_rig.equipment_slots.get(slot) as BoneAttachment3D
		if not item:
			var equipment_scene = equipable.scene.instantiate() as Item
			attachment.add_child(equipment_scene)
			equipment_scene.freeze = true
			equipment_nodes.set(slot, equipment_scene)
		else:
			item.reparent(attachment, false)
			item.global_transform = attachment.global_transform
			item.freeze = true
			equipment_nodes.set(slot, item)
	
	equipment_updated.emit()


func _unequip_slot(slot: Globals.EquipmentSlotType, dropped := false):
	if not equipment_data.has(slot): return
	# TODO: Remove node from animation
	
	var scene := equipment_nodes.get(slot) as Item
	if dropped and scene: 
		# Reparent to 
		scene.reparent(owner.owner)
		scene.freeze = false
		equipment_nodes.erase(slot)
	elif scene:
		scene.queue_free()
	
	equipment_data.erase(slot)
	equipment_updated.emit()


func get_equipment_abilities() -> Array[Action]:
	var abilities: Array[Action] = []
	for slot in equipment_data.keys():
		abilities.append_array(equipment_data[slot].abilities)
	return abilities


func get_attack_ability() -> Action:
	var ability: Action = null
	if equipment_data.has(Globals.EquipmentSlotType.WEAPON):
		print("Equipment: ", equipment_data.get(Globals.EquipmentSlotType.WEAPON).name, ", Action: ", equipment_data.get(Globals.EquipmentSlotType.WEAPON).attack_ability.name)
		ability = equipment_data.get(Globals.EquipmentSlotType.WEAPON).attack_ability
	else:
		ability = owner.attack_ability
	return ability
