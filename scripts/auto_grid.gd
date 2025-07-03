@tool
extends GridMap
class_name AutoGrid

@export var subgrid: GridMap

# Due to a silly decision the ordering is messed up
# TODO: Fix
const NEIGHBORS = [
	Vector3i(0,-1,0),
	Vector3i(0,1,0),
	Vector3i(1,0,0),
	Vector3i(0,0,1),
	Vector3i(-1,0,0),
	Vector3i(0,0,-1),
]


const HORIZONTAL_MASKS = [
	0b1111,
	0b1011,
	0b1010,
	0b1100,
	0b0100,
	0b0000,
]


const SQUARE_TILES = {
	0b000010: 0,
	0b010010: 1,
	0b110010: 2,
	0b000001: 3,
	0b010001: 4,
	0b110001: 5,
	0b010000: 6,
	0b110000: 7,
	0b111110: 8,
	0b111100: 9,
	0b111101: 10,
	0b101110: 11,
	0b101100: 12,
	0b101101: 13,
	0b111111: 14,
	0b101010: 15,
	0b101000: 16,
	0b101001: 17,
	0b000011: 18,
	0b010011: 19,
	0b101011: 20,
	0b110011: 21,
	0b101111: 22,
}

func _get_binary(value: int, length = 6):
	if length <= 0:
		return 
	
	var result = '0b'
	var offset = length + 1
	while offset != 1:
		offset -= 1
		result += str((value >> offset - 1) % 2)
	return result


func _get_mask(pos: Vector3i):
	var mask = 0x0
	var neighbor_mask = 0x1
	for n in NEIGHBORS:
		if get_cell_item(pos + n) == INVALID_CELL_ITEM:
			mask += neighbor_mask
		neighbor_mask *= 2
	print(_get_binary(mask))
	return mask


# TODO: This should be improved to not have hardcoded tileset naming convention
func _get_rotated_tile(mask):
	var horizontal_mask = mask / 4
	var vertical_mask = mask % 4
	var orientation = 0

	var attempts = 0
	while horizontal_mask not in HORIZONTAL_MASKS:
		attempts += 1
		if attempts >= 4:
			print("Could not find appropriate base mask for mask %s" % _get_binary(mask))
			break
		orientation += 1
		horizontal_mask = ((horizontal_mask << 1) | (horizontal_mask >> 3)) % (2**4)
	
	var final_mask = horizontal_mask * 4 | vertical_mask
	match orientation:
		0: return [final_mask, 10]
		1: return [final_mask, 22]
		2: return [final_mask, 0]
		3: return [final_mask, 16]


func _set_subgrid_tile(pos: Vector3i):
	var raw_mask = _get_mask(pos)
	print("binary raw mask ",_get_binary(raw_mask))

	var mask = _get_rotated_tile(raw_mask)
	print("binary rotated mask",_get_binary(mask[0]))
	subgrid.set_cell_item(pos, SQUARE_TILES[mask[0]], mask[1])


func _editor_set_subgrid_tile(pos: Vector3i, item: int):
	if item == INVALID_CELL_ITEM:
		subgrid.set_cell_item(pos, INVALID_CELL_ITEM)
	else:
		_set_subgrid_tile(pos)
	for n in NEIGHBORS:
		if get_cell_item(pos + n) != INVALID_CELL_ITEM:
			_set_subgrid_tile(pos + n)


# Overriding the native method so that we can use the autogrid code in editor
@warning_ignore("native_method_override")
func set_cell_item( pos: Vector3i, item: int, orientation: int = 0 ):
	super.set_cell_item(pos, item, orientation)

	if Engine.is_editor_hint():
		_editor_set_subgrid_tile(pos, item)

func _ready() -> void:
	subgrid = $Subgrid
