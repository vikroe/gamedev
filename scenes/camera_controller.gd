extends Node3D

signal camera_zoomed

@onready var camera = $Path3D/PathFollow3D/Camera3D
@onready var progress = $Path3D/PathFollow3D
@onready var focus = $FocalPoint

@export var change_speed := 1.0
@export var change_amount := 0.08

var target_progress = 0.20

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		if target_progress != 0.0:
			target_progress = max(target_progress - change_amount, 0.0)
	if event.is_action_pressed("zoom_out"):
		if target_progress != 1.0:
			target_progress = min(target_progress + change_amount, 1.0)

func _physics_process(delta: float) -> void:
	var current_progress = progress.progress_ratio
	if abs(target_progress - current_progress) > 0.001:
		print(target_progress, " ", current_progress)
		var diff = target_progress - current_progress
		current_progress += roundf(sign(diff) * change_speed * delta * 100)/100
		var new_diff = target_progress - current_progress
		if abs(new_diff) > abs(diff) or sign(diff) != sign(new_diff):
			current_progress = target_progress
		progress.progress_ratio = current_progress
		camera.look_at(focus.global_position)
		camera_zoomed.emit()
