class_name ActionBar extends HBoxContainer

var action_callback: Callable : set = _set_action_callback

## Handle reconnecting the signals of child buttons
## honestly pretty unnecessary
func _set_action_callback(new_callback: Callable) -> void:
	var children = get_children() as Array[ActionButton]
	for child in children:
		if action_callback.is_valid() and action_callback != null:
			if child.action_selected.is_connected(action_callback):
				child.action_selected.disconnect(action_callback)
		
		if new_callback != null:
			child.action_selected.connect(new_callback)
	action_callback = new_callback


func update_action_bar(character: Character):
	var actions = character.ability_caster.collect_abilities() if character != null else []
	var children = get_children() as Array[ActionButton]
	for i in len(children):
		var child = children[i]
		var action = actions[i] if len(actions) > i else null
		
		child.action = action
