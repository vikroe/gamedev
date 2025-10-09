class_name ActionButton extends TextureRect

signal action_selected(action: Action)

@export var action: Action = null: set = _set_action
@export var disabled := true : set = _set_disabled

@onready var button: TextureButton = $Button

func _set_action(new_action: Action) -> void:
	if new_action != null:
		button.texture_normal = null
		disabled = false
	if new_action == null:
		if action.icon != null:
			button.texture_normal = action.icon
		disabled = true
	action = new_action


func _set_disabled(new_disabled: bool) -> void:
	button.disabled = new_disabled
	disabled = new_disabled


func _ready():
	button.pressed.connect(_on_pushed)


func _on_pushed() -> void:
	if action != null and not disabled:
		action_selected.emit(action)
