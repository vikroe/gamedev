class_name DamageEffect extends ActionEffect

@export var dice: Array[int] = [6]
@export var modifier: int = 0


func apply(_o: GameObject, target: GameObject, _pos: Vector3):
  if not target or not target.health:
    return
  var throw = Math.die_roll(dice, modifier)
  target.health.update_health(-throw)
