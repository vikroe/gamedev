class_name InventorySlot extends DragSlot

# Signal that sends the data arriving to the row up to the parent Inventory class
# First it is emitted to inventory_canvas that re-emits it to inventory
signal slot_set(data: ItemData, stack: int)


var _item_data: ItemData = null
var _stack: int = 0
var square_side := 64

@onready var _name: Label = $PanelContainer/Name
@onready var _icon: TextureRect = $PanelContainer/Icon


func set_slot(item: ItemData, stack: int):
  _item_data = item
  _stack = stack
  
  if not item:
    _icon.texture = null
    _name.text = ''
  else:
    _icon.texture = item.icon
    if not _icon.texture:
      _name.text = item.name


# Emits the slot_set signal with negative stack to show that stuff was removed
func clear(data: DragData):
  slot_set.emit(data.data, -data.stack)


func _build_payload() -> DragData:
  if not _item_data:
    return null
  return DragData.new(_stack, _item_data, self)


func _can_accept(data: DragData) -> bool:
  match data.data_type:
    DragData.Type.ITEM, DragData.Type.EQUIPABLE:
      return true
  return false


func _accept(data: DragData) -> void:
  slot_set.emit(data.data, data.stack)
