extends Node

signal color_changed(color: Color)

const OUTLINE_MASK_LAYER := 20

var outlined_object: Node3D:
  set = _set_outlined_object

var _masked_visuals: Array[VisualInstance3D] = []
var _previous_mask_values: Dictionary = {}
var _current_color: Color = Color.BLACK


func _ready() -> void:
  Signals.safe_connect(WorldEvents.new_hover, _set_outlined_object)
  color_changed.emit(_current_color)


func _set_outlined_object(new_object: Node3D) -> void:
  if outlined_object == new_object:
    return

  _clear_mask()
  outlined_object = new_object
  if not outlined_object or not is_instance_valid(outlined_object):
    return

  if new_object is GameObject:
    Signals.safe_connect(outlined_object.tree_exited, _on_outlined_object_tree_exited)

  var new_color = _get_object_color(outlined_object)
  if new_color != _current_color:
    _current_color = new_color
    color_changed.emit(_current_color)

  _masked_visuals = _collect_visual_instances(outlined_object)
  for visual in _masked_visuals:
    _previous_mask_values[visual] = visual.get_layer_mask_value(OUTLINE_MASK_LAYER)
    visual.set_layer_mask_value(OUTLINE_MASK_LAYER, true)


func _on_outlined_object_tree_exited() -> void:
  _clear_mask()
  outlined_object = null


func _clear_mask() -> void:
  if outlined_object and is_instance_valid(outlined_object):
    Signals.safe_disconnect(outlined_object.tree_exited, _on_outlined_object_tree_exited)

  for visual in _masked_visuals:
    if not is_instance_valid(visual):
      continue
    var previous_enabled = _previous_mask_values.get(visual, false)
    visual.set_layer_mask_value(OUTLINE_MASK_LAYER, previous_enabled)

  _masked_visuals.clear()
  _previous_mask_values.clear()


func _collect_visual_instances(root: Node) -> Array[VisualInstance3D]:
  var result: Array[VisualInstance3D] = []
  result.assign(root.find_children("*", "VisualInstance3D"))
  return result


func _get_object_color(object: Node3D) -> Color:
  if object is Item or object is Bin:
    return Globals.ITEM_OUTLINE
  elif object is GameObject:
    match Game.relationship_with(object.faction):
      Globals.FactionRelationship.ALLY:
        return Globals.ALLY_OUTLINE
      Globals.FactionRelationship.ENEMY:
        return Globals.ENEMY_OUTLINE
      Globals.FactionRelationship.NEUTRAL:
        return Globals.NEUTRAL_OUTLINE

  return Color.BLACK
