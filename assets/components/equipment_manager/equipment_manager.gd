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


func get_equipment_abilities() -> Array[Globals.AbilityEntry]:
	var abilities: Array[Globals.AbilityEntry] = []
	for slot in equipment_data.keys():
		for ability in equipment_data[slot].abilities:
			var entry := Globals.AbilityEntry.new()
			entry.id = ability.uuid + equipment_data[slot].uuid
			entry.action = ability
			entry.source_slot = slot
			entry.source_item = equipment_data[slot]

			abilities.push_back(entry)
	return abilities


func get_attack_ability() -> Globals.AbilityEntry:
	var ability: Globals.AbilityEntry = Globals.AbilityEntry.new()
	var _slot = Globals.EquipmentSlotType.WEAPON
	if equipment_data.has(_slot):
		var attack := equipment_data[_slot].attack_ability

		ability.uuid = attack.uuid + ' ' + equipment_data[_slot].uuid
		ability.action = attack
		ability.source_slot = _slot
		ability.source_item = equipment_data[_slot]
	else:
		ability.uuid = owner.attack_ability.uuid + ' unarmed'
		ability.action = owner.attack_ability
		ability.source_slot = _slot
		ability.source_item = equipment_data[_slot]
	return ability
