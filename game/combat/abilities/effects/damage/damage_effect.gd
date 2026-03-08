class_name DamageEffect extends ActionEffect


func _get_id() -> StringName:
  return &"damage"


func apply(
  _origin: GameObject,
  target: GameObject,
  _pos: Vector3,
  modifiers: Array[AbilityModifier] = []
) -> void:
  if not target or not target.health:
    return
  var throw = modified_die_roll(modifiers)
  target.health.update_health(-throw)
