class_name Helpers extends VBoxContainer

@onready var _track_button: Button = $Track

func setup(player: PlayerController) -> void:
  if not Utils.node_exists(player):
    return
  
  Signals.safe_connect(_track_button.button_up, player.controller.track_current_character)