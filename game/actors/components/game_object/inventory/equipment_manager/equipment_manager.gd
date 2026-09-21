class_name EquipmentManager extends Node

signal equipment_updated

const ABILITIES: Registry = preload("res://game/combat/abilities/ability_registry.tres")
const EQUIPABLES: Registry = preload("res://game/inventory/items/item_registry.tres")

var _context: GameObjectContext
@onready var equipment_data: Dictionary[Globals.EquipmentSlotType, EquipableData] = {}
@onready var equipment_nodes: Dictionary[Globals.EquipmentSlotType, Node] = {}


func setup(context: GameObjectContext, _data: GameObjectData):
  _context = context


func check_in(world: World):
  if world and _context and is_instance_valid(_context):
    _context.world = world


func _slot_requirements(_equipment: EquipableData, slot: Globals.EquipmentSlotType) -> bool:
  if _context.rig and not _context.rig.equipment_slots.has(slot):
    return false
  return true


func equip(
  equipable: EquipableData, slot: Globals.EquipmentSlotType, item: Item = null, emit: bool = false
):
  if not _slot_requirements(equipable, slot):
    return

  # TODO: Update animation on different equip
  _unequip_slot(slot, false, emit)

  if not equipable:
    return

  # TODO: Update animation on different equip
  equipment_data.set(slot, equipable)

  # TODO: Update animation on different equip
  if _context.rig:
    var attachment := _context.rig.equipment_slots.get(slot) as Node3D
    if attachment.has_node("Offset"):
      attachment = attachment.get_node("Offset")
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
  if emit:
    equipment_updated.emit()


func _unequip_slot(slot: Globals.EquipmentSlotType, dropped: bool = false, emit: bool = true):
  if not equipment_data.has(slot):
    return
  # TODO: Remove node from animation

  var scene := equipment_nodes.get(slot) as Item
  if dropped:
    if scene:
      scene.reparent(_context.world)
      scene.freeze = false
  else:
    _context.inventory.insert_item(equipment_data.get(slot) as EquipableData)
    if scene:
      scene.queue_free()

  equipment_nodes.erase(slot)
  equipment_data.erase(slot)
  if emit:
    equipment_updated.emit()


func has_equipped_item(item_name: StringName) -> bool:
  var target_uid := EQUIPABLES.get_uid(item_name)
  if target_uid == &"":
    return false
  for equipable in equipment_data.values():
    if ResourceUID.path_to_uid(equipable.resource_path) == target_uid:
      return true
  return false


func get_equipment_abilities() -> Array[AbilityEntry]:
  var abilities: Array[AbilityEntry] = []
  for slot in equipment_data.keys():
    for ability in equipment_data[slot].ability_string_ids:
      var entry := AbilityEntry.new()
      entry.id = ABILITIES.get_uid(ability)
      entry.action = ABILITIES.load_entry(entry.id)
      entry.source_slot = slot
      entry.source_type = Globals.AbilitySourceType.EQUIPABLE
      entry.source = equipment_data[slot]

      abilities.push_back(entry)
  return abilities


func get_attack_ability() -> AbilityEntry:
  var ability: AbilityEntry = AbilityEntry.new()
  var slot = Globals.EquipmentSlotType.WEAPON
  if equipment_data.has(slot):
    var attack := equipment_data[slot].attack_ability_string_id

    ability.id = ABILITIES.get_uid(attack)
    ability.action = ABILITIES.load_entry(attack)
    ability.source_slot = slot
    ability.source_type = Globals.AbilitySourceType.EQUIPABLE
    ability.source = equipment_data[slot]
  else:
    ability.id = ABILITIES.get_uid(_context.attack_string_id)
    ability.action = ABILITIES.load_entry(_context.attack_string_id)
    ability.source_slot = slot
    ability.source_type = Globals.AbilitySourceType.CHARACTER
    ability.source = _context.host
  return ability


func _clear_equipments():
  var occupied_slots = equipment_data.keys()
  for slot in occupied_slots:
    _unequip_slot(slot, false, false)


#region save_utils
func _build_equipment_manager_save_data() -> Array[Dictionary]:
  var result = []
  var slots = equipment_data.keys()
  for slot in slots:
    var equipment: EquipableData = equipment_data.get(slot)
    if equipment:
      var string_id = EQUIPABLES.get_string_id(ResourceUID.path_to_uid(equipment.resource_path))
      result.push_back({"slot": slot, "id": string_id})
  return result


func get_save_data():
  return {
    "equipment_data": _build_equipment_manager_save_data(),
  }


func load_save_data(data: Dictionary) -> void:
  var save_data: Array = data.get("equipment_data", [])
  _clear_equipments()
  for equipment in save_data:
    var equipable_resource := EQUIPABLES.load_entry(equipment["id"])
    if not equipable_resource:
      printerr("[EQUIPMENT_MANAGER]: Could not load equipment resource")
      continue
    equip(equipable_resource, equipment["slot"])
  equipment_updated.emit()
#endregion
