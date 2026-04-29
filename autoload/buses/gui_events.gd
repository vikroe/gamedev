@warning_ignore_start("unused_signal")
extends Node

signal dialog_open_requested(source: Node3D, flag: DialogLayer.ContextType)
signal dialog_close_requested(source: Node3D, flag: DialogLayer.ContextType)

signal tooltip_requested(source: Control, position: Vector2)
signal tooltip_cleared(source: Control)
