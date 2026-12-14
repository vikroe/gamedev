class_name DialogueOptionButton extends Button


func _ready() -> void:
  mouse_entered.connect(_on_mouse_entered)


func _on_mouse_entered() -> void:
  if not disabled:
    grab_focus()
