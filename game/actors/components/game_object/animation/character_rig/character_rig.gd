class_name CharacterRig extends Node3D

@export var equipment_slots = {} as Dictionary[Globals.EquipmentSlotType, BoneAttachment3D]
@export var projectile_origin: Node3D

@onready var equipment_nodes: Dictionary[Globals.EquipmentSlotType, Node] = {}


func attach_equipment(slot: Globals.EquipmentSlotType, data: EquipableData):
  if not equipment_slots.has(slot):
    return

  var attachment := equipment_slots.get(slot) as Node3D
  if attachment.has_node("Offset"):
    attachment = attachment.get_node("Offset")
  var equipment_scene = data.scene.instantiate() as Item
  attachment.add_child(equipment_scene)
  equipment_scene.freeze = true
  equipment_nodes.set(slot, equipment_scene)


func remove_equipment(slot: Globals.EquipmentSlotType, drop_parent: Node3D):
  var scene := equipment_nodes.get(slot) as Item
  if not scene:
    return

  if drop_parent:
    scene.reparent(drop_parent)
    scene.freeze = false
  else:
    scene.queue_free()

  equipment_nodes.erase(slot)
