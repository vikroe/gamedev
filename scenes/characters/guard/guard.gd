class_name Guard extends Character

@onready var debug_point: DebugPoint = $DebugPoint

# This will be implemented for when the guard is out of combat
@export var patrol_path: Path3D = null
@export var target: GameObject
@export var max_fire_distance := 10.0

func _ready():
	super._ready()
	turn_agent.turn_started.connect(_combat_turn)
	target.health.dies.connect(_unset_target)


func _unset_target():
	target = null


# it works! and it works pretty fast!
func check_firing_pos_score(pos: Vector3, distance: float) -> float:
	var can_fire = ability_caster.can_cast_from_position(attack_ability, pos, target, target.origin)
	return turn_agent.max_distance - distance if can_fire else -INF


func _find_combat_ability(ability: AbilityEntry):
	if ability.action.role == Globals.AbilityRole.WEAPON_ATTACK:
		return true
	return false


func _combat_turn():
	# TODO: First I would like to find the target, for now preselected is ok
	if target == null:
		# Stop the game for now if player is killed
		return
	

	var attacks := ability_caster.find_abilities(_find_combat_ability)
	var attack := attacks[0]

	# Second find best position next to target (the closest to guard)
	var sampler = NavigationManager.sampler
	var region := await NavigationManager.get_navigation_region(position)
	var node = sampler.closest_node_in_region(region, position)
	var pos = sampler.bfs(node, turn_agent.max_distance, check_firing_pos_score)
	
	if pos == Vector3.INF:
		var neighbors = await NavigationManager.find_neighbors(position, target.global_position, target.navigation_agent.radius + navigation_agent.radius)
		if neighbors.is_empty():
			# TODO: Act if can't find target
			print("Did not find a suitable position")
			turn_agent.end_turn()
		var target_point = NavigationManager.get_closest_point(position, neighbors)
		navigator.move_to_point(target_point, turn_agent.max_distance, false)
	else:
		navigator.move_to_point(pos, turn_agent.max_distance, false)
	
	# TODO: Check stuck condition
	await navigator.reached_target
	
	if ability_caster.can_cast(attack.id, target, target.origin):
		ability_caster.cast_ability(attack.id, target, target.origin)
	
	turn_agent.end_turn()
