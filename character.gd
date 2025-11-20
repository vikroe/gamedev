class_name Character extends GameObject

@onready var equipmentManager: EquipmentManager = $EquipmentManager
@onready var ability_caster: AbilityCaster = $AbilityCaster

@export var attack_ability: Action = load("res://assets/actions/attack.tres")

func _ready() -> void:
	super._ready()
	
	if health and animator:
		health.health_changed.connect(animator.health_animation_handler)
	
	if equipmentManager and ability_caster:
		ability_caster.sources = [
				equipmentManager.get_attack_ability,
				equipmentManager.get_equipment_abilities,
			]
		equipmentManager.updated_equipment.connect(ability_caster.update_cache)
	if not equipmentManager and ability_caster:
		ability_caster.sources = [func (): return attack_ability]
	
	if ability_caster:
		ability_caster.update_cache()


func _on_player_world_click(pos: Vector3, col: Node3D, action: Action) -> void:
	if action and ability_caster.cached_abilities.has(action.name):
		var target = col if col is GameObject else null
		if ability_caster.can_cast(action.name, target, pos):
			ability_caster.cast_ability(action.name, target, pos)
		return
	
	if col is Item and equipmentManager:
		print(col, ", data: ", col.data)
		equipmentManager.equip(col.data, col, EquipmentManager.EquipmentSlot.WEAPON)
	
	var distance_offset = turn_agent.get_distance()
	if distance_offset <= 0.10 or not turn_agent.acting:
		return
	
	navigator.move_to_point(pos, distance_offset)
