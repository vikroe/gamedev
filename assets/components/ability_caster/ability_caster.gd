class_name AbilityCaster extends Node

@export var cached_abilities: Dictionary[String, Action] = {}

func cast_ability(ability_name: String, target: GameObject, target_position: Vector3):
	if cached_abilities.has(ability_name):
		var ability := cached_abilities[ability_name]
		ability.apply(owner, target, target_position)
	else:
		print(owner.name, " does not have ability ", ability_name)

#func can_cast(ability_name: String, target: GameObject, target_position: Vector3) -> bool:
	#if cached_abilities.has(ability_name):
		#var ability := cached_abilities[ability_name]
		#return ability.can_cast()
	#else:
		#printerr(owner.name, " does not have ability ", ability_name)

## Collects abilities from different sources on the player character:
##    - equipments
##    - base actions
##    - learned actions
func collect_abilities() -> Array[Action]:
	return cached_abilities.values()
