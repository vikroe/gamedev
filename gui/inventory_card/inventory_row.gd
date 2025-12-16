class_name InventoryRow extends MarginContainer

@onready var _name_label: Label = $HBoxContainer/Name
@onready var _amount_label: Label = $HBoxContainer/Amount
@onready var _weight_label: Label = $HBoxContainer/Weight

func set_labels(item: ItemData, stack: int):
	_name_label.text = item.name
	_amount_label.text = str(stack)
	_weight_label.text = str(item.weight)
