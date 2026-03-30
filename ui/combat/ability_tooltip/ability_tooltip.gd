class_name AbilityTooltip extends PanelContainer

var _entry: AbilityEntry
var _anchor: Vector2

@onready var _name_label: Label = $MarginContainer/VBoxContainer/NameLabel
@onready var _ap_label: Label = $MarginContainer/VBoxContainer/APLabel
@onready var _target_label: Label = $MarginContainer/VBoxContainer/TargetLabel
@onready var _effects_list: VBoxContainer = $MarginContainer/VBoxContainer/EffectsList


func _ready():
  mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
  visible = false


func show_tooltip(entry: AbilityEntry, pos: Vector2, modifiers: Array[AbilityModifier] = []):
  if entry == _entry:
    return
  _entry = entry

  if not _entry:
    visible = false
    return
  _name_label.text = _entry.action.name
  _ap_label.text = str(entry.action.action_point_cost) + " AP"
  _target_label.text = _target_type_to_string(_entry.action.target_type)
  _populate_effects(_entry, modifiers)

  _anchor = pos
  visible = true
  _reposition.call_deferred()


func _reposition() -> void:
  global_position = Vector2(_anchor.x - size.x / 2.0, _anchor.y - size.y - 4)


func hide_tooltip(entry: AbilityEntry):
  if entry != _entry:
    return
  visible = false
  _entry = null


func _target_type_to_string(target_type: Globals.AbilityTargetType) -> String:
  match target_type:
    Globals.AbilityTargetType.AREA:
      return "Area"
    Globals.AbilityTargetType.ENTITY:
      return "Single living target"
    Globals.AbilityTargetType.SELF:
      return "Targets self"
    Globals.AbilityTargetType.SINGLE:
      return "Any single target"
  return "Unknown target"


func _populate_effects(entry: AbilityEntry, modifiers: Array[AbilityModifier]):
  if _effects_list.get_child_count() > 0:
    var children := _effects_list.get_children()
    for child in children:
      child.queue_free()

  var effects: Array[ActionEffect] = entry.action.effects
  for effect in effects:
    var effect_label := Label.new()
    var filtered := AbilityCaster.filter_modifiers(effect, modifiers)
    effect_label.text = effect.modified_die_roll_string(filtered)
    _effects_list.add_child(effect_label)
