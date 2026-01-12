class_name AbilityCaster extends Node

signal updated_cache

@onready var cached_abilities: Dictionary[String, Action] = {}
var sources: Array[Callable] = []

func cast_ability(ability_id: String, target: GameObject, target_position: Vector3):
	owner.navigator.look_at_point(target_position)
	await owner.navigator.reached_target
	
	if owner.animator:
		await owner.animator.one_shot_await("ThrowOneShot")
	
	if not cached_abilities.has(ability_id):
		push_warning(owner.name, " does not have ability ", ability_id)
		return
	
	var ability := cached_abilities[ability_id]
	ability.cast(owner, target, target_position)


func can_cast(ability_id: String, target: GameObject, target_position: Vector3) -> bool:
	if not cached_abilities.has(ability_id):
		push_warning(owner.name, " does not have ability ", ability_id)
		return false
	
	var ability := cached_abilities[ability_id]
	return ability.can_cast(owner, target, target_position)


func register_equipment_manager(manager: EquipmentManager):
	sources = [
		manager.get_attack_ability,
		manager.get_equipment_abilities,
	]
	manager.equipment_updated.connect(update_cache)


# Triggered by signal when any sources is updated
func update_cache():
	var update_checker := {}
	for key in cached_abilities.keys():
		update_checker.set(key, false)
	print("This is at start ", owner.name, " ", cached_abilities)
	
	for source in sources:
		var source_abilities = source.call()
		print(source, " ", source_abilities)
		if source_abilities is Array:
			for ability in source_abilities:
				print("source: ", source, ", ability; ", ability)
				# TODO: Possible compare abilities already present to new one
				if not cached_abilities.has(ability.uuid):
					print("already present")
					cached_abilities.set(ability.uuid, ability)
				update_checker.set(ability.uuid, true)
		else:
			# TODO: Possible compare abilities already present to new one
			if not cached_abilities.has(source_abilities.uuid):
				cached_abilities.set(source_abilities.uuid, source_abilities)
			update_checker.set(source_abilities.uuid, true)

	var updated_keys := update_checker.keys().filter(func (x): return not update_checker[x])
	for key in updated_keys:
		cached_abilities.erase(key)
	updated_cache.emit()


## Collects abilities from different sources on the player character:
##    - equipments
##    - base actions
##    - learned actions
func collect_abilities() -> Array[Action]:
	return cached_abilities.values()
