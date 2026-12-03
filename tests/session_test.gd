extends "res://tests/test_case.gd"

const GRID_SIZE := Vector2i(20, 20)


## Put the food right in front of the head and step onto it.
func _eat_once(session: Session) -> void:
	session.food = session.dragon.body[0] + session.dragon.heading
	session.tick()


## A started session with no food on the board, so no bites happen by accident.
func _started_session() -> Session:
	var session := Session.new(GRID_SIZE, 1)
	session.food = Session.NO_FOOD
	session.turn(Vector2i.RIGHT)  # same as the heading: starts the run without turning
	return session


## A dragon curled into a square: head at (5, 5) heading up, tail at (6, 5) beside it.
func _curled_session(extra_cells: Array[Vector2i] = []) -> Session:
	var session := _started_session()
	var cells: Array[Vector2i] = [Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5)]
	cells.append_array(extra_cells)
	session.dragon.body = cells
	session.dragon.heading = Vector2i.UP
	return session


func test_a_tick_moves_the_dragon_head() -> void:
	var session := Session.new(Vector2i(10, 10))
	session.turn(Vector2i.RIGHT)
	session.tick()
	assert_eq(session.dragon.body[0], Vector2i(6, 5))


func test_the_dragon_starts_on_open_floor_inside_a_wall() -> void:
	var session := Session.new(Vector2i(10, 10))
	assert_true(session.board.is_solid(Vector2i(0, 0)))
	assert_true(not session.board.is_solid(session.dragon.body[0]))


# --- Step 1: food and growth


func test_eating_grows_body_by_grow_per_bite() -> void:
	var session := _started_session()
	var start_length := session.dragon.body.size()
	_eat_once(session)
	session.food = Session.NO_FOOD  # park the food so no extra bites happen
	for i in Session.GROW_PER_BITE:
		session.tick()
	assert_eq(session.dragon.body.size(), start_length + Session.GROW_PER_BITE)
	session.tick()  # growth is used up, so the length holds steady
	assert_eq(session.dragon.body.size(), start_length + Session.GROW_PER_BITE)


func test_score_counts_bites() -> void:
	var session := _started_session()
	for i in 3:
		_eat_once(session)
	assert_eq(session.score, 3 * Session.POINTS_PER_BITE)


func test_new_food_never_on_body() -> void:
	for rng_seed in 50:
		var session := Session.new(GRID_SIZE, rng_seed)
		session.turn(Vector2i.RIGHT)
		for i in 6:
			_eat_once(session)
			assert_true(not session.dragon.body.has(session.food))


func test_food_goes_to_the_only_free_cell() -> void:
	var session := Session.new(GRID_SIZE, 1)
	var last_free := Vector2i(1, 1)
	var fake_body: Array[Vector2i] = []
	for y in GRID_SIZE.y:
		for x in GRID_SIZE.x:
			var cell := Vector2i(x, y)
			if not session.board.is_solid(cell) and cell != last_free:
				fake_body.append(cell)
	session.dragon.body = fake_body
	assert_eq(session._place_food(), last_free)


func test_same_seed_same_food() -> void:
	assert_eq(Session.new(GRID_SIZE, 7).food, Session.new(GRID_SIZE, 7).food)


# --- Step 2: a game that starts and ends


func test_nothing_moves_before_first_key() -> void:
	var session := Session.new(GRID_SIZE, 1)
	var before := session.dragon.body.duplicate()
	for i in 5:
		session.tick()
	assert_eq(session.dragon.body, before)
	assert_true(not session.over)


func test_hitting_a_wall_ends_the_run() -> void:
	var session := _started_session()
	for i in GRID_SIZE.x:
		session.tick()
	assert_true(session.over)
	assert_true(session.board.is_solid(session.dragon.body[0]))


func test_biting_the_body_ends_the_run() -> void:
	var session := _curled_session([Vector2i(7, 5)])  # one cell longer: (6, 5) is mid-body
	session.turn(Vector2i.RIGHT)
	session.tick()
	assert_true(session.over)


func test_chasing_the_tail_is_safe() -> void:
	var session := _curled_session()  # (6, 5) is the tail, leaving as the head arrives
	session.turn(Vector2i.RIGHT)
	session.tick()
	assert_true(not session.over)


func test_chasing_the_tail_while_growing_is_a_crash() -> void:
	var session := _curled_session()
	session.dragon.grow(1)  # the tail stays put this tick
	session.turn(Vector2i.RIGHT)
	session.tick()
	assert_true(session.over)


func test_nothing_moves_after_a_crash() -> void:
	var session := _curled_session([Vector2i(7, 5)])
	session.turn(Vector2i.RIGHT)
	session.tick()
	var crashed := session.dragon.body.duplicate()
	session.tick()
	assert_eq(session.dragon.body, crashed)
