extends VBoxContainer

@onready var health_bar: ExtendedProgressBar = $HealthBar
@onready var distance_bar: ExtendedProgressBar = $DistanceBar

var player_controller: PlayerController = null: set = _set_controller
var turn_manager: TurnManager = null: set = _set_turn_manager
	
func _set_controller(controller: PlayerController):
	player_controller = controller
	
	# TODO: handle changes in the player_controller current character
	#HealthBar connection
	var health := controller.current_character.health
	health_bar.initialize(
		health.max_health,
		health.current_health,
		health.health_changed
	)
	
	# Distance bar is connected here
	var turn_agent := controller.current_character.turn_agent
	distance_bar.initialize(
		turn_agent.max_distance,
		turn_agent.current_distance,
		turn_agent.travelled_distance
	)
	
	# End turn button is connected here
	$EndTurnButton.pressed.connect(turn_manager.end_turn_button_pressed)
	
func _set_turn_manager(manager: TurnManager):
	turn_manager = manager
