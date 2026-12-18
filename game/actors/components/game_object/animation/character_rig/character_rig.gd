class_name CharacterRig extends Node3D

@export var projectile_origin: Node3D

@export var weapon_handle: Node3D
@export var back_sheathe: Node3D
@export var left_hip_sheathe: Node3D

var _tween: Tween

@onready var equipment_nodes: Dictionary[Globals.EquipmentSlotType, Item] = {}


func attach_equipment(slot: Globals.EquipmentSlotType, data: EquipableData):
  match slot:
    Globals.EquipmentSlotType.WEAPON:
      _attach_weapon(data)
    _:
      printerr("[RIG]: Could not attach this type of equipment")
      return


func _get_weapon_attachment(type: Globals.WeaponType) -> Node3D:
  match type:
    Globals.WeaponType.ONE_HANDED_MELEE:
      return left_hip_sheathe
    Globals.WeaponType.TWO_HANDED_RANGED:
      return back_sheathe
    _: 
      printerr("[RIG]: Missing attachment for this weapon type.")
      return null


func _attach_weapon(data: EquipableData):
  var attachment := _get_weapon_attachment(data.weapon_type)
  if not attachment:
    printerr("[RIG]: Could not equip this weapon type.")
    return
  var equipment_scene = data.scene.instantiate() as Item
  attachment.add_child(equipment_scene)
  equipment_scene.freeze = true
  equipment_scene.transform = data.sheathe_offset
  equipment_nodes.set(Globals.EquipmentSlotType.WEAPON, equipment_scene)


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


func _move_weapon(weapon: Node3D, target: Node3D, offset: Transform3D):
  if weapon.get_parent() == target:
    return
  if _tween:
    _tween.kill()
  weapon.reparent(target)
  var from := weapon.transform
  _tween = weapon.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
  _tween.tween_method(
    func(w: float) -> void: weapon.transform = from.interpolate_with(offset,w), 0.0, 1.0, 0.2
  )


func equip_weapon():
  var weapon := equipment_nodes.get(Globals.EquipmentSlotType.WEAPON) as Item
  var weapon_data := weapon.data as EquipableData
  if not Utils.node_exists(weapon):
    return
  
  _move_weapon(weapon, weapon_handle, weapon_data.equip_offset)


func unequip_weapon():
  var weapon := equipment_nodes.get(Globals.EquipmentSlotType.WEAPON) as Item
  var weapon_data := weapon.data as EquipableData
  if not Utils.node_exists(weapon):
    return
  
  var attachment = _get_weapon_attachment(weapon_data.weapon_type)
  if not attachment:
    printerr("[RIG]: Cannot holster this weapon type.")
    return

  _move_weapon(weapon, attachment, weapon_data.sheathe_offset)