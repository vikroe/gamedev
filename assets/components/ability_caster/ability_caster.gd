class_name AbilityCaster extends Node

@onready var cached_abilities: Dictionary[String, Action] = {}
var sources: Array[Callable] = []

func cast_ability(ability_name: String, target: GameObject, target_position: Vector3):
	owner.navigator.look_at_point(target_position)
	await owner.navigator.reached_target
	
	if owner.animator:
		await owner.animator.one_shot_await("ThrowOneShot")
	
	if not cached_abilities.has(ability_name):
		print(owner.name, " does not have ability ", ability_name)
		return
	
	var ability := cached_abilities[ability_name]
	ability.cast(owner, target, target_position)


func can_cast(ability_name: String, target: GameObject, target_position: Vector3) -> bool:
	if not cached_abilities.has(ability_name):
		print(owner.name, " does not have ability ", ability_name)
		return false
	
	var ability := cached_abilities[ability_name]
	return ability.can_cast(owner, target, target_position)


# Triggered by signal when any sources is updated
func update_cache():
	var update_checker := {}
	for key in cached_abilities.keys():
		update_checker.set(key, false)
	print("This is at start ", owner.name, " ", cached_abilities)
	
	for source in sources:
		var source_abilities = source.call()
		if source_abilities is Array:
			for ability in source_abilities:
				# TODO: Possible compare abilities already present to new one
				if not cached_abilities.has(ability.name):
					cached_abilities.set(ability.name, ability)
				update_checker.set(ability.name, true)
		else:
			# TODO: Possible compare abilities already present to new one
			if not cached_abilities.has(source_abilities.name):
				cached_abilities.set(source_abilities.name, source_abilities)
			update_checker.set(source_abilities.name, true)

	var updated_keys := update_checker.keys().filter(func (x): return not update_checker[x])
	for key in updated_keys:
		print(owner.name, "what why are you removing it")
		cached_abilities.erase(key)
	# TODO: Send signal that abilities were updated


## Collects abilities from different sources on the player character:
##    - equipments
##    - base actions
##    - learned actions
func collect_abilities() -> Array[Action]:
	return cached_abilities.values()
