class_name HUDLayer extends CanvasLayer

@onready var _turn_gui: TurnGUI = $TurnGUI
@onready var _action_bar = $ActionBar
@onready var _enemy_gui = $EnemyGUI


func setup(player_controller: PlayerController, turn_manager: TurnManager):
  if not turn_manager or not is_instance_valid(turn_manager):
    return

  if not player_controller or not is_instance_valid(player_controller):
    return

  if not player_controller.current_character:
    return

  _turn_gui.setup(player_controller.current_character, turn_manager)
  player_controller.character_changed.connect(_turn_gui.setup.bindv([turn_manager]))

  var turn_queue: TurnQueue = $TurnQueue
  turn_queue.setup(turn_manager)

  if player_controller.current_character:
    _action_bar.update_character(player_controller.current_character)

  _action_bar.action_callback = player_controller.set_hotbar_action
  player_controller.character_changed.connect(_action_bar.update_character)
  player_controller.new_hover.connect(_enemy_gui.set_hovered_object)


func connect_to_dialog_layer(dialog_layer: DialogLayer):
  Signals.safe_connect(_action_bar.action_button_hovered, dialog_layer.on_action_button_hovered)
  Signals.safe_connect(_action_bar.action_button_unhovered, dialog_layer.on_action_button_unhovered)


func _ready():
  var children = get_children() as Array[Control]
  for child in children:
    child.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
