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


# Would be nice to test this
func insert_item(item: ItemData, picked_slot := -1, count := 1):
	if picked_slot != -1 and picked_slot < len(items):
		items.insert(picked_slot, item)
		item_stacks.insert(picked_slot, count)
		return
	
	if item.max_stack_size > 1:
		_find_unfilled_stack(item, count)
		return
	
	items.push_back(item)
	item_stacks.push_back(count)
	updated_inventory.emit()


func insert_item_node(item: Item, picked_slot := -1):
	insert_item(item.data, picked_slot)
	item.queue_free()


func drop_item(picked_slot: int):
	if picked_slot >= 0 and picked_slot < len(items):
		var item = items[picked_slot]
		var item_node = item.scene.instantiate()
		get_tree().current_scene.add_child(item_node)
		items.remove_at(picked_slot)
		item_stacks.remove_at(picked_slot)
		updated_inventory.emit()
