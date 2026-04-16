class_name GUI extends Control

@onready var _outline_layer := $OutlineLayer as OutlineLayer
@onready var _hud_layer := $HUDLayer as HUDLayer
@onready var _dialog_layer := $DialogLayer as DialogLayer
@onready var _world_text_layer := $WorldTextLayer as WorldTextLayer
@onready var _drag_preview_layer := $DragPreviewLayer as DragPreviewLayer
@onready var _dialogue_layer := $DialogueLayer as DialogueLayer


func _ready() -> void:
  # The root UI is full-screen; ignore mouse so world clicks still reach PlayerController.
  mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(
  player_controller: PlayerController,
  turn_manager: TurnManager,
  mask_texture: Texture2D,
  dialogue_runner: YarnDialogueRunner
):
  if not turn_manager or not player_controller:
    printerr("[GUI]: Failed to initialize due to missing dependencies.")
    return

  # Setup HUD layer
  _hud_layer.setup(player_controller, turn_manager)

  # Setup dialog layer
  _dialog_layer.player_controller = player_controller
  _dialog_layer.drag_preview_layer = _drag_preview_layer

  # Setup world text layer
  _world_text_layer.setup(player_controller)

  # Setup outline layer
  if mask_texture:
    _outline_layer.set_outline_mask_texture(mask_texture)
  Signals.safe_connect(Highlighter.color_changed, _outline_layer.on_highlighter_color_change)

  # Setup dialogue layer
  _dialogue_layer.setup(dialogue_runner, player_controller)

  # As final step do interconnections between layers
  _hud_layer.connect_to_dialog_layer(_dialog_layer)


func register_dialog_opener(
  open_trigger: Signal, close_trigger: Signal, source: Node3D, flag: DialogLayer.ContextType
):
  print("registered ", source.name)
  Signals.safe_connect(open_trigger, _dialog_layer.on_dialog_opened.bind(source, flag))
  Signals.safe_connect(close_trigger, _dialog_layer.on_dialog_closed.bind(source, flag))
