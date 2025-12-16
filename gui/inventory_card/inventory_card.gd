class_name InventoryCard extends Control

var _dragging := false
var _dragging_offset := Vector2.ZERO
var _inventory: Array[InventoryRow] = []

@onready var close_button: Button = $Background/Margins/OuterContainer/NavBar/CloseButton
@onready var inner_container: VBoxContainer = $Background/Margins/OuterContainer/InnerBackground/InnerContainer

var _item_row = preload("res://gui/inventory_card/inventory_row.tscn")

var player: PlayerController = null: set = _set_player

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			_dragging = true
			_dragging_offset = get_global_mouse_position()
		else:
			_dragging = false
		accept_event()
	
	elif _dragging and event is InputEventMouseMotion:
		global_position += get_global_mouse_position() - _dragging_offset
		_dragging_offset = get_global_mouse_position()
		accept_event()


func _set_player(new_player: PlayerController):
	player = new_player
	var character = player.current_character
	if character and character.inventory:
		var items = character.inventory.items
		var stacks = character.inventory.item_stacks
		print(items)
		# Rewrite the items
		for i in len(items):
			if i < len(_inventory):
				_inventory[i].set_labels(items[i], stacks[i])
			else:
				_add_row(items[i], stacks[i])
		## Remove extra rows if they are no longer needed
		#if len(items) < len(_inventory):
			#for 

func _add_row(item: ItemData, stack: int):
	var row = _item_row.instantiate() as InventoryRow
	inner_container.add_child(row)
	_inventory.push_back(row)
	row.set_labels(item, stack)
