class_name Health extends Node

signal dies
signal health_changed

@export var max_health := 12
@export var current_health := 12

func update_health(change: int):
	var new_health := current_health + change
	current_health = mini(max_health, maxi(new_health, 0))
	
	# Emit signals and handle death
	health_changed.emit(current_health)
	if current_health == 0:
		dies.emit()
		_die()


func _die():
	owner.queue_free()
