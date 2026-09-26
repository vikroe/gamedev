class_name TurnGUI extends PanelContainer

var selected_character: GameObject = null

@onready var _distance_bar: ExtendedProgressBar = $MarginContainer/VBoxContainer/DistanceBar
@onready var _ap_bar: ExtendedProgressBar = $MarginContainer/VBoxContainer/APBar
@onready var _end_button: Button = $MarginContainer/VBoxContainer/EndTurnButton


func _ready() -> void:
  hide()


func setup(character: GameObject, turn_manager: TurnManager):
  Signals.safe_connect(turn_manager.encounter_started, show)
  Signals.safe_connect(turn_manager.encounter_ended, hide)
  _end_button.pressed.connect(turn_manager.end_turn_button_pressed)
  if len(turn_manager.actors):
    show()
  update_selected_character(character)


func update_selected_character(new_character: GameObject):
  if new_character == null or new_character == selected_character:
    return
  #HealthBar connection

  # Distance bar is connected here
  var turn_agent := new_character.turn_agent
  _distance_bar.initialize(
    turn_agent.max_distance, turn_agent.current_distance, turn_agent.distance_travelled
  )
  _ap_bar.initialize(
    turn_agent.max_action_points, turn_agent.current_action_points, turn_agent.action_point_update
  )

  selected_character = new_character
