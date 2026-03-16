class_name ActionBar extends HBoxContainer

signal action_button_hovered(entry: AbilityEntry, position: Vector2)
signal action_button_unhovered(entry: AbilityEntry)

var action_callback: Callable:
  set = _set_action_callback
var _character: GameObject


func _ready():
  var children = get_children() as Array[ActionButton]
  for child in children:
    Signals.safe_connect(child.action_button_hovered, action_button_hovered.emit)
    Signals.safe_connect(child.action_button_unhovered, action_button_unhovered.emit)


## Handle reconnecting the signals of child buttons
func _set_action_callback(new_callback: Callable) -> void:
  var children = get_children() as Array[ActionButton]
  for child in children:
    if action_callback.is_valid() and action_callback != null:
      Signals.safe_disconnect(child.action_selected, action_callback)
    if new_callback != null:
      Signals.safe_connect(child.action_selected, new_callback)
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


func update_character(character: GameObject):
  if _character and _character.ability_caster:
    Signals.safe_disconnect(_character.ability_caster.cache_updated, _update_actions)
  _character = character
  if _character and _character.ability_caster:
    Signals.safe_connect(_character.ability_caster.cache_updated, _update_actions)
  _update_actions()
