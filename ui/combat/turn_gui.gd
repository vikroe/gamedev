extends VBoxContainer

var current_character: GameObject = null

@onready var health_bar: ExtendedProgressBar = $HealthBar
@onready var distance_bar: ExtendedProgressBar = $DistanceBar
@onready var _ap_bar: ExtendedProgressBar = $APBar


func setup(character: GameObject, turn_manager: TurnManager):
  if character == null or character == current_character:
    return

  # End turn button is connected here
  current_character = character

  #HealthBar connection
  var health := character.health
  health_bar.initialize(health.max_health, health.current_health, health.health_changed)

  # Distance bar is connected here
  var turn_agent := character.turn_agent
  distance_bar.initialize(
    turn_agent.max_distance, turn_agent.current_distance, turn_agent.distance_travelled
  )
  _ap_bar.initialize(
    turn_agent.max_action_points, turn_agent.current_action_points, turn_agent.action_point_update
  )

  # End turn button is connected here
  $EndTurnButton.pressed.connect(turn_manager.end_turn_button_pressed)
