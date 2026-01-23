class_name ActionBar extends HBoxContainer

var action_callback: Callable : set = _set_action_callback
var _character: Character = null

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


func _update_actions():
  print("updated actions")
  var actions = []
  if _character and _character.ability_caster:
    actions = _character.ability_caster.get_abilities()
    
  var hotkeys = get_children() as Array[ActionButton]
  for i in len(hotkeys):
    var child = hotkeys[i]
    
    if len(actions) > i:
      var entry = actions.get(i) as AbilityEntry
      child.action = entry
    else:
      child.action = null


func update_character(character: Character):
  if _character and _character.ability_caster:
    _character.ability_caster.updated_cache.disconnect(_update_actions)

  _character = character
  if _character and _character.ability_caster:
    _character.ability_caster.updated_cache.connect(_update_actions)

  _update_actions()


