class_name HUDLayer extends Control

@onready var _turn_gui: TurnGUI = $TurnGUI
@onready var _action_bar: ActionBar = $ActionBar
@onready var _enemy_gui = $EnemyGUI
@onready var _helpers: Helpers = $Helpers


func setup(player_controller: PlayerController, turn_manager: TurnManager):
  if not turn_manager or not is_instance_valid(turn_manager):
    return

  if not player_controller or not is_instance_valid(player_controller):
    return

  if not player_controller.current_character:
    return

  _turn_gui.setup(player_controller.current_character, turn_manager)
  Signals.safe_connect(WorldEvents.selected_character_changed, _turn_gui.update_selected_character)

  var turn_queue: TurnQueue = $TurnQueue
  turn_queue.setup(turn_manager)

  _action_bar.update_character(player_controller.current_character)
  _action_bar.action_callback = player_controller.set_hotbar_action
  Signals.safe_connect(WorldEvents.selected_character_changed, _action_bar.update_character)
  Signals.safe_connect(WorldEvents.new_hover, _enemy_gui.set_hovered_object)

  _helpers.setup(player_controller)


func _ready():
  var children = get_children() as Array[Control]
  for child in children:
    child.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
