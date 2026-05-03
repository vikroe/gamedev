class_name DialogLayer extends CanvasLayer

var registry: Dictionary[String, Node] = {}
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
    inventory.close_button.button_up.connect(_close_menu.bind("inventory"))
    inventory.setup(player_controller.current_character, drag_preview_layer)
    Signals.safe_connect(WorldEvents.selected_character_changed, inventory.set_character)
    registry.set("inventory", inventory)
  if event.is_action_pressed("journal"):
    if _close_menu("journal"):
      return
    var journal := journal_scene.instantiate() as Journal
    add_child(journal)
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
