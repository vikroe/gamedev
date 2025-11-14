class_name Character extends GameObject

@onready var animator: Animator = $Animator

@export var attack_ability: Action = preload("res://assets/actions/attack.tres")

func _ready() -> void:
	super._ready()
	health.health_changed.connect(animator.health_animation_handler)


func _on_player_world_click(pos: Vector3, col: Node3D, action: Action) -> void:
	if action and ability_caster.cached_abilities.has(action.name):
		var target = col if col is GameObject else null
		if ability_caster.can_cast(action.name, target, pos):
			ability_caster.cast_ability(action.name, target, pos)
		return
	
	var distance_offset = turn_agent.get_distance()
	if distance_offset <= 0.10 or not turn_agent.acting:
		return
	
	navigator.move_to_point(pos, distance_offset)
