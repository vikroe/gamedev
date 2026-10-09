class_name Helpers extends VBoxContainer

var player: PlayerController

@onready var _track_button: Button = $Track
@onready var _inventory_button: Button = $Inventory
@onready var _journal_button: Button = $Journal


func setup(new_player: PlayerController) -> void:
  if not Utils.node_exists(new_player):
    return

  player = new_player

  Signals.safe_connect(_track_button.button_up, new_player.controller.track_current_character)
  Signals.safe_connect(_inventory_button.button_up, _on_inventory_button_up)
  Signals.safe_connect(_journal_button.button_up, _on_journal_button_up)


func _on_inventory_button_up():
  var character := player.get_selected_character()
  if not character:
    return
  GuiEvents.dialog_open_requested.emit(character, Globals.DialogContextType.INVENTORY)


func _on_journal_button_up():
  var character := player.get_selected_character()
  GuiEvents.dialog_open_requested.emit(character, Globals.DialogContextType.JOURNAL)
