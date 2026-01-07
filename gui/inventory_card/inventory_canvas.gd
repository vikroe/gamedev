class_name InventoryCanvas extends Control


signal row_updated(data: ItemData, stack: int, row_id: int)


var inventory: Inventory = null: set = _set_inventory
var _rows: Array[InventoryRow] = []
var _row_scene =  preload("res://gui/inventory_card/inventory_row.tscn")

@export var columns = 5

@onready var _inner_container = $InventoryBackground/InnerContainer


func _populate():
	pass


func _set_inventory(new_inventory: Inventory):
	if not len(_rows):
		_populate()

	if inventory and is_instance_valid(inventory):
		inventory.updated_inventory.disconnect(_update_rows)
		row_updated.disconnect(inventory.insert_item)

	inventory = new_inventory
	inventory.updated_inventory.connect(_update_rows)
	row_updated.connect(inventory.insert_item)
	_update_rows()


func _update_rows():
	if inventory:
		var items = inventory.items
		var stacks = inventory.item_stacks
		# Rewrite the items or create new rows
		for i in len(items):
			if i < len(_rows):
				_rows[i].set_row(items[i], stacks[i])
			else:
				_add_row(items[i], stacks[i])
		# Remove extra rows if they are no longer needed
		if len(items) < len(_rows):
			for i in range(len(_rows) - 1, len(items) - 1, -1):
				_remove_row(i)


func _add_row(item: ItemData, stack: int):
	var row_scene = _row_scene.instantiate() as InventoryRow
	_inner_container.add_child(row_scene)
	_rows.push_back(row_scene)
	row_scene.row_set.connect(_on_row_set.bindv([len(_rows) - 1]))
	row_scene.set_row(item, stack)


func _on_row_set(item: ItemData, stack: int, row_index: int):
	row_updated.emit(item, stack, row_index)
	# TODO: Add behaviour for emptied rows


func _remove_row(slot: int):
	# slot + 1 since header needs to be counted as well
	# TODO: Move header elsewhere
	var row = _inner_container.get_child(slot + 1)
	_rows.remove_at(slot)
	row.queue_free()