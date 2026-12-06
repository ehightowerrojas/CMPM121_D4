## One run at the game: the board and the dragon on it, from the first tick until the
## run ends. Rules that involve more than the dragon (food, score, what the dragon can
## run into) belong here, so Dragon stays about movement and app/ only draws.
class_name Session
extends RefCounted
signal run_started
signal ate
signal crashed

const GROW_PER_BITE := 1
const POINTS_PER_BITE := 1
const NO_FOOD := Vector2i(-1, -1)  # every free cell is body: nowhere left to place food

var board: Board
var dragon: Dragon
var food := NO_FOOD
var score := 0
var started := false  # nothing moves until the first movement input
var over := false  # true once the dragon crashes; the run is finished
var _grid_size: Vector2i
var _rng := RandomNumberGenerator.new()


## The same rng_seed always gives the same food placements, so tests can predict them.
func _init(grid_size: Vector2i, rng_seed := 0, level_board: Board = null) -> void:
	board = Board.bordered(grid_size) if level_board == null else level_board
	_grid_size = board.size
	dragon = Dragon.new(_grid_size)
	_rng.seed = rng_seed
	food = _place_food()


## The player's movement input. The first one starts the run, even if the dragon is already
## heading that way (Dragon.turn ignores that key, but the run still starts).
func turn(direction: Vector2i) -> void:
	if over:
		return

	var first_input := not started
	started = true
	dragon.turn(direction)

	if first_input:
		run_started.emit()


## One step of the rules. The dragon moves first, then we check where its head landed.
## By then the tail has already left its cell, so chasing your own tail is safe. While
## the dragon is growing, the tail stays put, so running into it is a crash.
func tick() -> void:
	if not started or over:
		return

	dragon.tick()
	var head := dragon.body[0]

	if board.is_solid(head) or dragon.body.count(head) > 1:
		over = true
		crashed.emit()
		return

	if head == food:
		score += POINTS_PER_BITE
		dragon.grow(GROW_PER_BITE)
		food = _place_food()
		ate.emit()


## A random cell that is neither solid nor part of the dragon, or NO_FOOD if none is left.
func _place_food() -> Vector2i:
	var free_cells: Array[Vector2i] = []
	for y in _grid_size.y:
		for x in _grid_size.x:
			var cell := Vector2i(x, y)
			if not board.is_solid(cell) and not dragon.body.has(cell):
				free_cells.append(cell)
	if free_cells.is_empty():
		return NO_FOOD
	return free_cells[_rng.randi_range(0, free_cells.size() - 1)]
