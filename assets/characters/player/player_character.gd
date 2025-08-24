class_name Character extends GameObject


func _ready() -> void:
	super._ready()


func _on_player_world_click(input_position: Vector3, _collider: Object) -> void:
	var distance_offset = turn_agent.get_distance()
	if distance_offset <= 0.10 or not turn_agent.acting:
		return
	
	navigator.move_to_point(input_position, distance_offset)


func _deinitialize():
	if turn_agent:
		turn_agent.deinitialize()
