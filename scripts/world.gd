extends Node3D

@onready var region = $Region
@onready var current_character = $PlayerCharacter
@onready var player_controller = $Player
@onready var turn_manager = $TurnManager
@onready var gui = $CombatGui


func _ready() -> void:
	# Preparing navigation server
	NavigationManager.current_map = region.get_navigation_map()
	
	# Player character and turn manager
	player_controller.world_click.connect(current_character._on_player_world_click)
	turn_manager.start_encounter()
	turn_manager.player_controller = player_controller

	# GUI setters
	gui.turn_manager = turn_manager
	gui.player_controller = player_controller
