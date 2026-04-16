class_name DialogueLayer extends CanvasLayer

var _dialogue_runner: YarnDialogueRunner

@onready var line_presenter: YarnLinePresenter = $LinePresenter
@onready var options_presenter: YarnOptionsPresenter = $OptionsPresenter


func setup(dialogue_runner: YarnDialogueRunner):
  _dialogue_runner = dialogue_runner

  dialogue_runner.add_presenter(line_presenter)
  dialogue_runner.add_presenter(options_presenter)


func start_dialogue():
  _dialogue_runner.start_dialogue("Start")
