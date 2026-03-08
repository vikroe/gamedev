class_name HealEffect extends ActionEffect


func _get_id() -> StringName:
  return &"heal"


func apply(
  _o: GameObject, target: GameObject, _pos: Vector3, modifiers: Array[AbilityModifier] = []
):
  if not target or not target.health:
    return
  var throw = modified_die_roll(modifiers)
  target.health.update_health(throw)
