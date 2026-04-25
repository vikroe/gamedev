class_name DialogueLayer extends CanvasLayer

var _dialogue_runner: YarnDialogueRunner
var _player_controller: PlayerController

@onready var _dialogue_container: PanelContainer = $DialogueContainer
@onready var _line_presenter: YarnLinePresenter = $DialogueContainer/MarginContainer/LinePresenter
@onready
var _options_presenter: YarnOptionsPresenter = $DialogueContainer/MarginContainer/OptionsPresenter


func _ready():
  _dialogue_container.hide()


func setup(dialogue_runner: YarnDialogueRunner, player_controller: PlayerController):
  _dialogue_runner = dialogue_runner
  Signals.safe_connect(_dialogue_runner.dialogue_completed, _on_dialogue_completed)

  _player_controller = player_controller
  Signals.safe_connect(_player_controller.speach_started, start_dialogue)

  dialogue_runner.add_presenter(_line_presenter)
  dialogue_runner.add_presenter(_options_presenter)


func start_dialogue(_t, _s):
  _dialogue_container.show()
  _player_controller.set_process_unhandled_input(false)
  _dialogue_runner.start_dialogue("Start")


func _on_dialogue_completed():
  _dialogue_container.hide()
  _player_controller.set_process_unhandled_input(true)
