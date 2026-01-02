class_name Inventory extends Node

signal updated_inventory

@export var carry_capacity := 50

var items: Array[ItemData] = []
var item_stacks: Array[int] = []
var current_weight: float = 0


func _ready():
	current_weight = items  \
			.reduce(func (acc, x: ItemData): return acc + x.stack_size * x.weight, 0.0)


func _find_unfilled_stack(item: ItemData, count: int):
	for i in len(items):
		if items[i].name == item.name:
			if item_stacks[i] + count <= item.max_stack_size:
				item_stacks[i] += count
				return


func _remove_item(item: ItemData, count: int, picked_slot: int):
	if picked_slot < 0 or picked_slot >= len(items):
		return

	if items[picked_slot].name != item.name:
		printerr("Trying to remove item {0} from slot where {1} is present.".format([item.name, items[picked_slot]]))
		return

	var new_stack_size = item_stacks[picked_slot] + count
	if new_stack_size < 0:
		printerr("Trying to remove stack size {0} where only {1} is present.".format([count, item_stacks[picked_slot]]))
		return
	elif new_stack_size == 0:
		items[picked_slot] = null
	item_stacks[picked_slot] = new_stack_size
	updated_inventory.emit()


func insert_item(item: ItemData, count := 1, picked_slot := -1):
	if count == 0 or item == null:
		return
	
	if count < 0:
		_remove_item(item, count, picked_slot)
		return

	if picked_slot != -1 and picked_slot < len(items):
		items.insert(picked_slot, item)
		item_stacks.insert(picked_slot, count)
		updated_inventory.emit()
		return
	
	if item.max_stack_size > 1:
		_find_unfilled_stack(item, count)
		updated_inventory.emit()
		return
	
	items.push_back(item)
	item_stacks.push_back(count)
	updated_inventory.emit()


func insert_item_node(item: Item, picked_slot := -1):
	insert_item(item.data, 1, picked_slot)
	item.queue_free()


func drop_item(picked_slot: int):
	if picked_slot >= 0 and picked_slot < len(items):
		var item = items[picked_slot]
		var item_node = item.scene.instantiate()
		get_tree().current_scene.add_child(item_node)
		items.remove_at(picked_slot)
		item_stacks.remove_at(picked_slot)
		updated_inventory.emit()
