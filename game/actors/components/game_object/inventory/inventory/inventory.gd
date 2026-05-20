class_name Inventory extends Node

signal inventory_updated

const ABILITIES: Registry = preload("res://game/combat/abilities/ability_registry.tres")
const ITEMS: Registry = preload("res://game/inventory/items/item_registry.tres")

var carry_capacity := 50
var initial_items: Array[ItemStack] = []
var items: Dictionary[int, ItemData] = {}
var item_stacks: Dictionary[int, int] = {}

var _context: GameObjectContext


func setup(context: GameObjectContext, data: GameObjectData):
  if _context:
    if _context.ability_caster:
      Signals.safe_disconnect(_context.ability_caster.ability_cast, _on_consumable_cast)

  _context = context
  if not _context:
    return
  if _context.ability_caster:
    Signals.safe_connect(_context.ability_caster.ability_cast, _on_consumable_cast)

  # Set data from resource
  if data:
    carry_capacity = data.carry_capacity
    initial_items = data.initial_items

    for stack in initial_items:
      if stack and stack.item:
        var item = ITEMS.load_entry(stack.item_id)
        insert_item(item, stack.count, -1, false)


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
  inventory_updated.emit()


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
    inventory_updated.emit()


func insert_item_node(item: Item, picked_slot := -1):
  insert_item(item.data, 1, picked_slot)
  EntityRegistry.deregister_item(item.guid)
  item.queue_free()


func swap_slots(from: int, to: int) -> void:
  var from_item: ItemData = items.get(from)
  var from_stack: int = item_stacks.get(from, 0)
  var to_item: ItemData = items.get(to)
  var to_stack: int = item_stacks.get(to, 0)
  items.erase(from)
  item_stacks.erase(from)
  items.erase(to)
  item_stacks.erase(to)
  if from_item:
    items[to] = from_item
    item_stacks[to] = from_stack
  if to_item:
    items[from] = to_item
    item_stacks[from] = to_stack
  inventory_updated.emit()


func drop_item(picked_slot: int):
  if items.has(picked_slot):
    var item = items.get(picked_slot)
    if not item:
      return
    var item_node = item.scene.instantiate()
    get_tree().current_scene.add_child(item_node)
    items.erase(picked_slot)
    item_stacks.erase(picked_slot)
    inventory_updated.emit()


func get_consumable_abilities() -> Array[AbilityEntry]:
  var entries: Array[AbilityEntry] = []
  var slots := items.keys()
  for slot in slots:
    var item := items[slot]
    if item.consume_ability:
      var new_entry = AbilityEntry.new()
      new_entry.id = String(item.consume_ability) + ":" + str(slot)
      new_entry.action = ABILITIES.load_entry(item.consume_ability)
      new_entry.source = item
      new_entry.source_type = Globals.AbilitySourceType.CONSUMABLE
      new_entry.source_slot = slot
      entries.push_back(new_entry)
  return entries


func has_item_in_inventory(item_name: StringName) -> bool:
  var target_uid := ITEMS.get_uid(item_name)
  if target_uid == &"":
    return false
  for item in items.values():
    if ResourceUID.path_to_uid(item.resource_path) == target_uid:
      return true
  return false


func _on_consumable_cast(entry: AbilityEntry) -> void:
  if entry.source_type != Globals.AbilitySourceType.CONSUMABLE:
    return
  _remove_item(entry.source as ItemData, 1, entry.source_slot)


func on_consume_requested(data: ItemData, slot: int) -> void:
  if not _context or not _context.ability_caster:
    return
  var key := String(data.consume_ability) + ":" + str(slot)
  var host := _context.host
  _context.ability_caster.cast_ability(key, host, host.origin)


#region save_utils
func _build_inventory_save_data() -> Array[Dictionary]:
  var result: Array[Dictionary] = []
  var slots = items.keys()
  for i in slots:
    result.push_back(
      {
        "slot": i,
        "id": ITEMS.get_string_id(ResourceUID.path_to_uid(items[i].resource_path)),
        "stack": item_stacks[i]
      }
    )
  return result


func get_save_data():
  return {
    "item_data": _build_inventory_save_data(),
  }


func load_save_data(data: Dictionary):
  var item_data: Array = data.get("item_data", [])
  items.clear()
  item_stacks.clear()
  for item in item_data:
    var item_resource := ITEMS.load_entry(item["id"])
    if not item_resource:
      printerr("[INVENTORY]: Could not load item resource")
      continue
    items.set(item["slot"], item_resource)
    item_stacks.set(item["slot"], item["stack"])
  inventory_updated.emit()
#endregion
