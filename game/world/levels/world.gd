class_name World extends Node3D

@onready var region = $Region
@onready var current_character = $PlayerCharacter
@onready var player_controller = $Player
@onready var turn_manager: TurnManager = $TurnManager
@onready var gui: GUI = $UI
@onready var outline_mask_viewport: SubViewport = $OutlineMaskViewport
@onready var outline_viewport_camera: Camera3D = $OutlineMaskViewport/OutlineMaskCamera
@onready var dialogue_runner := $YarnDialogueRunner
@onready var line_presenter := $UI/DialogueLayer/LinePresenter
@onready var options_presenter := $UI/DialogueLayer/OptionsPresenter


func _ready() -> void:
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

  # GUI setters
  gui.setup(player_controller, turn_manager, outline_mask_viewport.get_texture())

  # Check in game_objects already in scene
  var game_objects = get_tree().get_nodes_in_group("game_objects") as Array[GameObject]
  for character in game_objects:
    _check_in_game_object(character)

  # Check in containers already in scene
  var bins = get_tree().get_nodes_in_group("bins") as Array[Bin]
  for bin in bins:
    _check_in_game_object(bin)

  # Check in new game_objects
  get_tree().node_added.connect(_check_in_game_object)

  dialogue_runner.add_presenter(line_presenter)
  dialogue_runner.add_presenter(options_presenter)
  dialogue_runner.start_dialogue("Start")


func _check_in_game_object(node: Node):
  if node is GameObject:
    node.check_in(self)
  if node is Bin:
    node.check_in(self)


func _on_map_synced(map: RID):
  if map == NavigationManager.current_map and NavigationServer3D.map_get_iteration_id(map) == 2:
    NavigationManager.setup_sampler.call_deferred()
  $DebugPoint.draw_csr()


func _unhandled_input(event: InputEvent) -> void:
  if event.is_action_pressed("ui_cancel"):
    get_tree().quit()
