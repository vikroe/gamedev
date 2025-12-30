class_name InventoryRow extends Control

signal row_set(data: ItemData)
signal row_emptied(stack: int)


var _item_data: ItemData = null
var _stack: int = 0

@onready var _name_label: Label = $Margin/HBoxContainer/Name
@onready var _amount_label: Label = $Margin/HBoxContainer/Amount
@onready var _weight_label: Label = $Margin/HBoxContainer/Weight


func set_row(item: ItemData, stack: int):
	_item_data = item
	_stack = stack
	
	_name_label.text = item.name
	_amount_label.text = str(stack)
	_weight_label.text = str(item.weight)


func clear():
	_item_data = null
	_stack = 0
	row_emptied.emit()


func _get_drag_data(_pos: Vector2):
	if not _item_data:
		return null
	
	return DragData.new(_stack, _item_data, self)


func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	if is_instance_of(data, DragData):
		match data.data_type:
			DragData.Type.ITEM, DragData.Type.EQUIPABLE:
				return true
	return false


func _drop_data(_pos: Vector2, data: Variant) -> void:
	var cast := data as DragData
	cast.source.clear()
	row_set.emit(cast.data)


func _notification(notification_type: int):
	match notification_type:
		NOTIFICATION_DRAG_BEGIN:
			print("Drag started")
		NOTIFICATION_DRAG_END:
			print("Drag ended")
