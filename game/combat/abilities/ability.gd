class_name Ability extends Resource

@export var role: Globals.AbilityRole
@export var target_type := Globals.AbilityTargetType.SINGLE
@export var icon: Texture2D = null
@export var name: String = ""
@export var max_distance: float = 10.0
@export var projectile: ProjectileData = null
@export var effects: Array[ActionEffect] = []
@export var animation: StringName
@export var action_point_cost: int = 1
