class_name InventorySlot extends DragSlot

# Signal that sends the data arriving to the row up to the parent Inventory class
# First it is emitted to inventory_canvas that re-emits it to inventory
signal slot_set(data: ItemData, stack: int)
signal slot_swap(from_slot: int, to_slot: int)
signal consume_requested(data: ItemData, stack: int)

static var square_side = 50
var _item_data: ItemData = null
var _stack: int = 0

@onready var _name: Label = $PanelContainer/Name
@onready var _icon: TextureRect = $PanelContainer/Icon
@onready var _stack_label: Label = $PanelContainer/Stack


func set_slot(item: ItemData, stack: int):
  _item_data = item
  _stack = stack

  if not item:
    _icon.texture = null
    _name.text = ""
    _stack_label.text = ""
  else:
    _icon.texture = item.icon
    if not _icon.texture:
      _name.text = item.name
    if _item_data.max_stack_size > 1:
      _stack_label.text = str(_stack)
    else:
      _stack_label.text = ""


# Emits the slot_set signal with negative stack to show that stuff was removed
func clear(data: DragData):
  slot_set.emit(data.data, -data.stack)


func _gui_input(event: InputEvent) -> void:
  if (
    event is InputEventMouseButton
    and event.double_click
    and event.button_index == MOUSE_BUTTON_LEFT
    and _item_data
    and _item_data.consume_ability
  ):
    consume_requested.emit(_item_data)


func _drop_data(_pos: Vector2, data: Variant) -> void:
  var payload := data as DragData
  if payload.source == self:
    return
  if (
    is_instance_valid(payload.source)
    and payload.source is InventorySlot
    and payload.source.get_parent() == get_parent()
  ):
    slot_swap.emit(payload.source.get_index(), get_index())
  else:
    payload.source.clear(payload)
    _accept(payload)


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
