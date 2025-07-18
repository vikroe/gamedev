extends VBoxContainer

var player_controller: PlayerController = null: set = _set_controller
var turn_manager: TurnManager = null: set = _set_turn_manager
	
func _set_controller(controller: PlayerController):
	player_controller = controller
	var turn_agent := controller.current_character.turn_agent
	
	# TODO: handle changes in the player_controller current character
	# Distance bar is connected here
	turn_agent.travelled_distance.connect($DistanceBar.on_player_travelled_distance)
	$DistanceBar.max_value = turn_agent.max_distance
	$DistanceBar/DistanceLabel.max_value = turn_agent.max_distance
	
	# End turn button is connected here
	$EndTurnButton.pressed.connect(turn_manager.end_turn_button_pressed)
	
func _set_turn_manager(manager: TurnManager):
	turn_manager = manager
