extends Control

@onready var sudoku_container: GridContainer = %SudokuContainer
@onready var input_container: HBoxContainer = %InputContainer

var game_grid: Array
var puzzle: Array
var solution_grid: Array
var solution_count: int
var selected_button: Vector2
var selected_button_answer: int
var health: int = 3
var time: float

const SUDOKU_BUTTON = preload('uid://blexrest3gjme')
const GRID_SIZE: int = 9

func _ready() -> void:
	get_tree().paused = false
	sudoku_container.columns = GRID_SIZE
	init_game()
	%DifLabel.text = Settings.dif_array[Settings.difficulty-2]


func _physics_process(delta: float) -> void:
	time += delta
	var seconds: int = int(time) % 60
	@warning_ignore('integer_division')
	var minutes: int = int(time) / 60
	%TimeLabel.text = str(minutes).pad_zeros(2) + ':' + str(seconds).pad_zeros(2)


func init_game():
	_create_empty_grid()
	_fill_grid(solution_grid)
	_create_puzzle(Settings.difficulty)
	_populate_sudoku_grid()
	_populate_input_grid()


func is_valid(grid: Array, row: int, column: int, num: int):
	return num not in grid[row] and num not in get_column(grid, column) and num not in get_subgrid(grid, row, column)


func get_column(grid: Array, column: int):
	var column_list: Array
	
	for i in range(GRID_SIZE):
		column_list.append(grid[i][column])
	
	return column_list


func get_subgrid(grid: Array, row: int, column: int):
	var subgrid: Array
	@warning_ignore('integer_division')
	var start_row = (row / 3) * 3
	@warning_ignore('integer_division')
	var start_column = (column / 3) * 3
	
	for r in range(start_row, start_row + 3):
		for c in range(start_column, start_column + 3):
			subgrid.append(grid[r][c])
	
	return subgrid


func _fill_grid(grid_object: Array):
	for i in range(GRID_SIZE):
		for j in range(GRID_SIZE):
			if grid_object[i][j] == 0:
				var numbers = range(1, GRID_SIZE+1)
				numbers.shuffle()
				for num in numbers:
					if is_valid(grid_object, i, j, num):
						grid_object[i][j] = num
						if _fill_grid(grid_object):
							return true
						grid_object[i][j] = 0
				return false
	return true


func _create_empty_grid():
	solution_grid.clear()
	for i in range(GRID_SIZE):
		var row: Array
		for j in range(GRID_SIZE):
			row.append(0)
		solution_grid.append(row)


func _populate_input_grid():
	for child in input_container.get_children(): child.queue_free()
	
	for i in range(9):
		var new_event: InputEventKey = InputEventKey.new()
		var button: Button = SUDOKU_BUTTON.instantiate()
		var num: int = i+1
		
		@warning_ignore('int_as_enum_without_cast')
		new_event.keycode = KEY_0+num
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
		button.text = str(num)
		input_container.add_child(button)
		button.pressed.connect(_on_input_button_pressed.bind(num))
		button.shortcut = Shortcut.new()
		button.shortcut.events.append(new_event)
		
		if has_number(num):
			button.hide()

func _populate_sudoku_grid():
	for child in sudoku_container.get_children(): child.queue_free()
	
	for i in range(GRID_SIZE):
		var row: Array
		for j in range(GRID_SIZE):
			row.append(create_button(Vector2(i, j)))
		game_grid.append(row)


func _create_puzzle(difficulty: float):
	puzzle = solution_grid.duplicate(true)
	var removals = difficulty * 10
	
	while removals > 0:
		var row = randi_range(0, GRID_SIZE-1)
		var column = randi_range(0, GRID_SIZE-1)
		if puzzle[row][column] != 0:
			var temp = puzzle[row][column]
			puzzle[row][column] = 0
			if not has_unique_solution(puzzle):
				puzzle[row][column] = temp
			else:
				removals -= 1


func has_unique_solution(puzzle_grid: Array):
	solution_count = 0
	try_to_solve_grid(puzzle_grid)
	return solution_count == 1


func try_to_solve_grid(puzzle_grid):
	for row in range(GRID_SIZE):
		for column in range(GRID_SIZE):
			if puzzle_grid[row][column] == 0:
				for num in range(1, 10):
					if is_valid(puzzle_grid, row, column, num):
						puzzle_grid[row][column] = num
						try_to_solve_grid(puzzle_grid)
						puzzle_grid[row][column] = 0
				return
	solution_count += 1
	if solution_count > 1:
		return


func set_button_color(pos: Vector2, button: Button):
	@warning_ignore('integer_division')
	button.modulate = Color.ANTIQUE_WHITE if (int(pos.x)/3 + int(pos.y)/3) % 2 == 0 else Color.WHITE


func create_button(pos: Vector2):
	var button: Button = SUDOKU_BUTTON.instantiate()
	var num: int = puzzle[pos.x][pos.y]
	
	set_button_color(pos, button)
	
	if num:
		button.text = str(num)
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
	else:
		button.text = ''
	
	sudoku_container.add_child(button)
	button.focus_entered.connect(_on_sudoku_button_pressed.bind(pos))
	return button


func _on_sudoku_button_pressed(pos: Vector2):
	if input_container.get_child(0).disabled:
		set_disabled_buttons(false)
	selected_button = pos


func _on_input_button_pressed(num: int):
	var button: Button = game_grid[selected_button.x][selected_button.y]
	var answer: int = solution_grid[selected_button.x][selected_button.y]
	if button.text == str(num): return
	
	button.text = str(num)
	
	if num != answer:
		button.modulate = Color.RED
		health -= 1
		%HealthLabel.text = str(health) + '❤️'
		if health == 0:
			%TimeLabel.modulate = Color.RED
			create_restart_button()
			get_tree().paused = true
	else:
		set_disabled_buttons(true)
		set_button_color(Vector2(selected_button.x, selected_button.y), button)
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
		
		if has_number(num):
			%InputContainer.get_child(num-1).hide()
		
		if is_win():
			%TimeLabel.modulate = Color.GREEN
			create_restart_button()
			get_tree().paused = true
			


func has_number(num: int):
	var count: int = 0
	
	for row in range(GRID_SIZE):
		for column in range(GRID_SIZE):
			var current_num = int(game_grid[row][column].text)
			if num == current_num and current_num == solution_grid[row][column]:
				count += 1
	
	return count == GRID_SIZE


func is_win():
	for child in input_container.get_children():
		if child.visible:
			return false
	return true


func create_restart_button():
	for child in input_container.get_children(): child.hide()
	var button: Button = SUDOKU_BUTTON.instantiate()
	button.text = '↩'
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.pressed.connect(get_tree().change_scene_to_file.bind('uid://de6rd02lvxggr'))
	input_container.add_child(button)


func set_disabled_buttons(value: bool):
	for button in input_container.get_children():
		button.disabled = value


func _input(event: InputEvent) -> void:
	if event.is_action('ui_cancel'):
		get_tree().change_scene_to_file('res://scenes/main_menu.tscn')
