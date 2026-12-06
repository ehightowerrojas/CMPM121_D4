## Loads boards from a small text-based level language.
class_name Level
extends RefCounted

const DIRECTORY := "res://levels/"
const LEGEND := {
	".": "floor",
	"#": "wall",
}


static func paths() -> PackedStringArray:
	var result := PackedStringArray()
	for file in DirAccess.get_files_at(DIRECTORY):
		if file.ends_with(".txt"):
			result.append(DIRECTORY + file)
	result.sort()
	return result


static func load_board(path: String) -> Board:
	if not FileAccess.file_exists(path):
		return null
	return parse(FileAccess.get_file_as_string(path))


static func parse(source: String) -> Board:
	var rows := source.replace("\r", "").strip_edges().split("\n")
	var width := rows[0].length()

	if width < 10 or rows.size() < 3:
		return null

	var board := Board.new()
	board.size = Vector2i(width, rows.size())

	for y in rows.size():
		if rows[y].length() != width:
			return null

		for x in width:
			var symbol := rows[y][x]

			if not LEGEND.has(symbol):
				return null

			board.tiles[Vector2i(x, y)] = LEGEND[symbol]

	return board
