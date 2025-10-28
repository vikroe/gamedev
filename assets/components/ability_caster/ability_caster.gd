class_name AbilityCaster extends Node

@export var cached_abilities: Dictionary[String, Action] = {}

func cast_ability(ability_name: String, target: GameObject, target_position: Vector3):
	owner.navigator.look_at_point(target_position)
	await owner.navigator.reached_target
	
	if "animator" in owner:
		await owner.animator.one_shot_await("ThrowOneShot")
	
	if not cached_abilities.has(ability_name):
		print(owner.name, " does not have ability ", ability_name)
	
	var ability := cached_abilities[ability_name]
	ability.launch_projectile(owner, target, target_position)


func can_cast(ability_name: String, target: GameObject, target_position: Vector3) -> bool:
	if not cached_abilities.has(ability_name):
		print(owner.name, " does not have ability ", ability_name)
		return false
	
	var ability := cached_abilities[ability_name]
	return ability.can_cast(owner, target, target_position)


## Collects abilities from different sources on the player character:
##    - equipments
##    - base actions
##    - learned actions
func collect_abilities() -> Array[Action]:
	return cached_abilities.values()
