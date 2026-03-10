class_name World extends Node3D

@onready var region = $Region
@onready var current_character = $PlayerCharacter
@onready var player_controller = $Player
@onready var turn_manager: TurnManager = $TurnManager
@onready var combat_gui = $CombatGui
@onready var overlay_gui: GUI = $Gui
@onready var outline_mask_viewport: SubViewport = $OutlineMaskViewport
@onready var outline_viewport_camera: Camera3D = $OutlineMaskViewport/OutlineMaskCamera


func _ready() -> void:
  # GUI setters
  combat_gui.turn_manager = turn_manager
  combat_gui.player_controller = player_controller

  # Preparing navigation server
  NavigationManager.setup_navigation_manager([region])
  turn_manager.region = region
  NavigationServer3D.map_changed.connect(_on_map_synced)
  $DebugPoint.csr = NavigationManager.sampler

  # Player character and turn manager
  player_controller.current_character = current_character
  turn_manager.player_controller = player_controller

  # Outline mask viewport setup
  outline_viewport_camera.main_camera = player_controller.camera
  overlay_gui.set_outline_mask_texture(outline_mask_viewport.get_texture())
  Signals.safe_connect(Highlighter.color_changed, overlay_gui.on_highlighter_color_change)

  # Check in game_objects already in scene
  var game_objects = get_tree().get_nodes_in_group("game_objects") as Array[GameObject]
  for character in game_objects:
    _check_in_game_object(character)

  # Check in new game_objects
  get_tree().node_added.connect(_check_in_game_object)


func _check_in_game_object(node: Node):
  if node is GameObject:
    node.check_in(self)


func _on_map_synced(map: RID):
  if map == NavigationManager.current_map and NavigationServer3D.map_get_iteration_id(map) == 2:
    NavigationManager.setup_sampler.call_deferred()
  $DebugPoint.draw_csr()


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed("ui_cancel"):
    get_tree().quit()
