class_name ActionBar extends PanelContainer

var action_callback: Callable:
  set = _set_action_callback
var _character: GameObject

@onready var action_buttons: GridContainer = $MarginContainer/HBoxContainer/ActionButtons
@onready var health_bar: ExtendedProgressBar = $MarginContainer/HBoxContainer/HealthBar


## Handle reconnecting the signals of child buttons
func _set_action_callback(new_callback: Callable) -> void:
  var children = action_buttons.get_children() as Array[ActionButton]
  for child in children:
    if action_callback.is_valid() and action_callback != null:
      Signals.safe_disconnect(child.action_selected, action_callback)
    if new_callback != null:
      Signals.safe_connect(child.action_selected, new_callback)
  action_callback = new_callback


func _update_actions():
  var actions = []
  if _character and _character.ability_caster:
    actions = _character.ability_caster.get_abilities()
  var hotkeys = action_buttons.get_children() as Array[ActionButton]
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

  if _character and _character.health:
    var health := _character.health
    health_bar.initialize(health.max_health, health.current_health, health.health_changed)
