class_name ActionButton extends TextureButton

signal action_selected(action: AbilityEntry)
signal action_button_hovered(entry: AbilityEntry, position: Vector2)
signal action_button_unhovered(entry: AbilityEntry)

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
  mouse_entered.connect(_on_mouse_entered)
  mouse_exited.connect(_on_mouse_exited)


func _on_pushed() -> void:
  if action != null and not disabled:
    action_selected.emit(action)


func _on_mouse_entered() -> void:
  if action != null and not disabled:
    action_button_hovered.emit(action, global_position + Vector2(size.x / 2.0, 0))


func _on_mouse_exited() -> void:
  if action != null and not disabled:
    action_button_unhovered.emit(action)
