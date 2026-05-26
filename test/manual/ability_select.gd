extends OptionButton

const ABILITIES = preload("res://game/combat/abilities/ability_registry.tres")


func _ready() -> void:
  var ability_dict := ABILITIES.load_all_blocking()
  var names = ability_dict.keys()

  for i in len(names):
    add_item(names[i], i)
