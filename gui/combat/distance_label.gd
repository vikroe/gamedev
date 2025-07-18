extends Label

var max_value := 10.0: set = _set_max_value
var value := 0.0: set = _set_value

func _set_max_value(new_value):
	max_value = new_value
	print_text()
	
func _set_value(new_value):
	value = new_value
	print_text()
	
func print_text():
	text = "{} / {}".format([roundf(value * 10.0) / 10.0, max_value], '{}') 
