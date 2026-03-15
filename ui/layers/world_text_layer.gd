class_name WorldTextLayer extends CanvasLayer

@onready var cursor_label: CursorLabel = $CursorLabel


func setup(player_controller: PlayerController):
  if player_controller:
    Signals.safe_connect(player_controller.new_hover, cursor_label.on_new_hover)
