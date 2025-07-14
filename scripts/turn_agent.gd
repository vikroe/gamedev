extends Node3D
class_name TurnAgent

signal turn_started

@export var base_initiative = 0

func calculate_order(offset: int):
	return randf_range(1, 20) + base_initiative + offset
