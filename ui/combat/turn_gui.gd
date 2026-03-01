extends VBoxContainer

var turn_manager: TurnManager = null:
  set = _set_turn_manager
var current_character: GameObject = null

@onready var health_bar: ExtendedProgressBar = $HealthBar
@onready var distance_bar: ExtendedProgressBar = $DistanceBar


func set_up(character: GameObject):
  if character == null or character == current_character:
    return

  #HealthBar connection

  # Distance bar is connected here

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

  # End turn button is connected here
  $EndTurnButton.pressed.connect(turn_manager.end_turn_button_pressed)


func _set_turn_manager(manager: TurnManager):
  turn_manager = manager
