class_name DialogueOptionButton extends Button

var _original_text = ""


func _ready() -> void:
  mouse_entered.connect(_on_mouse_entered)
  focus_exited.connect(_on_focus_exited)
  focus_entered.connect(_on_focus_entered)


func _on_mouse_entered() -> void:
  if not disabled:
    grab_focus()


func _on_focus_exited():
  text = _original_text


func _on_focus_entered():
  _original_text = text
  text = "[u]" + text + "[/u]"
