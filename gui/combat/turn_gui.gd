extends VBoxContainer

@onready var health_bar: ExtendedProgressBar = $HealthBar
@onready var distance_bar: ExtendedProgressBar = $DistanceBar

var turn_manager: TurnManager = null: set = _set_turn_manager
	
func set_up(character: Character):
	if character == null:
		return
	
	#HealthBar connection
	var health := character.health
	health_bar.initialize(
		health.max_health,
		health.current_health,
		health.health_changed
	)
	
	# Distance bar is connected here
	var turn_agent := character.turn_agent
	distance_bar.initialize(
		turn_agent.max_distance,
		turn_agent.current_distance,
		turn_agent.travelled_distance
	)
	
	# End turn button is connected here
	$EndTurnButton.pressed.connect(turn_manager.end_turn_button_pressed)
	# Temporary save button is saved here
	$SaveGameButton.pressed.connect(SaveManager.save_world)
	
func _set_turn_manager(manager: TurnManager):
	turn_manager = manager
