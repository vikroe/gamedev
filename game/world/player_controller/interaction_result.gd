class_name InteractionResult extends RefCounted

enum Type { NONE, MOVE, ITEM_PICKUP, BIN_OPEN, ABILITY, SPEAK }

var type: Type = Type.NONE
var collider: Node3D
var target_position: Vector3 = Vector3.INF
var nav_target: Vector3 = Vector3.INF
var min_distance: float = 0.0
var max_distance: float = 0.0
var needs_nav_query: bool = false

var ability_id: String
var ability_target: GameObject
