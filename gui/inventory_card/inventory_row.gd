class_name InventoryRow extends Draggable

@onready var _name_label: Label = $Margin/HBoxContainer/Name
@onready var _amount_label: Label = $Margin/HBoxContainer/Amount
@onready var _weight_label: Label = $Margin/HBoxContainer/Weight

func _ready():
	snap_to_origin = true

func set_labels(item: ItemData, stack: int):
	_name_label.text = item.name
	_amount_label.text = str(stack)
	_weight_label.text = str(item.weight)
