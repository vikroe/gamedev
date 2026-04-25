class_name DialogueOptionButton extends LinkButton

var _option_text: String = ""


func set_option_text(new_text: String) -> void:
  _option_text = new_text
  _refresh()


func _enter_tree() -> void:
  _refresh()


func _refresh() -> void:
  if not is_inside_tree():
    return
  text = "%d. %s" % [get_index() - 1, _option_text]
