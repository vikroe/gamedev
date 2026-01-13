@tool
class_name Action extends ResourceWithUUID

@export var icon: Texture2D = null
@export var name: String = ""
@export var effects: Array[ActionEffect] = []
@export var animation: Array[Variant] = []
@export var max_distance: float = 10.0
@export var target_type := Globals.AbilityTargetType.SINGLE
@export var projectile : ProjectileData = null