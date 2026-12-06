## Engine adapter: keeps the clock, passes keys to the Session, and draws what it holds.
## It never decides rules: those live in core/session.gd.
extends Node3D

const GRID := Vector2i(48, 48)  # your call: bigger grids make the dragon feel finer
const TICK_SECONDS := 0.1
const CAMERA_OFFSET := Vector3(0, 11, 7.5)  # above and behind the head
const DIRECTIONS := {
	"ui_up": Vector2i.UP,
	"ui_down": Vector2i.DOWN,
	"ui_left": Vector2i.LEFT,
	"ui_right": Vector2i.RIGHT,
}
const WASD_DIRECTIONS := {
	KEY_W: Vector2i.UP,
	KEY_S: Vector2i.DOWN,
	KEY_A: Vector2i.LEFT,
	KEY_D: Vector2i.RIGHT,
}

var level_paths := Level.paths()
var level_index := 0
var session: Session
var stage: Stage
var meshes := {}  # kit piece name -> Mesh, shared by everything that shows it (Flyweight)
var segments: Array[MeshInstance3D] = []
var camera := Camera3D.new()
var food_marker := MeshInstance3D.new()
var score_label := Label.new()
var message_label := Label.new()  # "press a key", "game over"
var start_sound := AudioStreamPlayer.new()
var fruit_sound := AudioStreamPlayer.new()
var crash_sound := AudioStreamPlayer.new()
var _clock := 0.0


func _ready() -> void:
	session = _new_session()
	meshes = Stage.load_kit()
	_build_stage()
	_build_hud()
	_build_audio()
	_connect_audio()
	_draw_dragon()
	_draw_food()
	_draw_score()


func _new_session() -> Session:
	if not level_paths.is_empty():
		var board := Level.load_board(level_paths[level_index])
		if board != null:
			return Session.new(board.size, randi(), board)

	push_warning("Could not load a text level; using the default board.")
	return Session.new(GRID, randi())


func _next_level() -> void:
	if level_paths.size() < 2:
		return

	level_index = (level_index + 1) % level_paths.size()

	_restart()

	remove_child(stage)
	stage.queue_free()

	stage = Stage.new(session.board.tiles, meshes)
	add_child(stage)


## Input arrives as events, so even a tap shorter than one frame is never missed.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_N:
			_next_level()
			return
	if session.over and event.is_action_pressed("ui_accept"):
		_restart()
		return
	for action in DIRECTIONS:
		if event.is_action_pressed(action):
			session.turn(DIRECTIONS[action])
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if WASD_DIRECTIONS.has(event.physical_keycode):
			session.turn(WASD_DIRECTIONS[event.physical_keycode])


## A fresh Session; the stage stays, because every run uses the same bordered board.
func _restart() -> void:
	start_sound.stop()
	fruit_sound.stop()
	crash_sound.stop()

	session = _new_session()
	_connect_audio()

	_clock = 0.0
	camera.position = _center(session.dragon.body[0]) + CAMERA_OFFSET
	_draw_dragon()
	_draw_food()
	_draw_score()


func _process(delta: float) -> void:
	_clock += delta
	while _clock >= TICK_SECONDS:
		_clock -= TICK_SECONDS
		session.tick()
		_draw_dragon()
		_draw_food()
		_draw_score()
	_follow(delta)
	_draw_message()


## Sky, light, and tiles live in app/stage.gd; the camera follows the head.
func _build_stage() -> void:
	stage = Stage.new(session.board.tiles, meshes)
	add_child(stage)
	add_child(camera)
	camera.position = _center(session.dragon.body[0]) + CAMERA_OFFSET
	food_marker.mesh = meshes["food"]
	add_child(food_marker)


## A CanvasLayer keeps the score drawn flat on top of the 3D view.
func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(score_label)

	var score_font := FontVariation.new()
	score_font.base_font = ThemeDB.fallback_font  # Godot's built-in font
	score_font.variation_embolden = 1.2  # extra thick strokes
	# slant the letters
	score_font.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.25, 1), Vector2.ZERO)
	score_font.spacing_glyph = 3  # spread the letters apart

	score_label.position = Vector2(24, 24)
	score_label.add_theme_font_override("font", score_font)
	score_label.add_theme_font_size_override("font_size", 40)
	score_label.add_theme_color_override("font_color", Color("e008d6"))
	score_label.add_theme_color_override("font_outline_color", Color.BLACK)
	score_label.add_theme_constant_override("outline_size", 12)
	score_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	score_label.add_theme_constant_override("shadow_offset_x", 4)
	score_label.add_theme_constant_override("shadow_offset_y", 4)

	hud.add_child(message_label)
	message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_override("font", score_font)
	for setting in ["font_color", "font_outline_color", "font_shadow_color"]:
		message_label.add_theme_color_override(setting, score_label.get_theme_color(setting))
	message_label.add_theme_constant_override("outline_size", 12)
	message_label.add_theme_font_size_override("font_size", 48)


## Ease toward the head each frame, so the camera glides while the dragon steps.
func _follow(delta: float) -> void:
	var target := _center(session.dragon.body[0]) + CAMERA_OFFSET
	camera.position = camera.position.lerp(target, 1 - exp(-3 * delta))
	camera.look_at(camera.position - CAMERA_OFFSET)


func _draw_dragon() -> void:
	var body := session.dragon.body
	while segments.size() < body.size():
		var segment := MeshInstance3D.new()
		add_child(segment)
		segments.append(segment)
	var placed := Kit.layout(body)
	for i in segments.size():
		var segment := segments[i]
		segment.visible = i < body.size()
		if not segment.visible:
			continue
		var cell := body[i]
		segment.mesh = meshes[Kit.Piece.keys()[placed[i][0]].to_lower()]
		segment.position = _center(cell)
		segment.rotation.y = placed[i][1] * PI / 2


func _draw_food() -> void:
	food_marker.visible = session.food != Session.NO_FOOD
	if food_marker.visible:
		food_marker.position = _center(session.food)


func _draw_score() -> void:
	var level_name := "Courtyard"

	if not level_paths.is_empty():
		level_name = level_paths[level_index].get_file().get_basename()
		level_name = level_name.substr(3).replace("_", " ").capitalize()

	score_label.text = "%s\nScore: %d\nN: Next Level" % [level_name, session.score]


func _draw_message() -> void:
	if session.over:
		message_label.text = (
			"Game over\nScore: %d\nPress Enter to retry\nPress N for next level" % session.score
		)
	elif not session.started:
		message_label.text = "Press WASD or an arrow key to start"
	else:
		message_label.text = ""


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0, cell.y + 0.5)


func _build_audio() -> void:
	start_sound.stream = preload("res://sfx/start.wav")
	fruit_sound.stream = preload("res://sfx/fruit.wav")
	crash_sound.stream = preload("res://sfx/crash.wav")

	start_sound.volume_db = -8.0
	fruit_sound.volume_db = -6.0
	crash_sound.volume_db = -5.0

	add_child(start_sound)
	add_child(fruit_sound)
	add_child(crash_sound)


func _connect_audio() -> void:
	session.run_started.connect(func(): start_sound.play())
	session.ate.connect(func(): fruit_sound.play())
	session.crashed.connect(func(): crash_sound.play())
