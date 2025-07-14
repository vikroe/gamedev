extends ProgressBar

func on_player_travelled_distance(new_distance: float):
	var distance = ceil(new_distance * 10) / 10
	$DistanceLabel.value = distance
	value = distance
