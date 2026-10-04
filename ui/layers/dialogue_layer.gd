class_name DialogueLayer extends Control

@onready var _dialogue_container: PanelContainer = $DialogueContainer
@onready var _line_presenter: YarnLinePresenter = $DialogueContainer/MarginContainer/LinePresenter
@onready
var _options_presenter: YarnOptionsPresenter = $DialogueContainer/MarginContainer/OptionsPresenter


func _ready():
  _dialogue_container.hide()


func setup(dialogue_manager: DialogueManager):
  Signals.safe_connect(dialogue_manager.dialogue_started, _dialogue_container.show)
  Signals.safe_connect(dialogue_manager.dialogue_completed, _dialogue_container.hide)

  dialogue_manager.add_presenter(_line_presenter)
  dialogue_manager.add_presenter(_options_presenter)
