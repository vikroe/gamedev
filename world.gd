extends Node3D

@onready var region = $Region

func _ready() -> void:
	NavigationManager.current_map = region.get_navigation_map()
