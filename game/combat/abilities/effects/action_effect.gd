@abstract
class_name ActionEffect extends Resource

@export var die: int
@export var rolls: int
@export var offset: int

var id: StringName:
  get:
    return _get_id()

@abstract func _get_id() -> StringName

@abstract func apply(
  origin: GameObject,
  target: GameObject,
  target_position: Vector3,
  modifiers: Array[AbilityModifier] = []
) -> void


func modified_die_roll(modifiers: Array[AbilityModifier]) -> int:
  var params := _apply_modifiers(modifiers)
  var base_dies: Array[int] = []
  base_dies.resize(params.rolls)
  base_dies.fill(params.die)
  var die_roll := Math.die_roll(base_dies, params.offset)
  return floori(float(die_roll) * params.multiplier)


func modified_die_roll_string(modifiers: Array[AbilityModifier]) -> String:
  var params := _apply_modifiers(modifiers)
  var result := "%dd%d" % [params.rolls, params.die]
  if params.offset > 0:
    result += " + %d" % params.offset
  elif params.offset < 0:
    result += " - %d" % -params.offset
  if params.multiplier != 1.0:
    result = "(%s) x%s" % [result, String.num(params.multiplier).trim_suffix(".0")]
  return result


func _apply_modifiers(modifiers: Array[AbilityModifier]) -> Dictionary:
  var modified_die := die
  var modified_rolls := rolls
  var modified_offset := offset
  var multiplier := 1.0

  # The modifiers need to be sorted properly before entering this loop
  for mod in modifiers:
    match mod.type:
      Globals.ModifiedStat.DIE:
        modified_die = mod.value
      Globals.ModifiedStat.ADDEND:
        modified_offset += mod.value
      Globals.ModifiedStat.MULTIPLIER:
        multiplier *= mod.value
      Globals.ModifiedStat.ROLL:
        modified_rolls += mod.value

  return {
    die = modified_die, rolls = modified_rolls, offset = modified_offset, multiplier = multiplier
  }
