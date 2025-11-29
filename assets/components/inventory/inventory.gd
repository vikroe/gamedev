class_name Inventory extends Node

@export var carry_capacity := 50

var items: Array[ItemData] = []
var item_stacks: Array[int] = []
var current_weight: float = 0


func _ready():
	current_weight = items  \
			.reduce(func (x: ItemData): return x.stack_size * x.weight, 0.0)


func _find_unfilled_stack(item: ItemData):
	for i in len(items):
		if id 


func insert_item(item: ItemData, picked_slot := -1):
	if item.max_stack_size > 1:
		
	
	if picked_slot == -1 or picked_slot >= len(items):
		items.push_back(item)
		return
	
	items.insert(picked_slot, item)


func drop_item():
	pass
