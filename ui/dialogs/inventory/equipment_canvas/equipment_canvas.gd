extends Control

signal slot_updated(data: EquipableData, slot: Globals.EquipmentSlotType, item: Item, emit: bool)

var equipment_manager: EquipmentManager = null:
  set = _setup
var drag_preview_layer: DragPreviewLayer:
  set(value):
    drag_preview_layer = value
    for slot in _current_slots:
      drag_preview_layer.register(slot)
    tree_exiting.connect(drag_preview_layer._hide_preview)
var _current_slots: Array[EquipmentSlot] = []

@onready var _slot_container = $MarginContainer/EquipmentContainer


func _ready():
  var slots := _slot_container.get_children()
  for slot in slots:
    _current_slots.push_back(slot)
    slot.drop_received.connect(_on_slot_drop_received.bindv([slot.slot_type]))


func _setup(new_equipment_manager: EquipmentManager):
  if equipment_manager:
    Signals.safe_disconnect(slot_updated, equipment_manager.equip)
    Signals.safe_disconnect(equipment_manager.equipment_updated, update_slots)
  equipment_manager = new_equipment_manager
  if not equipment_manager:
    update_slots()
    return
  Signals.safe_connect(slot_updated, equipment_manager.equip)
  Signals.safe_connect(equipment_manager.equipment_updated, update_slots)

  update_slots()


func update_slots():
  if not equipment_manager:
    for slot in _current_slots:
      slot.equipable_data = null
    return
  for slot in _current_slots:
    slot.equipable_data = equipment_manager.equipment_data.get(slot.slot_type)


func _on_slot_drop_received(data: EquipableData, slot: Globals.EquipmentSlotType):
  slot_updated.emit(data, slot, null, true)
