class_name DialogLayer extends Control

signal dialog_closed

var registry: Dictionary[String, Node] = {}

var _player_controller: PlayerController
var _drag_preview_layer: DragPreviewLayer

@onready var inventory_scene := preload("res://ui/dialogs/inventory/inventory_card.tscn")
@onready var journal_scene := preload("res://ui/dialogs/journal/journal.tscn")
@onready
var bin_inventory_scene := preload("res://ui/dialogs/inventory/container_inventory_card.tscn")
@onready var _ability_tooltip := $AbilityTooltip as AbilityTooltip


func _ready() -> void:
  Signals.safe_connect(GuiEvents.dialog_open_requested, on_dialog_open_request)
  Signals.safe_connect(GuiEvents.dialog_close_requested, on_dialog_close_request)

  Signals.safe_connect(GuiEvents.tooltip_requested, on_tooltip_requested)
  Signals.safe_connect(GuiEvents.tooltip_cleared, on_tooltip_cleared)


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed("inventory"):
    var character: GameObject
    if not _player_controller:
      return
    character = _player_controller.get_selected_character()
    if not character:
      return

    var inventory = _open_dialog(inventory_scene, "inventory")
    if Utils.node_exists(inventory):
      inventory.setup(character, _drag_preview_layer)
      Signals.safe_connect(WorldEvents.selected_character_changed, inventory.set_character)

  if event.is_action_pressed("journal"):
    _open_dialog(journal_scene, "journal")


func setup(player_controller: PlayerController, drag_preview_layer: DragPreviewLayer):
  _drag_preview_layer = drag_preview_layer
  _player_controller = player_controller
  Signals.safe_connect(_player_controller.interaction_triggered, _on_interaction_triggered)


func _close_dialog(identifier: String) -> bool:
  if registry.has(identifier):
    var menu = registry[identifier]
    if menu is InventoryCard and is_instance_valid(menu) and _player_controller:
      Signals.safe_disconnect(WorldEvents.selected_character_changed, menu.set_character)
    if is_instance_valid(menu):
      menu.queue_free()
    registry.erase(identifier)
    dialog_closed.emit()
    return true
  return false


func on_tooltip_requested(source: Control, pos: Vector2):
  if source is ActionButton:
    if source.action:
      on_action_button_hovered(source.action, pos)


func on_tooltip_cleared(source: Control):
  if source is ActionButton:
    on_action_button_unhovered(source.action)


func on_action_button_hovered(ability: AbilityEntry, pos: Vector2):
  var modifiers: Array[AbilityModifier] = []
  var character := _player_controller.get_selected_character()
  if character and character.ability_caster:
    modifiers = character.ability_caster.collect_modifiers(ability)
  _ability_tooltip.show_tooltip(ability, pos, modifiers)


func on_action_button_unhovered(ability: AbilityEntry):
  _ability_tooltip.hide_tooltip(ability)


func on_dialog_open_request(source: Node3D, flag: Globals.DialogContextType):
  match flag:
    Globals.DialogContextType.INVENTORY:
      if source is Bin:
        var bin := source as Bin
        var id := bin_inventory_id(bin)
        if Utils.node_exists(bin.inventory):
          var inventory := _open_dialog(bin_inventory_scene, id, false)
          if Utils.node_exists(inventory):
            inventory.setup(bin, _drag_preview_layer)
            Signals.safe_connect(dialog_closed, bin.on_dialog_closed.bind(id, dialog_closed))
      if source is GameObject:
        var game_object = source as GameObject
        if Utils.node_exists(game_object.inventory):
          var inventory := _open_dialog(inventory_scene, "inventory")
          if Utils.node_exists(inventory):
            inventory.setup(game_object, _drag_preview_layer)
    Globals.DialogContextType.JOURNAL:
      _open_dialog(journal_scene, "journal")


func on_dialog_close_request(source: Node3D, flag: Globals.DialogContextType):
  match flag:
    Globals.DialogContextType.INVENTORY:
      if source is Bin:
        _close_dialog(bin_inventory_id(source as Bin))


static func bin_inventory_id(bin: Bin) -> String:
  return "bin_" + str(bin.get_rid())


func _open_dialog(
  dialog_scene: PackedScene, dialog_id: String, close_if_open: bool = true
) -> Draggable:
  if close_if_open and _close_dialog(dialog_id):
    return
  var dialog := dialog_scene.instantiate() as Draggable
  add_child(dialog)
  dialog.close_button.button_up.connect(_close_dialog.bind(dialog_id))
  registry.set(dialog_id, dialog)
  _center_dialog(dialog)
  return dialog


func _center_dialog(dialog: Draggable) -> void:
  var d_size = dialog.size
  var viewport = get_viewport().get_visible_rect().size

  dialog.position = Vector2(viewport.x / 2 - d_size.x / 2, viewport.y / 2 - d_size.y / 2)


func _on_interaction_triggered(interaction: InteractionResult):
  if interaction.type == InteractionResult.Type.BIN_OPEN:
    return

  var bin_dialog_ids = registry.keys().filter(func(id: String): return id.begins_with("bin_"))
  for id in bin_dialog_ids:
    _close_dialog(id)
