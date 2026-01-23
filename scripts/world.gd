extends Node3D

@onready var region = $Region
@onready var current_character = $PlayerCharacter
@onready var player_controller = $Player
@onready var turn_manager = $TurnManager
@onready var gui = $CombatGui


func _ready() -> void:
  # GUI setters
  gui.turn_manager = turn_manager
  gui.player_controller = player_controller
  
  # Preparing navigation server
  NavigationManager.setup_navigation_manager([region])
  turn_manager.region = region
  NavigationServer3D.map_changed.connect(_on_map_synced)
  $DebugPoint.csr = NavigationManager.sampler
  
  # Player character and turn manager
  player_controller.world_click.connect(current_character._on_player_world_click)
  player_controller.current_character = current_character
  turn_manager.player_controller = player_controller


func _on_map_synced(map: RID):
  if (map == NavigationManager.current_map and NavigationServer3D.map_get_iteration_id(map) == 2):
    NavigationManager.setup_sampler.call_deferred()
    turn_manager.start_encounter.call_deferred(true)
  $DebugPoint.draw_csr()


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed("ui_cancel"):
    get_tree().quit()