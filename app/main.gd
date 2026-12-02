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
const foodHeight := 0.3  # new: lifts the food so it sits on the floor instead of in it

var session := Session.new(GRID, randi())  # new: a different seed each game; tests use fixed seeds
var meshes := {}  # kit piece name -> Mesh, shared by everything that shows it (Flyweight)
var segments: Array[MeshInstance3D] = []
var camera := Camera3D.new()
var foodMarker := MeshInstance3D.new()  # new
var scoreLabel := Label.new()  # new
var _clock := 0.0


func _ready() -> void:
	meshes = Stage.load_kit()
	_build_stage()
	_build_hud()  # new
	_draw_dragon()
	_draw_food()  # new
	_draw_score()  # new


## Input arrives as events, so even a tap shorter than one frame is never missed.
func _unhandled_input(event: InputEvent) -> void:
	for action in DIRECTIONS:
		if event.is_action_pressed(action):
			session.dragon.turn(DIRECTIONS[action])


func _process(delta: float) -> void:
	_clock += delta
	while _clock >= TICK_SECONDS:
		_clock -= TICK_SECONDS
		session.tick()
		_draw_dragon()
		_draw_food()  # new
		_draw_score()  # new
	_follow(delta)


## Sky, light, and tiles live in app/stage.gd; the camera follows the head.
func _build_stage() -> void:
	add_child(Stage.new(session.board.tiles, meshes))
	add_child(camera)
	camera.position = _center(session.dragon.body[0]) + CAMERA_OFFSET
	foodMarker.mesh = meshes.get("food", _placeholder_food_mesh())  # new
	add_child(foodMarker)  # new


## new: a CanvasLayer keeps the score drawn flat on top of the 3D view.
## A CanvasLayer keeps the score drawn flat on top of the 3D view.
func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(scoreLabel)

	var scoreFont := FontVariation.new()
	scoreFont.base_font = ThemeDB.fallback_font  # Godot's built-in font
	scoreFont.variation_embolden = 1.2  # extra thick strokes
	scoreFont.variation_transform = Transform2D(Vector2(1, 0), Vector2(-0.25, 1), Vector2.ZERO)  # slant
	scoreFont.spacing_glyph = 3  # spread the letters apart

	scoreLabel.position = Vector2(24, 24)
	scoreLabel.add_theme_font_override("font", scoreFont)
	scoreLabel.add_theme_font_size_override("font_size", 40)
	scoreLabel.add_theme_color_override("font_color", Color("e008d6"))
	scoreLabel.add_theme_color_override("font_outline_color", Color.BLACK)
	scoreLabel.add_theme_constant_override("outline_size", 12)
	scoreLabel.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	scoreLabel.add_theme_constant_override("shadow_offset_x", 4)
	scoreLabel.add_theme_constant_override("shadow_offset_y", 4)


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


## new
func _draw_food() -> void:
	foodMarker.visible = session.food != Session.noFood
	if foodMarker.visible:
		foodMarker.position = _center(session.food) + Vector3(0, foodHeight, 0)


## new
func _draw_score() -> void:
	scoreLabel.text = "Score: %d" % session.score


## new. PLACEHOLDER: a plain sphere until tools/build_art.py has a food builder.
func _placeholder_food_mesh() -> Mesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6
	return sphere


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0, cell.y + 0.5)
