extends Control

@export var player_controller: PlayerController = null: set = _set_player_controller
@export var turn_manager: TurnManager = null: set = _set_turn_manager

func _set_player_controller(controller: PlayerController):
	player_controller = controller
	$TurnGUI.player_controller = controller

func _set_turn_manager(manager: TurnManager):
	turn_manager = manager
	$TurnGUI.turn_manager = manager
