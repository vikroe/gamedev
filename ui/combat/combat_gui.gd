extends Control

@export var player_controller: PlayerController = null:
  set = _set_player_controller
@export var turn_manager: TurnManager = null:
  set = _set_turn_manager


func _set_player_controller(controller: PlayerController):
  player_controller = controller
  $ActionBar.action_callback = player_controller.set_hotbar_action
  player_controller.character_changed.connect($ActionBar.update_character)
  player_controller.character_changed.connect($TurnGUI.set_up)
  player_controller.new_hover.connect($EnemyGUI.set_hovered_object)


func _set_turn_manager(manager: TurnManager):
  turn_manager = manager
  $TurnGUI.turn_manager = manager

  var turn_queue: TurnQueue = $TurnQueue
  turn_queue.setup(turn_manager)


func _ready():
  mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
  var children = get_children() as Array[Control]
  for child in children:
    child.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
