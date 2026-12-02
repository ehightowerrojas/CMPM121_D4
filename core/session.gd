## One run at the game: the board and the dragon on it, from the first tick until the
## run ends. Rules that involve more than the dragon (food, score, what the dragon can
## run into) belong here, so Dragon stays about movement and app/ only draws.
class_name Session
extends RefCounted

const growPerBite := 1
const pointsPerBite := 1
const noFood := Vector2i(-1, -1)  # every free cell is body: nowhere left to place food

var board: Board
var dragon: Dragon
var food := noFood
var score := 0
var _gridSize: Vector2i
var _rng := RandomNumberGenerator.new()


## The same rngSeed always gives the same food placements, so tests can predict them.
func _init(grid_size: Vector2i, rngSeed := 0) -> void:
	_gridSize = grid_size
	board = Board.bordered(grid_size)
	dragon = Dragon.new(grid_size)
	_rng.seed = rngSeed
	food = _placeFood()


## One step of the rules. TODO for Step 2: collisions with the dragon's own body and
## with solid tiles (board.is_solid).
func tick() -> void:
	dragon.tick()
	if dragon.body[0] == food:
		score += pointsPerBite
		dragon.grow(growPerBite)
		food = _placeFood()


## A random cell that is neither solid nor part of the dragon, or noFood if none is left.
func _placeFood() -> Vector2i:
	var freeCells: Array[Vector2i] = []
	for y in _gridSize.y:
		for x in _gridSize.x:
			var cell := Vector2i(x, y)
			if not board.is_solid(cell) and not dragon.body.has(cell):
				freeCells.append(cell)
	if freeCells.is_empty():
		return noFood
	return freeCells[_rng.randi_range(0, freeCells.size() - 1)]
