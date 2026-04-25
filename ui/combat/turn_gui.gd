class_name TurnGUI extends VBoxContainer

var current_character: GameObject = null

@onready var health_bar: ExtendedProgressBar = $HealthBar
@onready var _distance_bar: ExtendedProgressBar = $DistanceBar
@onready var _ap_bar: ExtendedProgressBar = $APBar
@onready var _end_button: Button = $EndTurnButton


func _ready() -> void:
  _hide_turn_hud()


func setup(character: GameObject, turn_manager: TurnManager):
  if character == null or character == current_character:
    return

  Signals.safe_connect(turn_manager.encounter_started, _show_turn_hud)
  Signals.safe_connect(turn_manager.encounter_ended, _hide_turn_hud)
  if len(turn_manager.actors):
    _show_turn_hud()

  # End turn button is connected here
  current_character = character

  #HealthBar connection
  var health := character.health
  health_bar.initialize(health.max_health, health.current_health, health.health_changed)

  # Distance bar is connected here
  var turn_agent := character.turn_agent
  _distance_bar.initialize(
    turn_agent.max_distance, turn_agent.current_distance, turn_agent.distance_travelled
  )
  _ap_bar.initialize(
    turn_agent.max_action_points, turn_agent.current_action_points, turn_agent.action_point_update
  )

  # End turn button is connected here
  _end_button.pressed.connect(turn_manager.end_turn_button_pressed)


func _hide_turn_hud() -> void:
  _distance_bar.hide()
  _ap_bar.hide()
  _end_button.hide()


func _show_turn_hud() -> void:
  _distance_bar.show()
  _ap_bar.show()
  _end_button.show()
