class_name Character extends GameObject

@onready var equipment_manager: EquipmentManager = $EquipmentManager
@onready var inventory: Inventory = $Inventory
@onready var ability_caster: AbilityCaster = $AbilityCaster

@export var attack_ability: Action = load("res://assets/actions/attack.tres")

func _ready() -> void:
	super._ready()
	
	if health and animator:
		health.health_changed.connect(animator.health_animation_handler)
	
	if ability_caster:
		if equipment_manager:
			ability_caster.register_equipment_manager(equipment_manager)
		else:
			ability_caster.sources = [func (): return attack_ability]
		ability_caster.update_cache()


func _on_player_world_click(pos: Vector3, col: Node3D, action: Action) -> void:
	if action and ability_caster.cached_abilities.has(action.uuid):
		var target = col if col is GameObject else null
		if ability_caster.can_cast(action.uuid, target, pos):
			ability_caster.cast_ability(action.uuid, target, pos)
		return
	
	if col is Item and equipment_manager:
		inventory.insert_item_node(col)
	
	var distance_offset = turn_agent.get_distance()
	if distance_offset <= 0.10 or not turn_agent.acting:
		return
	
	navigator.move_to_point(pos, distance_offset)
