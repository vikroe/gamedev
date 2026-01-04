class_name EquipmentRow extends DragSlot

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


func clear(_d: DragData):
	drop_received.emit(null)


func _can_accept(data: DragData) -> bool:
	match data.data_type:
		DragData.Type.EQUIPABLE:
			if slot in data.data.accepted_slots:
				return true
	return false


func _accept(data: DragData) -> void:
	drop_received.emit(data.data)


func _build_payload() -> DragData:
	if not equipable_data:
		return null
	return DragData.new(1, equipable_data, self)