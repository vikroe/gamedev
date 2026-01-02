class_name InventoryRow extends DragSlot

# Signal that sends the data arriving to the row up to the parent Inventory class
# First it is emitted to inventory_canvas that re-emits it to inventory
signal row_set(data: ItemData, stack: int)


var _item_data: ItemData = null
var _stack: int = 0

@onready var _name_label: Label = $Margin/HBoxContainer/Name
@onready var _amount_label: Label = $Margin/HBoxContainer/Amount
@onready var _weight_label: Label = $Margin/HBoxContainer/Weight


func set_row(item: ItemData, stack: int):
	_item_data = item
	_stack = stack
	
	if not item:
		_name_label.text = ''
		_amount_label.text = ''
		_weight_label.text = ''
	else:
		_name_label.text = item.name
		_amount_label.text = str(stack)
		_weight_label.text = str(item.weight)


# Emits the row_set signal with negative stack to show that stuff was removed
func clear(data: DragData):
	row_set.emit(data.data, -data.stack)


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
	row_set.emit(data.data, data.stack)