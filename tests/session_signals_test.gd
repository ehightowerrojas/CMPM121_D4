extends "res://tests/test_case.gd"


func test_gameplay_signals() -> void:
	var session := Session.new(Vector2i(10, 10), 1)
	var counts := [0, 0, 0]

	session.run_started.connect(func(): counts[0] += 1)
	session.ate.connect(func(): counts[1] += 1)
	session.crashed.connect(func(): counts[2] += 1)

	session.turn(Vector2i.RIGHT)
	session.turn(Vector2i.RIGHT)

	assert_eq(counts[0], 1)

	session.food = session.dragon.body[0] + session.dragon.heading
	session.tick()

	assert_eq(counts[1], 1)

	session.food = Session.NO_FOOD

	for i in 10:
		session.tick()

	assert_true(session.over)
	assert_eq(counts[2], 1)
