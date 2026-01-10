class_name InventoryCanvas extends Control


signal slot_updated(data: ItemData, stack: int, slot_id: int)


var inventory: Inventory = null: set = _set_inventory
var _slots: Array[InventorySlot] = []
var _slot_scene =  preload("res://gui/inventory_card/inventory_slot.tscn")

@export var columns := 5

@onready var _inner_container := $InventoryBackground/InnerContainer as GridContainer
@onready var _margins := $InventoryBackground as MarginContainer


## Returns the current maximum used slot in inventory + at least 1 empty row of slots
func _get_needed_slots() -> int:
	var max_slot := inventory.get_highest_filled_slot()
	return int(ceil(float(max_slot) / float(columns) + 1)) * columns


func _find_row_count():
	var v_separation = _inner_container.get_theme_constant("v_separation")
	var height = (size.y
		- _margins.get_theme_constant("margin_top")
		- _margins.get_theme_constant("margin_bottom")
		+ v_separation)
	var cell_height = InventorySlot.new().square_side + v_separation
	
	return height / cell_height


# TODO: This can generate an impressive amount of nodes, might be a good idea
# 		to figure out a way of doing this without slot nodes
#		eg. just having item mapped to a position on a grid node
func _populate():
	var needed_slots = _get_needed_slots()
	var minimum_slot_count = max(
		columns * 2, 
		_find_row_count() * columns, 
		needed_slots
	)

	var instance = _slot_scene.instantiate() as InventorySlot
	for slot in minimum_slot_count:
		var dupe := instance.duplicate()
		_add_slot(null, 0, dupe)


func _adjust_slot_count():
	var needed_slots = _get_needed_slots()
	var cur_count = len(_slots)
	if needed_slots == cur_count:
		return
	if needed_slots < cur_count:
		for slot in range(cur_count - 1, needed_slots - 1, -1):
			_remove_slot(slot)
	if needed_slots > cur_count:
		var instance = _slot_scene.instantiate() as InventorySlot
		for slot in range(cur_count, needed_slots):
			var dupe = instance.duplicate()
			_add_slot(null, 0, dupe)
 

func _set_inventory(new_inventory: Inventory):
	if inventory and is_instance_valid(inventory):
		inventory.updated_inventory.disconnect(_update_slots)
		slot_updated.disconnect(inventory.insert_item)

	inventory = new_inventory
	inventory.updated_inventory.connect(_update_slots)
	slot_updated.connect(inventory.insert_item)
	
	if not len(_slots):
		_populate.call_deferred()

	_update_slots()


func _update_slots():
	if not inventory:
		return

	var items = inventory.items
	var stacks = inventory.item_stacks

	_adjust_slot_count()
	
	# TODO: This needs to be updated to do incremental updates
	for s in len(_slots):
		if items.get(s):
			print("resetting slot ", s)
			_slots[s].set_slot(items[s], stacks[s])
		else:
			_slots[s].set_slot(null, 0)


func _add_slot(item: ItemData, stack: int, scene: InventorySlot = null):
	var slot_scene = scene if scene else _slot_scene.instantiate() as InventorySlot
	_inner_container.add_child(slot_scene)
	_slots.push_back(slot_scene)
	slot_scene.slot_set.connect(_on_slot_set.bindv([len(_slots) - 1]))
	slot_scene.set_slot(item, stack)


func _on_slot_set(item: ItemData, stack: int, slot_index: int):
	slot_updated.emit(item, stack, slot_index)
	# TODO: Add behaviour for emptied rows


func _remove_slot(slot: int):
	# slot + 1 since header needs to be counted as well
	# TODO: Move header elsewhere
	var slot_scene = _inner_container.get_child(slot + 1)
	_slots.remove_at(slot)
	slot_scene.queue_free()
