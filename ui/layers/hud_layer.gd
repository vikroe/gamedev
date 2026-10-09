class_name HUDLayer extends Control

@onready var _turn_gui: TurnGUI = $TurnGUI
@onready var _action_bar: ActionBar = $ActionBar
@onready var _enemy_gui = $EnemyGUI
@onready var _helpers: Helpers = $Helpers


func setup(player_controller: PlayerController, turn_manager: TurnManager):
  if not Utils.node_exists(turn_manager) or not Utils.node_exists(player_controller):
    return

  var character := player_controller.get_selected_character()
  if not character:
    return

  _turn_gui.setup(character, turn_manager)
  Signals.safe_connect(WorldEvents.selected_character_changed, _turn_gui.update_selected_character)

  var turn_queue: TurnQueue = $TurnQueue
  turn_queue.setup(turn_manager)

  _action_bar.update_character(character)
  _action_bar.action_callback = player_controller.set_hotbar_action
  Signals.safe_connect(WorldEvents.selected_character_changed, _action_bar.update_character)
  Signals.safe_connect(WorldEvents.new_hover, _enemy_gui.set_hovered_object)

  _helpers.setup(player_controller)


func _ready():
  var children = get_children() as Array[Control]
  for child in children:
    child.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
