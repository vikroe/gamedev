extends Control

signal slot_updated(data: EquipableData, slot: EquipmentManager.EquipmentSlot)

var equipment_manager: EquipmentManager = null: set = _setup
var _current_rows: Dictionary[EquipmentManager.EquipmentSlot, Control] = {}

var _row_scene = preload("res://gui/inventory_card/equipmentRow.tscn")

@onready var _row_container = $EquipmentBackground/MarginContainer/EquipmentContainer


func _setup(new_equipment_manager: EquipmentManager):
	_clear_rows()
	
	if equipment_manager:
		if slot_updated.is_connected(equipment_manager.equip):
			slot_updated.disconnect(equipment_manager.equip)
		equipment_manager.equipment_updated.disconnect(update_slots)

	equipment_manager = new_equipment_manager
	slot_updated.connect(equipment_manager.equip)
	equipment_manager.equipment_updated.connect(update_slots)
	
	update_slots()


func update_slots():
	var slots = equipment_manager.get_allowed_slots()
	for slot in slots:
		if _current_rows.has(slot):
			var scene = _current_rows.get(slot)
			scene.equipable_data = equipment_manager.equipment_data.get(slot)
		else: 
			var scene := _row_scene.instantiate() as EquipmentRow
			_row_container.add_child(scene)
			scene.slot = slot
			scene.equipable_data = equipment_manager.equipment_data.get(slot)
			scene.drop_received.connect(_on_row_drop_received.bindv([slot]))
			_current_rows.set(slot, scene)


func _clear_rows():
	var children = _row_container.get_children()
	for child in children:
		child.queue_free()


func _on_row_drop_received(data: EquipableData, slot: EquipmentManager.EquipmentSlot):
	slot_updated.emit(data, slot, null)