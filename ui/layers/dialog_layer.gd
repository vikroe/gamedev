class_name DialogLayer extends CanvasLayer

enum Slot { TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT, CENTER }

const _SLOT_MARGIN := 24
const _CHAIN_RIGHT_FIRST := [
  Slot.TOP_RIGHT,
  Slot.BOTTOM_RIGHT,
  Slot.TOP_LEFT,
  Slot.BOTTOM_LEFT,
  Slot.CENTER,
]
const _CHAIN_LEFT_FIRST := [
  Slot.TOP_LEFT,
  Slot.BOTTOM_LEFT,
  Slot.TOP_RIGHT,
  Slot.BOTTOM_RIGHT,
  Slot.CENTER,
]

var registry: Dictionary[String, Node] = {}
var slot_assignments: Dictionary[String, Slot] = {}
var player_controller: PlayerController
var drag_preview_layer: DragPreviewLayer

@onready var inventory_scene := preload("res://ui/inventory/inventory_card.tscn")
@onready var journal_scene := preload("res://ui/journal/journal.tscn")
@onready var bin_inventory_scene := preload("res://ui/inventory/container_inventory_card.tscn")
@onready var _ability_tooltip := $AbilityTooltip as AbilityTooltip


func _ready() -> void:
  Signals.safe_connect(GuiEvents.dialog_open_requested, on_dialog_open_request)
  Signals.safe_connect(GuiEvents.dialog_close_requested, on_dialog_close_request)

  Signals.safe_connect(GuiEvents.tooltip_requested, on_tooltip_requested)
  Signals.safe_connect(GuiEvents.tooltip_cleared, on_tooltip_cleared)


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed("inventory"):
    if _close_menu("inventory"):
      return
    if not player_controller or not player_controller.current_character:
      return
    var inventory := inventory_scene.instantiate() as InventoryCard
    add_child(inventory)
    _assign_slot("inventory", inventory, _CHAIN_RIGHT_FIRST)
    inventory.close_button.button_up.connect(_close_menu.bind("inventory"))
    inventory.setup(player_controller.current_character, drag_preview_layer)
    Signals.safe_connect(WorldEvents.selected_character_changed, inventory.set_character)
    registry.set("inventory", inventory)
  if event.is_action_pressed("journal"):
    if _close_menu("journal"):
      return
    var journal := journal_scene.instantiate() as Journal
    add_child(journal)
    _assign_slot("journal", journal, _CHAIN_LEFT_FIRST)
    journal.close_button.button_up.connect(_close_menu.bind("journal"))
    registry.set("journal", journal)


func _close_menu(identifier: String):
  if registry.has(identifier):
    var menu = registry[identifier]
    if menu is InventoryCard and is_instance_valid(menu) and player_controller:
      Signals.safe_disconnect(WorldEvents.selected_character_changed, menu.set_character)
    if is_instance_valid(menu):
      menu.queue_free()
    registry.erase(identifier)
    slot_assignments.erase(identifier)
    return true
  return false


func on_tooltip_requested(source: Control, position: Vector2):
  if source is ActionButton:
    if source.action:
      on_action_button_hovered(source.action, position)


func on_tooltip_cleared(source: Control):
  if source is ActionButton:
    on_action_button_unhovered(source.action)


func on_action_button_hovered(ability: AbilityEntry, position: Vector2):
  var modifiers: Array[AbilityModifier] = []
  if (
    player_controller
    and player_controller.current_character
    and player_controller.current_character.ability_caster
  ):
    modifiers = AbilityCaster.collect_modifiers(ability)
  _ability_tooltip.show_tooltip(ability, position, modifiers)


func on_action_button_unhovered(ability: AbilityEntry):
  _ability_tooltip.hide_tooltip(ability)


func on_dialog_open_request(source: Node3D, flag: Globals.DialogContextType):
  match flag:
    Globals.DialogContextType.INVENTORY:
      if source is Bin:
        var bin := source as Bin
        var id := _bin_inventory_id(bin)
        if bin.inventory and is_instance_valid(bin.inventory):
          var inventory := bin_inventory_scene.instantiate() as ContainerInventoryCard
          add_child(inventory)
          _assign_slot(id, inventory, _container_chain())
          inventory.close_button.button_up.connect(_close_menu.bind(id))
          inventory.close_button.button_up.connect(bin.close)
          inventory.setup(bin, drag_preview_layer)
          registry.set(id, inventory)


func on_dialog_close_request(source: Node3D, flag: Globals.DialogContextType):
  match flag:
    Globals.DialogContextType.INVENTORY:
      if source is Bin:
        _close_menu(_bin_inventory_id(source as Bin))


func _bin_inventory_id(bin: Bin) -> String:
  return "inventory_" + str(bin.get_rid())


func _assign_slot(identifier: String, control: Control, chain: Array) -> void:
  var slot: Slot = _resolve_slot(chain)
  slot_assignments.set(identifier, slot)
  _apply_slot(control, slot)


func _resolve_slot(chain: Array) -> Slot:
  var occupied := slot_assignments.values()
  for slot in chain:
    if slot not in occupied:
      return slot
  return chain[0]


func _apply_slot(control: Control, slot: Slot) -> void:
  control.set_anchors_and_offsets_preset(
    _preset_for(slot), Control.PRESET_MODE_KEEP_SIZE, _SLOT_MARGIN
  )


func _preset_for(slot: Slot) -> int:
  match slot:
    Slot.TOP_LEFT:
      return Control.PRESET_TOP_LEFT
    Slot.TOP_RIGHT:
      return Control.PRESET_TOP_RIGHT
    Slot.BOTTOM_LEFT:
      return Control.PRESET_BOTTOM_LEFT
    Slot.BOTTOM_RIGHT:
      return Control.PRESET_BOTTOM_RIGHT
    Slot.CENTER:
      return Control.PRESET_CENTER
  return Control.PRESET_TOP_LEFT


func _container_chain() -> Array:
  if slot_assignments.has("inventory"):
    var inv_slot: Slot = slot_assignments["inventory"]
    if inv_slot == Slot.TOP_RIGHT or inv_slot == Slot.BOTTOM_RIGHT:
      return _CHAIN_LEFT_FIRST
    return _CHAIN_RIGHT_FIRST
  return _CHAIN_LEFT_FIRST
