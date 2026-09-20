class_name InventoryCanvas extends Control

signal slot_updated(data: ItemData, stack: int, slot_id: int)
signal swap_requested(from_slot: int, to_slot: int)
signal consume_requested(data: ItemData, slot_id: int)

@export var columns := 5

var inventory: Inventory = null:
  set = _set_inventory
var drag_preview_layer: DragPreviewLayer:
  set(value):
    drag_preview_layer = value
    tree_exiting.connect(drag_preview_layer._hide_preview)
var _slots: Array[InventorySlot] = []
var _slot_scene = preload("res://ui/dialogs/inventory/inventory_canvas/inventory_slot.tscn")

@onready var _inner_container := $InventoryBackground/InnerContainer as GridContainer
@onready var _margins := $InventoryBackground as MarginContainer


## Returns the current maximum used slot in inventory + at least 1 empty row of slots
func _get_needed_slots() -> int:
  var max_used_slot := float(inventory.get_highest_filled_slot() + 1)
  var needed_slots_by_use = ceili(max_used_slot / float(columns)) * columns

  var needed_slots_by_height = _find_row_count() * columns

  var minimum_slots = columns * 2

  var result = max(needed_slots_by_height, needed_slots_by_use, minimum_slots)
  return result


func _find_row_count() -> int:
  var v_separation = _inner_container.get_theme_constant("v_separation")
  var height = (
    size.y
    - _margins.get_theme_constant("margin_top")
    - _margins.get_theme_constant("margin_bottom")
    + v_separation
  )
  var cell_height = InventorySlot.new().square_side + v_separation

  return ceil(height / cell_height)


# TODO: This can generate an impressive amount of nodes, might be a good idea
#     to figure out a way of doing this without slot nodes
#    eg. just having item mapped to a position on a grid node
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
    Signals.safe_disconnect(inventory.inventory_updated, _update_slots)
    Signals.safe_disconnect(slot_updated, inventory.insert_item)
    Signals.safe_disconnect(swap_requested, inventory.swap_slots)
    Signals.safe_disconnect(consume_requested, inventory.on_consume_requested)
  inventory = new_inventory
  if not inventory:
    _update_slots()
    return
  Signals.safe_connect(inventory.inventory_updated, _update_slots)
  Signals.safe_connect(slot_updated, inventory.insert_item)
  Signals.safe_connect(swap_requested, inventory.swap_slots)
  Signals.safe_connect(consume_requested, inventory.on_consume_requested)

  _update_slots()


func _update_slots():
  if not inventory:
    for slot in _slots:
      slot.set_slot(null, 0)
    return

  # TODO: This needs to be updated to do incremental updates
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
  slot_scene.slot_set.connect(slot_updated.emit.bindv([len(_slots) - 1]))
  slot_scene.slot_swap.connect(swap_requested.emit)
  slot_scene.consume_requested.connect(consume_requested.emit.bindv([len(_slots) - 1]))
  slot_scene.set_slot(item, stack)
  if drag_preview_layer:
    drag_preview_layer.register(slot_scene)


func _remove_slot(slot: int):
  var slot_scene = _inner_container.get_child(slot)
  _slots.remove_at(slot)
  slot_scene.queue_free()
