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

  var base_dies: Array[int] = []
  base_dies.resize(modified_rolls)
  base_dies.fill(modified_die)

  var die_roll := Math.die_roll(base_dies, modified_offset)
  return floori(float(die_roll) * multiplier)
