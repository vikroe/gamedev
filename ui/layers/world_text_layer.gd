class_name WorldTextLayer extends CanvasLayer

@onready var cursor_label: CursorLabel = $CursorLabel


func _ready() -> void:
  Signals.safe_connect(WorldEvents.new_hover, cursor_label.on_new_hover)
