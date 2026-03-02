class_name ActionButton extends TextureButton

signal action_selected(action: AbilityEntry)

var action: AbilityEntry = null:
  set = _set_action


func _set_action(new_action: AbilityEntry) -> void:
  if new_action != null:
    if new_action.action.icon != null:
      texture_normal = new_action.action.icon
    disabled = false
  if new_action == null:
    texture_normal = load("res://ui/common/action_button/action_button.png")
    disabled = true
  action = new_action


func _ready():
  pressed.connect(_on_pushed)


func _on_pushed() -> void:
  if action != null and not disabled:
    action_selected.emit(action)
