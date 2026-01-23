extends Control

signal slot_updated(data: EquipableData, slot: Globals.EquipmentSlotType)

var equipment_manager: EquipmentManager = null: set = _setup
var _current_slots: Array[EquipmentSlot] = []

@onready var _slot_container = $MarginContainer/EquipmentContainer


func _ready():
  var slots := _slot_container.get_children()
  for slot in slots:
    _current_slots.push_back(slot)
    slot.drop_received.connect(_on_slot_drop_received.bindv([slot.slot_type]))


func _setup(new_equipment_manager: EquipmentManager):
  if equipment_manager:
    if slot_updated.is_connected(equipment_manager.equip):
      slot_updated.disconnect(equipment_manager.equip)
    equipment_manager.equipment_updated.disconnect(update_slots)

  equipment_manager = new_equipment_manager
  slot_updated.connect(equipment_manager.equip)
  equipment_manager.equipment_updated.connect(update_slots)
  
  update_slots()


func update_slots():
  for slot in _current_slots:
    slot.equipable_data = equipment_manager.equipment_data.get(slot.slot_type)


func _on_slot_drop_received(data: EquipableData, slot: Globals.EquipmentSlotType):
  slot_updated.emit(data, slot, null)
