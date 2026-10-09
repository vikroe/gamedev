class_name EquipmentSlot extends DragSlot

signal drop_received(data: EquipableData)

@export var slot_type: Globals.EquipmentSlotType
@export var placeholder_icon: Texture2D

var equipable_data: EquipableData:
  set = _set_item

@onready var icon := $HBoxContainer/Background/Icon as TextureRect
@onready var label := $HBoxContainer/Name as Label


func _ready() -> void:
  if placeholder_icon:
    icon.texture = placeholder_icon
  label.text = Globals.EQUIPMENT_SLOT_TYPE_NAME[slot_type]


func _set_item(new_item: EquipableData):
  equipable_data = new_item
  if equipable_data:
    icon.texture = equipable_data.icon
  elif placeholder_icon:
    icon.texture = placeholder_icon
  else:
    icon.texture = null


func clear(_d: DragData):
  drop_received.emit(null)
  equipable_data = null


func _can_accept(data: DragData) -> bool:
  match data.data_type:
    DragData.Type.EQUIPABLE:
      if slot_type in data.data.accepted_slots:
        return true
  return false


func _accept(data: DragData) -> void:
  drop_received.emit(data.data)
  equipable_data = data.data


func _build_payload() -> DragData:
  if not equipable_data:
    return null
  return DragData.new(1, equipable_data, self)
