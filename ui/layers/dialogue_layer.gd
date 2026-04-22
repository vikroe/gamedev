class_name DialogueLayer extends CanvasLayer

var _dialogue_runner: YarnDialogueRunner
var _player_controller: PlayerController

@onready var line_presenter: YarnLinePresenter = $DialogueContainer/LinePresenter
@onready var options_presenter: YarnOptionsPresenter = $DialogueContainer/OptionsPresenter
@onready var dialogue_container: PanelContainer = $DialogueContainer


func _ready() -> void:
  dialogue_container.set("visible", false)


func setup(dialogue_runner: YarnDialogueRunner, player_controller: PlayerController):
  _dialogue_runner = dialogue_runner
  # Signals.safe_connect(_dialogue_layer.dialogue_completed, )

  _player_controller = player_controller
  Signals.safe_connect(_player_controller.speach_started, start_dialogue)

  dialogue_runner.add_presenter(line_presenter)
  dialogue_runner.add_presenter(options_presenter)


func start_dialogue(_t, _s):
  _dialogue_runner.start_dialogue("Start")
