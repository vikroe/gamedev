class_name EquipmentRow extends HBoxContainer

signal drop_received(data: EquipableData)

var slot: EquipmentManager.EquipmentSlot: set = _set_slot
var equipable_data: EquipableData: set = _set_item

@onready var _slot_label: Label = $SlotType
@onready var _name_label: Label = $Name


func _ready():
	_slot_label.text = "-"
	_name_label.text = "-"


func _set_slot(new_slot: EquipmentManager.EquipmentSlot):
	slot = new_slot
	match new_slot:
		EquipmentManager.EquipmentSlot.WEAPON:
			_slot_label.text = "Weapon"
		EquipmentManager.EquipmentSlot.HELMET:
			_slot_label.text = "Helmet"
		EquipmentManager.EquipmentSlot.ARMOR:
			_slot_label.text = "Armor"
		EquipmentManager.EquipmentSlot.BOOTS:
			_slot_label.text = "Boots"


func _set_item(new_item: EquipableData):
	equipable_data = new_item
	if equipable_data:
		_name_label.text = equipable_data.name
	else:
		_name_label.text = "-"


func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	if is_instance_of(data, DragData):
		match data.data_type:
			DragData.Type.EQUIPABLE:
				return true
	return false


func _drop_data(_pos: Vector2, data: Variant) -> void:
	var cast := data as DragData
	cast.source.clear(cast)
	drop_received.emit(cast.data)