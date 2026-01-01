class_name Character extends GameObject

@onready var equipment_manager: EquipmentManager = $EquipmentManager
@onready var inventory: Inventory = $Inventory
@onready var ability_caster: AbilityCaster = $AbilityCaster

@export var attack_ability: Action = load("res://assets/actions/attack.tres")

func _ready() -> void:
	super._ready()
	
	if health and animator:
		health.health_changed.connect(animator.health_animation_handler)
	
	if equipment_manager and ability_caster:
		ability_caster.sources = [
				equipment_manager.get_attack_ability,
				equipment_manager.get_equipment_abilities,
			]
		equipment_manager.equipment_updated.connect(ability_caster.update_cache)
	if not equipment_manager and ability_caster:
		ability_caster.sources = [func (): return attack_ability]
	
	if ability_caster:
		ability_caster.update_cache()


func _on_player_world_click(pos: Vector3, col: Node3D, action: Action) -> void:
	if action and ability_caster.cached_abilities.has(action.name):
		var target = col if col is GameObject else null
		if ability_caster.can_cast(action.name, target, pos):
			ability_caster.cast_ability(action.name, target, pos)
		return
	
	if col is Item and equipment_manager:
		inventory.insert_item_node(col)
	
	var distance_offset = turn_agent.get_distance()
	if distance_offset <= 0.10 or not turn_agent.acting:
		return
	
	navigator.move_to_point(pos, distance_offset)
