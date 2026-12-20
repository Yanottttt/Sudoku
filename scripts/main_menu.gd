extends Control

var dif: int = 0


func _ready() -> void:
	dif = Settings.difficulty-2
	set_difficulty()
	get_tree().paused = false


func _on_difficulty_button_pressed() -> void:
	dif = (dif+1)%len(Settings.dif_array)
	set_difficulty()


func set_difficulty():
	%DifficultyButton.text = 'Difficulty: ' + Settings.dif_array[dif]
	Settings.difficulty = dif+2


func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file('res://scenes/game.tscn')
