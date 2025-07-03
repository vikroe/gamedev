extends Node3D

@onready var region = $Region
@onready var current_character = $PlayerCharacter
@onready var player_controller = $Player
@onready var turn_manager = $TurnManager


func _ready() -> void:
	NavigationManager.current_map = region.get_navigation_map()
	player_controller.world_click.connect(current_character._on_player_world_click)
	turn_manager.start_encounter()
