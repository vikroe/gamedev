class_name EquipmentManager extends Node

signal equipment_updated

var _context: GameObjectContext
@onready var equipment_data: Dictionary[Globals.EquipmentSlotType, EquipableData] = {}
@onready var equipment_nodes: Dictionary[Globals.EquipmentSlotType, Node] = {}


func setup(context: GameObjectContext):
  _context = context


func check_in(world: World):
  if world and _context and is_instance_valid(_context):
    _context.world = world



func _slot_requirements(_equipment: EquipableData, slot: Globals.EquipmentSlotType) -> bool:
  if _context.character_rig and not _context.character_rig.equipment_slots.has(slot):
    return false
  return true


func get_allowed_slots() -> Array[Globals.EquipmentSlotType]:
  if not _context.character_rig:
    return []
  return _context.character_rig.equipment_slots.keys()


func equip(equipable: EquipableData, slot: Globals.EquipmentSlotType, item: Item = null):
  if not _slot_requirements(equipable, slot):
    return

  # TODO: Update animation on different equip
  _unequip_slot(slot)

  if not equipable:
    return

  # TODO: Update animation on different equip
  equipment_data.set(slot, equipable)

  # TODO: Update animation on different equip
  if _context.character_rig:
    var attachment := _context.character_rig.equipment_slots.get(slot) as BoneAttachment3D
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
  if not equipment_data.has(slot):
    return
  # TODO: Remove node from animation

  var scene := equipment_nodes.get(slot) as Item
  if dropped and scene:
    scene.reparent(_context.world)
    scene.freeze = false
    equipment_nodes.erase(slot)
  elif scene:
    scene.queue_free()
  equipment_data.erase(slot)
  equipment_updated.emit()


func get_equipment_abilities() -> Array[AbilityEntry]:
  var abilities: Array[AbilityEntry] = []
  for slot in equipment_data.keys():
    for ability in equipment_data[slot].abilities:
      var entry := AbilityEntry.new()
      entry.id = ability.id + equipment_data[slot].id
      entry.action = ability
      entry.source_slot = slot
      entry.source_type = Globals.AbilitySourceType.EQUIPABLE
      entry.source = equipment_data[slot]

      abilities.push_back(entry)
  return abilities


func get_attack_ability() -> AbilityEntry:
  var ability: AbilityEntry = AbilityEntry.new()
  var slot = Globals.EquipmentSlotType.WEAPON
  if equipment_data.has(slot):
    var attack := equipment_data[slot].attack_ability

    ability.id = attack.id + " " + equipment_data[slot].id
    ability.action = attack
    ability.source_slot = slot
    ability.source_type = Globals.AbilitySourceType.EQUIPABLE
    ability.source = equipment_data[slot]
  else:
    ability.id = _context.attack_ability.id + " unarmed"
    ability.action = _context.attack_ability
    ability.source_slot = slot
    ability.source_type = Globals.AbilitySourceType.EQUIPABLE
    ability.source = _context.host
  return ability
