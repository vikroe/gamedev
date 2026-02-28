class_name Inventory extends Node

signal updated_inventory

@export var carry_capacity := 50

var items: Dictionary[int, ItemData] = {}
var item_stacks: Dictionary[int, int] = {}
var current_weight: float = 0  # Do not consider in evaluation

# func _ready():
#   current_weight = items.values()  \
#       .reduce(func (acc, x: ItemData): return acc + x.stack_size * x.weight, 0.0)


func _find_first_empty_slot() -> int:
  var keys = items.keys()
  keys.sort()
  var lowest = 0
  for key in keys:
    if key == lowest:
      lowest = key + 1
      continue
    if key > lowest:
      break
  return lowest


func _find_first_unfilled_stack(item: ItemData) -> int:
  var keys = items.keys()
  for key in keys:
    if items.get(key) and items.get(key).name == item.name:
      if item_stacks[key] < item.max_stack_size:
        return key
  return -1


func get_highest_filled_slot() -> int:
  return items.keys().max() or 0


func _remove_item(item: ItemData, count: int, picked_slot: int):
  var current_item = items.get(picked_slot)
  var current_stack = item_stacks.get(picked_slot, 0)
  if not current_item or current_stack == 0:
    return
  if current_item.name != item.name:
    printerr(
      "Trying to remove item {0} from slot where {1} is present.".format(
        [item.name, items[picked_slot]]
      )
    )
    return
  var new_stack_size = current_stack - count
  if new_stack_size < 0:
    printerr(
      "Trying to remove stack size {0} where only {1} is present.".format(
        [count, item_stacks[picked_slot]]
      )
    )
    return
  elif new_stack_size == 0:
    items.erase(picked_slot)
    item_stacks.erase(picked_slot)
  else:
    item_stacks.set(picked_slot, new_stack_size)
  updated_inventory.emit()


func _fill_stack(item: ItemData, count: int, slot: int):
  var current_item = items.get(slot, item)
  var current_stack = item_stacks.get(slot, 0)

  if current_item and current_item.name != item.name:
    return
  var new_count = current_stack + count
  if new_count > item.max_stack_size:
    item_stacks.set(slot, item.max_stack_size)
    insert_item(item, new_count - item.max_stack_size, -1, false)
  else:
    item_stacks.set(slot, new_count)
  items.set(slot, item)


func insert_item(item: ItemData, count := 1, picked_slot := -1, emit := true):
  if count == 0 or item == null:
    return
  if count < 0:
    _remove_item(item, abs(count), picked_slot)
    return
  var slot = picked_slot
  if slot != -1:
    var current_item = items.get(slot)
    if current_item and current_item.name != item.name:
      slot = -1
  if slot == -1:
    if item.max_stack_size > 1:
      slot = _find_first_unfilled_stack(item)
    if slot == -1:
      slot = _find_first_empty_slot()
  _fill_stack(item, count, slot)
  if emit:
    updated_inventory.emit()


func insert_item_node(item: Item, picked_slot := -1):
  insert_item(item.data, 1, picked_slot)
  item.queue_free()


func drop_item(picked_slot: int):
  if items.has(picked_slot):
    var item = items.get(picked_slot)
    if not item:
      return
    var item_node = item.scene.instantiate()
    get_tree().current_scene.add_child(item_node)
    items.erase(picked_slot)
    item_stacks.erase(picked_slot)
    updated_inventory.emit()
