class_name InventoryCard extends Draggable

var _inventory: Array[InventoryRow] = []

@onready var close_button: Button = \
	$Background/Margins/OuterContainer/NavBar/CloseButton
@onready var inner_container: VBoxContainer = \
	$Background/Margins/OuterContainer/Content/InventoryCanvas/InventoryBackground/InnerContainer

var _item_row = preload("res://gui/inventory_card/inventory_row.tscn")

var character: Character = null: set = set_character
var _current_inventory: Inventory = null


func set_character(new_character: Character):
	if character and is_instance_valid(character):
		_current_inventory.updated_inventory.disconnect(_update_rows)
	
	character = new_character
	_current_inventory = character.inventory
	_current_inventory.updated_inventory.connect(_update_rows)
	_update_rows()


func _update_rows():
	if character and character.inventory:
		var items = character.inventory.items
		var stacks = character.inventory.item_stacks
		# Rewrite the items or create new rows
		for i in len(items):
			if i < len(_inventory):
				_inventory[i].set_labels(items[i], stacks[i])
			else:
				_add_row(items[i], stacks[i])
		# Remove extra rows if they are no longer needed
		if len(items) < len(_inventory):
			for i in range(len(_inventory) - 1, len(items) - 1, -1):
				_remove_row(i)


func _add_row(item: ItemData, stack: int):
	var row = _item_row.instantiate() as InventoryRow
	inner_container.add_child(row)
	_inventory.push_back(row)
	row.dropped.connect(_drop_item_at_row.bindv([len(_inventory) - 1]))
	row.set_labels(item, stack)


func _remove_row(slot: int):
	# slot + 1 since header needs to be counted as well
	var row = inner_container.get_child(slot + 1)
	_inventory.remove_at(slot)
	row.queue_free()


func _drop_item_at_row(mouse_position: Vector2, index: int):
	var self_rect := Rect2(global_position, size)
	if self_rect.has_point(mouse_position):
		return
	else:
		character.inventory.drop_item(index)
