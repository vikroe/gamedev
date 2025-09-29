extends Label

var precision = 0
var max_value := 10.0: set = _set_max_value
var value := 0.0: set = _set_value

func _set_max_value(new_value: float):
	max_value = new_value
	print_text()
	
func _set_value(new_value: float):
	value = new_value
	print_text()
	
func print_text():
	var magnitude = 10 ^ precision
	text = "{} / {}".format(
		[roundf(value * magnitude) / magnitude, max_value],
		'{}'
	) 
