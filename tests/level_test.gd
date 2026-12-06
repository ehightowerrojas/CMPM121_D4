extends "res://tests/test_case.gd"


func test_at_least_three_levels_exist() -> void:
	assert_true(Level.paths().size() >= 3)


func test_parser_loads_every_level() -> void:
	for path in Level.paths():
		var board := Level.load_board(path)

		assert_true(board != null)

		if board == null:
			continue

		assert_eq(board.tiles.size(), board.size.x * board.size.y)

		for cell in board.tiles:
			assert_true(board.tiles[cell] in Board.TILES)


func test_every_level_has_a_clear_start() -> void:
	for path in Level.paths():
		var board := Level.load_board(path)

		assert_true(board != null)

		if board == null:
			continue

		var session := Session.new(board.size, 1, board)

		for cell in session.dragon.body:
			assert_true(not board.is_solid(cell))

		var next_cell := session.dragon.body[0] + session.dragon.heading
		assert_true(not board.is_solid(next_cell))

		assert_true(session.food != Session.NO_FOOD)
		assert_true(not board.is_solid(session.food))
		assert_true(not session.dragon.body.has(session.food))

		session.turn(Vector2i.RIGHT)
		session.tick()
		assert_true(not session.over)


func test_parser_rejects_uneven_rows() -> void:
	assert_eq(Level.parse("##########\n#........#\n#########"), null)


func test_parser_rejects_unknown_symbols() -> void:
	assert_eq(Level.parse("##########\n#...X....#\n##########"), null)
